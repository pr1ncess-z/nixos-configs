{ config, pkgs, ... }:

{
  # gcadapter-oc-kmod: the kernel modules postBuild merges .ko.cer files for
  # every module in modules.dep. Signing creates these, but we have no signing
  # key, so create an empty one to satisfy the merge step.
  boot.kernelPackages = pkgs.linuxPackages_latest.extend (final: prev: {
    gcadapter-oc-kmod = prev.gcadapter-oc-kmod.overrideAttrs (old: {
      installPhase = ''
        kerneldir="lib/modules/${prev.kernel.modDirVersion}"
        install -D gcadapter_oc.ko "$out/$kerneldir/extra/gcadapter_oc.ko"
        touch "$out/$kerneldir/extra/gcadapter_oc.ko.cer"
      '';
    });
  });
  # pkgs.cachyosKernels.linuxPackages-cachyos-latest-x86_64-v4;

  # ── sched-ext BPF scheduler ──
  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_bpfland";
  };

  # ── Gaming-specific kernel params (not in cachyos-settings) ──
  boot.kernelParams = [
    "nowatchdog"
    "nvidia_drm.modeset=1"
    "tsc=reliable" 
    "clocksource=tsc"
    "intel_pstate=active"
    "preempt=full"
    "pcie_aspm=performance"
    "transparent_hugepage=madvise"
    "splash"
    "rw"
  ];
 
  # ── Game-specific sysctl (Star Citizen / Cyberpunk) ──
  boot.kernel.sysctl = {
    "vm.max_map_count" = 2147483642;
  };

  # ── Gaming packages ──
  hardware.graphics.enable32Bit = true;
}
