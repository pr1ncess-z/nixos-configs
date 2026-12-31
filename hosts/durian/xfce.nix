{ pkgs, ... }:

{
  environment = {
    systemPackages = with pkgs; [
      blueman
      chromium
      deja-dup
      drawing
      elementary-xfce-icon-theme
      evince
      firefox
      foliate
      font-manager
      gimp-with-plugins
      gtk2
      file-roller
      gnome-disk-utility
      inkscape-with-extensions
      libqalculate
      libwnck
      orca
      pavucontrol
      qalculate-gtk
      thunderbird
      wmctrl
      xclip
      xcolor
      xcolor
      xdo
      xdotool
      catfish
      gigolo
      orage
      xfburn
      xfce4-appfinder
      xfce4-clipman-plugin
      xfce4-cpugraph-plugin
      xfce4-dict
      xfce4-fsguard-plugin
      xfce4-genmon-plugin
      xfce4-netload-plugin
      xfce4-panel
      xfce4-panel-profiles
      xfce4-pulseaudio-plugin
      xfce4-sensors-plugin
      xfce4-systemload-plugin
      xfce4-weather-plugin
      xfce4-whiskermenu-plugin
      xfce4-xkb-plugin
      xev
      xsel
      xtitle

      libsForQt5.qt5ct
      libsForQt5.qtstyleplugin-kvantum
      qt6Packages.qt6ct
    ];
  };

  environment.variables.QT_QPA_PLATFORMTHEME = "qt5ct";

  hardware = {
    bluetooth.enable = true;
  };

  programs = {
    dconf.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    thunar = {
      enable = true;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-media-tags-plugin
        thunar-volman
      ];
    };
  };

  security.pam.services.gdm.enableGnomeKeyring = true;

  services = {
    displayManager.sddm = {
      enable = true;
      wayland.enable = false;
    };
    blueman.enable = true;
    gnome.gnome-keyring.enable = true;
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };
    xserver = {
      enable = true;
      excludePackages = with pkgs; [
        xterm
      ];
      desktopManager.xfce.enable = true;
    };
  };
}
