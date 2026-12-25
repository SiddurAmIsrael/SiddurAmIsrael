#!/bin/bash
# Fails when the widget is missing from the .ipa, or needs a framework that is not
# part of iOS. Such a widget crashes on launch and never appears in the gallery.
set -euo pipefail

DIR=$(mktemp -d)
unzip -q "$1" -d "$DIR"
WIDGET=$(echo "$DIR"/Payload/*.app/PlugIns/ZmanimWidget.appex/ZmanimWidget)
[ -f "$WIDGET" ] || { echo 'The widget is missing from the build.'; exit 1; }

LIBRARIES=$(otool -L "$WIDGET")
if grep '@rpath' <<< "$LIBRARIES"; then
  echo 'The widget links a framework that it does not contain.'
  exit 1
fi
echo 'The widget links iOS frameworks only.'
