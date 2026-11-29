#!/bin/sh
# Xcode build phase (added by tool/ios_flavors.rb): Google Sign-In on iOS returns to the app through a
# URL scheme, the reversed iOS client ID. The ID comes from GOOGLE_IOS_CLIENT_ID in
# env/<flavor>.json (--dart-define-from-file), so each flavor gets its own scheme without editing
# Info.plist. Writes only the built app's Info.plist.
set -e
PLIST="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
[ -f "$PLIST" ] || exit 0
CLIENT_ID=""
OLD_IFS=$IFS
IFS=','
for define in $DART_DEFINES; do
  pair=$(printf '%s' "$define" | base64 --decode 2>/dev/null || true)
  case "$pair" in
    GOOGLE_IOS_CLIENT_ID=*) CLIENT_ID="${pair#GOOGLE_IOS_CLIENT_ID=}" ;;
  esac
done
IFS=$OLD_IFS
/usr/libexec/PlistBuddy -c "Delete :CFBundleURLTypes" "$PLIST" >/dev/null 2>&1 || true
if [ -z "$CLIENT_ID" ]; then
  echo "note: GOOGLE_IOS_CLIENT_ID is not set; Google Sign-In is off in this build"
  exit 0
fi
# 1234-abc.apps.googleusercontent.com -> com.googleusercontent.apps.1234-abc
SCHEME="com.googleusercontent.apps.${CLIENT_ID%.apps.googleusercontent.com}"
/usr/libexec/PlistBuddy \
  -c "Add :CFBundleURLTypes array" \
  -c "Add :CFBundleURLTypes:0 dict" \
  -c "Add :CFBundleURLTypes:0:CFBundleTypeRole string Editor" \
  -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" \
  -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string $SCHEME" \
  "$PLIST"
