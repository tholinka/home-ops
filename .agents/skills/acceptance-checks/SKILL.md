---
name: acceptance-checks
description: Use when authoring, refactoring, or reviewing Kubernetes manifests in this repository to make sure that changes follow cluster conventions for networking, Cilium network policies, storage, databases, secrets, images, schemas, and accepted patterns.
---

# Acceptance checks for home-ops

Apply these standards whenever you add, modify, or review manifests under `kubernetes/`. If a pull request follows these conventions, do not report them as findings.

## Networking and authentication

Use Gateway API `HTTPRoute` resources instead of `Ingress`. Attach routes to `envoy-internal` in `network` by default, and use `envoy-external` only for apps that must be reachable from the internet.

If an app has an `HTTPRoute` and no native login, attach `../../../../components/auth/ext` in `ks.yaml` so Pocket ID protects it through an Envoy Gateway OIDC `SecurityPolicy`. If an app supports native OIDC, attach `../../../../components/auth`. Do not flag missing in-app authentication when `ks.yaml` attaches `components/auth/ext`.

Use dual-stack Services (`ipFamilyPolicy: PreferDualStack` or `../../../../components/dual-stack` in `ks.yaml`) when an app listens on both IPv4 and IPv6. Leave IPv4-only apps on `SingleStack` so Envoy and clients do not hit broken IPv6 endpoints.

## Network policies

Add ingress and egress `CiliumNetworkPolicy` (`cilium.io/v2`) rules to new apps and to existing apps during major refactors. In `app-template` HelmReleases, define them under `values.networkpolicies` with `type: cilium`.

Use the shared `CiliumClusterwideNetworkPolicy` pod labels instead of repeating common rules:

- `postgres.netpol.tholinka.dev/<cluster>: 'true'` (`cluster` or `nobackup`): allows TCP `5432` with `postgres-<cluster>`. `components/cnpg/app-template` injects this label automatically, while `components/cnpg/app` and direct clients must add it manually.
- `dragonfly.netpol.tholinka.dev/cluster: 'true'`: allows TCP `6379` with `dfguard`. `components/dragonfly/app-template` injects this label automatically.
- `ingress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows ingress from the matching Envoy Gateway.
- `egress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows TCP `10443` egress to the matching Envoy Gateway, for example when calling Pocket ID at `auth.tholinka.dev`.
- `dns.netpol.tholinka.dev/egress: 'l7'` or `'false'`: all pods receive L4 port `53` egress to `kube-dns` by default through `coredns-client-egress`. Set `'l7'` on pods that use `toFQDNs` so Cilium enables its L7 DNS proxy without a narrow allowlist that breaks `ndots: 5` search queries. Set `'false'` only to disable default DNS egress.
- `metrics.netpol.tholinka.dev/scrape: 'true'`: allows `vmagent` in `observability` to scrape metrics.
- `homepage.netpol.tholinka.dev/ingress: 'true'`: allows `homepage` in `self-hosted` to send widget and health requests.
- `agentgateway.netpol.tholinka.dev/llm: 'true'`: allows TCP `8080` egress to `agentgateway` in `ai` for LLM requests.
- `toolhive.netpol.tholinka.dev/ingress: 'true'`: allows `vmcp-mcp-gateway` in `ai` to reach in-cluster MCP servers.

If shared clusterwide policies cover an entire direction, set `enableDefaultDeny` (`ingress: true`, `egress: true`, or both) on the app's `CiliumNetworkPolicy`. If both directions have no local rules, also include `ingress: [{}]` so Cilium accepts the policy.

## Storage, databases, secrets, and platform services

Follow these platform standards across every namespace:

- Storage: attach `../../../../components/kopiur` in `ks.yaml` for data that must survive cluster loss. Set `KOPIUR_CAPACITY` in `postBuild.substitute` when an app needs more than `5Gi`.
- PostgreSQL: connect to `postgres-cluster-rw.database.svc.cluster.local` through `components/cnpg/app` (Helm charts) or `components/cnpg/app-template` (`app-template` charts). Both components provision the `Database` and passwordless mTLS `DatabaseRole` automatically.
- Cache: use Dragonfly instead of Redis or Valkey, and read `kubernetes/components/dragonfly/readme.md` for variant selection.
- Secrets: use `ExternalSecret` with `secretStoreRef: { kind: ClusterSecretStore, name: bitwarden }`. Never use SOPS. Add `reloader.stakater.com/auto: 'true'` when pods must restart on Secret or ConfigMap changes.
- Timezones: never set `TZ` in pod specs because `k8tz` injects the timezone cluster-wide. Do not flag a missing `TZ` variable during reviews.
- GPU: use `resourceClaims` and `resourceClaimTemplate` with `intel-gpu-resource-driver`.
- MQTT: use VerneMQ instead of Mosquitto or other brokers.
- Monitoring and certificates: use `PrometheusRule` for alerts, `HorizontalPodAutoscaler` for autoscaling, and `cert-manager` for certificates. Accept upstream Grafana dashboards as published unless a panel requires a datasource or metric that this cluster lacks.

## Images, charts, and schemas

Never reference `docker.io` directly. Use `mirror.gcr.io` instead. Pin both the version tag and the `sha256` digest for OCI Helm charts (`spec.ref.tag` and `spec.ref.digest`) and container images (`tag@sha256:...` or separate `tag` and `digest` fields).

Include a `# yaml-language-server: $schema=` comment at the top of every YAML file. For a `HelmRelease` whose upstream chart ships a `values.schema.json`, wrap it with `https://flux.tholinka.dev/helmrelease/v2/github/<owner>/<repo>/<ref>/<chart-path>`. Otherwise, prefer upstream official schemas, then `json.schemastore.org`, then `schemas.tholinka.dev/<CRD_GROUP>/<CRD_KIND>_<CRD_VERSION>.json`. Make sure that every schema URL resolves before you use it.
