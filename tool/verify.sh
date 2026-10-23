#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
flutter analyze
flutter test
flutter build apk --debug
