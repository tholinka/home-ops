<!-- markdownlint-disable MD041 --><div align="center">

<img alt="tholinka's avatar" src="https://avatars.githubusercontent.com/u/1685504?v=4" align="center" width="144px" height="144px"/>

### <img src="https://fonts.gstatic.com/s/e/notoemoji/latest/1f680/512.gif" alt="🚀" width="16" height="16"> My Home Operations Repository <img src="https://fonts.gstatic.com/s/e/notoemoji/latest/1f6a7/512.gif" alt="🚧" width="16" height="16">

_... managed with Flux, Renovate, and GitHub Actions_ <img src="https://fonts.gstatic.com/s/e/notoemoji/latest/1f916/512.gif" alt="🤖" width="16" height="16"> <!-- markdownlint-disable MD036 -->

</div>

<div align="center">

[![Home-Internet](https://img.shields.io/endpoint?url=https%3A%2F%2Fhealthchecks.io%2Fbadge%2Fac444cd2-7900-45fa-a378-6aa1bc%2FupHDdMTq.shields?color=brightgreeen&label=Home%20Internet&style=for-the-badge&logo=ubiquiti&logoColor=white)](https://status.tholinka.dev)&nbsp;&nbsp;
[![Status-Page](https://img.shields.io/endpoint?url=https%3A%2F%2Fhealthchecks.io%2Fbadge%2Fac444cd2-7900-45fa-a378-6aa1bc%2FupHDdMTq.shields?color=brightgreeen&label=Status%20Page&style=for-the-badge&logo=statuspage&logoColor=white)](https://status.tholinka.dev)&nbsp;&nbsp;
[![Alertmanager](https://img.shields.io/endpoint?url=https%3A%2F%2Fhealthchecks.io%2Fbadge%2Fac444cd2-7900-45fa-a378-6aa1bc%2FupHDdMTq.shields?color=brightgreeen&label=Alertmanager&style=for-the-badge&logo=prometheus&logoColor=white)](https://status.tholinka.dev)

</div>

<div align="center">

[![Discord](https://img.shields.io/discord/673534664354430999?label&logo=discord&logoColor=white&color=blue)](https://discord.gg/home-operations)&nbsp;&nbsp;
[![Talos](https://kromgo.tholinka.dev/badges/talos_version)](https://talos.dev)&nbsp;&nbsp;
[![Kubernetes](https://kromgo.tholinka.dev/badges/kubernetes_version)](https://kubernetes.io)&nbsp;&nbsp;
[![Flux](https://kromgo.tholinka.dev/badges/flux_version)](https://fluxcd.io)&nbsp;&nbsp;
[![Renovate](https://img.shields.io/badge/powered_by-Renovate-blue?logo=renovate)](https://github.com/tholinka/home-ops/blob/main/kubernetes/apps/renovate/renovate-operator/jobs/renovatejob.yaml)

</div>

<div align="center">

[![Age](https://kromgo.tholinka.dev/badges/cluster_age)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Uptime](https://kromgo.tholinka.dev/badges/cluster_uptime)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Nodes](https://kromgo.tholinka.dev/badges/cluster_node_count)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Pods](https://kromgo.tholinka.dev/badges/cluster_pod_count)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![CPU](https://kromgo.tholinka.dev/badges/cluster_cpu_usage)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Memory](https://kromgo.tholinka.dev/badges/cluster_memory_usage)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Cluster Power](https://kromgo.tholinka.dev/badges/cluster_power_usage)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Internet Power](https://kromgo.tholinka.dev/badges/internet_power_usage)](https://github.com/home-operations/kromgo)&nbsp;&nbsp;
[![Alerts](https://kromgo.tholinka.dev/badges/cluster_alert_count)](https://github.com/home-operations/kromgo)

</div>

## 💡 Overview

This is a mono repository for my home infrastructure and Kubernetes cluster. I try to adhere to Environment as Code (EaC), Infrastructure as Code (IaC) and GitOps practices using tools like [Kubernetes](https://kubernetes.io/), [Flux](https://github.com/fluxcd/flux2), [Renovate](https://github.com/renovatebot/renovate), and [GitHub Actions](https://github.com/features/actions).

## <img src="https://raw.githubusercontent.com/kubernetes/kubernetes/refs/heads/master/logo/logo.svg" alt="🌱" width="20" height="20"> Kubernetes

My Kubernetes cluster is deployed with [Talos](https://www.talos.dev). This is a semi-hyper-converged cluster, workloads and block storage are sharing the same available resources on my nodes while I have a separate server with BTRFS for NFS/SMB shares, bulk file storage and backups.

### Core Components

- [actions-runner-controller](https://github.com/actions/actions-runner-controller): Self-hosted GitHub runners.
- [blocky](https://github.com/0xERR0R/blocky): DNS proxy and ad-blocker for the home network.
- [cert-manager](https://github.com/cert-manager/cert-manager): Creates SSL certificates for services in my cluster.
- [cilium](https://github.com/cilium/cilium): eBPF-based networking.
- [cloudflared](https://github.com/cloudflare/cloudflared): Enables Cloudflare Tunnel access to external routes.
- [cloudnative-pg](https://github.com/cloudnative-pg/cloudnative-pg): Managed PostgreSQL clusters.
- [dragonfly](https://github.com/dragonflydb/dragonfly): In-memory Redis-compatible cache.
- [envoy-gateway](https://github.com/envoyproxy/gateway): Gateway API controller for internal and external routing.
- [external-dns](https://github.com/kubernetes-sigs/external-dns): Automatically syncs external Gateway API route DNS records to Cloudflare.
- [external-secrets](https://github.com/external-secrets/external-secrets): Managed Kubernetes secrets using [Bitwarden Secrets Manager](https://github.com/external-secrets/bitwarden-sdk-server/).
- [k8s-gateway](https://codeberg.org/k8s-gateway/k8s-gateway): Internal DNS resolution for Kubernetes Gateway API routes and Services.
- [kopiur](https://github.com/home-operations/kopiur): Automatic backup and recovery of persistent volume claims to NFS and Backblaze B2. Lose nothing when the cluster blows up!
- [pocket-id](https://github.com/pocket-id/pocket-id): Passkey-based OIDC identity provider for cluster authentication.
- [rook](https://github.com/rook/rook): Distributed block, filesystem, and object storage.
- [spegel](https://github.com/spegel-org/spegel): Stateless cluster-local OCI registry mirror. No more image pull backoff.
- [tuppr](https://github.com/home-operations/tuppr): Automated Talos and Kubernetes upgrades.

### GitOps

[Flux](https://github.com/fluxcd/flux2) (managed via [Flux Operator](https://github.com/controlplaneio-fluxcd/flux-operator)) watches the [kubernetes/apps](./kubernetes/apps/) folder and reconciles the cluster to match the state of this Git repository.

Each namespace under `kubernetes/apps` has a `kustomization.yaml` that includes shared components and lists each app's Flux `Kustomization` (`ks.yaml`). An `ArtifactGenerator` packages each app directory into an `ExternalArtifact`, and each app's `ks.yaml` applies its `HelmRelease` and supporting resources.

[Renovate](https://github.com/renovatebot/renovate) (running in-cluster via [renovate-operator](https://github.com/mogenius/renovate-operator)) watches my **entire** repository looking for dependency updates, and automatically opens PRs when new versions are found. Once merged, Flux applies the changes to the cluster.

### Directories

This Git repository contains the following top-level directories:

```sh
📁 bootstrap        # bootstrap procedures
📁 kubernetes
├── 📁 apps         # applications (including flux-system)
└── 📁 components   # reusable Kustomize components used by apps
📁 talos            # talos configuration
```

### Flux Workflow

This is a high-level look how Flux deploys my applications with dependencies. In most cases a `HelmRelease` will depend on other `HelmRelease`'s, in other cases a `Kustomization` will depend on other `Kustomization`'s, and in rare situations an app can depend on a `HelmRelease` and a `Kustomization`.

## 🌐 Networking

```mermaid
graph TD
  A>AT&T Fiber]
  A --> |ONT is WAS-110 with 8311 Community Firmware| A1([This allows IPv6 on all VLANs])
  A --> |1Gb/1Gb through 10Gb SFP ONT| R
  R>UniFi Cloud Gateway Fiber]
  R --> |2.5GbE or 1GbE| DESK([Desktop, NVR, etc])
  S2 --> |2.5GbE| S1
  R --> |10GbE| S2
  S1>UniFi Switch Flex]
  S2>USW Pro HD 24]
  S1 --> |2.5GbE| W
  W>UniFi U7 Pro]
  W --> |WiFi|W1([ssid])
  W --> |IoT WiFi<br>VLAN iot|W2([ssid iot])
    W --> |Guest WiFi<br>VLAN guest|W3([ssid guest])
  S1 --> D([Devices])
  S2 -->|2.5GbE| K([7 Kubernetes nodes])
  S2 -->|1GbE| P([Raspberry Pi 4b with Z-Wave GPIO Hat])
  S2 -->|1GbE| KVM([PiKVM v3])
  S2 --> |2x 10G SFP+ Bonded| N([NAS])
```

### 🏘️ VLANs

| Name     | ID  | CIDR IPv4       |
| -------- | --- | --------------- |
| WAS-110  | -   | 192.168.11.0/24 |
| Default  | 1   | 192.168.5.0/24  |
| servers  | 20  | 192.168.20.0/24 |
| services | 21  | 192.168.21.0/24 |
| iot      | 30  | 192.168.30.0/24 |
| guest    | 40  | 192.168.40.0/24 |

### 🌎 DNS

Public DNS is managed by [ExternalDNS](https://github.com/kubernetes-sigs/external-dns) (`cloudflare-external-dns`), which syncs records for routes attached to the `envoy-external` Gateway to Cloudflare (fronted by `cloudflared`). Routes on `envoy-internal` (and `envoy-internal-root` for the apex domain) are only exposed internally, whereas `envoy-external` routes are reachable both internally and through Cloudflare.

Internal DNS is handled by [Blocky](https://github.com/0xERR0R/blocky) running in-cluster alongside [k8s-gateway](https://codeberg.org/k8s-gateway/k8s-gateway). Blocky provides ad-blocking, custom local records, DNSSEC validation, and DNS-over-HTTPS (DoH) forwarding to upstream resolvers (Quad9 and NextDNS), while conditionally forwarding `tholinka.dev` queries to `k8s-gateway` to resolve Kubernetes Gateway API routes and Services. A fallback Blocky instance runs on the NAS in Docker (sharing the same common configuration) to keep DNS working during cluster maintenance or bootstrapping.

### 🏠 Home DNS

```mermaid
graph TD
  C([Clients]) -->|Primary / Fallback DNS| B[Blocky<br>In-Cluster / NAS Fallback]
  B -->|Blocked or custom hosts| A>Answers Request]
  B -->|tholinka.dev| KG[k8s-gateway]
  KG -->|Gateway API & Service records| A
  B -->|Reverse PTR| R[UniFi Router]
  R --> A
  B -->|DoH: Quad9 / NextDNS| U[Upstream Resolvers]
  U --> A
```

## ☁️ Cloud Dependencies

While most of my infrastructure and workloads are self-hosted I do rely upon the cloud for certain key parts of my setup. This saves me from having to worry about three things. (1) Dealing with chicken/egg scenarios, (2) services I critically need whether my cluster is online or not and (3) The "hit by a bus factor" - what happens to critical apps (e.g. Email, Password Manager, Photos) that my family relies on when I no longer around.

Alternative solutions to the first two of these problems would be to host a Kubernetes cluster in the cloud and deploy applications like [HCVault](https://www.vaultproject.io/), [Vaultwarden](https://github.com/dani-garcia/vaultwarden), [ntfy](https://ntfy.sh/), and [Gatus](https://gatus.io/); however, maintaining another cluster and monitoring another group of workloads would be more work and probably be more or equal out to the same costs as described below.

| Service                                                                      | Use                                                            | Cost            |
| ---------------------------------------------------------------------------- | -------------------------------------------------------------- | --------------- |
| [Bitwarden Secrets Manager](https://bitwarden.com/products/secrets-manager/) | Secrets with [External Secrets](https://external-secrets.io/)  | Free            |
| [Cloudflare](https://www.cloudflare.com/)                                    | Domain                                                         | ~$20/yr         |
| [Backblaze B2](https://www.backblaze.com/b2/cloud-storage.html)              | Offsite backup storage using S3                                | ~$30/yr         |
| [Healthchecks.io](https://healthchecks.io/)                                  | Uptime monitoring and alerting for cluster                     | Free            |
| [GitHub](https://github.com/)                                                | Hosting this repository and continuous integration/deployments | Free            |
| [Pushover](https://pushover.net/)                                            | Kubernetes alerts and application notifications                | $5 OTP          |
| [Fastmail](https://fastmail.com)                                             | E-Mail                                                         | ~$56/yr         |
|                                                                              |                                                                | Total: ~$110/yr |

## 🖥️ Hardware

| Num | Device                           | CPU      | RAM           | OS Disk                       | Data Disks                                                                                          | OS                 | Function                             |
| --- | -------------------------------- | -------- | ------------- | ----------------------------- | --------------------------------------------------------------------------------------------------- | ------------------ | ------------------------------------ |
| 2   | Lenovo ThinkCentre M700 Tiny     | i5-6400T | 16GB of DDR4  | 512 GB SSD                    | 512 GB SATA NVMe                                                                                    | Talos              | Kubernetes                           |
| 1   | Lenovo ThinkCentre M700 Tiny     | i5-6400T | 16GB of DDR4  | 512 GB SSD                    | -                                                                                                   | Talos              | Kubernetes                           |
| 1   | HP EliteDesk 800 G5 Desktop Mini | i5-9500T | 64 GB of DDR4 | 512 GB PCIe 3 NVMe            | -                                                                                                   | Talos              | Kubernetes                           |
| 1   | HP ProDesk 400 G4 Desktop Mini   | i5-8500T | 16 GB of DDR4 | 256 GB SSD                    | 512 GB PCIe 3 NVMe                                                                                  | Talos              | Kubernetes                           |
| 2   | HP ProDesk 400 G5 Desktop Mini   | i5-9500T | 32 GB of DDR4 | 256 GB PCIe3 NVMe             | -                                                                                                   | Talos              | Kubernetes                           |
| 1   | Raspberry Pi 4b with Z-Wave Hat  | -        | 2GB           | 256GB SD card                 | -                                                                                                   | Arch Linux         | Z-Wave 800 through ZAC93 GPIO module |
| 1   | Raspberry Pi 4b with PiKVM Hat   | -        | 2GB           | 256GB SD card                 | -                                                                                                   | Arch Linux (PiKVM) | PiKVM                                |
| 1   | self built NAS                   | i7-6700k | 32GB of DDR4  | Raid 1: 2x 512 GB PCIe 3 NVMe | BTRFS Raid 1:<br>- 2x 4TB WD Red<br>- 16 TB WD Gold Enterprise<br> - 5x WD Ultrastar DC HC550 18 TB | Arch Linux         | Large Files and Backups              |

## 🙏 Thanks

Thanks to all the people in the [Home Operations](https://discord.gg/home-operations) Discord.

The awesome [kubesearch.dev](https://kubesearch.dev), large parts of this are inspired by various work found through the search.

### Extra Special Thanks

- [onedr0p](https://github.com/onedr0p) for his awesome [cluster-template](https://github.com/onedr0p/cluster-template), which this was originally based on, and his [home-ops](https://github.com/onedr0p/home-ops), which large portions of this were inspired by.
- [bjw-s](https://github.com/bjw-s-labs/) for his amazing [app-template](https://github.com/bjw-s-labs/helm-charts).
- The home-operations community, [github](https://github.com/home-operations) and [discord](https://discord.gg/home-operations).
