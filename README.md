# GKE GitOps CI/CD Pipeline using Cloud Build (Terraform IaC)

> Declarative Infrastructure-as-Code (IaC) portfolio implementation of Google Cloud Skills Boost lab **GSP1077 — Google Kubernetes Engine Pipeline using Cloud Build**, modernized with modular Terraform, least-privilege IAM, Secret Manager SSH key authentication, rollout health gating, and animated GitOps architecture visuals.

---

## Executive Overview

This repository translates an imperative, console-and-CLI-driven Google Cloud CI/CD lab into a reusable, production-informed **Terraform** architecture and dual-repository **GitOps** workflow:

* **Infrastructure Provisioning (Terraform):** Declaratively manages required GCP APIs, a regional Docker **Artifact Registry** with cleanup policies, a regional **Google Kubernetes Engine (GKE)** cluster with Shielded Managed Nodes and Workload Identity, a **Secret Manager** deploy-key container, least-privilege **IAM** bindings, and optional 2nd-gen **Cloud Build** triggers.
* **Separation of Concerns (Dual-Repo GitOps):** Decouples application source code (`hello-cloudbuild-app`) from cluster deployment state (`hello-cloudbuild-env`) across `candidate` (deployment attempts) and `production` (verified live state) branches.
* **Hardened Delivery & Deterministic Rollback:** Replaces plaintext Git credentials with ephemeral Secret Manager SSH keys (`availableSecrets`), blocks `production` branch promotion until `kubectl rollout status` confirms healthy Pods, and supports one-click deterministic rollbacks by re-executing prior Cloud Build CD runs.

**Tech Stack:** Terraform (`>= 1.5`, `hashicorp/google ~> 6.0`) · Google Kubernetes Engine (GKE) · Cloud Build · Artifact Registry · Artifact Analysis · Secret Manager · Cloud IAM · Docker · Python Flask

---

## Architecture & Animated Packet Flow

### Live Animated CI/CD & GitOps Traffic Flow

![Animated Network & Packet Flow](docs/packet-flow.svg)

> **Companion `.gif` Export:** For LinkedIn Featured posts, slide decks, or platforms that prefer raster animations, generate `docs/packet-flow.gif` locally with `python3 scripts/generate_packet_flow_gif.py` (automatically executed by `setup.sh` when Pillow is installed).

### Static Architecture Topology

```mermaid
flowchart TB
    classDef dev fill:#1f2937,stroke:#58a6ff,stroke-width:2px,color:#f0f6fc
    classDef git fill:#1c2128,stroke:#f0883e,stroke-width:2px,color:#f0f6fc
    classDef ci fill:#162436,stroke:#58a6ff,stroke-width:2px,color:#f0f6fc
    classDef sec fill:#271c36,stroke:#bc8cff,stroke-width:2px,color:#f0f6fc
    classDef gke fill:#132a1e,stroke:#3fb950,stroke-width:2px,color:#f0f6fc
    classDef tf fill:#2d1f3d,stroke:#a371f7,stroke-width:2px,color:#f0f6fc

    Dev["Developer / Operator<br/>git push & gcloud"]:::dev
    TF["Terraform IaC Root Module<br/>APIs · AR · GKE · IAM · Secrets"]:::tf

    subgraph GitOps["Git Repositories (Separation of Concerns)"]
        direction LR
        AppRepo["hello-cloudbuild-app<br/>branch: main<br/>app.py · test_app.py · Dockerfile · cloudbuild.yaml"]:::git
        EnvCand["hello-cloudbuild-env<br/>branch: candidate<br/>Rendered kubernetes.yaml (Deployment Attempts)"]:::git
        EnvProd["hello-cloudbuild-env<br/>branch: production<br/>Verified Live Manifest History"]:::git
    end

    subgraph GCP["Google Cloud Project (Provisioned by Terraform)"]
        direction TB

        subgraph CICD["Cloud Build Serverless CI/CD"]
            direction LR
            CI["CI Pipeline<br/>1. Unit Tests (Flask)<br/>2. Docker Build & Push<br/>3. Render & Push Manifest"]:::ci
            CD["CD Pipeline<br/>1. kubectl apply -f kubernetes.yaml<br/>2. Promote Manifest to production"]:::ci
        end

        subgraph SecurityRegistry["Artifact Registry & Security Controls"]
            direction LR
            AR["Artifact Registry<br/>my-repository (Docker)<br/>Immutable Image Tags (:SHORT_SHA)"]:::sec
            SM["Secret Manager<br/>ssh_key_secret<br/>Least-Privilege secretAccessor"]:::sec
            AA["Artifact Analysis<br/>Vulnerability Scanning API"]:::sec
        end

        subgraph Runtime["Google Kubernetes Engine (Regional: us-east1)"]
            direction LR
            GKE["GKE Cluster: hello-cloudbuild<br/>Managed Node Pool (Shielded Nodes)"]:::gke
            SVC["K8s Service: hello-cloudbuild<br/>External LoadBalancer (:80 -> :8080)"]:::gke
            PODS["Deployment Pods<br/>Flask App Container"]:::gke
        end
    end

    Users(["End Users / HTTP Clients"]):::gke

    TF -. "Declaratively provisions" .-> GCP
    Dev -- "1. Push code changes" --> AppRepo
    AppRepo -- "2. Trigger CI build" --> CI
    CI -- "3. Push versioned image" --> AR
    AR -. "Auto-scan image" .-> AA
    SM -- "SSH deploy key" --> CI
    SM -- "SSH deploy key" --> CD
    CI -- "4. Commit updated manifest" --> EnvCand
    EnvCand -- "5. Trigger CD build" --> CD
    CD -- "6. kubectl apply" --> GKE
    GKE -- "Pull image (:SHORT_SHA)" --> AR
    GKE --> PODS
    SVC --> PODS
    CD -- "7. Promote on success" --> EnvProd
    Users -- "HTTP GET /" --> SVC
```

### End-to-End Execution & Rollback Sequence

```mermaid
sequenceDiagram
    autonumber
    actor Dev as Developer
    participant AppGit as App Repo (main)
    participant CI as Cloud Build (CI)
    participant AR as Artifact Registry
    participant SM as Secret Manager
    participant EnvGit as Env Repo (candidate / production)
    participant CD as Cloud Build (CD)
    participant GKE as GKE Cluster (hello-cloudbuild)

    rect rgb(22, 36, 54)
    Note over Dev,EnvGit: Phase 1 — Continuous Integration (Test, Build & Manifest Render)
    Dev->>AppGit: git push (app.py / test_app.py)
    AppGit->>CI: Start CI build (_SHORT_SHA, _COMMIT_SHA)
    CI->>CI: Run unit tests (python test_app.py -v)
    CI->>AR: docker build & push hello-cloudbuild:<SHORT_SHA>
    CI->>SM: Fetch ssh_key_secret (via IAM secretAccessor)
    SM-->>CI: Ephemeral SSH deploy key
    CI->>EnvGit: Render kubernetes.yaml & push to candidate branch
    end

    rect rgb(19, 42, 30)
    Note over EnvGit,GKE: Phase 2 — Continuous Delivery (Deploy & Promote)
    EnvGit->>CD: Start CD build from candidate commit
    CD->>GKE: kubectl apply -f kubernetes.yaml (container.developer)
    GKE->>AR: Pull immutable image hello-cloudbuild:<SHORT_SHA>
    GKE-->>CD: Rollout succeeded (LoadBalancer serves new Pods)
    CD->>SM: Fetch ssh_key_secret
    CD->>EnvGit: Copy applied manifest & push to production branch
    end

    rect rgb(45, 31, 61)
    Note over Dev,GKE: Phase 3 — Deterministic Rollback (Rebuild Prior CD Build)
    Dev->>CD: Click "Rebuild" on previous known-good CD build
    CD->>GKE: Re-apply previous kubernetes.yaml (prior :SHORT_SHA)
    GKE->>AR: Pull cached prior image tag
    CD->>EnvGit: Commit rolled-back manifest to production branch
    end
```

---

## Repository Structure

```text
gcp-gke-cloudbuild-gitops-pipeline/
├── .gitignore                                # Excludes Terraform state, real tfvars, SSH keys, and caches
├── README.md                                 # Architecture docs, Mermaid diagrams, animated flow, and reference tables
├── versions.tf                               # Terraform (>= 1.5) and hashicorp/google (~> 6.0) provider constraints
├── providers.tf                              # Google Cloud provider configuration
├── variables.tf                              # Parameterized root inputs with regex/range validations
├── main.tf                                   # Root composition wiring apis, artifact_registry, gke_cluster, iam_secrets
├── outputs.tf                                # Exposed endpoints, Artifact Registry URL, Secret ID, and runner SA
├── terraform.tfvars.example                  # Sanitized example variable file for sandbox/dev deployment
├── modules/
│   ├── apis/                                 # Declarative GCP service API enablement
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── artifact_registry/                    # Regional Docker Artifact Registry + version retention cleanup policy
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── gke_cluster/                          # Regional GKE cluster + Shielded Managed Node Pool + Workload Identity
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── iam_secrets/                          # Secret Manager SSH secret, least-privilege IAM, and optional 2nd-gen triggers
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── examples/
│   └── basic/
│       └── main.tf                           # Minimal standalone module invocation example
├── pipelines/
│   ├── app-repo/                             # Reference hello-cloudbuild-app repo (Flask app, tests, Dockerfile, CI)
│   │   ├── app.py
│   │   ├── test_app.py
│   │   ├── Dockerfile
│   │   ├── kubernetes.yaml.tpl
│   │   └── cloudbuild.yaml
│   └── env-repo/                             # Reference hello-cloudbuild-env repo (CD pipeline & starter K8s manifest)
│       ├── cloudbuild.yaml
│       └── kubernetes.yaml
├── scripts/
│   ├── run_e2e_pipeline.sh                   # Non-declarative operational helper (SSH secret upload & smoke test)
│   └── generate_packet_flow_gif.py           # Pillow script rendering looping animated docs/packet-flow.gif
└── docs/
    ├── packet-flow.svg                       # Zero-dependency GitHub-native animated SVG packet flow diagram
    └── packet-flow.gif                       # Raster animated GIF (auto-generated by setup.sh when Pillow is available)
```

---

## What Really Happens Under the Hood

1. **API Activation & Service Agent Bootstrapping (`modules/apis`):**
   Enabling `container.googleapis.com`, `cloudbuild.googleapis.com`, `artifactregistry.googleapis.com`, `secretmanager.googleapis.com`, and `containeranalysis.googleapis.com` does more than unlock REST endpoints—it triggers Google Cloud to provision Google-managed **Service Agents** (e.g., the GKE Service Agent and Cloud Build Service Account). Modeling explicit `depends_on = [module.apis]` in `main.tf` ensures Terraform does not race ahead and fail with `403 Service has not been used` or missing-principal errors.
2. **Regional GKE Node Multiplication (`modules/gke_cluster`):**
   Running `gcloud container clusters create hello-cloudbuild --num-nodes 1 --region us-east1` in a regional cluster provisions **1 node per zone across 3 zones (3 nodes total)** plus a multi-zonal HA control plane. In Terraform, creating the cluster with `remove_default_node_pool = true` and managing nodes in a separate `google_container_node_pool` prevents destructive cluster recreations whenever machine types, disk sizes, or node labels change.
3. **Ephemeral Cloud Build Workspaces & Shared Volumes:**
   Each step in `cloudbuild.yaml` runs as an isolated container sharing `/workspace` (the cloned Git repository). Because `/root/.ssh` is **not** preserved across container steps by default, declaring a named Cloud Build `volumes: [{ name: ssh, path: /root/.ssh }]` passes the short-lived SSH deploy key fetched from Secret Manager (`availableSecrets`) between the `Configure SSH` step and subsequent `git` steps—without ever baking credentials into container images or build logs.
4. **Control-Plane vs. Data-Plane Rollout & Rollback Mechanics:**
   * When `kubectl apply -f kubernetes.yaml` executes in the CD pipeline, Kubernetes updates the `Deployment` spec with the new immutable image tag (`:SHORT_SHA`). The GKE control plane spawns a new `ReplicaSet`, nodes pull the image from regional Artifact Registry over Google's private network, and the external LoadBalancer shifts traffic only after `readinessProbe` (`HTTP GET / :8080`) passes.
   * **Why Rollback is Deterministic:** Every build is tagged with an immutable 7-character Git SHA (never `:latest`), and Cloud Build retains the exact source snapshot and substitution variables for every historical run. Clicking **Rebuild** on a previous CD build re-applies that exact `kubernetes.yaml` to GKE and pushes the reverted manifest to the `production` branch so Git history matches cluster reality.

---

## Core Challenges & Pitfalls (Lessons Learned)

| Challenge / Lab Pitfall | Root Cause in Imperative Lab | Declarative / Hardened Fix in This Repo |
| :--- | :--- | :--- |
| **Plaintext Git Credentials vs. Unused SSH Secret** | GSP1077 creates `ssh_key_secret` in Task 5, yet Task 6 embeds plaintext HTTP basic-auth credentials (`http://:<password>@<git-server>:3000/...`) directly in `cloudbuild.yaml` due to the ephemeral Gitea VM lab setup. | `pipelines/*/cloudbuild.yaml` use Cloud Build `availableSecrets` (`secretManager`) with an ephemeral `/root/.ssh` volume—zero credentials in Git or build history. |
| **Private Keys Leaking into Terraform State** | Creating `google_secret_manager_secret_version` with a local RSA key file stores the raw private key in plaintext inside `terraform.tfstate`. | Terraform provisions only the `google_secret_manager_secret` container and IAM bindings; `scripts/run_e2e_pipeline.sh` uploads the key payload out-of-band via `gcloud secrets versions add`. |
| **Over-Broad Project-Wide Secret Access** | The lab binds `roles/secretmanager.secretAccessor` at the **project level**, exposing every future secret in the project to the build service account. | `modules/iam_secrets` uses `google_secret_manager_secret_iam_member` to scope `secretAccessor` strictly to `ssh_key_secret`. |
| **Unverified Promotion to `production`** | `kubectl apply` exits `0` immediately after YAML validation, even if the container enters `ImagePullBackOff` or `CrashLoopBackOff`, polluting the `production` branch. | `pipelines/env-repo/cloudbuild.yaml` inserts `kubectl rollout status deployment/hello-cloudbuild --timeout=180s` as a mandatory gate before promoting to `production`. |
| **Google Provider v5/v6 `deletion_protection` Trap** | `google_container_cluster` defaults `deletion_protection = true`, causing `terraform destroy` to fail during sandbox teardowns. | Parameterized via `var.deletion_protection` (default `false` for labs/sandboxes; set `true` in production). |
| **Default Compute SA vs. Cloud Build SA Changes** | Newer GCP projects execute Cloud Build using the Compute Engine default SA (`-compute@`) or require user-managed SAs instead of the legacy `@cloudbuild` SA. | `modules/iam_secrets` provisions a dedicated least-privilege `cb-gitops-runner` SA (with `artifactregistry.writer`, `container.developer`, `logging.logWriter`) while optionally preserving lab parity bindings (`grant_default_sa_bindings = true`). |
| **API Enablement & IAM Eventual Consistency** | Creating Artifact Registry, GKE, or Cloud Build triggers immediately after enabling APIs can intermittently fail with `403` errors. | Explicit `depends_on = [module.apis]` chains and `disable_on_destroy = false` prevent race conditions and accidental project breakage during teardown. |

---

## Usage & Reference

### Prerequisites

* [Terraform](https://developer.hashicorp.com/terraform/downloads) `>= 1.5.0`
* [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) + `kubectl` + `gke-gcloud-auth-plugin`
* Authenticated GCP sandbox project with billing enabled:
  ```bash
  gcloud auth application-default login
  gcloud config set project your-sandbox-gcp-project-id
  ```

### 1. Declarative Infrastructure Deployment (Terraform)

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set your sandbox project_id

terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### 2. Non-Declarative Runtime Steps (SSH Key Upload, CI/CD & Rollback)

Because uploading secret payloads, committing application code, and verifying live HTTP endpoints are runtime operational workflows (not infrastructure state), they are cleanly separated from Terraform:

```bash
# 1. Generate deploy SSH key, upload secret payload out-of-band, and run smoke build
PROJECT_ID="your-sandbox-gcp-project-id" REGION="us-east1" ./scripts/run_e2e_pipeline.sh

# 2. Submit CI build manually (when not using automated 2nd-gen triggers)
cd pipelines/app-repo
gcloud builds submit \
  --config=cloudbuild.yaml \
  --substitutions=_REGION=us-east1,_SHORT_SHA=v1.0,_COMMIT_SHA=v1.0,_ENV_REPO_URL=git@github.com:your-org/hello-cloudbuild-env.git .

# 3. Submit CD build manually to deploy and promote manifest
cd ../env-repo
gcloud builds submit \
  --config=cloudbuild.yaml \
  --substitutions=_REGION=us-east1,_CLUSTER_NAME=hello-cloudbuild,_COMMIT_SHA=v1.0,_ENV_REPO_URL=git@github.com:your-org/hello-cloudbuild-env.git .

# 4. Verify live LoadBalancer endpoint
EXTERNAL_IP="$(kubectl get svc hello-cloudbuild -o jsonpath='{.status.loadBalancer.ingress[0].ip}')"
curl "http://${EXTERNAL_IP}/"
```

**Testing Rollback:** In the Google Cloud Console, open **Cloud Build > History**, select the previous known-good CD build, and click **Rebuild**. GKE reverts to the older immutable `:SHORT_SHA` image and the `production` branch records the rolled-back manifest.

### 3. Teardown

```bash
# Ensure LoadBalancer resources created by Kubernetes are cleaned up before destroying GKE
kubectl delete -f pipelines/env-repo/kubernetes.yaml --ignore-not-found

# Destroy Terraform-managed infrastructure
terraform destroy
```

---

### Terraform Inputs (`variables.tf`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `project_id` | `string` | *(required)* | Target Google Cloud project ID |
| `region` | `string` | `"us-east1"` | Primary GCP region for GKE, Artifact Registry, and Cloud Build |
| `app_name` | `string` | `"hello-cloudbuild"` | Logical application and container image name |
| `artifact_registry_repo_id` | `string` | `"my-repository"` | Artifact Registry Docker repository ID |
| `image_keep_count` | `number` | `10` | Most recent image versions retained by cleanup policy |
| `cluster_name` | `string` | `"hello-cloudbuild"` | Regional GKE cluster name |
| `node_count_per_zone` | `number` | `1` | Worker nodes per zone (3 total across 3 regional zones) |
| `node_machine_type` | `string` | `"e2-medium"` | Compute Engine machine type for GKE nodes |
| `node_disk_size_gb` | `number` | `50` | Boot disk size (GB) per GKE node |
| `release_channel` | `string` | `"REGULAR"` | GKE release channel (`RAPID`, `REGULAR`, `STABLE`) |
| `deletion_protection` | `bool` | `false` | GKE cluster deletion protection (`true` recommended for prod) |
| `ssh_secret_id` | `string` | `"ssh_key_secret"` | Secret Manager secret ID for Git deploy SSH private key |
| `grant_default_sa_bindings` | `bool` | `true` | Also bind lab-compatible roles on default Compute/Cloud Build SAs |
| `enable_cloudbuild_triggers` | `bool` | `false` | Provision declarative 2nd-gen Cloud Build CI/CD triggers |
| `app_repository_resource_id` | `string` | `""` | 2nd-gen Cloud Build repository resource ID for `app` repo |
| `env_repository_resource_id` | `string` | `""` | 2nd-gen Cloud Build repository resource ID for `env` repo |
| `env_repo_ssh_url` | `string` | `"git@github.com:your-org/hello-cloudbuild-env.git"` | SSH remote URL for `hello-cloudbuild-env` |
| `labels` | `map(string)` | `{managed_by="terraform", ...}` | Common GCP labels applied across resources |

### Terraform Outputs (`outputs.tf`)

| Name | Sensitive | Description |
| :--- | :---: | :--- |
| `enabled_apis` | No | Sorted list of enabled GCP APIs |
| `artifact_registry_url` | No | Regional Docker push/pull URL (`<region>-docker.pkg.dev/<project>/<repo>`) |
| `gke_cluster_name` | No | Provisioned GKE cluster name |
| `gke_cluster_endpoint` | Yes | GKE control plane IP endpoint |
| `gke_get_credentials_command` | No | Ready-to-run `gcloud container clusters get-credentials` command |
| `ssh_secret_id` | No | Full Secret Manager resource ID for `ssh_key_secret` |
| `cloudbuild_runner_sa_email` | No | Dedicated least-privilege Cloud Build runner SA email |
| `cloudbuild_trigger_ids` | No | Map of created CI/CD trigger IDs (when triggers are enabled) |

---

## Security & Public GitHub Hygiene Checklist

* Never commit `terraform.tfvars`, `*.tfstate*`, SSH private keys (`id_rsa`), or GCP service account JSON keys (all excluded via `.gitignore`).
* Rotate or delete any temporary lab SSH keys and destroy sandbox GKE clusters immediately after testing to avoid idle Compute Engine and LoadBalancer charges.
* Before publishing, verify zero real GCP project IDs, project numbers, or IP addresses appear in `git diff`.
