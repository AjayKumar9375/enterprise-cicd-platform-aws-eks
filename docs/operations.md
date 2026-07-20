# Operations Runbook

This page covers the day-two pieces of the pipeline: rollback, security checks, notifications, and monitoring. The commands use the default release name and namespace from the chart.

## Rollback

Deployments run through Helm with `--atomic`, `--wait`, and a 10 minute timeout. A failed upgrade should roll back by itself.

```bash
helm history enterprise-app -n enterprise-app
helm rollback enterprise-app <revision> -n enterprise-app --wait --timeout 10m
```

After a rollback, check the workload instead of trusting the Helm command alone:

```bash
kubectl rollout status deployment/enterprise-app -n enterprise-app
kubectl get pods -n enterprise-app -l app.kubernetes.io/instance=enterprise-app
```

For blue/green releases, switching traffic back to the previous slot is usually faster than a full Helm rollback:

```bash
bash scripts/promote-blue-green.sh blue prod enterprise-app enterprise-app
```

## Security Checks

The pipeline scans before pushing an image to ECR. That keeps obviously bad build candidates out of the registry.

- SonarQube runs after tests and blocks the build when the quality gate fails.
- Trivy scans both the repository and the final image.
- OWASP Dependency Check fails on CVSS 7 or higher by default.
- The Kubernetes workload runs as non-root, drops Linux capabilities, and uses a read-only root filesystem.

Common thresholds:

```bash
TRIVY_SEVERITY=CRITICAL,HIGH
TRIVY_EXIT_CODE=1
DEPENDENCY_CHECK_FAIL_CVSS=7
```

Reports stay in CI artifacts. When Artifactory is configured, reports and packaged charts are uploaded under:

```text
<ARTIFACTORY_URL>/<ARTIFACTORY_REPOSITORY>/<BUILD_ID>/
```

## Notifications

GitHub Actions posts Slack messages through `scripts/send-slack.sh` with `SLACK_WEBHOOK_URL`. Jenkins uses the Slack plugin and the `SLACK_CHANNEL` value in `Jenkinsfile`.

Email notifications use SMTP in GitHub Actions and the Email Extension plugin in Jenkins. Keep these messages short: release status, environment, strategy, image tag, and the CI run link are enough.

## Monitoring

The Grafana dashboard in `monitoring/grafana/cicd-platform-dashboard.json` expects:

- kube-state-metrics
- kubelet or cAdvisor container metrics
- the app `/metrics` endpoint

If the cluster uses Prometheus Operator, apply the alert rules:

```bash
kubectl apply -f monitoring/prometheus/prometheus-rules.yaml
```

The included alerts cover application health, container restarts, and stalled rollouts.

Enable the chart `ServiceMonitor` when the cluster supports it:

```bash
helm upgrade --install enterprise-app helm/enterprise-app \
  --namespace enterprise-app \
  --create-namespace \
  --set serviceMonitor.enabled=true
```
