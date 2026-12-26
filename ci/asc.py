"""App Store Connect: read the texts and screenshots of a version.

Never uploads a build and never submits for review."""
import json
import os
import sys
import time

import jwt
import requests

BASE = "https://api.appstoreconnect.apple.com"


def key():
    raw = os.environ["APP_STORE_CONNECT_PRIVATE_KEY"].strip()
    kind = "pem" if raw.startswith("-----BEGIN") else "path" if raw.startswith(("@", "/")) else "other"
    print("key format:", kind, "length", len(raw), "lines", raw.count("\n") + 1)
    if raw.startswith("@env:"):
        raw = os.environ[raw[5:]]
    elif raw.startswith("@file:"):
        raw = open(raw[6:]).read()
    elif raw.startswith("/"):
        raw = open(raw).read()
    raw = raw.replace("\\n", "\n").strip().strip('"')
    if "\n" not in raw:  # the lines were joined
        body = raw.split("-----")[2].replace(" ", "")
        raw = "-----BEGIN PRIVATE KEY-----\n" + body + "\n-----END PRIVATE KEY-----"
    return raw + "\n"


KEY = key()


def call(method, path, body=None):
    token = jwt.encode(
        {"iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"], "iat": int(time.time()),
         "exp": int(time.time()) + 600, "aud": "appstoreconnect-v1"},
        KEY, algorithm="ES256",
        headers={"kid": os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"]})
    url = path if path.startswith("http") else BASE + path
    r = requests.request(method, url, json=body, timeout=60,
                         headers={"Authorization": "Bearer " + token})
    if r.status_code >= 400:
        for e in r.json().get("errors", []):
            print("APPLE:", method, path, e.get("status"), e.get("code"), e.get("title"),
                  "|", e.get("detail"), e.get("source"))
        raise SystemExit(1) if method == "GET" else RuntimeError(r.status_code)
    return r.json() if r.content else {}


def pages(path):
    out = []
    while path:
        d = call("GET", path)
        out += d["data"]
        path = d.get("links", {}).get("next")
    return out


def state():
    app = call("GET", f"/v1/apps?filter[bundleId]={os.environ['BUNDLE_ID']}")["data"][0]["id"]
    infos = pages(f"/v1/apps/{app}/appInfos")
    for i in infos:
        print("appInfo", i["id"], i["attributes"].get("state"), i["attributes"].get("appStoreState"))
    versions = pages(f"/v1/apps/{app}/appStoreVersions?filter[platform]=IOS")
    for v in versions:
        print("version", v["attributes"]["versionString"], v["attributes"].get("appVersionState"))
    info = next(i for i in infos
                if (i["attributes"].get("state") or i["attributes"].get("appStoreState")) == "PREPARE_FOR_SUBMISSION")
    version = next(v for v in versions if v["attributes"]["versionString"] == os.environ["VERSION"])
    return info["id"], version


def backup():
    info, version = state()
    out = {"info": pages(f"/v1/appInfos/{info}/appInfoLocalizations"), "version": []}
    for l in out["info"]:
        a = l["attributes"]
        print("INFO", a["locale"], "|", a["name"], "|", a["subtitle"], "|", a.get("privacyPolicyUrl"))
    for l in pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        a = l["attributes"]
        print("TEXT", a["locale"], {k: len(v or "") for k, v in a.items() if k != "locale"}, a.get("supportUrl"))
        sets = pages(f"/v1/appStoreVersionLocalizations/{l['id']}/appScreenshotSets")
        for s in sets:
            shots = pages(f"/v1/appScreenshotSets/{s['id']}/appScreenshots")
            print("  SHOTS", s["attributes"]["screenshotDisplayType"], [x["attributes"]["fileName"] for x in shots])
            s["shots"] = shots
        l["sets"] = sets
        out["version"].append(l)
    json.dump(out, open("store-backup.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)


PRIVACY = "https://sidduramisrael.github.io/SiddurAmIsrael/privacy-policy.html"
SUPPORT = "https://github.com/SiddurAmIsrael/SiddurAmIsrael"


def patch(kind, item, attributes):
    now = {k: item["attributes"].get(k) for k in attributes}
    if now == attributes:
        return
    call("PATCH", f"/v1/{kind}/{item['id']}",
         {"data": {"type": kind, "id": item["id"], "attributes": attributes}})
    print("updated", kind, item["attributes"]["locale"], [k for k in attributes if now[k] != attributes[k]])


def texts():
    wanted = json.load(open("ci/store/texts.json", encoding="utf-8"))
    info, version = state()
    failed = []
    for item in pages(f"/v1/appInfos/{info}/appInfoLocalizations"):
        t = wanted[item["attributes"]["locale"]]
        try:
            patch("appInfoLocalizations", item,
                  {"name": t["name"], "subtitle": t["subtitle"], "privacyPolicyUrl": PRIVACY})
        except RuntimeError:
            failed.append(item["attributes"]["locale"])
    for item in pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        t = wanted[item["attributes"]["locale"]]
        try:
            patch("appStoreVersionLocalizations", item,
                  {**{k: t[k] for k in ("description", "keywords", "promotionalText", "whatsNew")},
                   "supportUrl": SUPPORT})
        except RuntimeError:
            failed.append(item["attributes"]["locale"])
    print("--- read again")
    for path, keys in ((f"/v1/appInfos/{info}/appInfoLocalizations", ("name", "subtitle")),
                       (f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations",
                        ("description", "keywords", "promotionalText", "whatsNew"))):
        for item in pages(path):
            a = item["attributes"]
            wrong = [k for k in keys if (a.get(k) or "") != wanted[a["locale"]][k]]
            print(a["locale"], "OK" if not wrong else ("DIFFERENT", wrong))
    if failed:
        raise SystemExit(f"failed: {failed}")


if __name__ == "__main__":
    {"backup": backup, "texts": texts}[sys.argv[1]]()
