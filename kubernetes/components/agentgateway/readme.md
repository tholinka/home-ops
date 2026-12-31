# AgentGateway Components

## `components/agentgateway/llm`

Provisions a scoped AgentGateway LLM API key for an application:

1. Generates a key once via `ClusterGenerator/pw` in the application's own namespace, pushes it to Bitwarden (`agentgateway_client_${APP}`, `IfNotExists`), and syncs `Secret/${APP}-agentgateway` (`API_KEY`) into the application's namespace.
2. Creates `${APP}-agentgateway-llm` Flux `Kustomization` in `ai`, which pulls `agentgateway_client_${APP}` into `Secret/agentgateway-client-${APP}` (`agentgateway.dev/api-key: llm`, `metadata.client: ${APP}`) and creates an `Allow` `AgentgatewayPolicy` scoping `${APP}` to `GET /v1/models*` plus `POST` to `AGENTGATEWAY_ENDPOINTS`.

Add the `agentgateway.netpol.tholinka.dev/llm: 'true'` label to the client pod and point its OpenAI-compatible base URL at `http://agentgateway.ai.svc.cluster.local:8080/v1`.

### PostBuild Variables

| Variable                 | Default                                                                                                                    |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------- |
| `APP`                    | _(required)_                                                                                                               |
| `AGENTGATEWAY_ENDPOINTS` | `["/v1/chat/completions", "/v1/responses", "/v1/embeddings"]`                                                              |
| `AGENTGATEWAY_EXPR`      | `true` (optional CEL expression AND'd onto `POST` requests, e.g. `llm.requestModel == "openrouter/deepseek-flash-latest"`) |

## `components/agentgateway/mcp`

Registers an in-cluster MCP `Service` with AgentGateway at `https://mcp.tholinka.dev/mcp/${MCP_NAME}` by:

1. Creating `ReferenceGrant/${APP}-agentgateway-mcp` in the application's namespace allowing `AgentgatewayBackend` in `ai` to select `Service/${MCP_SERVICE:=${APP}}`.
2. Creating `${APP}-agentgateway-mcp` in `ai` with `AgentgatewayBackend/mcp-${MCP_NAME}`, `HTTPRoute/agentgateway-mcp-${MCP_NAME}` (`/mcp/${MCP_NAME}` + `/.well-known/oauth-protected-resource/mcp/${MCP_NAME}`), `PocketIDAPI/mcp-${MCP_NAME}`, and `AgentgatewayPolicy/agentgateway-mcp-${MCP_NAME}`.
3. Patching `HelmRelease.spec.postRenderers` to add `agentgateway.dev/mcp: ${MCP_NAME}` and `appProtocol: agentgateway.dev/mcp` (port index `${MCP_PORT_INDEX:=0}`) to `Service/${MCP_SERVICE:=${APP}}`.

Use `components/agentgateway/mcp/manual` instead if the `HelmRelease` already defines its own `postRenderers` (e.g. `kguardian`) or is deployed by an operator without a `HelmRelease`, and add the Service label + `appProtocol` manually.

Add pod label `agentgateway.netpol.tholinka.dev/mcp: 'true'` to the MCP server workload.

### PostBuild Variables

| Variable         | Default      |
| ---------------- | ------------ |
| `APP`            | _(required)_ |
| `MCP_NAME`       | `${APP}`     |
| `MCP_SERVICE`    | `${APP}`     |
| `MCP_PORT_INDEX` | `0`          |

## `components/agentgateway/mcp/route`

Registers a route-based MCP endpoint (for in-cluster apps that expose MCP on a path of an existing HTTP service like Home Assistant `/api/mcp`, or external HTTPS MCP servers like GitHub) with AgentGateway at `https://mcp.tholinka.dev/mcp/${MCP_NAME}`.

It creates `${APP}-agentgateway-mcp` in `ai` pointing at `kubernetes/apps/ai/agentgateway-component/mcp/route`, which provisions `AgentgatewayBackend/mcp-${MCP_NAME}` (static target + upstream Bearer auth), `ExternalSecret/mcp-${MCP_NAME}-auth`, `HTTPRoute/agentgateway-mcp-${MCP_NAME}`, `PocketIDAPI/mcp-${MCP_NAME}`, and `AgentgatewayPolicy/agentgateway-mcp-${MCP_NAME}`.

For external HTTPS MCP servers without an in-cluster app (e.g. `github`), point a Flux `Kustomization` directly at `./kubernetes/apps/ai/agentgateway-component/mcp/route` with `sourceRef: ExternalArtifact/agentgateway-component` and add `../../../../../components/agentgateway/mcp/tls` to `spec.components` (do not use `spec.patches`, which the root `flux-system` Kustomization overwrites).

### PostBuild Variables

| Variable                   | Default          |
| -------------------------- | ---------------- |
| `APP`                      | _(required)_     |
| `MCP_NAME`                 | `${APP}`         |
| `MCP_HOST`                 | _(required)_     |
| `MCP_PORT`                 | `'80'`           |
| `MCP_PATH`                 | `/mcp`           |
| `MCP_PROTOCOL`             | `StreamableHTTP` |
| `MCP_AUTH_SECRET_KEY`      | `${APP}`         |
| `MCP_AUTH_SECRET_PROPERTY` | _(required)_     |
