# pearl LineageOS 23.2 Neko — Fastboot 线刷包

适用机型：**Redmi Note 12T Pro**（`pearl`，MediaTek MT6895 / Dimensity 8200-Ultra，型号 23054RA19C）。

这是一个通过 PC 的 `fastboot` / `fastbootd` 刷入的**完整线刷包**，不是 Recovery 卡刷 OTA，也不是小米 MiFlash 包。

## 版本组成

- 基础 ROM：LineageOS 23.2（Android 16 / SDK 36），Neko 移植
  - TEE 软模拟
  - 隐藏 LineageOS 痕迹
  - 内存安全兼容模式（mimalloc + 按应用 Scudo）
- 集成修复：2026-12-28 手电筒 Quick Settings 修复（位于 `system_ext.img`）
- 基础构建版本：`23.2-20261226-UNOFFICIAL-pearl`
  - 设置里显示的版本日期仍为 `20261226`，手电筒修复包含在 `system_ext.img` 中。

## 包含内容

| 文件 | 大小（约） | 说明 |
|---|---:|---|
| `boot.img` | 64 MB | bootloader 阶段刷入 |
| `vendor_boot.img` | 64 MB | bootloader 阶段刷入 |
| `dtbo.img` | 32 MB | bootloader 阶段刷入 |
| `vbmeta.img` | 64 KB | 顶层 vbmeta，flags=3（verity/verification 关闭） |
| `vbmeta_system.img` | 64 KB | 链分区 vbmeta；设备无此分区时脚本跳过 |
| `vbmeta_vendor.img` | 64 KB | 链分区 vbmeta；设备无此分区时脚本跳过 |
| `super_empty.img` | 5.2 KB | fastbootd `wipe-super` 用，重建 super 逻辑分区布局 |
| `system.img` | 1.22 GB | 逻辑分区 |
| `system_ext.img` | 462 MB | 逻辑分区（含手电筒修复） |
| `product.img` | 517 MB | 逻辑分区 |
| `vendor.img` | 1.86 GB | 逻辑分区 |
| `odm.img` | 696 KB | 逻辑分区 |
| `vendor_dlkm.img` | 29 MB | 逻辑分区 |
| `odm_dlkm.img` | 348 KB | 逻辑分区 |
| `flash_all.sh` | — | Linux / macOS 一键刷写脚本 |
| `flash_all.bat` | — | Windows 一键刷写脚本 |
| `SHA256SUMS` | — | 镜像与脚本校验和 |

## 前提条件

- Bootloader 已解锁（解锁会清空数据；本包不负责解锁）。
- 手机仍处于兼容的 stock 固件基础上。本包在 HyperOS `OS3.0.3.0.VLHCNXM`（Android 15）基础上验证。
  - **不包含** `lk`、`preloader`、`md1img`、`tee` 等固件分区。如果设备固件版本差异很大，请先用官方工具恢复对应的 stock 固件，再刷本包。
- 使用 Android SDK **platform-tools 34 或更新版本**（需要 `fastboot wipe-super`；已验证的版本为 `fastboot 34.0.4`）。
- 备份重要数据，电量保持在 50% 以上。
- 不要将本包刷到其他机型。

## 刷写步骤

1. 解压归档并进入目录：

   ```bash
   tar -xJf pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz
   cd pearl-lineageos-23.2-neko-fastboot-20261228
   ```

   Windows 可使用 7-Zip 解压。

2. 校验镜像（建议执行）：

   ```bash
   sha256sum -c SHA256SUMS
   ```

   同时在下载页核对 `.tar.xz` 归档的 SHA-256。Windows 可在 7-Zip 中查看或使用 `certutil`。

3. 让手机进入 fastboot（bootloader）模式：关机后按住 **音量下 + 电源**（Redmi 机型通常如此）；也可在系统内执行 `adb reboot bootloader`。

4. 运行刷写脚本：

   - **保留数据**（适合已经在 LineageOS 23.2 上、只是重刷）：

     ```bash
     ./flash_all.sh
     ```

     Windows：`flash_all.bat`

   - **清空数据**（从 stock HyperOS 或其他 ROM 首次安装，必须清数据）：

     ```bash
     ./flash_all.sh --clean
     ```

     Windows：`flash_all.bat --clean`

     `--clean` 会擦除 `userdata`/`metadata` 并重启到 Lineage recovery；随后在 recovery 中选择 **Factory data reset**，确认后重启系统。

   - 其他参数：`--no-reboot`（刷完不自动重启）、`--force`（跳过机型字符串检查）、`--help`。

## 手动刷写命令

如果脚本不可用，可以在解压目录手动执行（Windows 命令相同）：

```bash
# 1) bootloader 阶段
fastboot flash boot boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
# 可选：仅当设备存在该分区时
fastboot flash vbmeta_system vbmeta_system.img
fastboot flash vbmeta_vendor vbmeta_vendor.img

# 2) fastbootd 阶段
fastboot reboot fastboot
fastboot wipe-super super_empty.img
fastboot flash system system.img
fastboot flash system_ext system_ext.img
fastboot flash product product.img
fastboot flash vendor vendor.img
fastboot flash odm odm.img
fastboot flash vendor_dlkm vendor_dlkm.img
fastboot flash odm_dlkm odm_dlkm.img

# 3a) 保留数据，直接重启
fastboot reboot

# 3b) 或者清空数据：擦除后进入 recovery 做 Factory data reset
fastboot erase userdata
fastboot erase metadata
fastboot reboot recovery
```

## 重要说明

- `fastboot wipe-super super_empty.img` 只重建 `super` 的逻辑分区布局，**不会**清空 `userdata`/`metadata`。
- 仅执行 `fastboot erase userdata` / `fastboot erase metadata` 不会格式化分区。在验证过的设备上，需要在 Lineage recovery 里执行 **Factory data reset** 才能正常首次启动；`--clean` 最后会重启到 recovery，需要你手动确认格式化。
- 2026-12-29 实测：`fastboot reboot recovery` 可从 fastbootd 进入 Lineage recovery；但 recovery 下 ADB 处于未授权状态，无法自动重启或自动格式化，需要你在 recovery 界面手动选择 **Factory data reset** 并重启。如果个别 bootloader 不支持该命令，可手动进入 recovery（Redmi 机型通常为关机后按住 **音量上 + 电源**）。
- 本包不包含基带/固件分区，假设设备已有兼容的 stock 固件。已在此前验证过的 HyperOS `OS3.0.3.0.VLHCNXM` 设备上刷入并启动成功。
- 本机 GPT 上不存在 `vbmeta_system`/`vbmeta_vendor` 物理分区；脚本会打印警告并跳过，顶层 `vbmeta`（flags=3）可正常启动。
- 刷写过程中不要拔线，刷完后不要重新锁定 bootloader。
- 如果刷机后无法启动：重新进入 fastboot，先恢复官方固件，再重试本包。
- 如果启动后设置里的版本日期显示 `20261226`，这是正常的；手电筒修复在 `system_ext` 中。

## 验证状态

- 基础 20261226 Neko 构建、以及 20261228 `system_ext` 手电筒修复，均已在实机分别刷入并验证启动/功能。
- **2026-12-29：保留数据模式的一键脚本已在本机完整执行并验证通过。**
  - `./flash_all.sh` 返回 0（约 132 秒）；`boot`、`vendor_boot`、`dtbo`、`vbmeta` 及 7 个逻辑分区全部刷入成功；`vbmeta_system`/`vbmeta_vendor` 因设备 GPT 无此分区而按预期给出警告并跳过。
  - 重启后 `sys.boot_completed=1`，版本仍为 `23.2-20261226-UNOFFICIAL-pearl`，槽位 `a`；用户数据完整保留（应用数量、`android_id`、`/sdcard` 内容保持一致）。
  - 手电筒仓库开机自动加载；点击控制中心磁贴后状态变为 `Binary(enabled=true)`，再次点击恢复 `Binary(enabled=false)`，崩溃日志为空。
- 2026-12-29：`fastboot reboot recovery` 从 fastbootd 返回 `Rebooting into recovery OKAY`，设备进入 Lineage recovery；recovery 下 ADB 显示 `unauthorized`，由手动点击 "Reboot system now" 回到系统，数据未受影响。
- **清空数据模式 `--clean` 尚未整包执行过**（会清空数据，未在本机做整包清数据测试）。其组成步骤已分别验证：`erase userdata/metadata` + Lineage recovery **Factory data reset** 流程此前已验证；`fastboot reboot recovery` 也已于 2026-12-29 实测可从 fastbootd 进入 Lineage recovery。recovery 下 ADB 未授权，需手动在界面完成格式化。
- 如遇脚本/设备状态问题，请按上面的手动命令，或参考仓库中的 `porting/TEST-RECORD.md` 排查。

## English summary

Fastboot package for the Redmi Note 12T Pro (`pearl`), LineageOS 23.2 Neko:
20261226 base build (TEE soft emulation, LineageOS trace hiding, memory
compatibility mode) plus the 20261228 Quick Settings flashlight fix in
`system_ext.img`.

Requirements: unlocked bootloader, Android SDK platform-tools >= 34, compatible
stock firmware (verified on HyperOS `OS3.0.3.0.VLHCNXM`). Firmware partitions
are not included.

Extract the archive, verify with `sha256sum -c SHA256SUMS`, boot the phone to
fastboot, then run:

- `./flash_all.sh` (Windows: `flash_all.bat`) to keep user data;
- `./flash_all.sh --clean` to erase data and reboot to Lineage recovery, where
  you must choose **Factory data reset** before booting the system.

See the Chinese sections above and the manual commands for details.
