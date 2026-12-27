#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Stage Linux 6.6 MGKI OSS build artifacts into device/xiaomi/sea-prebuilt
# Usage: ./scripts/stage_sea_6.6_kernel.sh <path-to-out/mgk_64_k66/dist> [dest-dir]

set -e

DIST_DIR="${1:?Usage: $0 <path-to-out/mgk_64_k66/dist> [dest-dir]}"
DEST_DIR="${2:-device/xiaomi/sea-prebuilt}"

if [ ! -f "${DIST_DIR}/Image.gz" ]; then
    echo "error: Image.gz not found in ${DIST_DIR}" >&2
    exit 1
fi

mkdir -p "${DEST_DIR}/vendor_ramdisk" "${DEST_DIR}/vendor_dlkm" "${DEST_DIR}/system_dlkm"
rm -f "${DEST_DIR}/vendor_ramdisk/"*.ko "${DEST_DIR}/vendor_dlkm/"*.ko "${DEST_DIR}/system_dlkm/"*.ko

cp -av "${DIST_DIR}/Image.gz" "${DEST_DIR}/kernel"
[ -f "${DIST_DIR}/mt6781.dtb" ] && cp -av "${DIST_DIR}/mt6781.dtb" "${DEST_DIR}/dtb.img"
[ -f "${DIST_DIR}/dtbo.img" ] && cp -av "${DIST_DIR}/dtbo.img" "${DEST_DIR}/dtbo.img"

# Early-boot / recovery modules for vendor_ramdisk (ordered by dependency)
RAMDISK_MODULES=(
    "pinctrl-mt6781.ko"
    "clk-mt6781.ko"
    "clk-mt6781-pg.ko"
    "mtk-scpsys-mt6781.ko"
    "mtk-scpsys-bringup.ko"
    "cmdq-platform-mt6781.ko"
    "mmqos-mt6781.ko"
    "device-apc-mt6781.ko"
    "mediatek-drm.ko"
    "panel-sea-k7sr-38-0c-0a-fhdp-vdo.ko"
    "focaltech_touch.ko"
    "bq2589x_charger.ko"
)

# Priority order inside vendor_dlkm (GPU Mali r49p1 + Audio MT6781 + Charging + Connectivity)
DLKM_PRIORITY_MODULES=(
    "mtk_gpufreq_mt6781.ko"
    "mali_mgm_mt6781_r49.ko"
    "mali_prot_alloc_mt6781_r49.ko"
    "mali_kbase_mt6781_r49.ko"
    "snd-soc-mt6366.ko"
    "snd-soc-mt6781-afe.ko"
    "snd-soc-aw87xxx.ko"
    "mt6781-mt6366.ko"
    "bq2597x_charger.ko"
    "fpc_fingerprint.ko"
    "gf_tee.ko"
    "mtk_irtx_pwm.ko"
    "wlan_drv_gen4m_6781.ko"
)

: > "${DEST_DIR}/vendor_ramdisk/modules.load"
: > "${DEST_DIR}/vendor_ramdisk/modules.load.recovery"
: > "${DEST_DIR}/vendor_dlkm/modules.load"
: > "${DEST_DIR}/system_dlkm/modules.load"

# 1. Stage ordered vendor_ramdisk modules
for r in "${RAMDISK_MODULES[@]}"; do
    if [ -f "${DIST_DIR}/${r}" ]; then
        cp -a "${DIST_DIR}/${r}" "${DEST_DIR}/vendor_ramdisk/${r}"
        echo "${r}" >> "${DEST_DIR}/vendor_ramdisk/modules.load"
        echo "${r}" >> "${DEST_DIR}/vendor_ramdisk/modules.load.recovery"
    fi
done

# 2. Stage priority-ordered vendor_dlkm modules
for p in "${DLKM_PRIORITY_MODULES[@]}"; do
    if [ -f "${DIST_DIR}/${p}" ]; then
        cp -a "${DIST_DIR}/${p}" "${DEST_DIR}/vendor_dlkm/${p}"
        echo "${p}" >> "${DEST_DIR}/vendor_dlkm/modules.load"
    fi
done

# 3. Stage all remaining .ko into vendor_dlkm
for ko in "${DIST_DIR}"/*.ko; do
    [ -e "$ko" ] || continue
    base="$(basename "$ko")"
    if [ -f "${DEST_DIR}/vendor_ramdisk/${base}" ] || [ -f "${DEST_DIR}/vendor_dlkm/${base}" ]; then
        continue
    fi
    cp -a "$ko" "${DEST_DIR}/vendor_dlkm/${base}"
    echo "${base}" >> "${DEST_DIR}/vendor_dlkm/modules.load"
done

echo "Staged sea 6.6 OSS kernel + dtb + dtbo + dependency-ordered modules into ${DEST_DIR}"
