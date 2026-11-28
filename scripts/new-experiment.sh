#!/usr/bin/env bash
# Scaffold a new FPGA experiment from experiments/template.
#
#   make new NAME=my-experiment
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

NAME="${1:-}"
[ -n "${NAME}" ] || die "usage: new-experiment.sh <name>"
[[ "${NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "name must be lowercase kebab-case: ${NAME}"

DEST="${REPO_ROOT}/experiments/${NAME}"
[ ! -e "${DEST}" ] || die "already exists: ${DEST#"${REPO_ROOT}/"}"

cp -r "${REPO_ROOT}/experiments/template" "${DEST}"
grep -rl '@PROJECT@' "${DEST}" | while read -r file; do
    sed -i "s/@PROJECT@/${NAME}/g" "${file}"
done

info "created experiments/${NAME}"
printf '    edit   experiments/%s/rtl/top.v\n' "${NAME}"
printf '    build  cd experiments/%s && make sim synth pnr\n' "${NAME}"
printf '    run    on the rig: rsync to %s@%s:/var/lib/rig/work/\n' "${LAB_USER}" "${RIG_IP}"
