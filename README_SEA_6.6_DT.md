# Xiaomi Redmi Note 12S (`sea` / MT6781) — Device Tree for Linux 6.6 OSS

Base: `YgorBRxx/android_device_xiaomi_sea` (`kernel_6.6_A16`)
Adapted for `EzerXDA/kernel_xiaomi_mt6781-6.6` (MGKI 6.6 OSS) by `@EzerMod` (`EzerXDA`).

## Key Adaptations
- **`rootdir/bin/init.insmod.sh`:** Fixed `modprobe` partition scan to include `vendor_dlkm` (`for partition in system_dlkm vendor_dlkm vendor`) so all 6.6 `vendor_dlkm` modules load properly at `early-init`.
- **`BoardConfig.mk`:** Made `KERNEL_PATH ?= device/xiaomi/sea-prebuilt` overridable for seamless integration with MGKI 6.6 OSS builds.
- **`scripts/stage_sea_6.6_kernel.sh`:** Automates staging of `Image.gz`, `mt6781.dtb`, `dtbo.img`, and `.ko` modules (splitting early-boot `vendor_ramdisk` vs `vendor_dlkm` + generating `modules.load` and `modules.load.recovery`).
