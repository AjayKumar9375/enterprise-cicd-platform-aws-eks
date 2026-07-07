# Deployment Strategies

The chart supports three deployment styles. Pick one per release based on risk and how much traffic control the service needs.

## Rolling

Rolling is the normal path for low-risk services. It updates one Kubernetes Deployment and uses `maxUnavailable: 0` so capacity is preserved during rollout.

```bash
bash scripts/deploy-helm.sh rolling \
  111122223333.dkr.ecr.us-east-1.amazonaws.com/enterprise-app:abc123 \
  dev \
  enterprise-app \
  enterprise-app
```

## Blue/Green

Blue/green is better when a release needs a full environment switch with a quick fallback. The chart creates two Deployments:

- `enterprise-app-blue`
- `enterprise-app-green`

The primary service selects the active slot through the `slot` label. The deploy script sends the new image to the inactive slot and then points the service at it.

Deploy:

```bash
bash scripts/deploy-helm.sh bluegreen \
  111122223333.dkr.ecr.us-east-1.amazonaws.com/enterprise-app:abc123 \
  staging \
  enterprise-app \
  enterprise-app
```

Promote a slot explicitly:

```bash
bash scripts/promote-blue-green.sh green staging enterprise-app enterprise-app
```

## Canary

Canary is useful when the team wants to expose a small percentage of traffic before full promotion. The chart creates:

- `enterprise-app-stable`
- `enterprise-app-canary`
- `enterprise-app`
- `enterprise-app-canary`

When ingress is enabled, the chart creates a primary ingress and a canary ingress using NGINX canary annotations.

Deploy:

```bash
bash scripts/deploy-helm.sh canary \
  111122223333.dkr.ecr.us-east-1.amazonaws.com/enterprise-app:abc123 \
  prod \
  enterprise-app \
  enterprise-app
```

Increase traffic:

```bash
bash scripts/promote-canary.sh 25 prod enterprise-app enterprise-app
bash scripts/promote-canary.sh 50 prod enterprise-app enterprise-app
bash scripts/promote-canary.sh 100 prod enterprise-app enterprise-app
```

For AWS ALB weighted routing, replace the NGINX canary annotations with ALB weighted target group annotations in `helm/enterprise-app/templates/ingress.yaml`.

## Practical Rule

Use rolling for routine internal changes, canary for user-facing changes where metrics matter, and blue/green when rollback speed is more important than resource cost.
