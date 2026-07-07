#!/usr/bin/env python3
import argparse
import os
import smtplib
import ssl
from email.message import EmailMessage


def parse_args():
    parser = argparse.ArgumentParser(description="Send CI/CD email notification.")
    parser.add_argument("--subject", required=True)
    parser.add_argument("--body", required=True)
    return parser.parse_args()


def main():
    args = parse_args()

    host = os.environ["SMTP_HOST"]
    port = int(os.environ.get("SMTP_PORT", "587"))
    username = os.environ.get("SMTP_USERNAME")
    password = os.environ.get("SMTP_PASSWORD")
    sender = os.environ.get("SMTP_FROM", username or "cicd@example.com")
    recipients = [item.strip() for item in os.environ["SMTP_TO"].split(",") if item.strip()]

    message = EmailMessage()
    message["Subject"] = args.subject
    message["From"] = sender
    message["To"] = ", ".join(recipients)
    message.set_content(args.body)

    context = ssl.create_default_context()
    with smtplib.SMTP(host, port, timeout=30) as server:
        server.starttls(context=context)
        if username and password:
            server.login(username, password)
        server.send_message(message)


if __name__ == "__main__":
    main()
