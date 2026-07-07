#!/usr/bin/env bash
set -Eeuo pipefail

: "${SLACK_WEBHOOK_URL:?SLACK_WEBHOOK_URL is required}"

STATUS="${1:-completed}"
MESSAGE="${2:-Enterprise CI/CD pipeline completed.}"

PAYLOAD="$(python - "$STATUS" "$MESSAGE" <<'PY'
import json
import sys

status = sys.argv[1]
message = sys.argv[2]
color = {
    "success": "#2eb886",
    "completed": "#439fe0",
    "failure": "#d00000",
    "cancelled": "#808080",
}.get(status, "#439fe0")

print(json.dumps({
    "attachments": [{
        "color": color,
        "title": f"Enterprise CI/CD {status}",
        "text": message
    }]
}))
PY
)"

curl --fail --silent --show-error \
  -X POST \
  -H 'Content-type: application/json' \
  --data "${PAYLOAD}" \
  "${SLACK_WEBHOOK_URL}"
