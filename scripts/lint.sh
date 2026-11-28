#!/usr/bin/env bash
# Lint shell, YAML and Ansible content.
#
# Uses local tools when installed, otherwise falls back to Docker images so
# `make lint` works on a bare Hauru. ansible-lint is only run when present
# (CI installs it); ansible syntax is still checked via --syntax-check when
# ansible-playbook exists.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

FAIL=0
have() { command -v "$1" >/dev/null 2>&1; }
section() { printf '\n%s%s%s\n' "${C_INFO}" "$*" "${C_OFF}"; }

mapfile -t SHELL_FILES < <(find "${REPO_ROOT}/scripts" -name '*.sh' -type f | sort)
SHELL_FILES+=("${REPO_ROOT}/power/hook.example.sh")

section "bash -n"
for file in "${SHELL_FILES[@]}"; do
    bash -n "${file}" || FAIL=1
done
ok "syntax checked ${#SHELL_FILES[@]} scripts"

section "shellcheck"
if have shellcheck; then
    shellcheck --version | head -2 | sed 's/^/    /'
    shellcheck -x "${SHELL_FILES[@]}" || FAIL=1
elif have docker; then
    docker run --rm -v "${REPO_ROOT}:/mnt:ro,z" -w /mnt koalaman/shellcheck:stable \
        scripts/*.sh scripts/lib/*.sh power/hook.example.sh || FAIL=1
else
    warn "shellcheck not installed and docker unavailable; skipped"
fi

section "yamllint"
YAML_FILES=()
while IFS= read -r file; do YAML_FILES+=("${file}"); done < <(
    find "${REPO_ROOT}/ansible" "${REPO_ROOT}/.github" -type f \( -name '*.yml' -o -name '*.yaml' \) | sort
)
if [ ${#YAML_FILES[@]} -gt 0 ]; then
    if have yamllint; then
        yamllint -c "${REPO_ROOT}/.yamllint" "${YAML_FILES[@]}" || FAIL=1
    elif have docker; then
        docker run --rm -v "${REPO_ROOT}:/mnt:ro,z" -w /mnt pipelinecomponents/yamllint:latest \
            -c .yamllint ansible .github || FAIL=1
    else
        warn "yamllint not installed and docker unavailable; skipped"
    fi
fi

section "ansible"
if [ -f "${REPO_ROOT}/build/ansible/hosts.yml" ]; then
    if have ansible-lint; then
        (cd "${REPO_ROOT}" && ansible-lint ansible/) || FAIL=1
    else
        warn "ansible-lint not installed (CI enforces it)"
    fi
    if have ansible-playbook; then
        (cd "${REPO_ROOT}" && ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook \
            --syntax-check -i build/ansible/hosts.yml ansible/playbooks/site.yml) || FAIL=1
    else
        warn "ansible-playbook not installed (CI runs --syntax-check)"
    fi
else
    warn "build/ansible/hosts.yml missing; run 'make render' first"
fi

printf '\n'
if [ "${FAIL}" -ne 0 ]; then
    die "lint failed"
fi
ok "lint clean"
