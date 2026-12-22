# ToolHive MCP Components

Registers an in-cluster MCP server with ToolHive by creating a `${APP}-mcp` Flux `Kustomization` that deploys an `MCPServerEntry` in the `ai` namespace.

Add `toolhive-config` (`namespace: ai`) to `dependsOn` in the app's `ks.yaml`, and add the `toolhive.netpol.tholinka.dev/ingress: 'true'` label to the backend pod.

## `components/toolhive`

Creates an unauthenticated `MCPServerEntry` in `ai`.

### PostBuild Variables

| Variable        | Default           |
| --------------- | ----------------- |
| `APP`           | _(required)_      |
| `MCP_URL`       | _(required)_      |
| `MCP_TRANSPORT` | `streamable-http` |
| `MCP_GROUP`     | `mcp-tools`       |

## `components/toolhive/auth`

Composes `components/toolhive` and switches `${APP}-mcp` to `toolhive-component/auth`, adding a Bitwarden `ExternalSecret` (`${APP}-mcp-secret`) and `headerForward` on the `MCPServerEntry`.

### Additional PostBuild Variables

| Variable                 | Default         |
| ------------------------ | --------------- |
| `MCP_AUTH_SECRET_KEY`    | _(required)_    |
| `MCP_AUTH_BITWARDEN_KEY` | `${APP}`        |
| `MCP_AUTH_HEADER`        | `Authorization` |
| `MCP_AUTH_PREFIX`        | `Bearer`        |
