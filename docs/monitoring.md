# Monitoring

The monitoring assets are a starting point, not a full observability stack. They assume Prometheus is already scraping Kubernetes metrics and the app's `/metrics` endpoint.

## Grafana Dashboard

Import this dashboard:

```text
monitoring/grafana/cicd-platform-dashboard.json
```

The dashboard uses metrics from:

- kube-state-metrics
- cAdvisor or kubelet container metrics
- The application `/metrics` endpoint

Set dashboard variables:

- `namespace`: Kubernetes namespace, default `enterprise-app`.
- `release`: Helm release, default `enterprise-app`.

## Alerts

Apply the alert rules when the cluster uses Prometheus Operator:

```bash
kubectl apply -f monitoring/prometheus/prometheus-rules.yaml
```

The included alerts cover:

- Application down.
- Excessive pod restarts.
- Stalled rollout.

## Helm ServiceMonitor

If your cluster uses Prometheus Operator, enable scraping through Helm:

```bash
helm upgrade --install enterprise-app helm/enterprise-app \
  --namespace enterprise-app \
  --create-namespace \
  --set serviceMonitor.enabled=true
```
