<div align="center">

<img src=".github/assets/banner.svg" alt="home-ops: bare metal to running apps, managed from Git" width="100%">

[![CI](https://img.shields.io/github/actions/workflow/status/plierctl/home-ops/ci.yaml?branch=main&style=for-the-badge&labelColor=0f1729&logo=githubactions&logoColor=white&label=CI)](https://github.com/plierctl/home-ops/actions/workflows/ci.yaml)
[![Last commit](https://img.shields.io/github/last-commit/plierctl/home-ops?style=for-the-badge&labelColor=0f1729&logo=git&logoColor=white&color=5468FF)](https://github.com/plierctl/home-ops/commits/main)
[![Open pull requests](https://img.shields.io/github/issues-pr/plierctl/home-ops?style=for-the-badge&labelColor=0f1729&logo=renovate&logoColor=white&label=open%20PRs&color=38D9C4)](https://github.com/plierctl/home-ops/pulls)

[![k3s](https://img.shields.io/badge/k3s-FFC61C?style=flat-square&logo=k3s&logoColor=black)](https://k3s.io/)
[![Flux](https://img.shields.io/badge/Flux-5468FF?style=flat-square&logo=flux&logoColor=white)](https://fluxcd.io/)
[![Cilium](https://img.shields.io/badge/Cilium-1F2937?style=flat-square&logo=cilium&logoColor=white)](https://cilium.io/)
[![Ansible](https://img.shields.io/badge/Ansible-CC0000?style=flat-square&logo=ansible&logoColor=white)](https://www.ansible.com/)
[![Debian](https://img.shields.io/badge/Debian-A81D33?style=flat-square&logo=debian&logoColor=white)](https://www.debian.org/)
[![Proxmox](https://img.shields.io/badge/Proxmox-C2410C?style=flat-square&logo=proxmox&logoColor=white)](https://www.proxmox.com/)
[![TrueNAS](https://img.shields.io/badge/TrueNAS-0077A8?style=flat-square&logo=truenas&logoColor=white)](https://www.truenas.com/)

</div>

This repository runs my homelab. Ansible installs Debian and k3s on the nodes, Helmfile brings up the core platform, and Flux keeps the cluster in line with `main` from then on.

It is built around my own hardware, network and domain, so treat it as a reference rather than a template.

## ⚙️ How it works

```mermaid
flowchart LR
    PXE[Ansible + PXE]:::host -->|Debian| Nodes:::host
    Nodes -->|Ansible| K3s[k3s]:::k3s
    K3s -->|Helmfile| Core[Core platform]:::core
    Core --> Flux:::flux
    Git[(main)]:::git -->|webhook| Flux
    Flux --> Apps:::core
    Renovate:::git -->|pull requests| Git

    classDef host fill:#cc0000,stroke:#8f0000,color:#ffffff
    classDef k3s fill:#ffc61c,stroke:#b88a00,color:#111111
    classDef core fill:#0f766e,stroke:#0b4f4a,color:#ffffff
    classDef flux fill:#4454d6,stroke:#2f3ba3,color:#ffffff
    classDef git fill:#1f2937,stroke:#64748b,color:#ffffff
```

1. **Change:** I push to `main`, or Renovate opens a pull request.
2. **Check:** CI renders and validates every Flux manifest with [flate](https://github.com/home-operations/flate).
3. **Apply:** A GitHub webhook tells Flux about the push, and Flux reconciles [`kubernetes/apps`](kubernetes/apps/).
4. **Report:** Flux posts the result to the commit on GitHub and sends failures to Alertmanager.

Renovate merges a few trusted updates by itself once CI passes. The rest wait for review.

## 🖥️ Hardware

| Host | Role | CPU | RAM | Storage |
| --- | --- | --- | --- | --- |
| `k8s0`, `k8s1`, `k8s2`<br>Dell OptiPlex 3000 | Control plane, etcd and workloads | i3-12100T | 32 GB DDR4 | NVMe |
| NAS<br>Supermicro CSE-846 | Proxmox, with TrueNAS in a VM | i5-12400T | 64 GB | 4× 6 TB SAS, RAIDZ2 |

TrueNAS provides NFS and S3 storage to the cluster and replicates to a second TrueNAS server. pfSense handles routing, BGP and internal DNS.

## 🧱 Platform

| Area | Tools |
| --- | --- |
| 🌐 **Networking** | [Cilium](https://cilium.io/) replaces kube-proxy and advertises load balancer IPs to pfSense over BGP. [Multus](https://github.com/k8snetworkplumbingwg/multus-cni) attaches pods to VLANs. |
| 🚪 **Ingress** | [Envoy Gateway](https://gateway.envoyproxy.io/) with separate internal and external gateways. External traffic arrives through a [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/). |
| 🔒 **DNS and TLS** | Two [ExternalDNS](https://kubernetes-sigs.github.io/external-dns/) instances, for Cloudflare and pfSense. [cert-manager](https://cert-manager.io/) issues a wildcard Let's Encrypt certificate. |
| 🔑 **Secrets** | [External Secrets](https://external-secrets.io/) syncs from [Infisical](https://infisical.com/). |
| 🗄️ **Storage** | [Longhorn](https://longhorn.io/) for replicated volumes, [OpenEBS](https://openebs.io/) hostpath for databases and caches, and NFS for bulk data. |
| 🐘 **Databases** | [CloudNativePG](https://cloudnative-pg.io/) for PostgreSQL and [Dragonfly](https://www.dragonflydb.io/) for Redis-compatible caching. |
| 📈 **Observability** | Prometheus, Alertmanager, [Grafana](https://grafana.com/), [VictoriaLogs](https://docs.victoriametrics.com/victorialogs/) and [Gatus](https://gatus.io/). Alerts go to Pushover. |
| 🔄 **Upgrades** | [system-upgrade-controller](https://github.com/rancher/system-upgrade-controller) updates k3s, and [Kured](https://kured.dev/) reboots nodes when needed. Both run in early-morning windows. |

## 📁 Repository layout

```text
.
├── .taskfiles/       # Task definitions for day-to-day operations
├── ansible/          # Inventory, playbooks and roles for the hosts
├── bootstrap/        # Helmfile releases needed before Flux can run
└── kubernetes/
    ├── apps/         # Everything Flux deploys, grouped by namespace
    ├── components/   # Shared Kustomize components (backups, databases, scaling)
    └── flux/         # Flux entry point
```

Each app has a `ks.yaml` (its Flux Kustomization) and usually an `app/` directory with the manifests. An app is only deployed if its namespace's `kustomization.yaml` lists it.

## 💾 Backups

| Data | Method | Schedule | Retention |
| --- | --- | --- | --- |
| App volumes | [VolSync](https://volsync.readthedocs.io/) with [Kopia](https://kopia.io/), to NFS | Hourly | 24 hourly, 7 daily |
| PostgreSQL clusters | CloudNativePG with Barman Cloud, to S3 on the NAS | Daily, plus continuous WAL archiving | 30 days |
| Selected databases | `pg_dump`, to NFS | Every 4 hours | Image defaults |
| NAS | ZFS replication to the second TrueNAS server | Nightly | Set in TrueNAS |

Apps opt in to volume backups with the [`volsync`](kubernetes/components/volsync/) component. If an app's volume is recreated, it is filled from the latest snapshot automatically.

The nightly replication job wakes the second NAS, runs the sync and shuts it down again.

## 🙏 Thanks

Much of this builds on the work of the [Home Operations](https://github.com/home-operations) community. [kubesearch.dev](https://kubesearch.dev/) is a great way to see how others deploy the same apps.
