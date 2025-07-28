FROM node:20-alpine

WORKDIR /app

# Install supergateway and notion-mcp-server
RUN npm install -g supergateway @notionhq/notion-mcp-server

# Expose both HTTP and SSE ports
EXPOSE 8001

# Run supergateway with notion-mcp-server via STDIO
# The --auth flag will use AUTH_TOKEN env var for HTTP authentication
CMD ["sh", "-c", "supergateway --stdio 'notion-mcp-server' --port 8001 --auth ${AUTH_TOKEN:-default-token}"]