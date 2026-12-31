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
    "mem_sleep_default=s2idle"
    # C6/C8/C10 have 220-680us exit latency. The emulation thread sleeps
    # ~16.6ms between frames, so cores keep dropping into deep idle and every
    # wake pays that latency back -- sub-frame stutter that Dolphin's
    # 1-second FPS average cannot show. Costs idle power on all 20 cores.
    "intel_idle.max_cstate=1"
    "rw"
  ];
 
  # ── Game-specific sysctl (Star Citizen / Cyberpunk) ──
  boot.kernel.sysctl = {
    "vm.max_map_count" = 2147483642;
  };

  # ── Gaming packages ──
  hardware.graphics.enable32Bit = true;

  # ── CPU pinning daemon ──
  # i7-12700K: P-cores are CPU 0-15 (8 cores + HT, 4.9-5.0 GHz), E-cores are
  # CPU 16-19 (3.8 GHz). Keeps Dolphin off the E-cores and confines MapleStory
  # to them, so it cannot steal frame time.
  #
  # taskset -a is required: without it only the main (GUI) thread moves and the
  # CPU/video threads keep floating across all 20 CPUs, including the E-cores.
  #
  # No SCHED_FIFO here. chrt -p only ever applied to that same GUI thread, so it
  # bought nothing, and an RT game thread on a nowatchdog kernel can wedge the
  # machine. Core isolation is what actually protects frame time.
  systemd.services.game-cpu-pin = {
    description = "Pin game processes to dedicated CPU cores";
    after = [ "multi-user.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "game-cpu-pin" ''
        set -e
        # pgrep is not on this unit's PATH, and `pgrep ... | head -1` returns
        # head's exit status, so the bare name failed with 127 and set -e never
        # fired -- the script silently did nothing while reporting success.
        PGREP=${pkgs.procps}/bin/pgrep

        # Pin every Slippi Dolphin thread to the P-cores
        for pid in $($PGREP -u 1000 -f "AppRun.wrapped" || true); do
          ${pkgs.util-linux}/bin/taskset -a -p -c 0-15 "$pid" 2>/dev/null || true
        done

        # Pin MapleStory to the E-cores
        for pid in $($PGREP -u 1000 -f "MapleStory.exe" || true); do
          ${pkgs.util-linux}/bin/taskset -a -p -c 16-19 "$pid" 2>/dev/null || true
        done
      '';
    };
  };

  systemd.timers.game-cpu-pin = {
    description = "Periodic game CPU pinning";
    wantedBy = [ "timers.target" ];
    partOf = [ "game-cpu-pin.service" ];

    timerConfig = {
      OnBootSec = "15s";
      OnUnitActiveSec = "30s";
      Unit = "game-cpu-pin.service";
    };
  };
}
