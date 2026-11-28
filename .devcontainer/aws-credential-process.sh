#!/usr/bin/env bash
# AWS credential_process that serves the AWS_ACCESS_KEY_ID and
# AWS_SECRET_ACCESS_KEY Codespaces secrets to named profiles.
# https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sourcing-external.html
set -euo pipefail

: "${AWS_ACCESS_KEY_ID:?Set the AWS_ACCESS_KEY_ID Codespaces secret}"
: "${AWS_SECRET_ACCESS_KEY:?Set the AWS_SECRET_ACCESS_KEY Codespaces secret}"

session_token=""
if [[ -n "${AWS_SESSION_TOKEN:-}" ]]; then
  session_token=", \"SessionToken\": \"${AWS_SESSION_TOKEN}\""
fi

printf '{"Version": 1, "AccessKeyId": "%s", "SecretAccessKey": "%s"%s}\n' \
  "${AWS_ACCESS_KEY_ID}" "${AWS_SECRET_ACCESS_KEY}" "${session_token}"
