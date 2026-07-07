# Pipeline

Jenkins and GitHub Actions run the same release lifecycle. The syntax is different, but both call the scripts in `scripts/` for tests, scans, artifact publishing, and Helm deployment.

| Stage | Purpose |
| --- | --- |
| Checkout | Pull the source from GitHub. |
| Unit tests | Run the fast test suite. |
| Integration tests | Run service-level tests before build. |
| SonarQube | Run static analysis and enforce the quality gate. |
| Dependency Check | Scan dependency manifests for known CVEs. |
| Trivy filesystem scan | Scan the repository and IaC files. |
| Docker build | Build the runtime image. |
| Trivy image scan | Scan OS packages and application dependencies inside the image. |
| ECR push | Publish the approved image. |
| Helm package | Lint and package the chart. |
| Artifactory publish | Archive reports and chart packages when configured. |
| Approval | Pause before production deploy. |
| Helm deploy | Deploy to EKS with the selected strategy. |
| Notify | Send Slack and email status. |

## Quality Gates

The pipeline fails on:

- Unit or integration test failure.
- SonarQube quality gate failure.
- OWASP Dependency Check finds a dependency above `DEPENDENCY_CHECK_FAIL_CVSS`, default `7`.
- Trivy finds `HIGH` or `CRITICAL` vulnerabilities, default `TRIVY_SEVERITY=CRITICAL,HIGH`.
- Helm upgrade failure or rollout timeout.

Adjust thresholds through CI environment variables, but avoid lowering them globally. If a team needs an exception, it should be temporary and visible in the pipeline configuration.
