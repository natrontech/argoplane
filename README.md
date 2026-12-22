<p align="center">
  <img src="assets/argoplane_logo.svg" alt="ArgoPlane" width="72" height="72">
</p>

<h1 align="center">ArgoPlane</h1>

<p align="center">
  <strong>An ArgoCD extension package. Metrics, logs, network flows, vulnerabilities, and events — all inside ArgoCD.</strong>
</p>

<p align="center">
  <a href="https://github.com/natrontech/argoplane/actions/workflows/ci.yml"><img src="https://github.com/natrontech/argoplane/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/natrontech/argoplane/releases"><img src="https://img.shields.io/github/v/release/natrontech/argoplane?include_prereleases&sort=semver" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0"></a>
  <a href="https://github.com/natrontech/argoplane/stargazers"><img src="https://img.shields.io/github/stars/natrontech/argoplane" alt="Stars"></a>
  <a href="https://claude.ai/code"><img src="https://img.shields.io/badge/built%20with-Claude%20Code-blueviolet" alt="Built with Claude Code"></a>
</p>

---

ArgoPlane is a collection of ArgoCD UI extensions. It adds resource tabs and app views so developers can see metrics, logs, network flows, vulnerabilities, and events without leaving ArgoCD. Nothing more, nothing less. Each extension is independent and can be installed on its own.

https://github.com/user-attachments/assets/b9c4a296-9d05-46ca-b421-7011a22bf9b9

## Extensions

| Category | Extension | What it shows | Status | Preview |
|----------|-----------|---------------|--------|---------|
| **Observe** | Metrics | CPU, memory, request rates, latency (Prometheus) | ✅ | <img src="assets/demo/application_metrics.png"/><br><img src="assets/demo/pod_metrics.png"/> |
| **Observe** | Networking | Traffic flows, network policies (Cilium/Hubble) | ✅ | <img src="assets/demo/application_network_flows.png"/><br><img src="assets/demo/application_network_flows_dropped.png"/> |
| **Observe** | Logs | Log search, severity detection, volume charts (Loki) | ✅ | <img src="assets/demo/application_logs.png"/><br><img src="assets/demo/pod_logs.png"/> |
| **Secure** | Vulnerabilities | Image CVEs, config audit, exposed secrets, SBOM (Trivy Operator) | ✅ | <img src="assets/demo/application_vulnerabilities.png"/><br><img src="assets/demo/application_configuration_audit.png"/><br><img src="assets/demo/application_exposed_secrets.png"/><br><img src="assets/demo/application_sbom.png"/> |
| **Observe** | Events | Kubernetes events per resource and application | ✅ | <img src="assets/demo/application_events.png"/><br><img src="assets/demo/pod_events.png"/> |
| **Observe** | Alerts | Firing and pending Prometheus alerts, app vs platform rules, rule health (read-only) | ✅ | <img src="assets/demo/application_alerts.png"/> |
| **Secure** | Policies | Policy violations, admission results (Kyverno) | Planned | - |

Each extension is independently toggleable. Install only what you need.

### Community extensions

Built on ArgoPlane, maintained by their authors in their own repositories:

| Project | What it shows |
|---------|---------------|
| [argoplane-proxmox](https://github.com/pkalin/argoplane-proxmox) | The Proxmox VE VM behind each Cluster API `ProxmoxMachine`, read-only |

Built one yourself? [Add it to the list](https://natrontech.github.io/argoplane/extensions/community). The [`@argoplane/shared`](extensions/shared/) npm package has the components and design tokens.

## How it works

Every extension follows the same pattern: a **React/TypeScript UI** registers tabs and views via ArgoCD's extension API, a **Go backend** queries the underlying system (Prometheus, Loki, Hubble, etc.), and ArgoCD's **proxy extension** mechanism routes requests from the UI to the backend. Extensions inherit ArgoCD's authentication and RBAC. No extra auth layer required.

```
ArgoCD UI
├── ArgoPlane extensions
│   ├── Resource tabs (per Deployment, Pod, etc.)
│   └── App views (per Application)
│
│   React/TS ──proxy──▶ Go backends
│                        ├── Prometheus
│                        ├── Cilium/Hubble
│                        ├── Loki
│                        ├── Trivy Operator
│                        └── K8s Events API
│
└── ArgoCD RBAC + Dex auth
```

## Installation

**Helm (recommended):**

```sh
helm install argoplane oci://ghcr.io/natrontech/charts/argoplane -n argocd
```

Each extension can be enabled or disabled individually in `values.yaml`. The chart deploys extension backends, proxy configuration, RBAC policies, and UI bundles (via an init container on argocd-server).

See the [deployment docs](services/docs/) for full configuration details.

## RBAC

ArgoCD requires explicit `extensions, invoke` permission in `argocd-rbac-cm`. AppProject role policies are ignored for this check — it must be in the global config map.

```csv
g, your-oidc-group-id, role:your-role
p, role:your-role, applications, get, your-project/*, allow
p, role:your-role, extensions, invoke, metrics, allow
p, role:your-role, extensions, invoke, networking, allow
p, role:your-role, extensions, invoke, logs, allow
p, role:your-role, extensions, invoke, vulnerabilities, allow
p, role:your-role, extensions, invoke, events, allow
```

`applications, get` is a prerequisite: ArgoCD rejects extension calls for applications the user cannot read.

**Security note:** ArgoCD uses a single `extensions, invoke` permission for all HTTP methods. A user with invoke access can call any endpoint the backend exposes. Scope `applications, get` as narrowly as your setup allows.

## Development

```sh
make dev-infra            # Create kind cluster + install ArgoCD (idempotent)
make argocd-password      # Print admin password
make argocd-portforward   # Port-forward UI to localhost:8080
make build-extensions     # Build all UI extension bundles
make reload-extensions    # Rebuild + redeploy all extensions
make test-integration     # Run integration tests
make clean-all            # Destroy everything
make help                 # Show all available targets
```

## Built with AI

ArgoPlane is developed with the help of [Claude Code](https://claude.ai/code), Anthropic's AI coding assistant. We're transparent about this because we believe AI-assisted development is the future, and hiding it helps nobody.

The entire Claude Code configuration is checked into this repo:

| Path | What it does |
|------|-------------|
| [`CLAUDE.md`](CLAUDE.md) | Project context, architecture overview, and development instructions for Claude |
| [`.claude/rules/`](.claude/rules/) | Rule files covering Go, React, architecture, design system, git conventions, and more |
| [`.claude/skills/`](.claude/skills/) | Custom skills: dev setup, extension scaffolding, deployment, testing |

We share this openly so others can learn from our approach to AI-assisted development.

## License

[Apache-2.0](LICENSE)

Built with love from Switzerland by [Natron Tech AG](https://natron.io).
