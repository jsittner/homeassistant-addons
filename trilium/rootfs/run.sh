#!/bin/sh
set -eu

echo "=== Trilium Ingress Startup ==="

mkdir -p /run/nginx /var/log/nginx

echo "Testing nginx configuration..."
nginx -t || { echo "ERROR: nginx config test failed!"; exit 1; }

# Bind Trilium to localhost:8081 (nginx will proxy both 8080 and 8099 to it)
export TRILIUM_NETWORK_HOST="127.0.0.1"
export TRILIUM_NETWORK_PORT="8081"

echo "Starting Trilium on ${TRILIUM_NETWORK_HOST}:${TRILIUM_NETWORK_PORT} (background)..."

if command -v trilium > /dev/null 2>&1; then
  echo "Using 'trilium' command"
  trilium &
elif [ -x /entrypoint.sh ]; then
  echo "Using /entrypoint.sh"
  /entrypoint.sh &
elif [ -x /docker-entrypoint.sh ]; then
  echo "Using /docker-entrypoint.sh"
  /docker-entrypoint.sh &
else
  if command -v node > /dev/null 2>&1 && [ -f /usr/src/app/main.mjs ]; then
    echo "Using node /usr/src/app/main.mjs"
    cd /usr/src/app
    node main.mjs &
  elif command -v node > /dev/null 2>&1 && [ -f /usr/src/app/main.cjs ]; then
    echo "Using node /usr/src/app/main.cjs"
    cd /usr/src/app
    node main.cjs &
  else
    echo "ERROR: Could not determine how to start Trilium"
    ls -la / && ls -la /usr/src/app 2>/dev/null
    exit 1
  fi
fi

TRILIUM_PID=$!
echo "Trilium started with PID: $TRILIUM_PID"

echo "Waiting for Trilium on port 8081..."
for i in $(seq 1 30); do
  if nc -z 127.0.0.1 8081 2>/dev/null; then
    echo "Trilium is ready!"
    break
  fi
  if [ $i -eq 30 ]; then
    echo "ERROR: Trilium failed to start after 30 seconds"
    exit 1
  fi
  sleep 1
  echo "Waiting... ($i/30)"
done

# --- Optional MCP server (internal only: http://<hostname>:8765/mcp) ---
OPTS=/data/options.json
if [ -f "$OPTS" ] && [ "$(jq -r '.mcp_enabled // false' "$OPTS")" = "true" ]; then
  MCP_TOKEN="$(jq -r '.mcp_etapi_token // ""' "$OPTS")"
  if [ -z "$MCP_TOKEN" ]; then
    echo "WARNING: mcp_enabled is true but mcp_etapi_token is empty; MCP not started"
  else
    export TRILIUM_API_URL="http://127.0.0.1:8081/etapi"
    export TRILIUM_API_TOKEN="$MCP_TOKEN"
    export PERMISSIONS="$(jq -r '.mcp_permissions // "READ;WRITE"' "$OPTS")"
    echo "Starting MCP gateway on :8765/mcp (permissions: $PERMISSIONS)"
    (
      while true; do
        supergateway --stdio "triliumnext-mcp" \
          --outputTransport streamableHttp --stateful --sessionTimeout 600000 \
          --port 8765 --streamableHttpPath /mcp --healthEndpoint /healthz || true
        echo "MCP gateway exited; restarting in 5s"
        sleep 5
      done
    ) &
  fi
fi

echo "Starting nginx (listening on :8099 for ingress and :8080 for direct access)..."
exec nginx -g "daemon off;"
