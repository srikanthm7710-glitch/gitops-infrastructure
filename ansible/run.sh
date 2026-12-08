#!/usr/bin/env bash
# Run a playbook from WSL Ubuntu. Examples:
#   ./run.sh                     # everything: tools, add-ons, secrets, Argo CD app
#   ./run.sh 00-tools.yml        # just install kubectl/helm/kubeseal/aws
#   ./run.sh teardown.yml        # remove load balancer + disks before `terraform destroy`
#   ./run.sh site.yml -e target=kind   # use the local kind test cluster instead of EKS
set -euo pipefail
cd "$(dirname "$0")"

export PATH="$HOME/.local/bin:$PATH"

# Use the AWS login already set up on Windows (aws configure), so it is not needed twice.
WIN_HOME="$(wslpath "$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')")"
export AWS_SHARED_CREDENTIALS_FILE="$WIN_HOME/.aws/credentials"
export AWS_CONFIG_FILE="$WIN_HOME/.aws/config"

# The repo lives on the Windows drive, which Ansible treats as "world writable" and would
# otherwise ignore ansible.cfg there; pointing at it explicitly fixes that.
export ANSIBLE_CONFIG="$PWD/ansible.cfg"

playbook="${1:-site.yml}"
shift || true
exec ansible-playbook "playbooks/$playbook" "$@"
