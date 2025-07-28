# Notion MCP Server Docker Stack

This repository provides a Docker-based deployment of the [Notion MCP Server](https://github.com/makenotion/notion-mcp-server) with HTTP/SSE transport support via Supergateway.

## Overview

The Notion MCP Server allows AI assistants (like Claude, n8n AI agents) to interact with your Notion workspace. This stack wraps the STDIO-based MCP server with Supergateway to provide HTTP and Server-Sent Events (SSE) endpoints.

## Prerequisites

- Docker and Docker Compose
- A Notion integration token ([Create one here](https://www.notion.so/my-integrations))
- (Optional) n8n instance for AI agent integration

## Configuration

1. Copy `.env.exemple` to `.env`:
   ```bash
   cp .env.exemple .env
   ```

2. Edit `.env` and add your Notion integration token:
   ```
   NOTION_TOKEN=ntn_your_actual_token_here
   MCP_AUTH_TOKEN=your_secure_auth_token_here
   ```

## Security Tokens

This stack uses two different tokens for security:

### 1. Notion Integration Token (`NOTION_TOKEN`)
- **Purpose**: Authenticates with the Notion API
- **Format**: Starts with `ntn_` followed by random characters
- **How to get**: Create an integration at [https://www.notion.so/my-integrations](https://www.notion.so/my-integrations)
- **Example**: `ntn_ABC123def456...`

### 2. MCP Authentication Token (`MCP_AUTH_TOKEN`)
- **Purpose**: Secures the HTTP/SSE endpoint from unauthorized access
- **Format**: Any secure random string (recommended: 32-64 hex characters)
- **How to generate**:
  ```bash
  # Generate a 32-byte (64 hex chars) secure token
  openssl rand -hex 32
  # Example output: 0b55ef9cf8e82a26447d7b2b8ce8fe18179c88d2a5a2ac50d45cffb8ee714d14
  
  # For extra security, use 64-byte (128 hex chars)
  openssl rand -hex 64
  # Example output: 6a54663fd664f66a22d800b8fc2eb3c065f3f96887f95e8805ef687617b7733527146c2f690c03ed07d7046b3c354b9c0d680bd5cbc33e8cb53bcd8d70000db5
  ```
- **Usage**: Required as Bearer token in all HTTP requests:
  ```bash
  curl -H "Authorization: Bearer YOUR_MCP_AUTH_TOKEN_HERE" \
       -H "Content-Type: application/json" \
       http://localhost:8001
  ```

**Important**: Never commit tokens to version control. Always use environment variables or secure secret management.

## Network Configuration

### Default Setup (MCP Network Only)

By default, the service creates and uses the `mcp-network` for communication between MCP services. This is sufficient for most use cases.

### n8n Integration (Optional)

If you're running n8n on the same host as your MCP services, you can enable direct container-to-container communication for significant performance benefits.

**Benefits of same-host networking:**
- **Bypasses proxy tunnels**: Direct communication avoids Cloudflare Tunnel → Internet → Cloudflare → Local roundtrip
- **Lower latency**: Internal Docker network communication is microseconds vs 50-100ms+ for external routes
- **Higher throughput**: No bandwidth limitations from tunnels or external networking
- **Better reliability**: No dependency on external network or tunnel availability

**To enable n8n network integration:**

1. Ensure n8n network exists:
   ```bash
   docker network create n8n-network  # Only if not already created by n8n
   ```

2. Uncomment the n8n network in your docker-compose file:
   ```yaml
   services:
     notion-mcp-supergateway:
       # ... other config ...
       networks:
         - mcp-network
         - n8n-network  # Uncomment this line
   
   networks:
     mcp-network:
       name: mcp-network
       driver: bridge
     n8n-network:         # Uncomment these lines
       name: n8n-network  # Uncomment these lines
       external: true     # Uncomment these lines
   ```

3. In n8n, use the internal hostname:
   - URL: `http://notion-mcp-supergateway:8001/sse`
   - This bypasses all external routing

**When NOT to use n8n network:**
- n8n runs on a different host
- You prefer isolation between services
- You only access MCP via external URLs

## Option #1: Using Pre-built Image (Recommended)

This is the simplest option - just pull and run.

### Setup

1. Update the image URL in `docker-compose.yml` with your registry:
   ```yaml
   image: yourusername/notion-mcp-supergateway:latest  # Replace with actual registry URL
   ```

2. Start the service:
   ```bash
   docker-compose up -d
   ```

3. The service will be available at:
   - HTTP endpoint: `http://localhost:8001`
   - SSE endpoint: `http://localhost:8001/sse`
   - Internal (for n8n): `http://notion-mcp-supergateway:8001/sse`

## Option #2: Using Docker Build

This option builds the image locally, giving you full control over the configuration.

### Setup

1. Build and start the service:
   ```bash
   docker-compose -f docker-compose-build.yml build
   docker-compose -f docker-compose-build.yml up -d
   ```

2. The service will be available at:
   - HTTP endpoint: `http://localhost:8001`
   - SSE endpoint: `http://localhost:8001/sse`
   - Internal (for n8n): `http://notion-mcp-supergateway:8001/sse`

### Architecture

- Combines Supergateway and Notion MCP Server in a single container
- Supergateway converts STDIO to HTTP/SSE transport
- Supports authentication via Bearer token
- Connected to both `mcp-network` and `n8n-network` for optimal routing

### Network Configuration

The service connects to two networks:
- `mcp-network`: Internal network for MCP services communication
- `n8n-network`: External network for n8n integration (must exist)

This allows n8n to communicate directly with the service without going through external routing.

### Making Requests

With curl:
```bash
curl -H "Authorization: Bearer your_auth_token_here" \
     -H "Content-Type: application/json" \
     -d '{"jsonrpc": "2.0", "method": "list_tools", "id": 1}' \
     http://localhost:8001
```

### Integration with n8n

In n8n, add the MCP service using:
- URL: `http://notion-mcp-supergateway:8001/sse`
- Authentication: Bearer token (use the value from MCP_AUTH_TOKEN)

### Testing the Setup

To verify your MCP server is working correctly:

**Quick Test (one-liner):**
```bash
# Extract sessionId and test initialize in one command
SESSION_ID=$(curl -s -H "Authorization: Bearer ${MCP_AUTH_TOKEN}" "http://localhost:8001/sse" | head -1 | grep -o 'sessionId=[^"]*' | cut -d= -f2) && \
curl -H "Authorization: Bearer ${MCP_AUTH_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"jsonrpc": "2.0", "method": "initialize", "params": {"protocolVersion": "2024-11-05", "capabilities": {}}, "id": 1}' \
     "http://localhost:8001/message?sessionId=${SESSION_ID}"
```

**Manual Testing (step by step):**
```bash
# Step 1: Start SSE connection (keep this running)
curl -H "Authorization: Bearer ${MCP_AUTH_TOKEN}" -N "http://localhost:8001/sse"
# Note the sessionId from the response: sessionId=xxxxx-xxxx-xxxx

# Step 2: In another terminal, test with the sessionId from step 1
curl -H "Authorization: Bearer ${MCP_AUTH_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"jsonrpc": "2.0", "method": "initialize", "params": {"protocolVersion": "2024-11-05", "capabilities": {}}, "id": 1}' \
     "http://localhost:8001/message?sessionId=YOUR-SESSION-ID-HERE"
```

**Expected Response:** `Accepted` indicates the MCP server is working correctly.

## Usage

### Claude Desktop Integration

Add this configuration to your Claude Desktop config file (`~/.claude/claude_desktop_config.json`):

**For local testing:**
```json
{
  "mcpServers": {
    "notion": {
      "command": "curl",
      "args": [
        "-s", 
        "-H", "Authorization: Bearer YOUR_MCP_AUTH_TOKEN_HERE",
        "-N",
        "http://localhost:8001/sse"
      ]
    }
  }
}
```

**For remote access (via Cloudflare Tunnel or public domain):**
```json
{
  "mcpServers": {
    "notion": {
      "command": "curl",
      "args": [
        "-s",
        "-H", "Authorization: Bearer YOUR_MCP_AUTH_TOKEN_HERE", 
        "-N",
        "https://your-domain.com/sse"
      ]
    }
  }
}
```

### n8n Integration

Configure the MCP service in n8n:

**Same host (recommended for performance):**
- **URL**: `http://notion-mcp-supergateway:8001/sse`
- **Authentication**: Bearer token
- **Token**: Use your `MCP_AUTH_TOKEN` value

**Remote access:**
- **URL**: `https://your-domain.com/sse`
- **Authentication**: Bearer token  
- **Token**: Use your `MCP_AUTH_TOKEN` value

**Important**: Replace `YOUR_MCP_AUTH_TOKEN_HERE` with your actual token from the `.env` file, and `your-domain.com` with your actual domain.

## Building and Publishing Image

To build and push the image to a registry (for Option #1):

```bash
# Build the image
docker build -t yourusername/notion-mcp-supergateway:latest .

# Push to registry (Docker Hub, GitHub Container Registry, etc.)
docker push yourusername/notion-mcp-supergateway:latest
```

## Main Contributor
oem <oem@mobiloem.local>
