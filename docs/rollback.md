# Rollback

Rollback is handled through Helm revisions. The pipeline does not rebuild an old commit during rollback; it returns the release to a known previous revision.

Deployments use:

```bash
helm upgrade --install --atomic --wait --timeout 10m
```

`--atomic` rolls back a failed upgrade automatically. The deployment script also records the previous revision and calls `helm rollback` when `AUTO_ROLLBACK=true`.

## Manual Rollback

List revisions:

```bash
helm history enterprise-app -n enterprise-app
```

Rollback:

```bash
helm rollback enterprise-app <revision> -n enterprise-app --wait --timeout 10m
```

Check the workload after rollback:

```bash
kubectl rollout status deployment/enterprise-app -n enterprise-app
kubectl get pods -n enterprise-app -l app.kubernetes.io/instance=enterprise-app
```

For blue/green releases, rollback can be as simple as switching the service back to the previous slot:

```bash
bash scripts/promote-blue-green.sh blue prod enterprise-app enterprise-app
```
