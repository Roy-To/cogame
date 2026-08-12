#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
WEB_DIR="${COGAME_WEB_SMOKE_DIR:-${ROOT_DIR}/build/web-smoke}"
REPORT_PATH="${COGAME_WEB_SMOKE_REPORT:-${ROOT_DIR}/outputs/web_runtime_report.json}"
SCREENSHOT_PATH="${COGAME_WEB_SMOKE_SCREENSHOT:-${ROOT_DIR}/outputs/web_runtime.png}"
CHROMIUM_PATH="${COGAME_CHROMIUM_PATH:-}"

if [[ -z "${CHROMIUM_PATH}" && -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]]; then
  CHROMIUM_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
fi

if [[ "${COGAME_WEB_SMOKE_SKIP_EXPORT:-0}" != "1" ]]; then
  [[ -x "${GODOT_BIN}" ]] || { echo "Godot executable not found: ${GODOT_BIN}" >&2; exit 1; }
  mkdir -p "${WEB_DIR}"
  "${GODOT_BIN}" --headless --path "${ROOT_DIR}" --export-release "Web Mobile Test" "${WEB_DIR}/index.html"
fi

COGAME_WEB_SMOKE_DIR="${WEB_DIR}" \
COGAME_WEB_SMOKE_REPORT="${REPORT_PATH}" \
COGAME_WEB_SMOKE_SCREENSHOT="${SCREENSHOT_PATH}" \
COGAME_CHROMIUM_PATH="${CHROMIUM_PATH}" \
node "${ROOT_DIR}/scripts/dev/web_runtime_smoke.mjs"
