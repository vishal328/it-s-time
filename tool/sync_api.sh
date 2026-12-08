#!/usr/bin/env bash
# Syncs the API contract from the server and regenerates code.
#
#   tool/sync_api.sh               copy ../Vibra_Backend (or ../vibra-server) contracts/openapi.json,
#                                  or download $API_BASE_URL's /docs-json when the server repo isn't
#                                  next to this one; then generate.
#   tool/sync_api.sh --codegen-only  keep the committed contract; only generate (CI).
#
# contracts/openapi.json and contracts/VERSION (the server commit) are committed. The generated client
# (lib/core/api/generated) and *.g.dart files are not: run this after every clone and contract change.
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER="flutter"
[ -x .fvm/flutter_sdk/bin/flutter ] && FLUTTER=".fvm/flutter_sdk/bin/flutter"
DART="${FLUTTER%flutter}dart"
[ "$FLUTTER" = "flutter" ] && DART="dart"

if [ "${1:-}" != "--codegen-only" ]; then
  server=""
  for dir in "${VIBRA_SERVER_DIR:-}" ../Vibra_Backend ../vibra-server ../vibra_server; do
    if [ -n "$dir" ] && [ -f "$dir/contracts/openapi.json" ]; then server="$dir"; break; fi
  done

  if [ -n "$server" ]; then
    cp "$server/contracts/openapi.json" contracts/openapi.json
    commit=$(git -C "$server" rev-parse HEAD 2>/dev/null || echo unknown)
    if ! git -C "$server" diff --quiet HEAD -- contracts/openapi.json 2>/dev/null; then commit="$commit-dirty"; fi
    echo "$commit" > contracts/VERSION
    echo "Contract copied from $server ($commit)"
  else
    base="${API_BASE_URL:-}"
    if [ -z "$base" ]; then
      base=$(sed -n "s/.*apiBaseUrl: '\([^']*\)'.*/\1/p" lib/core/env.dart | head -1)
    fi
    [ -n "$base" ] || { echo "No server repo next to this one and no API_BASE_URL" >&2; exit 1; }
    origin=$(echo "$base" | sed -E 's#^(https?://[^/]+).*#\1#')
    curl -fsS -H 'ngrok-skip-browser-warning: 1' "$origin/docs-json" -o contracts/openapi.json.tmp
    python3 -m json.tool --indent 2 contracts/openapi.json.tmp > contracts/openapi.json && rm contracts/openapi.json.tmp
    echo "downloaded:$origin/docs-json" > contracts/VERSION
    echo "Contract downloaded from $origin/docs-json"
  fi
fi

[ -f contracts/openapi.json ] || { echo "contracts/openapi.json is missing" >&2; exit 1; }
"$FLUTTER" pub get >/dev/null
"$DART" run swagger_parser
"$DART" run build_runner build --delete-conflicting-outputs
echo "API client and generated code are up to date."
