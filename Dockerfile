FROM node:20-alpine

WORKDIR /app

# Install supergateway and notion-mcp-server
RUN npm install -g supergateway @notionhq/notion-mcp-server

# Expose both HTTP and SSE ports
EXPOSE 8001

# Run with enhanced startup logic adapted from autowp-mcp-supergateway
CMD ["sh", "-c", "\
  # Handle SSL certificate validation \n\
  if [ \"$SKIP_SSL_ERRORS\" = \"1\" ] || [ \"$SKIP_SSL_ERRORS\" = \"true\" ]; then \n\
    export NODE_TLS_REJECT_UNAUTHORIZED=0; \n\
    echo \"⚠️  SSL certificate validation DISABLED (development mode)\" >&2; \n\
    echo \"⚠️  This is INSECURE and should only be used for development/testing\" >&2; \n\
  elif [ -n \"$CORPORATE_CA_CERT\" ]; then \n\
    echo \"$CORPORATE_CA_CERT\" > /tmp/corporate_ca.pem; \n\
    export NODE_EXTRA_CA_CERTS=/tmp/corporate_ca.pem; \n\
    echo \"✅ Environment SSL certificate configured\" >&2; \n\
  elif [ -f /tmp/corporate_ca.pem ]; then \n\
    export NODE_EXTRA_CA_CERTS=/tmp/corporate_ca.pem; \n\
    echo \"✅ File SSL certificate detected\" >&2; \n\
  else \n\
    echo \"ℹ️  No SSL certificate configured (default behavior)\" >&2; \n\
  fi; \n\
  \n\
  # Construct OPENAPI_MCP_HEADERS from NOTION_TOKEN if provided \n\
  if [ -n \"$NOTION_TOKEN\" ] && [ -z \"$OPENAPI_MCP_HEADERS\" ]; then \n\
    export OPENAPI_MCP_HEADERS=\"{\\\"Authorization\\\": \\\"Bearer $NOTION_TOKEN\\\", \\\"Notion-Version\\\": \\\"2025-09-03\\\"}\"; \n\
    echo \"✅ Constructed OPENAPI_MCP_HEADERS from NOTION_TOKEN\" >&2; \n\
  elif [ -n \"$OPENAPI_MCP_HEADERS\" ]; then \n\
    echo \"✅ Using provided OPENAPI_MCP_HEADERS\" >&2; \n\
  else \n\
    echo \"⚠️  No NOTION_TOKEN or OPENAPI_MCP_HEADERS provided\" >&2; \n\
  fi; \n\
  \n\
  # Start the application based on transport mode \n\
  if [ \"$MCP_TRANSPORT\" = \"stdio\" ]; then \n\
    echo \"🔗 Starting in STDIO mode for Claude Desktop\" >&2; \n\
    exec notion-mcp-server; \n\
  else \n\
    echo \"🌐 Starting in HTTP/SSE mode via Supergateway\" >&2; \n\
    exec supergateway --stdio 'notion-mcp-server' --port 8001 --auth ${AUTH_TOKEN:-default-token}; \n\
  fi \
"]