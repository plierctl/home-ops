# homelab

<div align="center">

[![Kubernetes](https://img.shields.io/badge/Kubernetes-platform-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![Ansible](https://img.shields.io/badge/Ansible-provisioning-EE0000?logo=ansible&logoColor=white)](https://www.ansible.com/)
[![Flux](https://img.shields.io/badge/Flux-reconciliation-5468FF?logo=flux&logoColor=white)](https://fluxcd.io/)
</div>

This repository contains the configuration for my physical hosts and Kubernetes cluster. Ansible provisions the machines, Helmfile bootstraps the cluster, and Flux manages the desired state in Git.

## Layout

- [`ansible/`](ansible/) - host configuration, PXE, and bare-metal provisioning
- [`bootstrap/`](bootstrap/) - initial Kubernetes platform setup
- [`kubernetes/`](kubernetes/) - applications and cluster configuration

## Workflow

```mermaid
flowchart LR
	Git[(Git)] --> Provision[Ansible / PXE]
	Provision --> Hosts[Hosts]
	Hosts --> Bootstrap[Helmfile bootstrap]
	Bootstrap --> Flux[Flux]
	Flux --> Apps[k8s]
```

Changes are reviewed in Git and reconciled into the cluster through [Flux](https://fluxcd.io/).
