# Notifications

Notifications are intentionally simple. The goal is to tell the team whether the release passed, failed, or stopped for approval without dumping the whole build log into chat.

## Slack

GitHub Actions posts through `scripts/send-slack.sh` using `SLACK_WEBHOOK_URL`.

Jenkins uses the Slack Notification plugin through `slackSend`. Configure:

- Jenkins Slack workspace integration.
- `SLACK_CHANNEL` in the `Jenkinsfile`.

## Email

GitHub Actions uses `scripts/send-email.py` with SMTP secrets:

- `SMTP_HOST`
- `SMTP_PORT`
- `SMTP_USERNAME`
- `SMTP_PASSWORD`
- `SMTP_FROM`
- `SMTP_TO`

Jenkins uses the Email Extension plugin through `emailext`. Update `NOTIFICATION_EMAIL` in the `Jenkinsfile`.

## Message Content

Notifications include:

- Repository or Jenkins job.
- Build number or GitHub run.
- Environment.
- Deployment strategy.
- Image URI.
- Stage result summary.

Keep the channel focused on release status. Detailed test and security output belongs in CI artifacts.
