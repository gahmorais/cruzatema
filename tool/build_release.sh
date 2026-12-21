#!/usr/bin/env bash
# Builds the Play Store bundle (AAB) of CruzaTema.
#
# Needs, outside git:
#   apps/cruzatema/env/prod.json      AdMob ids (template: env/example.json)
#   apps/cruzatema/android/key.properties   upload key (template alongside)
#
# Bump `version:` in apps/cruzatema/pubspec.yaml before each upload: SemVer
# for the name, and the build number (+N) goes up on every AAB sent.
#
# Usage: tool/build_release.sh
set -euo pipefail

app="$(cd "$(dirname "$0")/../apps/cruzatema" && pwd)"
env_file="$app/env/prod.json"
key_file="$app/android/key.properties"

fail() { echo "error: $*" >&2; exit 1; }

[ -f "$env_file" ] || fail "missing $env_file (copy env/example.json and fill in)"
[ -f "$key_file" ] || fail "missing $key_file (see android/key.properties.example)"

for key in ADMOB_APP_ID_ANDROID ADMOB_BANNER_ANDROID ADMOB_INTERSTITIAL_ANDROID ADMOB_REWARDED_ANDROID; do
  value=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], "").strip())' "$env_file" "$key")
  [ -n "$value" ] || fail "$key is empty in $env_file"
  case "$value" in
    ca-app-pub-3940256099942544*) fail "$key is a Google test id" ;;
  esac
done

version=$(sed -n 's/^version: *//p' "$app/pubspec.yaml")
echo "Building CruzaTema $version"

cd "$app"
flutter build appbundle --release --dart-define-from-file=env/prod.json

aab="$app/build/app/outputs/bundle/release/app-release.aab"
jarsigner -verify "$aab" >/dev/null || fail "$aab is not signed"
if keytool -printcert -jarfile "$aab" | grep -qi "CN=Android Debug"; then
  fail "$aab is signed with the debug key"
fi
echo "Signed bundle: $aab"
echo "Upload it to the internal testing track in the Play Console."
