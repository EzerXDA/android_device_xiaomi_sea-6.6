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

# Early-boot / recovery modules for vendor_ramdisk (MT6781 + sea display/touch/charger)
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

: > "${DEST_DIR}/vendor_ramdisk/modules.load"
: > "${DEST_DIR}/vendor_ramdisk/modules.load.recovery"
: > "${DEST_DIR}/vendor_dlkm/modules.load"
: > "${DEST_DIR}/system_dlkm/modules.load"

for ko in "${DIST_DIR}"/*.ko; do
    [ -e "$ko" ] || continue
    base="$(basename "$ko")"
    is_ramdisk=0
    for r in "${RAMDISK_MODULES[@]}"; do
        if [ "$base" = "$r" ]; then
            is_ramdisk=1
            break
        fi
    done

    if [ "$is_ramdisk" -eq 1 ]; then
        cp -a "$ko" "${DEST_DIR}/vendor_ramdisk/${base}"
        echo "${base}" >> "${DEST_DIR}/vendor_ramdisk/modules.load"
        echo "${base}" >> "${DEST_DIR}/vendor_ramdisk/modules.load.recovery"
    else
        cp -a "$ko" "${DEST_DIR}/vendor_dlkm/${base}"
        echo "${base}" >> "${DEST_DIR}/vendor_dlkm/modules.load"
    fi
done

echo "Staged sea 6.6 OSS kernel + dtb + dtbo + modules into ${DEST_DIR}"
