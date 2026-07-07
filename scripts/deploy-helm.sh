#!/usr/bin/env bash
set -Eeuo pipefail

STRATEGY="${1:?Deployment strategy is required: rolling, bluegreen, or canary}"
IMAGE_URI="${2:?Image URI is required}"
ENVIRONMENT="${3:?Environment is required}"
NAMESPACE="${4:?Kubernetes namespace is required}"
RELEASE="${5:?Helm release name is required}"

HELM_CHART="${HELM_CHART:-helm/enterprise-app}"
TIMEOUT="${HELM_TIMEOUT:-10m}"
AUTO_ROLLBACK="${AUTO_ROLLBACK:-true}"

IMAGE_REPOSITORY="${IMAGE_URI%:*}"
IMAGE_TAG="${IMAGE_URI##*:}"
VALUES_FILE="${HELM_CHART}/environments/${ENVIRONMENT}.yaml"

if [ ! -f "${VALUES_FILE}" ]; then
  echo "Missing Helm values file: ${VALUES_FILE}"
  exit 1
fi

case "${STRATEGY}" in
  rolling)
    EXTRA_SET_ARGS=(--set deployment.strategy=rolling)
    ROLLOUT_TARGETS=("deployment/${RELEASE}")
    ;;
  bluegreen)
    CURRENT_SLOT="$(kubectl get service "${RELEASE}" -n "${NAMESPACE}" -o jsonpath='{.spec.selector.slot}' 2>/dev/null || true)"
    if [ "${CURRENT_SLOT}" = "green" ]; then
      TARGET_SLOT="blue"
    else
      TARGET_SLOT="green"
    fi
    EXTRA_SET_ARGS=(--set deployment.strategy=bluegreen --set blueGreen.activeSlot="${TARGET_SLOT}")
    ROLLOUT_TARGETS=("deployment/${RELEASE}-${TARGET_SLOT}")
    ;;
  canary)
    EXTRA_SET_ARGS=(--set deployment.strategy=canary --set canary.enabled=true)
    ROLLOUT_TARGETS=("deployment/${RELEASE}-stable" "deployment/${RELEASE}-canary")
    ;;
  *)
    echo "Unsupported deployment strategy: ${STRATEGY}"
    exit 2
    ;;
esac

PREVIOUS_REVISION="$(helm history "${RELEASE}" -n "${NAMESPACE}" 2>/dev/null | awk 'NR > 1 { revision=$1 } END { print revision }')"

set +e
helm upgrade --install "${RELEASE}" "${HELM_CHART}" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  --values "${VALUES_FILE}" \
  --set image.repository="${IMAGE_REPOSITORY}" \
  --set image.tag="${IMAGE_TAG}" \
  --atomic \
  --wait \
  --timeout "${TIMEOUT}" \
  "${EXTRA_SET_ARGS[@]}"
HELM_STATUS=$?
set -e

if [ "${HELM_STATUS}" -ne 0 ]; then
  echo "Helm deployment failed."
  if [ "${AUTO_ROLLBACK}" = "true" ] && [ -n "${PREVIOUS_REVISION}" ]; then
    echo "Rolling back ${RELEASE} to revision ${PREVIOUS_REVISION}."
    helm rollback "${RELEASE}" "${PREVIOUS_REVISION}" -n "${NAMESPACE}" --wait --timeout "${TIMEOUT}"
  fi
  exit "${HELM_STATUS}"
fi

for target in "${ROLLOUT_TARGETS[@]}"; do
  kubectl rollout status "${target}" -n "${NAMESPACE}" --timeout="${TIMEOUT}"
done

kubectl get pods -n "${NAMESPACE}" -l "app.kubernetes.io/instance=${RELEASE}"
