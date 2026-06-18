#!/usr/bin/env bash
set -e

export HOME="${HOME:-/paperclip}"
export PATH="$HOME/.local/bin:/paperclip/.local/bin:/home/node/.local/bin:$PATH"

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

echo "== Starting Paperclip =="

exec pnpm paperclipai run