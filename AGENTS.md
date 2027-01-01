# home-ops Agent Instructions

This repository manages a Talos Linux Kubernetes homelab with GitOps. Git holds all infrastructure declarations, and Flux CD reconciles `kubernetes/apps` from `main`.

- For updates, read `.agents/skills/reviewing-pull-requests/SKILL.md`.
- For all changes, read `.agents/skills/acceptance-checks/SKILL.md`.
- For detailed `flate` rendering options, read `.agents/skills/flate/SKILL.md`.
  - `flate` renders Kubernetes manifests from `kubernetes/apps` and reports errors, warnings, and diffs.
- List all `just` recipes: `just --list {bootstrap,kube,talos}`

## Project Layout

```text
kubernetes/
├── apps/{namespace}/
│   ├── kustomization.yaml
│   └── {app}/
│       ├── ks.yaml
│       └── app/
│           ├── kustomization.yaml
│           ├── helmrelease.yaml
│           └── ...
├── components/                       # Reusable Kustomize Components (kind: Component)
│   ├── agentgateway/{llm,mcp}        # AgentGateway LLM client and MCP server registration (see readme.md)
│   ├── auth/                         # Pocket ID OIDC client (auth) and Envoy Gateway SecurityPolicy (auth/ext) (see readme.md)
│   ├── cnpg/{app,app-template}       # CloudNativePG database and role provisioning
│   ├── common/                       # Namespace, alerts, and substitution ExternalSecret
│   ├── dragonfly/                    # Dragonfly cache (see readme.md)
│   ├── dual-stack/                   # Sets ipFamilyPolicy: PreferDualStack on chart Services
│   ├── kopiur/                       # Kopiur backup and restore (PVC + ReplicationSource/Destination)
│   └── scaler/                       # HPA scale-to-zero variants (instance, metrics, statefulset)
talos/                                # Talos node configuration
bootstrap/                            # Initial cluster bootstrap scripts and Helmfile charts
```

Edit `talos/topf.yaml` for Talos versions, Kubernetes versions, and node definitions. Never edit generated Talos files.

## How Flux Discovers Apps

1. `kubernetes/apps/flux-system/flux-operator/instance` points Flux at `kubernetes/apps` and patches every child `HelmRelease` with `driftDetection.mode: enabled`, `install.crds: CreateReplace`, and `upgrade.crds: CreateReplace`. Do not repeat those defaults in app manifests.
2. `kubernetes/apps/flux-system/artifactgenerator.yaml` generates an `ExternalArtifact` named `{app}` in `{namespace}` for every `kubernetes/apps/{namespace}/{app}` directory.
3. `kubernetes/apps/{namespace}/kustomization.yaml` sets `namespace`, includes `../../components/common`, and lists each app `ks.yaml`.
4. `kubernetes/apps/{namespace}/{app}/ks.yaml` defines one or more Flux `Kustomization` CRDs (`kustomize.toolkit.fluxcd.io/v1`) that point to `./kubernetes/apps/{namespace}/{app}/app`.
5. `kubernetes/apps/{namespace}/{app}/app/kustomization.yaml` lists the app manifests (`helmrelease.yaml`, `ExternalSecret`, `HTTPRoute`, `ConfigMap`, and similar resources).

## Adding a New App

1. Search kubesearch.dev first with the `kubesearch_search_releases` and `kubesearch_get_release` MCP tools to see how the community deploys the app.
2. Create `kubernetes/apps/{namespace}/{app}/ks.yaml`, `app/kustomization.yaml`, and `app/helmrelease.yaml`.
3. Add `- ./{app}/ks.yaml` to `kubernetes/apps/{namespace}/kustomization.yaml`.
4. Run `flate test -n {namespace} --path kubernetes/apps --supply flate-supply.yaml --no-progress` to make sure that Flux renders the manifests without errors.

### Flux Kustomization (`ks.yaml`) Template

```yaml
---
# yaml-language-server: $schema=https://schemas.tholinka.dev/kustomize.toolkit.fluxcd.io/kustomization_v1.json
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: &app my-app
spec:
  interval: 1h
  components:
    - ../../../../components/kopiur # if the app needs backup
    - ../../../../components/auth/ext # external auth (or ../../../../components/auth for native OIDC)
    - ../../../../components/cnpg/app # if the app needs PostgreSQL
  dependsOn:
    - name: postgres-cluster # if using cnpg
      namespace: database
  path: ./kubernetes/apps/self-hosted/my-app/app
  postBuild:
    substitute:
      APP: *app
  prune: true
  sourceRef:
    kind: ExternalArtifact
    name: *app
  targetNamespace: self-hosted
```

Follow these rules in `ks.yaml`:

- If `ks.yaml` uses any component, set `APP: *app` in `postBuild.substitute`.
- Add `dependsOn` entries for runtime dependencies such as databases or storage.
- If a CRD is installed during bootstrap or is not covered by `kubernetes/apps/flux-system/healthcheck/ks.yaml`, do not add `crds-ready` (`flux-system`) to `dependsOn`.

## Naming and Namespaces

Use lowercase names for namespaces and lowercase hyphenated names for apps (`home-assistant`, `cloudflare-tunnel`). Use UPPERCASE for `postBuild.substitute` variables (`APP`, `KOPIUR_CAPACITY`).

Each directory under `kubernetes/apps/` maps to a namespace that the `common` component creates:

| Namespace               | Purpose                                                        |
| ----------------------- | -------------------------------------------------------------- |
| `actions-runner-system` | GitHub Actions self-hosted runners                             |
| `ai`                    | AgentGateway, Memini, MCP servers                              |
| `database`              | PostgreSQL (CNPG), Dragonfly, VerneMQ                          |
| `flux-system`           | Flux CD                                                        |
| `home-automation`       | Home Assistant, ESPHome, Zigbee, Z-Wave, voice, cameras        |
| `kguardian`             | KGuardian security monitoring                                  |
| `kopiur-system`         | Kopiur backup and restore controller                           |
| `kritika-system`        | Kritika AI pull request reviewer                               |
| `kube-system`           | Cilium, CoreDNS, metrics-server                                |
| `media`                 | Plex, \*arr stack, download clients                            |
| `network`               | Blocky, Cloudflare Tunnel, External DNS, Envoy Gateway, Multus |
| `observability`         | VictoriaMetrics, VictoriaLogs, Grafana, Gatus                  |
| `openebs-system`        | OpenEBS local storage                                          |
| `renovate`              | Dependency update automation                                   |
| `rook-ceph`             | Rook/Ceph distributed storage                                  |
| `security`              | Pocket ID, cert-manager, External Secrets                      |
| `self-hosted`           | User-facing self-hosted web apps                               |
| `system`                | Cluster utilities (Reloader, Spegel, Descheduler, Intel GPU)   |
| `system-controllers`    | Cluster controllers (k8tz, snapshot-controller)                |
| `system-upgrade`        | Tuppr system upgrade controller                                |

## Cluster Conventions

### Networking

- Use Gateway API `HTTPRoute` resources, never `Ingress`.
- Attach routes to `envoy-internal` (`network`) by default. Use `envoy-external` only for apps that must be reachable from the internet.
- If an app has an `HTTPRoute` and no native login, add `../../../../components/auth/ext` in `ks.yaml`. If the app supports native OIDC, add `../../../../components/auth`.
- Prefer dual-stack Services (`ipFamilyPolicy: PreferDualStack` or `../../../../components/dual-stack` in `ks.yaml`). Leave IPv4-only apps on `SingleStack` so Envoy and clients do not hit broken IPv6 endpoints.

### Network Policies

Add ingress and egress `CiliumNetworkPolicy` (`cilium.io/v2`) rules to new apps and to existing apps during major refactors. In `app-template` HelmReleases, define them under `values.networkpolicies` with `type: cilium`.

Use the cluster's shared `CiliumClusterwideNetworkPolicy` pod labels instead of repeating common rules:

- `postgres.netpol.tholinka.dev/<cluster>: 'true'` (`cluster` or `nobackup`): allows TCP `5432` with `postgres-<cluster>`. `components/cnpg/app-template` injects this label automatically, while `components/cnpg/app` and direct clients must add it manually.
- `dragonfly.netpol.tholinka.dev/cluster: 'true'`: allows TCP `6379` with `dfguard`. `components/dragonfly/app-template` injects this label automatically.
- `ingress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows ingress from the matching Envoy Gateway.
- `egress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows TCP `10443` egress to the matching Envoy Gateway, for example when calling Pocket ID at `auth.tholinka.dev`.
- `dns.netpol.tholinka.dev/egress: 'l7'` or `'false'`: all pods receive L4 port `53` egress to `kube-dns` by default through `coredns-client-egress`. Set `'l7'` on pods that use `toFQDNs` so Cilium enables its L7 DNS proxy without a narrow allowlist that breaks `ndots: 5` search queries. Set `'false'` only to disable default DNS egress.
- `metrics.netpol.tholinka.dev/scrape: 'true'`: allows `vmagent` (`observability`) to scrape metrics.
- `homepage.netpol.tholinka.dev/ingress: 'true'`: allows `homepage` (`self-hosted`) to send widget and health requests.
- `agentgateway.netpol.tholinka.dev/llm: 'true'`: allows TCP `8080` egress to `agentgateway` (`ai`) for LLM requests.
- `agentgateway.netpol.tholinka.dev/mcp: 'true'`: allows `agentgateway` (`ai`) to reach in-cluster MCP servers.

If shared clusterwide policies cover an entire direction, set `enableDefaultDeny` (`ingress: true`, `egress: true`, or both) on the app's `CiliumNetworkPolicy`. If both directions have no local rules, also include `ingress: [{}]` so Cilium accepts the policy.

### Storage, Databases, Secrets, and Platform Services

- Storage: If data must survive cluster loss, add `../../../../components/kopiur` in `ks.yaml`. If an app needs more than `5Gi`, set `KOPIUR_CAPACITY` in `postBuild.substitute`.
- PostgreSQL: Connect to `postgres-cluster-rw.database.svc.cluster.local` through `components/cnpg/app` (Helm charts) or `components/cnpg/app-template` (`app-template` charts). Both components provision the `Database` and passwordless mTLS `DatabaseRole` automatically.
- Cache: Use Dragonfly instead of Redis or Valkey, and read `kubernetes/components/dragonfly/readme.md` for variant selection.
- Secrets: Use `ExternalSecret` with `secretStoreRef: { kind: ClusterSecretStore, name: bitwarden }`. Never use SOPS. If pods must restart on Secret or ConfigMap changes, add `reloader.stakater.com/auto: 'true'`.
- Timezones: Never set `TZ` in pod specs because `k8tz` injects the timezone cluster-wide.
- GPU: Use `resourceClaims` and `resourceClaimTemplate` with `intel-gpu-resource-driver`.
- MQTT: Use VerneMQ instead of Mosquitto or other brokers.
- Monitoring and certificates: Use `PrometheusRule` for alerts, `HorizontalPodAutoscaler` for autoscaling, and `cert-manager` for certificates.

### Images and Charts

- Never reference `docker.io` directly. Use `mirror.gcr.io` instead.
- Pin both the version tag and the `sha256` digest for OCI Helm charts (`spec.ref.tag` and `spec.ref.digest`) and container images (`tag@sha256:...` or separate `tag` and `digest` fields).

### YAML

- Use YAML anchors and aliases to avoid repeating values, for example `&app` to name an app and `*app` to reuse it. If you use an alias as a key, put a space before the colon (`*app :`).
- Write single-item arrays (`array: [value]`) and small objects (`obj: {array: [value], second: [different]}`) on one line.
- Put a `# yaml-language-server: $schema=` comment at the top of every YAML file. If an upstream chart for a `HelmRelease` has a `values.schema.json` file, wrap it with `https://flux.tholinka.dev/helmrelease/v2/github/<owner>/<repo>/<ref>/<chart-path>`. Otherwise, use the official upstream schema first, then `json.schemastore.org`, then `schemas.tholinka.dev/<CRD_GROUP>/<CRD_KIND>_<CRD_VERSION>.json`. Make sure that every schema URL resolves before you use it.

## Reference Apps

- Simple app: `kubernetes/apps/self-hosted/homepage/`
- Complex app (Kopiur, CNPG, Dragonfly, scale-to-zero): `kubernetes/apps/self-hosted/paperless/`
- Multi-document `ks.yaml`: `kubernetes/apps/database/cnpg/ks.yaml`
