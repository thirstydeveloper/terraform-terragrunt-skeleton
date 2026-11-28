#!/usr/bin/env bash
# Runs once when the codespace (dev container) is created.
set -euo pipefail

devcontainer_dir="$(cd "$(dirname "$0")" && pwd)"
cd "${devcontainer_dir}/.."

# Install mise and activate it in interactive shells
curl -fsSL https://mise.run | sh
export PATH="${HOME}/.local/bin:${PATH}"
grep -q 'mise activate' ~/.bashrc 2>/dev/null \
  || echo 'eval "$(~/.local/bin/mise activate bash)"' >> ~/.bashrc
grep -q 'mise activate' ~/.zshrc 2>/dev/null \
  || echo 'eval "$(~/.local/bin/mise activate zsh)"' >> ~/.zshrc

# Install the tools pinned in mise.toml and the pre-commit hooks
mise trust
mise install
mise exec -- pre-commit install --install-hooks

# The Makefile uses the tf-admin-account profile. Source its credentials from
# the AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY Codespaces secrets at call
# time, so the keys are never written to disk.
mkdir -p ~/.aws
if ! grep -q '\[profile tf-admin-account\]' ~/.aws/config 2>/dev/null; then
  cat >> ~/.aws/config <<EOF
[profile tf-admin-account]
region = us-east-1
credential_process = ${devcontainer_dir}/aws-credential-process.sh
EOF
fi
