---
description: >
  Guidelines for working with the home-ops Kubernetes project. Use when making changes to Kubernetes manifests, Talos configurations, bootstrap scripts, or Helm deployments. Focus on GitOps practices with Flux, proper Kustomization structure, Talos cluster management, and maintaining DRY principle throughout.
---

# home-ops Copilot Instructions

GitOps-managed Kubernetes homelab running Talos Linux. All infrastructure is declarative and managed through git. Flux CD reconciles the desired state from this repository.

---

## Project Layout

```
kubernetes/
├── apps/{category}/                  # One directory per namespace/category
│   ├── kustomization.yaml           # K8s Kustomization: sets namespace, lists app ks.yaml refs, includes components
│   └── {app}/
│       ├── ks.yaml                  # Flux Kustomization CRD(s) — entry point for this app
│       └── app/
│           ├── kustomization.yaml   # K8s Kustomization: lists the actual resources
│           ├── helmrelease.yaml     # Flux HelmRelease CRD (with inline OCIRepository chart)
│           └── ...                  # PVCs, ExternalSecrets, ConfigMaps, etc.
├── components/                      # Reusable Kustomize Components (kind: Component)
│   ├── common/                      # Namespace creation, alerts, ExternalSecret for substitutions
│   ├── kopiur/                     # Kopiur backup/restore (PVC + ReplicationSource/Destination)
│   ├── auth/                        # Pocket ID OIDC client (`auth`) & Envoy Gateway OIDC SecurityPolicy (`auth/ext`)
│   ├── cnpg/{app,app-template}      # CloudNativePG database provisioning
│   ├── dragonfly/                   # Dragonfly (Redis alternative) — see its README for type selection
│   └── scaler/                      # HPA scale to zero variants (scales to zero if required service is missing) (instance, metrics, statefulset)
talos/
├── topf.yaml                        # Single source of truth — topf generates output/ from this
├── secrets.yaml                     # val-protected secrets
├── all                              # Patches to apply to all nodes
├── control-plane                    # Patches to apply to control-plane nodes
└── output/                          # GENERATED — never edit directly
bootstrap/
├── bootstrap-cluster.sh             # Main bootstrap entry point
├── lib/common.sh                    # Shared logging/talosctl helpers
└── helmfile.d/                      # Helmfile charts for initial bootstrap ONLY
```

---

## How Flux Discovers Apps

The reconciliation chain works as follows:

1. **`kubernetes/apps/flux-system/flux-operator/instance`** — A Flux instance pointing to `kubernetes/apps` with patches that auto-apply HelmRelease defaults (drift detection, rollback, upgrade remediation) to all child Kustomizations.
2. **`kubernetes/apps/{category}/kustomization.yaml`** — A standard Kubernetes Kustomization (`kustomize.config.k8s.io/v1beta1`) that:
   - Sets `namespace:` for the category
   - Lists each app's `ks.yaml` as a resource
   - Includes shared components (typically `../../components/common`)
3. **`kubernetes/apps/{category}/{app}/ks.yaml`** — One or more Flux Kustomization CRDs (`kustomize.toolkit.fluxcd.io/v1`). Simple apps have one document; complex apps (e.g., cnpg, envoy-gateway) use multiple `---`-separated documents for CRDs, operator, config, etc.
4. **`kubernetes/apps/{category}/{app}/app/kustomization.yaml`** — Standard Kubernetes Kustomization listing the actual resources (HelmRelease, PVCs, ExternalSecrets, etc.)

---

## Adding a New App

### 1. Search kubesearch.dev

Before creating any manifests, **always search kubesearch.dev** using the `mcp_kubesearch-mc` tools (like `kubesearch_search_releases` and `kubesearch_get_release`) to discover how the community deploys the app and identify best practices.

### 2. Create the app directory

```
kubernetes/apps/{category}/{app-name}/
├── ks.yaml
└── app/
    ├── kustomization.yaml
    └── helmrelease.yaml
```

### 3. Write the Flux Kustomization (`ks.yaml`)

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
    - ../../../../components/kopiur # if app needs backup
    - ../../../../components/auth/ext # if app needs external authentication (or ../../../../components/auth for native OIDC)
    - ../../../../components/cnpg/app # if app needs PostgreSQL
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
  targetNamespace: *namespace
```

Key rules:

- Always set `APP: *app` in `postBuild.substitute` when using components
- Use `dependsOn` for anything the app requires at deploy time
- Never add `crds-ready` (`flux-system`) to `dependsOn` for CRDs already installed during bootstrap, or if the app doesn't use CRDs covered by `crds-ready` (`kubernetes/apps/flux-system/healthcheck/ks.yaml`).
- Components are referenced with relative paths from the ks.yaml location (`../../../../components/...`)
- `sourceRef` always points to `flux-system`

### 4. Write the app Kustomization (`app/kustomization.yaml`)

```yaml
---
# yaml-language-server: $schema=https://json.schemastore.org/kustomization
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ./helmrelease.yaml
```

### 5. Register the app in the category kustomization

Add `- ./{app-name}/ks.yaml` to the `resources:` list in `kubernetes/apps/{category}/kustomization.yaml`.

### 6. HelmRelease defaults (auto-patched — don't repeat these)

The cluster-level Flux Kustomization automatically patches every HelmRelease with:

- `driftDetection.mode: enabled`
- `install.crds: CreateReplace`
- `rollback: {cleanupOnFail: true, recreate: true}`
- `upgrade: {cleanupOnFail: true, crds: CreateReplace, strategy.name: RemediateOnFailure, remediation: {remediateLastFailure: true, retries: 2}}`

Only override these if you need different behavior.

---

## Naming Conventions

- **Categories/namespaces**: lowercase, descriptive (`media`, `network`, `home-automation`)
- **Apps**: lowercase with hyphens (`home-assistant`, `cloudflare-tunnel`)
- **PostBuild variables**: UPPERCASE (`APP`, `KOPIUR_CAPACITY`)

---

## Namespaces

Each category directory maps to a namespace. The `common` component auto-creates the namespace resource.

| Namespace               | Purpose                                                          |
| ----------------------- | ---------------------------------------------------------------- |
| `actions-runner-system` | GitHub Actions self-hosted runners                               |
| `database`              | PostgreSQL (CNPG), Dragonfly, VerneMQ                            |
| `flux-system`           | Flux CD                                                          |
| `home-automation`       | Home Assistant, ESPHome, Zigbee, Z-Wave, go2rtc, Piper, Whisper  |
| `kube-system`           | Cilium, CoreDNS, metrics-server                                  |
| `media`                 | Plex, \*arr stack, qBittorrent, SABnzbd, etc.                    |
| `network`               | Pihole, Cloudflare Tunnel, dnscrypt-proxy, Envoy Gateway, Multus |
| `observability`         | Victoria Metrics stack, Grafana, Victoria Logs, Gatus            |
| `openebs-system`        | OpenEBS storage                                                  |
| `renovate`              | Dependency update automation                                     |
| `rook-ceph`             | Rook/Ceph distributed storage                                    |
| `security`              | Pocket ID, cert-manager, External Secrets                        |
| `self-hosted`           | Homepage, Immich, Paperless, ownCloud, Atuin, etc.               |
| `system`                | Reloader, Spegel, Descheduler, Kopiur, Intel GPU driver          |
| `system-controllers`    | k8tz, snapshot-controller                                        |
| `system-upgrade`        | Tuppr (system upgrade controller)                                |

When adding a new app, choose the namespace that best matches its purpose. Review existing apps in the category for patterns.

---

## Shared Components (`kubernetes/components/`)

All components are Kustomize Components (`kind: Component`). They are referenced either from category-level `kustomization.yaml` or from app-level `ks.yaml` depending on scope.

| Component                         | Referenced from               | Purpose                                                                                        |
| --------------------------------- | ----------------------------- | ---------------------------------------------------------------------------------------------- |
| `common`                          | Category `kustomization.yaml` | Creates namespace, common alerts, substitution ExternalSecret                                  |
| `kopiur`                          | App `ks.yaml`                 | PVC backup/restore via Kopiur                                                                  |
| `auth` / `auth/ext`               | App `ks.yaml`                 | Pocket ID OIDC client (`auth`) & Envoy Gateway OIDC SecurityPolicy (`auth/ext`)                |
| `cnpg/app` or `cnpg/app-template` | App `ks.yaml`                 | PostgreSQL database provisioning                                                               |
| `dragonfly/*`                     | App `ks.yaml`                 | Dragonfly instance (see `components/dragonfly/readme.md` for type selection)                   |
| `dual-stack`                      | App `ks.yaml`                 | Patches HelmRelease `postRenderers` to set `ipFamilyPolicy: PreferDualStack` on chart Services |
| `toolhive/{,auth}`                | App `ks.yaml`                 | ToolHive `MCPServerEntry` registration in `ai` (see `components/toolhive/readme.md`)           |
| `scaler/*`                        | App `ks.yaml`                 | HPA Scale to zero variants (`instance`, `metrics`, `statefulset`)                              |

---

## Cluster Services & Conventions

### Networking

- **Always use HTTPRoutes**, never Ingress
- Available Gateways: `internal` (default), `external` (only for publicly accessible apps where security is not a concern)
- Apps with HTTPRoutes that lack native auth → add `../../../../components/auth/ext` in `ks.yaml` (apps with native OIDC → add `../../../../components/auth`)
- **Prefer dual-stack Services** (`ipFamilyPolicy: PreferDualStack`, or `../../../../components/dual-stack` in `ks.yaml` for charts that don't expose it) whenever the app can be made to listen on both IPv4 and IPv6 (e.g. binds `::` / `[::]`, or `host: ''` for Uvicorn); leave IPv4-only apps as `SingleStack` so Envoy/clients don't fail on IPv6 endpoints

### Network Policies

- Add network policies (both ingress and egress) to new apps and to existing apps whenever doing a major refactor
- Prefer `CiliumNetworkPolicy` (`cilium.io/v2`) — in `app-template` HelmReleases, define under `values.networkpolicies` with `type: cilium`
- Shared services use `CiliumClusterwideNetworkPolicy` with `enableDefaultDeny: { egress: false }` and `*.netpol.tholinka.dev/*` pod labels so apps don't repeat common egress rules:
  - `postgres.netpol.tholinka.dev/<cluster>: 'true'` (`cluster` or `nobackup`) — allows TCP `5432` to/from `postgres-<cluster>`; auto-injected by `components/cnpg/app-template` (add manually to pod labels for `components/cnpg/app` or direct clients)
  - `dragonfly.netpol.tholinka.dev/cluster: 'true'` — allows TCP `6379` to/from `dfguard`; auto-injected by `components/dragonfly/app-template` (and `app-template-tunnel`)
  - `ingress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`) — allows ingress from the corresponding Envoy Gateway (for HTTPRoute backends)
  - `egress.gateway.netpol.tholinka.dev/<gateway>: 'true'` (`internal`, `external`, or `internal-root`) — allows TCP `10443` egress to the corresponding Envoy Gateway (e.g. for in-cluster HTTPS calls like Pocket ID OIDC at `auth.tholinka.dev`)
  - `dns.netpol.tholinka.dev/egress: 'l7'` / `'false'` — all pods get L4 port `53` egress to `kube-dns` by default via `coredns-client-egress`; set `'l7'` on pods using `toFQDNs` (enables Cilium's L7 DNS proxy via `coredns-client-egress-l7` without repeating a `kube-dns` rule — preferred over `'false'` + local `rules.dns` because Kubernetes `ndots: 5` search-domain queries like `<host>.<ns>.svc.cluster.local.` time out if blocked by a narrow DNS allowlist), or `'false'` only to disable DNS egress completely
  - `metrics.netpol.tholinka.dev/scrape: 'true'` — allows `vmagent` (`observability`) ingress for metrics scraping via `vmagent-scrape-ingress`
  - `homepage.netpol.tholinka.dev/ingress: 'true'` — allows `homepage` (`self-hosted`) ingress for widgets/healthchecks via `homepage-access-ingress`
  - `toolhive.netpol.tholinka.dev/ingress: 'true'` — allows `vmcp-mcp-gateway` (`ai`) ingress to in-cluster MCP backends via `toolhive-mcp-ingress`
- When an app's ingress or egress is fully covered by shared CCNPs, set `enableDefaultDeny` (`ingress: true` and/or `egress: true`) on its `CiliumNetworkPolicy`. If _both_ directions have no local rules, also include `ingress: [{}]` (matches nothing) to satisfy Cilium's requirement for at least one non-empty rule block

### Storage

- **Kopiur**: Add `../../../../components/kopiur` to `ks.yaml` for any data that should survive cluster failure
- Set `KOPIUR_CAPACITY` in `postBuild.substitute` if more than the default amount (`5Gi`) of backup storage is needed

### Databases

- **PostgreSQL**: Connect via `postgres-cluster-rw.database.svc.cluster.local`
  - Use `components/cnpg/app` (Helm chart) or `components/cnpg/app-template` (app-template chart)
  - Add the app's database role to `kubernetes/apps/database/cnpg/cluster/`
- **Dragonfly**: Use instead of Redis/Valkey — see `components/dragonfly/readme.md` for type selection

### Secrets

- **External Secrets** with Bitwarden — never use SOPS
  - Always use `secretStoreRef: {kind: ClusterSecretStore, name: bitwarden}`
- **Reloader**: Add annotation `reloader.stakater.com/auto: "true"` to restart pods when ConfigMaps/Secrets change

### Timezones

- Always handled by **k8tz** — never set TZ manually in pod specs

### GPU

- Use `resourceClaims` in pod spec + `resourceClaimTemplate` for Intel GPU access via `intel-gpu-resource-driver`

### Messaging

- **VerneMQ** is the cluster MQTT broker — always use it instead of Mosquitto or alternatives

### Monitoring

- **PrometheusRule** for alerts; **HorizontalPodAutoscaler** for autoscaling

### Certificates

- **cert-manager** handles all certificate provisioning and renewal

### Images & Charts

- **Always pin both version/tag and digest** for container images and OCI Helm charts whenever possible:
  - **OCI charts** (`OCIRepository`): set both `spec.ref.tag` and `spec.ref.digest` (e.g. `tag: 5.4.0` + `digest: sha256:...`)
  - **Container images**: pin both the version tag and `sha256` digest (e.g. `tag: v2.10.0@sha256:...`, or separate `tag` and `digest` fields if the chart schema splits them)

---

## Talos Configuration

`talos/topf.yaml` is the single source of truth. `topf` generates per-node configs into `output/` — **never edit generated files**.

### Node inventory

| Hostname | IP            | Hardware               | Role       |
| -------- | ------------- | ---------------------- | ---------- |
| `l1`     | 192.168.20.61 | Lenovo M700 (i5-6400T) | Worker     |
| `l2`     | 192.168.20.62 | Lenovo M700 (i5-6400T) | Worker     |
| `h1`     | 192.168.20.71 | HP 800 G5 (i5-9500T)   | Controller |
| `h2`     | 192.168.20.72 | HP 400 G5 (i5-9500T)   | Controller |
| `h3`     | 192.168.20.73 | HP 400 G4 (i5-8500T)   | Controller |
| `h4`     | 192.168.20.74 | HP 400 G5 (i5-9500T)   | Worker     |

- `hN` = HP-based node, `lN` = Lenovo-based node
- Generated config filenames: `clusterconfig/kubernetes-{hostname}.yaml`

### Patterns

- YAML anchors for DRY: `&x64MachineSpec`, `&x64schematic`, `&extensionServices`, `&lenovoLabels`, `&hpLabels`, `&hpPatches`
- Patches referenced with `'@./patches/path/to/file.yaml'` syntax
- Global patches in `patches/global/`, controller-only patches in `patches/controller/`

---

## Available Tasks

Run `just --list {bootstrap,kube,talos}` to see all available recipes. The justfile is organized into modular files under `bootstrap/`, `kubernetes/`, and `talos/` directories.

| Command                               | Description                                                                                                             |
| ------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `just bootstrap cluster`              | Bootstrap Talos, Kubernetes, and Flux - **⚠️ Only when requested**                                                      |
| `just talos generate-config`          | Generate Talos configs from talconfig.yaml (only required for manual verification - apply-node/cluster does not use it) |
| `just talos apply-node <ip>`          | Apply Talos config to a single node (uses in-memory generate-config)                                                    |
| `just talos apply-cluster`            | Apply Talos config to all nodes (uses in-memory generate-config)                                                        |
| `just talos upgrade-node <ip>`        | Upgrade Talos on a single node                                                                                          |
| `just talos upgrade-cluster`          | Upgrade Talos on all nodes                                                                                              |
| `just talos reboot-node <ip>`         | Reboot a single node                                                                                                    |
| `just talos reboot-cluster`           | Reboot entire cluster                                                                                                   |
| `just talos shutdown-node <ip>`       | Shutdown a single node                                                                                                  |
| `just talos shutdown-cluster`         | Shutdown entire cluster                                                                                                 |
| `just talos reset-node <ip>`          | Reset a node to factory state                                                                                           |
| `just talos reset-cluster`            | Reset entire cluster                                                                                                    |
| `just talos healthy-nodes`            | Wait for all nodes to be healthy                                                                                        |
| `just kube browse-pvc <ns> <name>`    | Mount a PVC to a temporary container                                                                                    |
| `just kube node-shell <node>`         | Open a shell on a cluster node                                                                                          |
| `just kube prune-pods`                | Delete Failed/Pending/Succeeded pods                                                                                    |
| `just kube sync <resource>`           | Force sync a Flux or ExternalSecrets resource (hr/ks/es/etc)                                                            |
| `just kube view-secret <ns> <secret>` | View a Kubernetes secret value                                                                                          |

---

## Schema Validation

Always include `yaml-language-server` schema comments. Prefer schemas in this order:

1. Official schemas from upstream projects (e.g., FluxCD GitHub)
2. `json.schemastore.org`
3. `schemas.tholinka.dev/<CRD_GROUP>/<CRD_KIND>_<CRD_VERSION>.json` (auto-uploaded from cluster; may not exist until CRD is deployed)

Verify schema URLs resolve before using them.

---

## Testing

### Flate

- Use `flate test all`, `flate test ks`, `flate test hr`, `flate build ks -n [namespace] [kustomization name]` and `flate build hr -n [namespace] [helm release name]` to test that Flux will reconcile the manifests without errors.

### Deadvalues

- Use `deadvalues scan kubernetes --details --changed-since HEAD` to find unused values in all flux `HelmRelease` manifests.
  - `deadvalues scan` is computationally expensive - it checks every flux `HelmRelease`. Only run it when you have a specific reason to check for all dead values, such as after all edits to a `helmrelease.yaml` are complete. It is not necessary to run it on every change.

---

## Common Mistakes

1. **Wrong file for the edit** — Category `kustomization.yaml` lists apps; app `ks.yaml` defines Flux behavior; app `app/kustomization.yaml` lists resources
2. **Hardcoding values** — Use `postBuild.substitute` in `ks.yaml`
3. **Repeating auto-patched HelmRelease defaults** — They're applied globally by `kubernetes/apps/flux-system/flux-operator/instance`
4. **Editing `clusterconfig/` files** — Edit `talconfig.yaml` and run `just talos generate-config`
5. **Missing `dependsOn`** — Declare dependencies for proper ordering (databases, storage, CRDs)
6. **Missing `APP` substitution** — Required when using any component
7. **Using Ingress** — Always use HTTPRoutes
8. **Manual TZ config** — k8tz handles it
9. **Missing schema comments** — Add `# yaml-language-server: $schema=` to all YAML files
10. **Forgetting to register the app** — Add the `ks.yaml` reference to the category `kustomization.yaml`
11. **Unpinned images or charts** — Always pin both version/tag and `sha256` digest when possible

---

## When in Doubt

- Search kubesearch using the `mcp_kubesearch-mc` tools to see how others deploy the app
- Look at existing apps in the same category for patterns
- `kubernetes/apps/self-hosted/homepage/` is a good simple reference
- `kubernetes/apps/self-hosted/paperless/` shows a complex app (kopiur + cnpg + dragonfly + HPA scale to zero)
- `kubernetes/apps/database/cnpg/ks.yaml` shows multi-document ks.yaml pattern
- Check component READMEs (`components/dragonfly/readme.md`, `components/auth/readme.md`)
