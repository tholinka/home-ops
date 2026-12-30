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
