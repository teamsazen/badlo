#!/bin/bash
# The checks that run on every pull request. Run it yourself from the main folder: .github/scripts/check.sh
set -euo pipefail

echo "Looking for API keys"
if git grep -nE 'sk-(ant|proj|svcacct)-[A-Za-z0-9_-]{10,}'; then
  echo "Remove the API key above and revoke it." >&2
  exit 1
fi

cd ios
xcodegen generate --quiet
build() {
  xcodebuild -quiet -project Badlo.xcodeproj -scheme Badlo -destination 'generic/platform=iOS' \
    -derivedDataPath ../build/check CODE_SIGNING_ALLOWED=NO "$@"
}

echo "Building the app and its tests"
build build-for-testing

echo "Building the release version"
build -configuration Release build
size=$(du -sk ../build/check/Build/Products/Release-iphoneos/Badlo.app | cut -f1)
echo "App size: $size KB"
if [ "$size" -gt 1024 ]; then
  echo "The app must stay under 1 MB." >&2
  exit 1
fi
