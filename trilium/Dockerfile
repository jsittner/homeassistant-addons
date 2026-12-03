ARG TRILIUM_IMAGE=ghcr.io/triliumnext/trilium:v0.104.1
FROM ${TRILIUM_IMAGE}

SHELL ["/bin/sh", "-c"]

# Install nginx and netcat for port checking
RUN apk --no-cache add nginx netcat-openbsd jq && mkdir -p /run/nginx /var/log/nginx

# MCP: triliumnext-mcp (stdio) bridged to streamable HTTP by supergateway
ARG TRILIUMNEXT_MCP_VERSION=0.3.17
ARG SUPERGATEWAY_VERSION=4.4.0
RUN (command -v npm >/dev/null 2>&1 || apk --no-cache add npm) \
 && npm install -g --omit=dev "triliumnext-mcp@${TRILIUMNEXT_MCP_VERSION}" "supergateway@${SUPERGATEWAY_VERSION}" \
 && npm cache clean --force
COPY build/strip-mcp-schema.mjs /tmp/strip-mcp-schema.mjs
RUN node /tmp/strip-mcp-schema.mjs && rm /tmp/strip-mcp-schema.mjs

# Remove existing nginx config from base image
RUN rm -rf /etc/nginx/nginx.conf /etc/nginx/http.d/*

# Copy our configs
COPY rootfs/ /

# Make run script executable
RUN chmod +x /run.sh

# Expose ports
EXPOSE 8099 8080 8765

CMD ["/run.sh"]
