---
description: >
  Guidelines for working with the home-ops Kubernetes project. Use when making changes to Kubernetes manifests, Talos configurations, bootstrap scripts, or Helm deployments. Focus on GitOps practices with Flux, proper Kustomization structure, Talos cluster management, and maintaining DRY principle throughout.
---

# home-ops Agent Instructions

This repository manages a Talos Linux Kubernetes homelab with GitOps. All infrastructure is declarative in git, and Flux CD reconciles `kubernetes/apps` from `main`. For pull request reviews, Renovate updates, and `flate` rendering, use `.agents/skills/reviewing-pull-requests/SKILL.md`.

## Project Layout

```text
kubernetes/
├── apps/{category}/                  # One directory per namespace/category
│   ├── kustomization.yaml            # Sets namespace, lists app ks.yaml files, includes components
│   └── {app}/
│       ├── ks.yaml                   # Flux Kustomization CRD(s), entry point for the app
│       └── app/
│           ├── kustomization.yaml    # Lists the app resources
│           ├── helmrelease.yaml      # Flux HelmRelease CRD with inline OCIRepository chart
│           └── ...                   # ExternalSecrets, HTTPRoutes, ConfigMaps, etc.
├── components/                       # Reusable Kustomize Components (kind: Component)
│   ├── agentgateway/{llm,mcp}        # AgentGateway LLM client and MCP server registration
│   ├── common/                       # Namespace, alerts, substitution ExternalSecret
│   ├── kopiur/                       # Kopiur backup/restore (PVC + ReplicationSource/Destination)
│   ├── auth/                         # Pocket ID OIDC client (auth) and Envoy Gateway OIDC SecurityPolicy (auth/ext)
│   ├── cnpg/{app,app-template}       # CloudNativePG database and role provisioning
│   ├── dragonfly/                    # Dragonfly (Redis alternative); see its readme.md
│   ├── dual-stack/                   # Sets ipFamilyPolicy: PreferDualStack on chart Services
│   └── scaler/                       # HPA scale-to-zero variants (instance, metrics, statefulset)
talos/
├── topf.yaml                         # Single source of truth for Talos and Kubernetes versions and nodes
├── schematic.yaml                    # Talos factory schematic
├── secrets.yaml                      # Val-protected secrets
├── all/                              # Patches applied to all nodes
└── control-plane/                    # Patches applied to control-plane nodes
bootstrap/
├── bootstrap-cluster.sh              # Main bootstrap entry point
├── lib/common.sh                     # Shared logging and talosctl helpers
└── helmfile.d/                       # Helmfile charts for initial bootstrap only
```

## How Flux Discovers Apps

1. `kubernetes/apps/flux-system/flux-operator/instance` points Flux at `kubernetes/apps` and patches every child `HelmRelease` with `driftDetection.mode: enabled`, `install.crds: CreateReplace`, and `upgrade.crds: CreateReplace`. Do not repeat those defaults in app manifests.
2. `kubernetes/apps/flux-system/artifactgenerator.yaml` generates an `ExternalArtifact` named `{app}` in `{namespace}` for every `kubernetes/apps/{namespace}/{app}` directory.
3. `kubernetes/apps/{category}/kustomization.yaml` sets `namespace`, includes `../../components/common`, and lists each app's `ks.yaml`.
4. `kubernetes/apps/{category}/{app}/ks.yaml` defines one or more Flux `Kustomization` CRDs (`kustomize.toolkit.fluxcd.io/v1`) pointing to `./kubernetes/apps/{category}/{app}/app`.
5. `kubernetes/apps/{category}/{app}/app/kustomization.yaml` lists the app's Kubernetes resources.

## Adding a New App

1. Search kubesearch.dev first with the `kubesearch_*` MCP tools (`kubesearch_search_releases`, `kubesearch_get_release`) to see how the community deploys the app.
2. Create `kubernetes/apps/{category}/{app-name}/ks.yaml`, `app/kustomization.yaml`, and `app/helmrelease.yaml`.
3. Register `- ./{app-name}/ks.yaml` in `kubernetes/apps/{category}/kustomization.yaml`.
4. Run `flate test all --supply flate-supply.yaml` (or `flate build ks` / `flate build hr` for the app namespace) to make sure that Flux renders the manifests without errors.

### Flux Kustomization (`ks.yaml`) template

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

- Set `APP: *app` in `postBuild.substitute` whenever you use components.
- Add `dependsOn` entries for runtime dependencies such as databases or storage.
- Do not add `crds-ready` (`flux-system`) to `dependsOn` for CRDs installed during bootstrap or not covered by `kubernetes/apps/flux-system/healthcheck/ks.yaml`.
- Reference components with relative paths from `ks.yaml` (`../../../../components/...`).
- Point `sourceRef` to `kind: ExternalArtifact` with `name: *app`.

## Naming and Namespaces

Use lowercase names for namespaces and lowercase hyphenated names for apps (`home-assistant`, `cloudflare-tunnel`). Use UPPERCASE for `postBuild.substitute` variables (`APP`, `KOPIUR_CAPACITY`).

Each directory under `kubernetes/apps/` maps to a namespace, which the `common` component creates:

| Namespace               | Purpose                                                         |
| ----------------------- | --------------------------------------------------------------- |
| `actions-runner-system` | GitHub Actions self-hosted runners                              |
| `ai`                    | AgentGateway, Memini, unifi-mcp                                 |
| `database`              | PostgreSQL (CNPG), Dragonfly, VerneMQ                           |
| `flux-system`           | Flux CD                                                         |
| `home-automation`       | Home Assistant, ESPHome, Zigbee, Z-Wave, go2rtc, Piper, Whisper |
| `kguardian`             | KGuardian security monitoring                                   |
| `kopiur-system`         | Kopiur backup and restore controller                            |
| `kritika-system`        | Kritika AI pull request reviewer                                |
| `kube-system`           | Cilium, CoreDNS, metrics-server                                 |
| `media`                 | Plex, \*arr stack, qBittorrent, SABnzbd                         |
| `network`               | Blocky, Cloudflare Tunnel, External DNS, Envoy Gateway, Multus  |
| `observability`         | VictoriaMetrics stack, Grafana, VictoriaLogs, Gatus             |
| `openebs-system`        | OpenEBS local storage                                           |
| `renovate`              | Dependency update automation                                    |
| `rook-ceph`             | Rook/Ceph distributed storage                                   |
| `security`              | Pocket ID, cert-manager, External Secrets                       |
| `self-hosted`           | Homepage, Immich, Paperless, ownCloud, Atuin                    |
| `system`                | Reloader, Spegel, Descheduler, Intel GPU resource driver        |
| `system-controllers`    | k8tz, snapshot-controller                                       |
| `system-upgrade`        | Tuppr system upgrade controller                                 |

## Cluster Conventions

### Networking

- Use Gateway API `HTTPRoute` resources, never `Ingress`.
- Attach routes to `envoy-internal` (`network`) by default. Use `envoy-external` only for apps that must be reachable from the internet.
- If an app has an `HTTPRoute` and no native login, add `../../../../components/auth/ext` in `ks.yaml`. If the app supports native OIDC, add `../../../../components/auth`.
- Prefer dual-stack Services (`ipFamilyPolicy: PreferDualStack`, or `../../../../components/dual-stack` in `ks.yaml`) when the app listens on both IPv4 and IPv6. Leave IPv4-only apps on `SingleStack` so Envoy and clients do not hit broken IPv6 endpoints.

### Network Policies

- Add ingress and egress `CiliumNetworkPolicy` (`cilium.io/v2`) rules to new apps and to existing apps during major refactors. In `app-template` HelmReleases, define them under `values.networkpolicies` with `type: cilium`.
- Use the cluster's shared `CiliumClusterwideNetworkPolicy` pod labels instead of repeating common rules:
  - `postgres.netpol.tholinka.dev/<cluster>: 'true'` (`cluster` or `nobackup`): allows TCP `5432` with `postgres-<cluster>`. `components/cnpg/app-template` injects this label automatically. Add it manually for `components/cnpg/app` or direct clients.
  - `dragonfly.netpol.tholinka.dev/cluster: 'true'`: allows TCP `6379` with `dfguard`. `components/dragonfly/app-template` injects this label automatically.
  - `ingress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows ingress from the matching Envoy Gateway.
  - `egress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`): allows TCP `10443` egress to the matching Envoy Gateway, for example when calling Pocket ID at `auth.tholinka.dev`.
  - `dns.netpol.tholinka.dev/egress: 'l7'` or `'false'`: all pods receive L4 port `53` egress to `kube-dns` by default via `coredns-client-egress`. Set `'l7'` on pods that use `toFQDNs` so Cilium enables its L7 DNS proxy without a narrow DNS allowlist that breaks `ndots: 5` search queries. Set `'false'` only to disable default DNS egress.
  - `metrics.netpol.tholinka.dev/scrape: 'true'`: allows `vmagent` (`observability`) to scrape metrics.
  - `homepage.netpol.tholinka.dev/ingress: 'true'`: allows `homepage` (`self-hosted`) widget and health requests.
  - `agentgateway.netpol.tholinka.dev/llm: 'true'`: allows TCP `8080` egress to `agentgateway` (`ai`) for LLM requests.
  - `agentgateway.netpol.tholinka.dev/mcp: 'true'`: allows `agentgateway` (`ai`) to reach in-cluster MCP servers.
- If shared CCNPs cover an entire direction, set `enableDefaultDeny` (`ingress: true`, `egress: true`, or both) on the app's `CiliumNetworkPolicy`. If both directions have no local rules, also include `ingress: [{}]` so Cilium accepts the policy.

### Storage, Databases, Secrets, and Platform Services

- Storage: Add `../../../../components/kopiur` in `ks.yaml` for data that must survive cluster loss. Set `KOPIUR_CAPACITY` in `postBuild.substitute` when an app needs more than `5Gi`.
- PostgreSQL: Connect to `postgres-cluster-rw.database.svc.cluster.local` via `components/cnpg/app` (Helm charts) or `components/cnpg/app-template` (`app-template` charts). Both components provision the `Database` and passwordless mTLS `DatabaseRole` automatically.
- Cache: Use Dragonfly instead of Redis or Valkey. Read `kubernetes/components/dragonfly/readme.md` for variant selection.
- Secrets: Use `ExternalSecret` with `secretStoreRef: { kind: ClusterSecretStore, name: bitwarden }`. Never use SOPS. Add `reloader.stakater.com/auto: 'true'` when pods must restart on Secret or ConfigMap changes.
- Timezones: Never set `TZ` in pod specs. `k8tz` injects it cluster-wide.
- GPU: Use `resourceClaims` and `resourceClaimTemplate` with `intel-gpu-resource-driver`.
- MQTT: Use VerneMQ instead of Mosquitto or other brokers.
- Monitoring and certificates: Use `PrometheusRule` for alerts, `HorizontalPodAutoscaler` for autoscaling, and `cert-manager` for certificates.

### Images, Charts, and Schemas

- Never reference `docker.io` directly. Use `mirror.gcr.io` instead.
- Pin both the version tag and the `sha256` digest for OCI Helm charts (`spec.ref.tag` and `spec.ref.digest`) and container images (`tag@sha256:...` or separate `tag` and `digest` fields).
- Include a `# yaml-language-server: $schema=` comment at the top of every YAML file. For a `HelmRelease` whose upstream chart ships a `values.schema.json`, wrap it with `https://flux.tholinka.dev/helmrelease/v2/github/<owner>/<repo>/<ref>/<chart-path>`. Otherwise, prefer upstream official schemas, then `json.schemastore.org`, then `schemas.tholinka.dev/<CRD_GROUP>/<CRD_KIND>_<CRD_VERSION>.json`. Make sure that the URL resolves before using it.

## Talos Configuration

`talos/topf.yaml` is the single source of truth for Talos and Kubernetes versions and node definitions. Never edit generated files.

Run `just --list {bootstrap,kube,talos}` for available recipes (`just talos apply-cluster`, `just talos topf <args>`, `just talos healthy-nodes`, `just kube sync <resource>`, `just kube browse-pvc <ns> <name>`). Run `just bootstrap cluster` only when explicitly requested.

## Reference Apps

- Simple app: `kubernetes/apps/self-hosted/homepage/`
- Complex app (Kopiur, CNPG, Dragonfly, scale-to-zero): `kubernetes/apps/self-hosted/paperless/`
- Multi-document `ks.yaml`: `kubernetes/apps/database/cnpg/ks.yaml`
- Component docs: `kubernetes/components/agentgateway/readme.md`, `kubernetes/components/auth/readme.md`, `kubernetes/components/dragonfly/readme.md`
