
What This Project Is & Real-Time Use Cases:
What it does: Runs a unified metrics, visualization, and alerting stack that scrapes host metrics (node-exporter:9100) and your existing project endpoints (p01 Node.js :5001, p02 Flask :5000, p03 S3 API :8000) every 15 seconds, evaluates PromQL alert rules (InstanceDown, HighCpuUsage, HighDiskUsage, HighMemoryUsage), routes firing alerts through Alertmanager (:9093), and visualizes everything in Grafana (:3000).

Real-Time Use Cases:

Unified SLA/SLO monitoring across multi-service platforms (Node.js, Python Flask, Java/Tomcat).

Automated incident alerting to Slack (#srinutechguru-cicd) and Email when targets go down or resources saturate.

Capacity planning and dashboarding (e.g., Grafana Dashboard ID 1860 — Node Exporter Full) for both local KinD clusters and AWS EKS.

=======================



[ P01 Node.js (:5001) ]  [ P02 Flask (:5000) ]  [ P03 S3 API (:8000) ]  [ Node Exporter (:9100) ]
             │                      │                       │                        │
             └──────────────────────┴───────────────────────┼────────────────────────┘
                                                            ▼ (scrape every 15s)
                                                 Prometheus Server (:9090)
                                                    │                  │
                                      (PromQL)      ▼                  ▼ (Alerts)
                                             Grafana (:3000)    Alertmanager (:9093)
                                                                       │
                                                                       ▼
                                                              Webhook / Slack / Email




p08-prometheus-grafana-observability/
├── prometheus/
│   ├── prometheus.yml
│   ├── alertrules.yml
│   └── targets.json
├── alertmanager/
│   └── alertmanager.yml
├── grafana/
│   └── provisioning/
│       └── datasources/
│           └── datasource.yml
├── k8s/
│   ├── base/
│   │   ├── kustomization.yaml
│   │   ├── namespace.yaml
│   │   └── app.yaml
│   └── overlays/
│       ├── dev/kustomization.yaml
│       ├── qa/kustomization.yaml
│       ├── perf/kustomization.yaml
│       ├── uat/kustomization.yaml
│       ├── pre-prod/kustomization.yaml
│       └── prod/kustomization.yaml
├── argocd/
│   └── applicationset.yaml
├── scripts/
│   ├── validate.sh
│   └── autofix.sh
├── docs/
│   ├── local_instructions_execution_validation.txt
│   ├── jenkins_instructions_execution_validation.txt
│   └── jenkins.gitops_instructions_execution_validation.txt
├── docker-compose.yml
├── .env.example
├── .gitignore
├── .gitignore.example
├── Jenkinsfile
├── Jenkinsfile.gitops
└── README.md


# p08-prometheus-grafana-observability

Production-grade **Full-Stack Observability & Alerting Stack** for **Method 1 (Mac mini + OrbStack + KinD `cka` cluster)**, monitoring host metrics and application `/metrics` endpoints (`p01`, `p02`, `p03`) with:
- **Prometheus** (`http://localhost:9090`) — Metrics scraping & PromQL alert evaluation
- **Grafana** (`http://localhost:3000`) — Auto-provisioned dashboards (import ID `1860` for Node Exporter Full)
- **Alertmanager** (`http://localhost:9093`) — Alert routing (Webhook / Slack / Email)
- **Node Exporter** (`http://localhost:9100`) — Host CPU, memory, and disk telemetry
- **Kustomize + ArgoCD** — 6-environment promotion (`dev` → `prod`)
- **Jenkins** — `promtool` config validation (`Jenkinsfile`) & GitOps (`Jenkinsfile.gitops`)

## Quick Start
```bash
cp .env.example .env
chmod +x scripts/*.sh
./scripts/autofix.sh
./scripts/validate.sh
docker compose up -d
