#!/usr/bin/env bash
set -e

export HOME="${HOME:-/paperclip}"
export PATH="$HOME/.local/bin:/paperclip/.local/bin:/home/node/.local/bin:$PATH"

CONFIG_PATH="${PAPERCLIP_CONFIG:-/paperclip/instances/default/config.json}"
INSTANCE_DIR="$(dirname "$CONFIG_PATH")"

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

export CONFIG_PATH

needs_config_bootstrap() {
  if [ ! -f "$CONFIG_PATH" ]; then
    return 0
  fi

  node <<'EOF'
const fs = require("fs");

const configPath = process.env.CONFIG_PATH;
const expectedMode = process.env.PAPERCLIP_DEPLOYMENT_MODE || "authenticated";
const expectedExposure = process.env.PAPERCLIP_DEPLOYMENT_EXPOSURE || "public";
const expectedAuthMode = process.env.PAPERCLIP_AUTH_BASE_URL_MODE || "explicit";
const expectedPublicUrl = process.env.PAPERCLIP_AUTH_PUBLIC_BASE_URL || "";

let config;
try {
  config = JSON.parse(fs.readFileSync(configPath, "utf8"));
} catch {
  process.exit(0);
}

const server = config.server || {};
const auth = config.auth || {};

if (server.deploymentMode !== expectedMode) process.exit(0);
if (server.exposure !== expectedExposure) process.exit(0);
if (server.host !== (process.env.HOST || "0.0.0.0")) process.exit(0);
if (String(server.port) !== String(process.env.PORT || "3100")) process.exit(0);

if (expectedAuthMode === "explicit") {
  if (auth.baseUrlMode !== "explicit") process.exit(0);
  if (!auth.publicBaseUrl || auth.publicBaseUrl !== expectedPublicUrl) process.exit(0);
}

if ((config.database || {}).mode !== "postgres") process.exit(0);
if ((config.database || {}).connectionString !== process.env.DATABASE_URL) process.exit(0);

process.exit(1);
EOF
}

write_config_from_env() {
  echo "== Writing config from environment: $CONFIG_PATH =="
  mkdir -p "$INSTANCE_DIR/logs" "$INSTANCE_DIR/data/storage" "$INSTANCE_DIR/secrets"

  node <<'EOF'
const fs = require("fs");
const path = require("path");

const configPath = process.env.CONFIG_PATH;
const instanceDir = path.dirname(configPath);

const allowedHostnames = (process.env.PAPERCLIP_ALLOWED_HOSTNAMES || "")
  .split(",")
  .map((value) => value.trim())
  .filter(Boolean);

const config = {
  $meta: {
    version: 1,
    updatedAt: new Date().toISOString(),
    source: "docker-bootstrap",
  },
  database: {
    mode: "postgres",
    connectionString: process.env.DATABASE_URL,
  },
  logging: {
    mode: "file",
    logDir: path.join(instanceDir, "logs"),
  },
  server: {
    deploymentMode: process.env.PAPERCLIP_DEPLOYMENT_MODE || "authenticated",
    exposure: process.env.PAPERCLIP_DEPLOYMENT_EXPOSURE || "public",
    host: process.env.HOST || "0.0.0.0",
    port: Number(process.env.PORT || 3100),
    allowedHostnames,
    serveUi: process.env.SERVE_UI !== "false",
  },
  auth: {
    baseUrlMode: process.env.PAPERCLIP_AUTH_BASE_URL_MODE || "explicit",
    publicBaseUrl: process.env.PAPERCLIP_AUTH_PUBLIC_BASE_URL || undefined,
  },
  storage: {
    provider: "local_disk",
    localDisk: {
      baseDir: path.join(instanceDir, "data/storage"),
    },
  },
  secrets: {
    provider: "local_encrypted",
    strictMode: process.env.PAPERCLIP_SECRETS_STRICT_MODE === "true",
    localEncrypted: {
      keyFilePath: path.join(instanceDir, "secrets/master.key"),
    },
  },
};

fs.mkdirSync(path.dirname(configPath), { recursive: true });
fs.writeFileSync(configPath, `${JSON.stringify(config, null, 2)}\n`);
console.log(
  `Configured ${config.server.deploymentMode}/${config.server.exposure} @ ${config.server.host}:${config.server.port}`,
);
if (config.auth.publicBaseUrl) {
  console.log(`Auth public base URL: ${config.auth.publicBaseUrl}`);
}
EOF
}

if needs_config_bootstrap; then
  if [ -f "$CONFIG_PATH" ]; then
    echo "== Existing config is incompatible with environment; regenerating =="
  fi
  write_config_from_env
fi

echo "== Starting Paperclip server =="

exec node --import ./server/node_modules/tsx/dist/loader.mjs server/dist/index.js
