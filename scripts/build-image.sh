#!/usr/bin/env bash
# Build the diskless root filesystem and export it as a tarball.
#
#   make image
#
# Requires Docker (daemon access is enough; root is not needed here). The
# resulting tar keeps uid/gid 0 and setuid bits, so `make publish` only needs
# root for the actual extraction into /srv/rig.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config
validate_config || true

require_cmd docker
docker info >/dev/null 2>&1 || die "cannot talk to the Docker daemon"

"${REPO_ROOT}/scripts/keys.sh" >/dev/null
[ -s "${REPO_ROOT}/image/keys/authorized_keys" ] \
    || die "image/keys/authorized_keys is empty; run 'make keys'"

BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
GIT_SHA="$(git_sha)"
IMAGE_REF="equipment-rig/rootfs:${IMAGE_NAME}"
OUT_PARENT="${BUILD_DIR}/images"
OUT="${OUT_PARENT}/${IMAGE_NAME}"
TMP="${OUT_PARENT}/.tmp-${IMAGE_NAME}-$$"
CONTAINER="rig-rootfs-export-$$"
BOOT_DIR="${TMP}/boot"

install -d -m 0755 "${OUT_PARENT}"

# A rootfs tar is ~3 GB; refuse to fill the workstation disk.
AVAIL_KB="$(df -Pk "${OUT_PARENT}" | awk 'NR==2 {print $4}')"
if [ "${AVAIL_KB}" -lt $((8 * 1024 * 1024)) ]; then
    die "less than 8 GiB free in ${OUT_PARENT}; refusing to build"
fi

cleanup() {
    docker rm -f "${CONTAINER}" >/dev/null 2>&1 || true
    rm -rf "${TMP}"
}
trap cleanup EXIT

info "building ${IMAGE_REF} from image/Dockerfile"
build_args=(
    --build-arg "DEBIAN_SUITE=${DEBIAN_SUITE}"
    --build-arg "DEBIAN_MIRROR=${DEBIAN_MIRROR}"
    --build-arg "DEBIAN_COMPONENTS=${DEBIAN_COMPONENTS}"
    --build-arg "BUILD_DATE=${BUILD_DATE}"
    --build-arg "GIT_SHA=${GIT_SHA}"
    --build-arg "IMAGE_NAME=${IMAGE_NAME}"
    --build-arg "RIG_NAME=${RIG_NAME}"
    --build-arg "LAB_DOMAIN=${LAB_DOMAIN}"
    --build-arg "LAB_IP=${LAB_IP}"
    --build-arg "LAB_USER=${LAB_USER}"
    --build-arg "LAB_UID=${LAB_UID}"
    --build-arg "LAB_GID=${LAB_GID}"
    --build-arg "TIMEZONE=${TIMEZONE}"
)
if is_true "${NO_CACHE:-0}"; then
    build_args+=(--no-cache)
fi
if is_true "${DOCKER_PULL:-0}"; then
    build_args+=(--pull)
fi

docker build "${build_args[@]}" -f "${REPO_ROOT}/image/Dockerfile" -t "${IMAGE_REF}" "${REPO_ROOT}"

info "exporting root filesystem (this takes a minute)"
install -d -m 0755 "${TMP}"
docker create --name "${CONTAINER}" "${IMAGE_REF}" >/dev/null
docker export "${CONTAINER}" -o "${TMP}/rootfs.tar"

KERNEL_VERSION="$(docker run --rm --entrypoint sh "${IMAGE_REF}" -c 'ls -1 /lib/modules | sort -V | tail -1')"
[ -n "${KERNEL_VERSION}" ] || die "could not determine the kernel version in the image"

install -d -m 0755 "${BOOT_DIR}"
docker cp "${CONTAINER}:/boot/vmlinuz-${KERNEL_VERSION}"     "${BOOT_DIR}/vmlinuz"
docker cp "${CONTAINER}:/boot/initrd.img-${KERNEL_VERSION}"  "${BOOT_DIR}/initrd.img"
chmod 0644 "${BOOT_DIR}/vmlinuz" "${BOOT_DIR}/initrd.img"

info "collecting metadata"
{
    printf 'image=%s\n' "${IMAGE_NAME}"
    printf 'suite=%s\n' "${DEBIAN_SUITE}"
    printf 'mirror=%s\n' "${DEBIAN_MIRROR}"
    printf 'kernel=%s\n' "${KERNEL_VERSION}"
    printf 'build_date=%s\n' "${BUILD_DATE}"
    printf 'git_sha=%s\n' "${GIT_SHA}"
    printf 'rig=%s\n' "${RIG_NAME}"
    printf 'rootfs_tar_bytes=%s\n' "$(stat -c %s "${TMP}/rootfs.tar")"
    printf 'rootfs_tar_sha256=%s\n' "$(sha256sum "${TMP}/rootfs.tar" | awk '{print $1}')"
} > "${TMP}/build-info.txt"

rm -rf "${OUT}"
mv "${TMP}" "${OUT}"
trap - EXIT

ok "image ready: ${OUT#"${REPO_ROOT}/"}"
printf '    kernel   %s\n' "${KERNEL_VERSION}"
printf '    rootfs   %s\n' "$(du -h "${OUT}/rootfs.tar" | cut -f1)"
printf '    boot     vmlinuz + initrd.img\n'
info "next: sudo make publish  (extract into ${IMAGE_ROOT}, refresh TFTP)"
