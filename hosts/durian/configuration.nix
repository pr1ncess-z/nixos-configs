{ inputs, config, lib, pkgs, ... }:

{
  nixpkgs.config = {
    allowUnfree = true;
    # Something in this config still pulls gtk2, which nixpkgs now marks broken.
    # shortcut: find and migrate the gtk2 consumer before NixOS 27.05 removes it.
    problems.handlers."gtk+".broken = "warn";
  };

  imports =
    [
      ./hardware-configuration.nix
      # ./hyprland.nix
      ./xfce.nix
      inputs.silentSDDM.nixosModules.default
      inputs.sonora.nixosModules.default
    ];

  boot.loader = {
      systemd-boot.enable = false;
      efi = {
          canTouchEfiVariables = true;
          efiSysMountPoint = "/boot/efi";
      };
      grub = {
          enable = true;
          devices = [ "nodev" ];
          efiSupport = true;
          # useOSProber = true;  # detects Windows but slow on every rebuild
          extraEntries = ''
            menuentry "Windows" {
              insmod part_gpt
              insmod fat
              insmod search_fs_uuid
              insmod chain
              search --fs-uuid --set=root A8BB-7831
              chainloader /EFI/Microsoft/Boot/bootmgfw.efi
            }
          '';
      };
  };
  boot.supportedFilesystems = [ "nfs" ];
  boot.extraModulePackages = [
    config.boot.kernelPackages.gcadapter-oc-kmod
  ];
  boot.kernelModules = [
    "gcadapter_oc"
  ];

  networking.hostName = "nixos-durian";
  networking.networkmanager.enable = true;
  networking.firewall = {
    enable = true;
    # Always allow traffic from your Tailscale network
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    # Allow the Tailscale UDP port through the firewall
    allowedUDPPorts = [ config.services.tailscale.port ];
    checkReversePath = "loose";
  };

  time.timeZone = "America/New_York";

  swapDevices = [{
    device = "/var/lib/swapfile";
    size = 8*1024;
  }]; 
  zramSwap.enable = true;

  services.power-profiles-daemon.enable = false;
  powerManagement.cpuFreqGovernor = "performance";
  hardware = {
    graphics.enable = true;
    nvidia = {
      package = config.boot.kernelPackages.nvidiaPackages.stable;
      open = false;
      modesetting.enable = true;
      nvidiaSettings = true;
      powerManagement.enable = true;
      prime = {
        sync.enable = true;
        
        intelBusId = "PCI:0@0:2:0";
        nvidiaBusId = "PCI:1@0:0:0";
      };
    };

    logitech.wireless.enable = true;

    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
      	  # Shows battery charge of connected devices on supported
      	  # Bluetooth adapters. Defaults to 'false'.
      	  Experimental = true;
      	  # When enabled other devices can connect faster to us, however
      	  # the tradeoff is increased power consumption. Defaults to
      	  # 'false'.
      	  FastConnectable = true;
      	};
      	Policy = {
      	  # Enable all controllers when they are found. This includes
      	  # adapters present on start as well as adapters that are plugged
      	  # in later on. Defaults to 'true'.
      	  AutoEnable = true;
      	};
      };
    };

  };
  hardware.wooting.enable = true;

  cachyos.settings = {
    enable = true;
    nvidia.enable = true;
  };

  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-uuid/85977e05-842d-4be8-90ae-3280be6b242d";
    fsType = "ext4";
    options = [ "rw" "suid" "dev" "exec" "auto" "nouser" "async" ];
  };
  fileSystems."/mnt/vault" = {
    device = "192.168.50.249:/Vault";
    fsType = "nfs4";
    options = [ "x-systemd.automount" "noauto" ];
  };

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [
      fcitx5-gtk
      fcitx5-mozc
      # fcitx5-chinese-addons
      qt6Packages.fcitx5-chinese-addons
    ];
  };



  # 3. Optional: Enable the GameCube controller adapter overclock kernel module
  # ssbm.cache.enable = true;
  # ssbm.gcc.oc-kmod.enable = true; 
  programs.vim = {
    enable = true;
  };
  programs.sonora = {
    enable = true;
  };
  programs.silentSDDM = {
    enable = true;
    theme = "default";
    profileIcons = {
      will = "/home/will/.face.icon";
    };
  };
  programs.solaar = {
    enable = true;
    userService = {
      enable = true;
    };
  };
  programs.gamescope = {
    enable = true;
  };
  programs.nushell = {
    enable = true;
  };
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;
  programs.thunderbird.enable = true;

  programs.nix-ld.enable = true;
  
  programs.zsh = {
    enable = true;
    enableBashCompletion = true;
    histSize = 1000000;
    syntaxHighlighting.enable = true;
  };
  programs.git = {
    enable = true;
  };
  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
  programs.steam.enable = true;
  programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };
  programs.dconf.enable = true;
  programs.geary.enable = true;

  xdg.menus.enable = true;
  
  # Ensure system d-bus and XDG features integrate correctly
  services.gnome.evolution-data-server.enable = true;
  services.gnome.glib-networking.enable = true;
  services.dbus.enable = true;
  services.udisks2.enable = true;
  services.resolved.enable = true;
  services.flatpak.enable = true;
  services.tailscale = {
    enable = true;
    authKeyFile = "/var/lib/tailscale-key";
  };
  # 2. Force tailscaled to use nftables (Critical for clean nftables-only systems)
  # This avoids the "iptables-compat" translation layer issues.
  systemd.services.tailscaled.serviceConfig.Environment = [ 
    "TS_DEBUG_FIREWALL_MODE=nftables" 
  ];

  # 3. Optimization: Prevent systemd from waiting for network online 
  # (Optional but recommended for faster boot with VPNs)
  systemd.network.wait-online.enable = false; 
  boot.initrd.systemd.network.wait-online.enable = false;

  environment.systemPackages = with pkgs; [
     # TODO: Figure out what required this
    grim slurp hyprpicker wl-clipboard tesseract imagemagick zbar curl
    translate-shell wl-screenrec ffmpeg gifski jq
    python3 python314Packages.pygobject3
    euro-office-desktopeditors
    inputs.twintaillauncher.packages.${pkgs.stdenv.hostPlatform.system}.default
    (pkgs.callPackage ../../pkgs/claude-desktop/package.nix { })
    nicotine-plus
    opencode-desktop
    opencode-claude-auth
    claude-code
    mcomix
    distrobox
    pspp
    mkchromecast
    airplay-cli
    tmux
    ticktick
    lm_sensors
    chafa
    fan2go
    boxbuddy
    # godot
    unzip
    ntfs3g
    gparted
    onedrivegui
    xiccd
    skippy-xd
    rofi
    v4l-utils
    pdfchain
    p7zip
    deadlock-mod-manager
    softmaker-office
    bitwarden-cli
    bitwarden-desktop
    neomutt
    ghostty
    zoom-us
    slack
    libice
    zellij
    fzf
    yazi
    eza
    jellyfin-desktop
    obsidian
    foliate
    auto-cpufreq
    dpkg
    wine
    winetricks
    winePackages.waylandFull
    winePackages.full
    wineWow64Packages.stableFull
    # linuxKernel.packages.linux_7_2.gcadapter-oc-kmod
    flameshot
    luaPackages.tree-sitter-cli
    ddcutil
    qbittorrent
    rar
    ripgrep
    alacritty
    bat
    steam-run
    xdg-user-dirs
    gh
    discord
    cifs-utils
    altus
    bun
    fnm
    nodejs
    helix
    zed-editor-fhs
    vscode-fhs
    lutris
    pi-coding-agent
    ungoogled-chromium
    onlyoffice-desktopeditors
    nixd
    lua-language-server
    diskonaut-ng
    gdmap
    hardinfo2
    wayland-utils
    vlc
  ];

  environment.plasma6.excludePackages = with pkgs; [
    kdePackages.elisa # Music player
    kdePackages.kdepim-runtime # Akonadi agents
    kdePackages.kmahjongg
    kdePackages.kmines
    kdePackages.konversation # IRC client
    kdePackages.kpat # Solitaire
    kdePackages.ksudoku
    kdePackages.ktorrent
  ];
  users.defaultUserShell = pkgs.zsh;
  users.users."will".openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPORip9aqtBUmM+X3XBwOhuJBr8J2Qkz1CyEC1xgGY8K wil@pr1ncess.net"
  ];
  environment.shells = with pkgs; [ zsh ];

  environment.sessionVariables = {
    # Tell Qt apps to use Wayland
    QT_QPA_PLATFORM = "wayland;xcb";
    
    # Ensure Dolphin can find system icons
    XDG_DATA_DIRS = [ "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}" ];

    FONTCONFIG_FILE = "/etc/fonts/fonts.conf";
  };

  services.xserver = {
      videoDrivers = [ 
        # "modesetting"
        "nvidia" 
      ];
  };
  services.auto-cpufreq.enable = true;
  services.openssh = {
    enable = true;  
    openFirewall = true;
    settings = {
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = true;
      PermitRootLogin = "no";
      AllowUsers = [ "will" ];
      MaxAuthTries = 9;
    };
  };
  services.printing.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };
  services.geoclue2.enable = true;
  services.redshift = {
    enable = true;
    temperature = {
      day = 6500;
      night = 3000;
    };
  };
  # geoclue can't locate this machine (wired, no wifi APs to scan), so use a fixed location
  location = {
    provider = "manual";
    latitude = 40.6501;
    longitude = -73.94958;
  };
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="057e", ATTRS{idProduct}=="0337", TAG+="uaccess" 
  '';
  services.onedrive.enable = true;
  virtualisation.podman = {
    enable = true;
  };

  security.polkit.enable = true;

  fonts.packages = with pkgs; [
    liberation_ttf
    nerd-fonts.blex-mono
    nerd-fonts.geist-mono
    nerd-fonts.fira-code
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    paratype-pt-sans
    paratype-pt-serif
    paratype-pt-mono
    open-fonts
  ];
  fonts.enableDefaultPackages = true;
  
  fonts.fontconfig = {
    enable = true;
    allowBitmaps = false;
    antialias = true;
    subpixel.rgba = "rgb";
    subpixel.lcdfilter = "default";
    cache32Bit = true;
    useEmbeddedBitmaps = false;
    hinting = {
      enable = true;
      style = "slight";
      autohint = true;
    };
    defaultFonts = {
      sansSerif = [ "Noto Sans CJK JP" "Noto Sans" "Noto Color Emoji" ];
      serif = [ "Noto Serif" ];
      monospace = [ "FiraCode Nerd Font" "Noto Sans Mono CJK JP" "Noto Sans Mono" "Noto Color Emoji" ];
      emoji     = [ "Noto Color Emoji" ];
    };
  };
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <dir>/home/will/.local/share/fonts</dir>
      <match target="pattern">
        <test name="family">
          <string>system-ui</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
          <string>sans-serif</string>
        </edit>
      </match>
      <alias>
        <family>Segoe UI</family>
        <prefer>
          <family>Liberation Sans</family>
          <family>Noto Sans</family>
        </prefer>
      </alias>
      <alias>
        <family>system-ui</family>
        <prefer>
          <family>Liberation Sans</family>
          <family>Noto Sans</family>
        </prefer>
      </alias>
      <alias>
        <family>-apple-system</family>
        <prefer>
          <family>Liberation Sans</family>
          <family>Noto Sans</family>
        </prefer>
      </alias>
      <alias>
        <family>BlinkMacSystemFont</family>
        <prefer>
          <family>Liberation Sans</family>
          <family>Noto Sans</family>
        </prefer>
      </alias>
    </fontconfig>
  '';

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    substituters = [
      "https://cache.nixos.org"
      "https://hyprland.cachix.org"
    ];
    trusted-substituters = [  # idk the difference b/w substituters and trusted so enabling both
      "https://cache.nixos.org"
      "https://hyprland.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
    trusted-users = ["root" "@wheel"];
  };

  system.stateVersion = "26.05";
}

