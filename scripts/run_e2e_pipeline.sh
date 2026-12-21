#!/usr/bin/env bash
# Non-declarative operational steps separated from Terraform IaC lifecycle:
#   1. Generate an SSH deploy keypair & upload private key version to Secret Manager
#   2. Submit an initial container build to Artifact Registry
#   3. Fetch GKE cluster credentials and inspect LoadBalancer Service status
#
# Usage:
#   PROJECT_ID="your-sandbox-gcp-project-id" REGION="us-east1" ./scripts/run_e2e_pipeline.sh

set -euo pipefail

PROJECT_ID="${PROJECT_ID:?Set PROJECT_ID (e.g., your-sandbox-gcp-project-id)}"
REGION="${REGION:-us-east1}"
AR_REPO="${AR_REPO:-my-repository}"
CLUSTER_NAME="${CLUSTER_NAME:-hello-cloudbuild}"
SSH_SECRET_ID="${SSH_SECRET_ID:-ssh_key_secret}"
WORK_DIR="${WORK_DIR:-$(mktemp -d)}"

trap 'rm -rf "$WORK_DIR"' EXIT

echo "[1/4] Generating ephemeral 4096-bit RSA deploy key in $WORK_DIR ..."
ssh-keygen -t rsa -b 4096 -N '' -f "$WORK_DIR/id_rsa" -C "cloudbuild-gitops@${PROJECT_ID}" >/dev/null

echo "[2/4] Uploading private key payload as a new Secret Manager version (out-of-band from Terraform state)..."
gcloud secrets versions add "$SSH_SECRET_ID" \
  --project="$PROJECT_ID" \
  --data-file="$WORK_DIR/id_rsa"

echo "[INFO] Add this public deploy key with write access to your hello-cloudbuild-env Git repository:"
cat "$WORK_DIR/id_rsa.pub"
echo ""

echo "[3/4] Running standalone container smoke build with Cloud Build..."
COMMIT_TAG="v1.0"
gcloud builds submit \
  --project="$PROJECT_ID" \
  --region="$REGION" \
  --tag="${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/hello-cloudbuild:${COMMIT_TAG}" \
  pipelines/app-repo

echo "[4/4] Fetching GKE credentials and checking Service external endpoint..."
gcloud container clusters get-credentials "$CLUSTER_NAME" \
  --region="$REGION" \
  --project="$PROJECT_ID"

kubectl get deployment,service -l app=hello-cloudbuild
echo ""
echo "Rollback Reminder: To roll back to any prior release, re-run the previous known-good CD build"
echo "in Cloud Build History ('Rebuild') so GKE reverts and the production branch stays synchronized."
