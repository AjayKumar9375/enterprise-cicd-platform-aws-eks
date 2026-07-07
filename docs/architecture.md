# Architecture

This project keeps the delivery path simple on purpose: source in GitHub, image in ECR, workload in EKS, and Helm as the release record. Jenkins and GitHub Actions are both supported, but they share the same scripts so the important behavior does not drift between CI systems.

## Release Flow

1. The pipeline checks out the repository from GitHub.
2. Unit tests and integration tests run before anything is built.
3. SonarQube checks code quality and blocks the release when the quality gate fails.
4. Dependency Check and Trivy scan the source tree before image build.
5. Docker builds the runtime image.
6. Trivy scans the built image.
7. The image is pushed to ECR.
8. Helm deploys the selected image to EKS.
9. Helm waits for Kubernetes rollout health and rolls back automatically on failure.
10. Slack and email notifications are sent after the run.
11. Reports and chart packages can be archived in Artifactory.

## Design Choices

- Helm is the deployment source of truth. Rollbacks use Helm revisions instead of rebuilding old artifacts.
- ECR is treated as the promotion boundary. The cluster only deploys images that have passed the CI scan stage.
- The chart names resources from the Helm release name, which keeps kubectl and rollback commands predictable.
- Blue/green and canary behavior lives in Helm values and scripts, not in separate one-off manifests.

## Main Files

- `Jenkinsfile`: Jenkins release pipeline with approval gate support.
- `.github/workflows/enterprise-ci-cd.yml`: GitHub Actions pipeline for the same path.
- `Dockerfile`: Runtime image for the service.
- `helm/enterprise-app`: Kubernetes chart for rolling, blue/green, and canary releases.
- `scripts`: Shared pipeline commands.
- `monitoring`: Grafana dashboard and Prometheus alert rules.

## Kubernetes Naming

The chart uses these resource names by default:

- Rolling deployment: `<release>`
- Blue/green deployments: `<release>-blue`, `<release>-green`
- Canary deployments: `<release>-stable`, `<release>-canary`
- Primary service: `<release>`
- Blue/green preview service: `<release>-preview`
- Canary service: `<release>-canary`
