"""App Store Connect: read the texts and screenshots of a version.

Never uploads a build and never submits for review."""
import hashlib
import io
import json
import os
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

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
        if v["attributes"]["versionString"] == os.environ["VERSION"]:
            b = call("GET", f"/v1/appStoreVersions/{v['id']}/build").get("data")
            print("version build", b and b["attributes"]["version"], b and b["attributes"]["processingState"],
                  v["attributes"].get("releaseType"))
    info = next(i for i in infos
                if (i["attributes"].get("state") or i["attributes"].get("appStoreState")) in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED"))
    version = next(v for v in versions if v["attributes"]["versionString"] == os.environ["VERSION"])
    return info["id"], version


def create():
    """Opens VERSION in the store when it does not exist yet."""
    app = call("GET", f"/v1/apps?filter[bundleId]={os.environ['BUNDLE_ID']}")["data"][0]["id"]
    versions = pages(f"/v1/apps/{app}/appStoreVersions?filter[platform]=IOS")
    for v in versions:
        print("version", v["attributes"]["versionString"], v["attributes"].get("appVersionState"))
    if any(v["attributes"]["versionString"] == os.environ["VERSION"] for v in versions):
        return
    new = call("POST", "/v1/appStoreVersions", {"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": os.environ["VERSION"], "releaseType": "AFTER_APPROVAL"},
        "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
    print("created", new["data"]["attributes"]["versionString"], new["data"]["attributes"].get("appVersionState"))


def withdraw():
    """Takes VERSION back from the queue of the review, only while it waits there."""
    app = call("GET", f"/v1/apps?filter[bundleId]={os.environ['BUNDLE_ID']}")["data"][0]["id"]

    def now():
        return next(v for v in pages(f"/v1/apps/{app}/appStoreVersions?filter[platform]=IOS")
                    if v["attributes"]["versionString"] == os.environ["VERSION"])

    version = now()
    print("before:", version["attributes"].get("appVersionState"))
    if version["attributes"].get("appVersionState") != "WAITING_FOR_REVIEW":
        return
    found = pages(f"/v1/reviewSubmissions?filter[app]={app}&filter[platform]=IOS&filter[state]=WAITING_FOR_REVIEW")
    assert len(found) == 1, len(found)
    items = call("GET", f"/v1/reviewSubmissions/{found[0]['id']}/items?include=appStoreVersion")
    assert [i["id"] for i in items.get("included", [])] == [version["id"]], items
    call("PATCH", f"/v1/reviewSubmissions/{found[0]['id']}",
         {"data": {"type": "reviewSubmissions", "id": found[0]["id"], "attributes": {"canceled": True}}})
    for _ in range(30):
        time.sleep(6)
        state_now = now()["attributes"].get("appVersionState")
        if state_now != "WAITING_FOR_REVIEW":
            break
    print("after:", state_now)


def backup():
    info, version = state()
    out = {"info": pages(f"/v1/appInfos/{info}/appInfoLocalizations"), "version": []}
    for l in out["info"]:
        a = l["attributes"]
        print("INFO", a["locale"], "|", a["name"], "|", a["subtitle"], "|", a.get("privacyPolicyUrl"))
    for l in pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        a = l["attributes"]
        print("HEADER", a["locale"], [(p["attributes"]["state"], i and i["attributes"].get("fileName"))
                                      for p, i in header_placements(l["id"])])
        print("TEXT", a["locale"], {k: len(v or "") for k, v in a.items() if k != "locale"}, a.get("supportUrl"))
        sets = pages(f"/v1/appStoreVersionLocalizations/{l['id']}/appScreenshotSets")
        for s in sets:
            shots = pages(f"/v1/appScreenshotSets/{s['id']}/appScreenshots")
            print("  SHOTS", s["attributes"]["screenshotDisplayType"], [x["attributes"]["fileName"] for x in shots])
            s["shots"] = shots
        l["sets"] = sets
        out["version"].append(l)
    json.dump(out, open("store-backup.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)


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
                  {"name": t["name"], "subtitle": t["subtitle"]})
        except RuntimeError:
            failed.append(item["attributes"]["locale"])
    for item in pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        t = wanted[item["attributes"]["locale"]]
        try:
            patch("appStoreVersionLocalizations", item,
                  {k: t[k] for k in ("description", "keywords", "promotionalText", "whatsNew")})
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


FOLDER = {"he": "he", "en-US": "en", "ru": "ru", "fr-FR": "fr", "es-ES": "es", "es-MX": "es"}
SIZES = {"APP_IPHONE_67": None, "APP_IPHONE_61": (1206, 2622), "APP_IPAD_PRO_3GEN_129": None}


def picture(path, size):
    from PIL import Image
    if size is None:
        return path.read_bytes()
    out = io.BytesIO()
    Image.open(path).convert("RGB").resize(size, Image.LANCZOS).save(out, "PNG", optimize=True)
    return out.getvalue()


def fill(job):
    loc_id, locale, kind = job
    path = f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets"
    found = [s for s in pages(path) if s["attributes"]["screenshotDisplayType"] == kind]
    if found:
        set_id = found[0]["id"]
        for old in pages(f"/v1/appScreenshotSets/{set_id}/appScreenshots"):
            call("DELETE", f"/v1/appScreenshots/{old['id']}")
    else:
        set_id = call("POST", "/v1/appScreenshotSets", {"data": {
            "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": kind},
            "relationships": {"appStoreVersionLocalization": {"data": {
                "type": "appStoreVersionLocalizations", "id": loc_id}}}}})["data"]["id"]
    ids = []
    for f in sorted(Path("ci/store", "ipad" if "IPAD" in kind else "", FOLDER[locale]).glob("*.png")):
        data = picture(f, SIZES[kind])
        shot = call("POST", "/v1/appScreenshots", {"data": {
            "type": "appScreenshots", "attributes": {"fileName": f.name, "fileSize": len(data)},
            "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}}})["data"]
        for op in shot["attributes"]["uploadOperations"]:
            part = data[op["offset"]:op["offset"] + op["length"]]
            requests.request(op["method"], op["url"], data=part, timeout=120,
                             headers={h["name"]: h["value"] for h in op["requestHeaders"]}).raise_for_status()
        call("PATCH", f"/v1/appScreenshots/{shot['id']}", {"data": {
            "type": "appScreenshots", "id": shot["id"],
            "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
        ids.append(shot["id"])
    call("PATCH", f"/v1/appScreenshotSets/{set_id}/relationships/appScreenshots",
         {"data": [{"type": "appScreenshots", "id": i} for i in ids]})
    for _ in range(40):
        shots = pages(f"/v1/appScreenshotSets/{set_id}/appScreenshots")
        states = [x["attributes"]["assetDeliveryState"]["state"] for x in shots]
        if all(x in ("COMPLETE", "FAILED") for x in states):
            break
        time.sleep(6)
    errors = [x["attributes"]["assetDeliveryState"].get("errors") for x in shots
              if x["attributes"]["assetDeliveryState"]["state"] != "COMPLETE"]
    names = [x["attributes"]["fileName"][:2] for x in shots]
    print(locale, kind, len(shots), names, "OK" if not errors and names == sorted(names) else ("PROBLEM", errors), flush=True)
    return not errors


def screens():
    _, version = state()
    jobs = [(l["id"], l["attributes"]["locale"], k)
            for l in pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations") for k in SIZES
            if l["attributes"]["locale"] in os.environ.get("LOCALES", ",".join(FOLDER)).split(",")]
    with ThreadPoolExecutor(6) as pool:
        if not all(list(pool.map(fill, jobs))):
            raise SystemExit("some screenshots failed")


HEADER = "PRODUCT_PAGE_HEADER_ASSET"


def header_placements(loc_id):
    """The header of a localization: its placements, each with its image."""
    d = call("GET", f"/v1/appStoreVersionLocalizations/{loc_id}/placements"
                    f"?filter[placementType]={HEADER}&include=image&limit=50")
    images = {i["id"]: i for i in d.get("included", []) if i["type"] == "appAssetLibraryImages"}
    out = []
    for p in d["data"]:
        ref = (p.get("relationships", {}).get("image", {}) or {}).get("data")
        out.append((p, images.get(ref["id"]) if ref else None))
    return out


def upload_header(library, lang):
    from PIL import Image
    buf = io.BytesIO()
    Image.open(f"ci/store/headers/header-{lang}.png").convert("RGB").save(buf, "PNG", optimize=True)
    data = buf.getvalue()
    image = call("POST", "/v1/appAssetLibraryImages", {"data": {
        "type": "appAssetLibraryImages",
        "attributes": {"fileName": f"header-{lang}.png", "fileSize": len(data),
                       "category": "CREATIVE_ASSETS", "referenceName": f"Header {lang} {os.environ['VERSION']} b"},
        "relationships": {"assetLibrary": {"data": {"type": "appAssetLibraries", "id": library}}}}})["data"]
    for op in image["attributes"]["uploadOperations"]:
        part = data[op["offset"]:op["offset"] + op["length"]]
        requests.request(op["method"], op["url"], data=part, timeout=120,
                         headers={h["name"]: h["value"] for h in op["requestHeaders"]}).raise_for_status()
    call("PATCH", f"/v1/appAssetLibraryImages/{image['id']}", {"data": {
        "type": "appAssetLibraryImages", "id": image["id"], "attributes": {"uploaded": True}}})
    for _ in range(40):
        image = call("GET", f"/v1/appAssetLibraryImages/{image['id']}")["data"]
        if image["attributes"]["state"] not in ("AWAITING_UPLOAD", "UPLOAD_COMPLETE"):
            break
        time.sleep(6)
    a = image["attributes"]
    print("uploaded", lang, a["state"], a.get("specId"), a.get("stateDetails"), flush=True)
    if a["state"] not in ("PREPARE_FOR_SUBMISSION", "COMPLETE"):
        raise SystemExit("the header was not accepted")
    return image


def place(loc_id, group, image_id):
    return call("POST", "/v1/appAssetLibraryPlacements", {"data": {
        "type": "appAssetLibraryPlacements",
        "attributes": {"placementType": HEADER, "placementGroup": group},
        "relationships": {
            "image": {"data": {"type": "appAssetLibraryImages", "id": image_id}},
            "appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc_id}}}}})


def headers():
    _, version = state()
    app = call("GET", f"/v1/apps?filter[bundleId]={os.environ['BUNDLE_ID']}")["data"][0]["id"]
    library = call("GET", f"/v1/apps/{app}/assetLibrary")["data"]["id"]
    locs = pages(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations")
    before = {}
    for l in locs:
        before[l["id"]] = header_placements(l["id"])
        for p, image in before[l["id"]]:
            a = image["attributes"] if image else {}
            print("BEFORE", l["attributes"]["locale"], p["attributes"]["placementGroup"], p["attributes"]["state"],
                  a.get("fileName"), a.get("specId"), flush=True)
    found = [x for v in before.values() for x in v]
    if not found or any(image is None for _, image in found):
        raise SystemExit("no image header to replace: nothing was changed")
    specs = {image["attributes"]["specId"] for _, image in found}
    groups = sorted({p["attributes"]["placementGroup"] for p, _ in found})
    langs = sorted(set(FOLDER.values()))
    with ThreadPoolExecutor(5) as pool:
        new = dict(zip(langs, pool.map(lambda x: upload_header(library, x), langs)))
    if any(i["attributes"]["specId"] not in specs for i in new.values()):
        raise SystemExit("another size than before: nothing was changed")
    bad = False
    for l in locs:
        image_id = new[FOLDER[l["attributes"]["locale"]]]["id"]
        old = {p["attributes"]["placementGroup"]: (p, i) for p, i in before[l["id"]]}
        for group in groups:
            if group in old:
                call("DELETE", f"/v1/appAssetLibraryPlacements/{old[group][0]['id']}")
            try:
                place(l["id"], group, image_id)
            except RuntimeError:
                bad = True
                if group in old:
                    place(l["id"], group, old[group][1]["id"])
                    print("put the former header back", l["attributes"]["locale"], group)
    for l in locs:
        now = header_placements(l["id"])
        want = new[FOLDER[l["attributes"]["locale"]]]["id"]
        ok = sorted(p["attributes"]["placementGroup"] for p, _ in now) == groups and all(
            i and i["id"] == want for _, i in now)
        bad |= not ok
        print("NOW", l["attributes"]["locale"], [(p["attributes"]["placementGroup"], p["attributes"]["state"]) for p, _ in now],
              "OK" if ok else "PROBLEM")
    if bad:
        raise SystemExit("some headers failed")


def links():
    info, version = state()
    failed = []
    jobs = [("appInfoLocalizations", f"/v1/appInfos/{info}/appInfoLocalizations", "privacyPolicyUrl", "privacy"),
            ("appStoreVersionLocalizations",
             f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations", "supportUrl", "support")]
    for kind, path, field, page in jobs:
        for item in pages(path):
            lang = FOLDER[item["attributes"]["locale"]]
            url = f"https://sidduramisrael.com/{'' if lang == 'he' else lang + '/'}{page}/"
            assert requests.get(url, timeout=30).status_code == 200, url
            try:
                patch(kind, item, {field: url})
            except RuntimeError:
                failed.append((item["attributes"]["locale"], field))
        for item in pages(path):
            print("NOW", item["attributes"]["locale"], item["attributes"][field])
    if failed:
        raise SystemExit(f"failed: {failed}")


if __name__ == "__main__":
    {"create": create, "withdraw": withdraw, "backup": backup, "texts": texts, "screens": screens, "headers": headers, "links": links}[sys.argv[1]]()
