#!/usr/bin/env bash
# Generate the dedicated SSH key Hauru uses to reach the rig as `lab`.
#
#   make keys
#
# The private key stays in secrets/ (git-ignored). Only the public key is
# injected into the diskless image, and only at build time.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

require_cmd ssh-keygen

KEY="${REPO_ROOT}/secrets/id_ed25519_rig"
PUB="${KEY}.pub"
AUTHORIZED="${REPO_ROOT}/image/keys/authorized_keys"

install -d -m 0700 "${REPO_ROOT}/secrets"
install -d -m 0755 "${REPO_ROOT}/image/keys"

if [ ! -f "${KEY}" ]; then
    info "generating ${KEY#"${REPO_ROOT}/"}"
    ssh-keygen -q -t ed25519 -N '' -C "${LAB_USER}@${RIG_NAME} (equipment-rig)" -f "${KEY}"
else
    ok "key already exists: ${KEY#"${REPO_ROOT}/"}"
fi

chmod 0600 "${KEY}"
chmod 0644 "${PUB}"
install -m 0644 "${PUB}" "${AUTHORIZED}"

info "public key installed in image/keys/authorized_keys"
ssh-keygen -lf "${PUB}" | sed 's/^/    /'
