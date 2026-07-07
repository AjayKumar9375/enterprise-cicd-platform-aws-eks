#!/usr/bin/env bash
set -Eeuo pipefail

WEIGHT="${1:?Canary weight percentage is required}"
ENVIRONMENT="${2:?Environment is required}"
NAMESPACE="${3:?Namespace is required}"
RELEASE="${4:?Release is required}"

if [ "${WEIGHT}" -lt 0 ] || [ "${WEIGHT}" -gt 100 ]; then
  echo "Canary weight must be between 0 and 100."
  exit 2
fi

HELM_CHART="${HELM_CHART:-helm/enterprise-app}"

helm upgrade "${RELEASE}" "${HELM_CHART}" \
  --namespace "${NAMESPACE}" \
  --reuse-values \
  --values "${HELM_CHART}/environments/${ENVIRONMENT}.yaml" \
  --set deployment.strategy=canary \
  --set canary.enabled=true \
  --set canary.weight="${WEIGHT}" \
  --wait \
  --timeout "${HELM_TIMEOUT:-10m}"

kubectl get ingress,service,deploy -n "${NAMESPACE}" -l "app.kubernetes.io/instance=${RELEASE}"
