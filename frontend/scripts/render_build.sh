#!/usr/bin/env bash
# Build the Flutter web app on Render (Static Site). Render has no Flutter
# preinstalled, so this downloads the same Flutter version used in development.
#
# Required env var on the Render static site:
#   API_BASE_URL   e.g. https://zylu-employee-api.onrender.com/api
#
# Output: build/web  (Render's "Publish directory")
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.7}"

if [ -z "${API_BASE_URL:-}" ]; then
  echo "ERROR: set API_BASE_URL (e.g. https://<your-api>.onrender.com/api) in the Render dashboard." >&2
  exit 1
fi

if [ ! -x "$HOME/flutter/bin/flutter" ]; then
  git clone https://github.com/flutter/flutter.git --branch "$FLUTTER_VERSION" --depth 1 "$HOME/flutter"
fi
export PATH="$HOME/flutter/bin:$PATH"

flutter --version
flutter config --no-analytics
flutter pub get
flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL"
