#!/usr/bin/env bash
set -Eeuo pipefail

SLOT="${1:?Target slot is required: blue or green}"
ENVIRONMENT="${2:?Environment is required}"
NAMESPACE="${3:?Namespace is required}"
RELEASE="${4:?Release is required}"

if [ "${SLOT}" != "blue" ] && [ "${SLOT}" != "green" ]; then
  echo "Slot must be blue or green."
  exit 2
fi

HELM_CHART="${HELM_CHART:-helm/enterprise-app}"

helm upgrade "${RELEASE}" "${HELM_CHART}" \
  --namespace "${NAMESPACE}" \
  --reuse-values \
  --values "${HELM_CHART}/environments/${ENVIRONMENT}.yaml" \
  --set deployment.strategy=bluegreen \
  --set blueGreen.activeSlot="${SLOT}" \
  --wait \
  --timeout "${HELM_TIMEOUT:-10m}"

kubectl get service "${RELEASE}" -n "${NAMESPACE}" -o wide
