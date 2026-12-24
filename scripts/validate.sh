#!/usr/bin/env bash
set -euo pipefail

echo "[1/4] Checking shell script syntax..."
bash -n scripts/autofix.sh
echo "  [OK] Shell syntax valid."

echo "[2/4] Validating Prometheus config with promtool..."
if docker info > /dev/null 2>&1; then
  docker run --rm \
    -v "$PWD/prometheus:/etc/prometheus:ro" \
    --entrypoint promtool \
    prom/prometheus:latest \
    check config /etc/prometheus/prometheus.yml
  echo "  [OK] Prometheus config & alert rules valid."
else
  echo "  [WARN] Docker not running; skipped promtool check."
fi

echo "[3/4] Checking Kustomize overlays (if populated)..."
for env in dev qa perf uat pre-prod prod; do
  if [[ -s "k8s/overlays/${env}/kustomization.yaml" ]]; then
    kubectl kustomize "k8s/overlays/${env}" > /dev/null
    echo "  [OK] k8s/overlays/${env}"
  else
    echo "  [SKIP] k8s/overlays/${env} is empty (populate in Generation 3)"
  fi
done

echo "[4/4] Validating docker-compose.yml..."
docker compose config > /dev/null && echo "  [OK] docker-compose.yml syntax valid."
