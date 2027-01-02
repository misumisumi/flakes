{
  anti-anti-cheat-patch,
  lib,
  OVMF,
}:
let
  inherit (anti-anti-cheat-patch.passthru) qemu edk2;
  qemuOverrideAttrs =
    cpu:
    (old: {
      pname = "aac-QEMU-${cpu}";
      patches = old.patches or [ ] ++ [
        anti-anti-cheat-patch.qemuPatch.${cpu}
      ];
      env.NIX_CFLAGS_COMPILE =
        (old.NIX_CFLAGS_COMPILE or "")
        + toString [
          "-Wno-format-security"
          "-Wno-unused-function"
          "-Wno-unused-variable"
        ];
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace \
            "hw/nvme/ctrl.c" \
            --replace-fail "NVMe Ctrl" "SanDisk SSD PLUS 1TB"
        ''
        + (
          if cpu == "amd" then
            ''
              # AutoVirt 2026-08-08 moved the ICH9 SATA1 and SMBus controllers from
              # device 31 (0x1F) to device 20 (0x14) while leaving the LPC/ISA
              # bridge at device 31.  The firmware (lpc_ich9.c) still references
              # the ACPI name "LPCB", which is only produced for slot 20 func 0,
              # so the Q35 topology must be restored to the pre-2026-08-08 layout.
              sed -i \
                -e 's/ICH9_SATA1_DEV[[:space:]]\+20/ICH9_SATA1_DEV                          31/' \
                -e 's/ICH9_SMB_DEV[[:space:]]\+20/ICH9_SMB_DEV                            31/' \
                include/hw/southbridge/ich9.h
              sed -i \
                -e 's|// Slot 20 (0x14): LPC / SMBus / SATA 2|// Slot 31 (0x1F): LPC / SMBus / SATA 2|' \
                -e 's/        case 20:/        case 31:/' \
                -e 's/sprintf(name, "S20%X", func)/sprintf(name, "S31%X", func)/' \
                hw/acpi/pcihp.c
              grep -q 'ICH9_SATA1_DEV                          31' include/hw/southbridge/ich9.h
              grep -q 'ICH9_SMB_DEV                            31' include/hw/southbridge/ich9.h
              grep -q 'case 31:' hw/acpi/pcihp.c
              grep -q 'S31%X' hw/acpi/pcihp.c
            ''
          else
            ""
        );
      passthru.skipUpdate = true;
      meta.platforms = [ "x86_64-linux" ];
    });
  ovmfOverrideAttrs =
    cpu:
    (old: {
      pname = "aac-OVMF";
      # nixpkgs' 18200168 TPM patch (for its edk2 202611) expects
      # ArmCcaInitPeiLib in PlatformPeiLib, which the pinned edk2 202605
      # (anti-anti-cheat-patch) does not have, so its hunks fail. It only
      # touches ArmVirtPkg, which the x86_64 OVMF build does not compile,
      # so drop it here. Remove this filter when bumping the pinned edk2.
      patches =
        lib.filter (
          p: !(lib.hasSuffix "18200168f3a8ae07c5cbc446e2353073551698b5.patch" (builtins.baseNameOf (toString p)))
        ) (old.patches or [ ])
        ++ [
          anti-anti-cheat-patch.edk2Patch.${cpu}
        ];
      prePatch = ''
        rm -rf BaseTools
        cp -r ${edk2}/BaseTools BaseTools
        chmod u+w -R BaseTools
      '';
      postPatch =
        let
          biosVendor = "American Megatrends International, LLC.";
          biosVersion = "1.0";
          biosDate = "01/01/2024";
          biosRevision = "0x00010000";
          acpiOemId = "ALASKA";
          acpiOemTableId = "0x20202020324B4445";
          acpiOemRevision = "0x00000002";
          acpiCreatorId = "0x20202020";
          acpiCreatorRevision = "0x01000013";
        in
        ''
          # SMBIOS Type 0 strings
          sed -i \
            -e 's@VendStr = L"unknown";@VendStr = L"${biosVendor}";@' \
            -e 's@VersStr = L"unknown";@VersStr = L"${biosVersion}";@' \
            -e 's@DateStr = L"02/02/2022";@DateStr = L"${biosDate}";@' \
            OvmfPkg/SmbiosPlatformDxe/SmbiosPlatformDxe.c

          # MdeModulePkg PCDs
          sed -E -i \
            -e 's@(PcdFirmwareVendor)\|L"EDK II"\|@\1|L"${biosVendor}"|@' \
            -e 's@(PcdFirmwareRevision)\|0x00010000\|@\1|${biosRevision}|@' \
            -e 's@(PcdFirmwareVersionString)\|L""\|@\1|L"${biosVersion}"|@' \
            -e 's@(PcdFirmwareReleaseDateString)\|L""\|@\1|L"${biosDate}"|@' \
            -e 's@(PcdAcpiDefaultOemId)\|"[^"]*"\|@\1|"${acpiOemId}"|@' \
            -e 's@(PcdAcpiDefaultOemTableId)\|0x[0-9a-fA-F]+\|@\1|${acpiOemTableId}|@' \
            -e 's@(PcdAcpiDefaultOemRevision)\|0x[0-9a-fA-F]+\|@\1|${acpiOemRevision}|@' \
            -e 's@(PcdAcpiDefaultCreatorId)\|0x[0-9a-fA-F]+\|@\1|${acpiCreatorId}|@' \
            -e 's@(PcdAcpiDefaultCreatorRevision)\|0x[0-9a-fA-F]+\|@\1|${acpiCreatorRevision}|@' \
            MdeModulePkg/MdeModulePkg.dec

          # Scrub "Bochs" strings from QemuVideoDxe (compiled into firmware binary,
          # detectable by scanners that read raw FIRM/UEFI tables on Windows)
          for f in OvmfPkg/QemuVideoDxe/Driver.c OvmfPkg/QemuVideoDxe/Qemu.h OvmfPkg/QemuVideoDxe/Initialize.c OvmfPkg/QemuVideoDxe/Gop.c; do
            if [ -f "$f" ]; then
              sed -i \
                -e 's/BochsRead/VgaRegRead/g' \
                -e 's/BochsWrite/VgaRegWrite/g' \
                -e 's/InitializeBochsGraphicsMode/InitializeStdGraphicsMode/g' \
                -e 's/QemuVideoBochsModeSetup/QemuVideoStdModeSetup/g' \
                -e 's/QemuVideoBochsModes/QemuVideoStdModes/g' \
                -e 's/QemuVideoBochsAddMode/QemuVideoStdAddMode/g' \
                -e 's/QemuVideoBochsEdid/QemuVideoStdEdid/g' \
                -e 's/QEMU_VIDEO_BOCHS_MODE_COUNT/QEMU_VIDEO_STD_MODE_COUNT/g' \
                -e 's/QEMU_VIDEO_BOCHS_MMIO/QEMU_VIDEO_STD_MMIO/g' \
                -e 's/QEMU_VIDEO_BOCHS/QEMU_VIDEO_STD/g' \
                -e 's/QEMU_VIDEO_BOCHS_MODES/QEMU_VIDEO_STD_MODES/g' \
                -e 's/BochsId/VgaRegId/g' \
                -e 's/"Bochs/"Std/g' \
                -e 's/"Skipping Bochs/"Skipping Std/g' \
                -e 's/"Adding Bochs/"Adding Std/g' \
                -e 's/"QemuVideo: BochsID/"QemuVideo: VgaRegID/g' \
                "$f"
            fi
          done

          # Also scrub the Bochs debug port magic reference
          sed -i 's/BOCHS_DEBUG_PORT_MAGIC/STD_DEBUG_PORT_MAGIC/g' \
            OvmfPkg/Library/PlatformDebugLibIoPort/DebugIoPortQemu.c 2>/dev/null || true
        '';
      passthru.skipUpdate = true;
      meta.platforms = [ "x86_64-linux" ];
    });
in
rec {
  aac-OVMF-amd =
    (OVMF.override {
      inherit edk2;
      qemu = aac-qemu-amd;
      secureBoot = true;
      tpmSupport = true;
      msVarsTemplate = true;
    }).overrideAttrs
      (ovmfOverrideAttrs "amd"); # aac = anti-anti-cheat

  aac-qemu-amd = qemu.overrideAttrs (qemuOverrideAttrs "amd");

  aac-OVMF-intel =
    (OVMF.override {
      inherit edk2;
      qemu = aac-qemu-intel;
      secureBoot = true;
      tpmSupport = true;
      msVarsTemplate = true;
    }).overrideAttrs
      (ovmfOverrideAttrs "intel"); # aac = anti-anti-cheat

  aac-qemu-intel = qemu.overrideAttrs (qemuOverrideAttrs "intel");
}
