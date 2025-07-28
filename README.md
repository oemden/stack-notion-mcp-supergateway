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
