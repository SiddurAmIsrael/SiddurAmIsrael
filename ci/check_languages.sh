#!/usr/bin/env bash
# Fails when the IPA lacks the folder of an interface language. The App Store
# lists the languages of the app by these folders. Usage: check_languages.sh <ipa>
set -euo pipefail

FILES=$(unzip -Z1 "$1")
for lang in he en ru fr es; do
  if ! grep -qx "Payload/Runner.app/$lang.lproj/InfoPlist.strings" <<< "$FILES"; then
    echo "Missing language in the app: $lang"
    exit 1
  fi
done
echo "All the interface languages are in the app."
