# Managed by equipment-rig.
# Vendor FPGA toolchains (Vivado, Quartus, Gowin EDA, ...) are installed on the
# persistent NFS state mount, not baked into this image.
for _rig_dir in /var/lib/rig/tools/bin /var/lib/rig/tools/*/bin; do
    [ -d "${_rig_dir}" ] && PATH="${_rig_dir}:${PATH}"
done
unset _rig_dir
export PATH
