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

# Full MT6781 6.6 first-stage vendor_ramdisk load order (storage, PMIC, clocks, bus, DRM, panel, touch, charger)
RAMDISK_MODULES=(
    "bootprof.ko"
    "mrdump.ko"
    "memory-amms.ko"
    "aee_aed.ko"
    "monitor_hang.ko"
    "aee_hangdet.ko"
    "log_store.ko"
    "nvmem_mtk-devinfo.ko"
    "mtk-socinfo.ko"
    "mtk_wdt.ko"
    "sec-rng.ko"
    "device-apc-common-legacy.ko"
    "device-apc-mt6781.ko"
    "mtk_dramc.ko"
    "mtk-emi.ko"
    "timer-mediatek.ko"
    "mtk-pmic-keys.ko"
    "mtk-kpd.ko"
    "pinctrl-mtk-v2.ko"
    "pinctrl-mt6781.ko"
    "pinctrl-mtk-common-v2_debug.ko"
    "clk-common.ko"
    "clk-mt6781.ko"
    "clk-chk-mt6781.ko"
    "clkdbg-mt6781.ko"
    "clk-mt6781-pg.ko"
    "mtk-scpsys.ko"
    "mtk-scpsys-mt6781.ko"
    "mtk-scpsys-bringup.ko"
    "clk-fmeter-mt6781.ko"
    "mt6781_dcm.ko"
    "mtk_dcm.ko"
    "clkbuf.ko"
    "i2c-mt65xx.ko"
    "spi-mt65xx.ko"
    "mt635x-auxadc.ko"
    "mt6577_auxadc.ko"
    "cache-parity.ko"
    "mtk-pmic-wrap.ko"
    "mtk-spmi-pmic.ko"
    "mt6397.ko"
    "mt6358-regulator.ko"
    "dvfsrc-opp-mt6781.ko"
    "teeperf.ko"
    "mcDrvModule.ko"
    "isee.ko"
    "mtk-dvfsrc.ko"
    "mtk-dvfsrc-regulator.ko"
    "8250_mtk.ko"
    "emi.ko"
    "emi-mpu.ko"
    "emi-dummy.ko"
    "devmpu.ko"
    "mtk-smi.ko"
    "mtk-smi-dbg.ko"
    "mmprofile.ko"
    "mme.ko"
    "mtk-mmdvfs-ftrace.ko"
    "mtk-mmdebug-vcp-stub.ko"
    "mtk-mmdvfs.ko"
    "mtk-mmdvfs-debug.ko"
    "mtk-icc-core.ko"
    "mmqos-common.ko"
    "mmqos-mt6781.ko"
    "mmqos_wrapper.ko"
    "mtk_iommu.ko"
    "mtk_iommu_util.ko"
    "iommu_secure.ko"
    "iommu_debug.ko"
    "iommu_test.ko"
    "system_heap.ko"
    "mtk-uart-apdma.ko"
    "blocktag.ko"
    "irq-dbg.ko"
    "reset-ti-syscon.ko"
    "rpmb.ko"
    "rpmb-mtk.ko"
    "phy-mtk-ufs.ko"
    "ufs-mediatek-mod.ko"
    "ufs-mediatek-dbg.ko"
    "cqhci.ko"
    "mtk-mmc-dbg.ko"
    "mtk-mmc.ko"
    "mtk-mmc-wp.ko"
    "rtc-mt6397.ko"
    "mtk-cmdq-drv-ext.ko"
    "cmdq-platform-mt6781.ko"
    "mtk-afe-external.ko"
    "phy-generic.ko"
    "phy-mtk-tphy.ko"
    "musb_hdrc.ko"
    "musb_main.ko"
    "usb_meta.ko"
    "mt6370.ko"
    "mt6370-regulator.ko"
    "mt6370-adc.ko"
    "extdev_io_class.ko"
    "rt5133-regulator.ko"
    "mt6370-dbg.ko"
    "pd_dbg_info.ko"
    "tcpc_class.ko"
    "tcpc_rt1711h.ko"
    "adapter_class.ko"
    "charger_class.ko"
    "mtk_charger_algorithm_class.ko"
    "mt6370-charger.ko"
    "bq2589x_charger.ko"
    "mtk_chg_type_det.ko"
    "mtk_pd_adapter.ko"
    "mtk_pep40.ko"
    "mtk_pd_charging.ko"
    "mtk_pep20.ko"
    "mtk_pep.ko"
    "mtk_charger_framework.ko"
    "rt_pd_manager.ko"
    "tcpci_late_sync.ko"
    "extcon-mtk-usb.ko"
    "pmic_lbat_service.ko"
    "pmic_lvsys_notify.ko"
    "mt6358_battery.ko"
    "bq2597x_charger.ko"
    "pd_policy_manager.ko"
    "mtk_battery_manager.ko"
    "cmdq_helper_inf.ko"
    "pwm-mtk-disp.ko"
    "leds-mtk.ko"
    "leds-mtk-disp.ko"
    "leds-mtk-pwm.ko"
    "regulator-vibrator.ko"
    "mtk-mml.ko"
    "mtk_panel_ext.ko"
    "mtk_sync.ko"
    "mtk_disp_notify.ko"
    "zsmalloc.ko"
    "zram.ko"
    "drm_dma_helper.ko"
    "drm_display_helper.ko"
    "panel-sea-k7sr-38-0c-0a-fhdp-vdo.ko"
    "mediatek-drm.ko"
    "aee_rs.ko"
    "focaltech_touch.ko"
    "ft3418_i2c.ko"
    "lct_tp.ko"
    "xiaomi_touch.ko"
)

# Priority order inside vendor_dlkm (GPU Mali r49p1 + Audio MT6781 + Fingerprint + Connectivity)
DLKM_PRIORITY_MODULES=(
    "mtk_gpu_hal.ko"
    "mtk_gpufreq_wrapper_legacy.ko"
    "mtk_gpufreq_mt6781.ko"
    "ged.ko"
    "mali_prot_alloc_mt6781_r49.ko"
    "mali_mgm_mt6781_r49.ko"
    "mali_kbase_mt6781_r49.ko"
    "mtk_gpu_qos.ko"
    "mt6358-accdet.ko"
    "snd-soc-mtk-common.ko"
    "snd-soc-mt6781-afe.ko"
    "snd-soc-mt6366.ko"
    "snd-soc-aw87xxx.ko"
    "mt6781-mt6366.ko"
    "fpc_fingerprint.ko"
    "gf_tee.ko"
    "aw8622_haptic.ko"
    "st21nfc.ko"
    "mtk_irtx_pwm.ko"
    "spidev.ko"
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

echo "Staged sea 6.6 OSS kernel + dtb + dtbo + full MT6781-ordered modules into ${DEST_DIR}"
