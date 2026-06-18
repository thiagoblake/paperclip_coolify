#!/usr/bin/env bash
set -e

export HOME="${HOME:-/paperclip}"
export PATH="$HOME/.local/bin:/paperclip/.local/bin:/home/node/.local/bin:$PATH"

CONFIG_PATH="${PAPERCLIP_CONFIG:-/paperclip/instances/default/config.json}"

echo "== Checking Cursor Agent =="
echo "HOME=$HOME"
echo "PATH=$PATH"

if command -v agent >/dev/null 2>&1; then
  echo "Cursor agent found at: $(command -v agent)"
  agent --version || true
else
  echo "WARNING: Cursor agent not found in PATH"
  echo "Listing possible locations:"
  find /paperclip /home/node -type f -name agent 2>/dev/null || true
fi

cd /app

if [ ! -f "$CONFIG_PATH" ]; then
  echo "== No config at $CONFIG_PATH; running env-aware onboard =="
  pnpm paperclipai onboard --yes
fi

echo "== Starting Paperclip server =="

exec node --import ./server/node_modules/tsx/dist/loader.mjs server/dist/index.js
