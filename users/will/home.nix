{pkgs, inputs, lib, ...}: {
  imports = [
    ../../home/core.nix
    # inputs.ssbm-nix.homeManagerModule
  ];

  # home.file.".vim/colors/badwolf.vim".source = ./config/vim/colors/badwolf.vim;
  # home.file.".vimrc".source = ./config/vim/vimrc;
  # home.file.".config/hypr/hyprland.lua".source = ../../hosts/durian/config/hypr/hyprland.lua;

  # home.packages = with pkgs; [
  #   vimPlugins.vim-pathogen
  # ];

  home.username = "will";
  home.homeDirectory = "/home/will";

  programs.git = {
    enable = true;
    settings = {
       user.name = "Will Zhou";
       user.email = "smithy@pr1ncess.net";
    };
  };

  programs.gh = {
    enable = true;
    extensions = [
      pkgs.gh-dash
      pkgs.gh-eco
    ];
    
    settings = {
      git_protocol = "https";
      prompt = "enabled";
    };

    gitCredentialHelper.enable = true;
  };

  # ssbm.slippi-launcher = {
  #   enable = true;
  #   isoPath = "/home/will/Games/SSBM.iso"; # Replace with your actual path
  # }; 
  
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    vimAlias = true;
    plugins = with pkgs.vimPlugins; [
      nvim-treesitter.withAllGrammars
      telescope-nvim
      lualine-nvim
      plenary-nvim
      nui-nvim
      neo-tree-nvim
      nvim-web-devicons
      which-key-nvim
      nvim-lspconfig
      nvim-cmp
      cmp-nvim-lsp
      cmp-buffer
      cmp-path
      luasnip
      cmp_luasnip
    ];
    extraConfig = ''
      lua << EOF
      ${builtins.readFile ./config/nvim/init.lua}
      EOF
    '';
  };

  programs.zsh = {
    enable= true;
    enableCompletion = true;
    autocd = true;
    defaultKeymap = "emacs";

    shellAliases = {
      "ls" = "eza";
      "l" = "eza";
      "ll" = "eza -l";
      "lrah" = "eza -lrah";
      "f" = "fzf";
      "efl" = "hx ~/workspace/nixos-configs/flake.nix";
      "ecfg" = "hx ~/workspace/nixos-configs/hosts/durian/configuration.nix";
      "ehome" = "hx ~/workspace/nixos-configs/users/will/home.nix";
      "nrs" = "sudo nixos-rebuild switch --flake /home/will/workspace/nixos-configs#nixos-durian";
      "c" = "clear";
    };
    
    initContent = ''
      zmodload zsh/datetime

      bindkey "\e[1;3D" backward-word
      bindkey "\e[1;3C" forward-word

      function chpwd() {
        emulate -L zsh
        eza -lah
      }

      git_prompt() {
        git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return
    
        local branch staged unstaged untracked out
    
        branch=$(git branch --show-current 2>/dev/null)
    
        staged=$(git diff --cached --name-only 2>/dev/null | wc -l)
        unstaged=$(git diff --name-only 2>/dev/null | wc -l)
        untracked=$(git ls-files --others --exclude-standard 2>/dev/null | wc -l)
    
        out="%F{214}[$branch"
    
        (( staged )) && out+=" %F{108}+$staged%f"
        (( unstaged )) && out+=" %F{167}-$unstaged%f"
        (( untracked )) && out+=" %F{208}?$untracked%f"
    
        out+="]"
    
        printf "%s" "$out"
      }
    
      RPROMPT="%T"

      setopt prompt_subst
    
      PROMPT='%F{108}%n%f:%F{214}%~ %f$(git_prompt)%(!.%F{167}#%f.%F{108}$%f) '
    '';

    plugins = [
      {
        name = "zsh-autosuggestions";
        src = "${inputs.plugin-zsh-autosuggestions}";
      }
      {
        name = "zsh-syntax-highlighting";
        src = "${inputs.plugin-zsh-syntax-highlighting}";
      }
    ];
  };

  # xfwm4's default "xpresent" vblank mode gave Slippi Dolphin uneven frame
  # pacing (choppy at a steady 60 FPS) on NVIDIA; "glx" fixed it.
  # unredirect_overlays lets fullscreen windows (Dolphin) bypass the compositor.
  # Takes effect at next login or after `xfwm4 --replace`.
  xfconf.settings.xfwm4 = {
    "general/vblank_mode" = "glx";
    "general/unredirect_overlays" = true;
  };

  # NVIDIA's driver-level vsync (SyncToVBlank) defaults back ON at every X
  # restart, and it was targeting a single display, so Dolphin's frame pacing
  # got clocked by a monitor the game wasn't rendering on -- micro stutter plus
  # a frame of latency. Dolphin's own VSync is already off in GFX.ini; this
  # keeps the driver from re-enabling its own on each login.
  # Nothing loaded ~/.nvidia-settings-rc at session start before this.
  xdg.configFile."autostart/00-nvidia-no-vsync.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=NVIDIA: driver vsync off
    Comment=Keep SyncToVBlank off so Dolphin frame pacing is not tied to another display
    Exec=nvidia-settings -a SyncToVBlank=0
    Terminal=false
    NoDisplay=true
    X-GNOME-Autostart-enabled=true
  '';

  # G-SYNC/VRR: off for everything by default, on only for games listed below.
  # With VRR on, the xfwm4 compositor let the idle desktop fall toward the
  # monitor's 48 Hz floor, so the cursor was choppy unless something was
  # rendering. (NVIDIA's built-in profile exempts "xfwm4", but on NixOS the
  # process is ".xfwm4-wrapped", so that rule never matched.)
  #
  # The nvidia-settings master switch AllowVRR must stay at its default (1);
  # with it at 0 no per-app setting can turn VRR back on.
  # In this file the first matching rule wins, and it beats NVIDIA's built-in
  # profiles, so the opt-in rules go before the catch-all.
  # Applies to processes started after the change (re-login for xfwm4).
  #
  # To opt a game in, add a pattern:
  #   native Linux game:  { feature = "procname"; matches = "game_binary"; }
  #   Proton/Wine game:   { feature = "cmdline";  matches = "Game.exe"; }
  # Or, for an OpenGL game only, Steam launch options: __GL_VRR_ALLOWED=1 %command%
  home.file.".nv/nvidia-application-profiles-rc".text =
    let
      vrrGames = [
        { feature = "cmdline"; matches = "deadlock.exe"; }  # Deadlock (Proton)
      ];
      vrr = on: [
        { key = "GLVRRAllowed"; value = on; }
        { key = "VKDirectGSYNCAllowed"; value = on; }
        { key = "VKDirectGSYNCCompatibleAllowed"; value = on; }
      ];
    in builtins.toJSON {
      profiles = [
        { name = "VRR on"; settings = vrr true; }
        { name = "VRR off"; settings = vrr false; }
      ];
      rules =
        map (pattern: { inherit pattern; profile = "VRR on"; }) vrrGames
        ++ [{ pattern = { feature = "true"; matches = ""; }; profile = "VRR off"; }];
    };
}
