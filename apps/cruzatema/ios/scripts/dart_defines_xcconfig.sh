#!/bin/sh
# Pre-action of the Runner scheme: writes Flutter/DartDefines.xcconfig from
# DART_DEFINES (each --dart-define arrives base64-encoded, comma separated).
# Info.plist reads $(ADMOB_APP_ID_IOS).
#
# Same rule as android/app/build.gradle.kts: without ad units the sample App
# ID is enough (debug uses test units, release keeps ads off); real units
# need the real App ID.
set -eu

OUT="${SRCROOT}/Flutter/DartDefines.xcconfig"
# Google's sample App ID (developers.google.com/admob/ios/quick-start).
SAMPLE_APP_ID="ca-app-pub-3940256099942544~1458002511"

APP_ID=""
UNITS=""
OLD_IFS=$IFS
IFS=','
for item in ${DART_DEFINES:-}; do
  decoded=$(printf '%s' "$item" | base64 --decode)
  case "$decoded" in
    ADMOB_APP_ID_IOS=*) APP_ID="${decoded#ADMOB_APP_ID_IOS=}" ;;
    ADMOB_BANNER_IOS=?* | ADMOB_INTERSTITIAL_IOS=?* | ADMOB_REWARDED_IOS=?*)
      UNITS="yes" ;;
  esac
done
IFS=$OLD_IFS

if [ -z "$APP_ID" ]; then
  if [ -n "$UNITS" ]; then
    echo "error: ADMOB_*_IOS ad units without ADMOB_APP_ID_IOS" >&2
    exit 1
  fi
  APP_ID="$SAMPLE_APP_ID"
fi

printf 'ADMOB_APP_ID_IOS = %s\n' "$APP_ID" > "$OUT"
