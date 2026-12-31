# Claude Desktop, from Anthropic's official Linux .deb (downloads.claude.ai).
# Runs inside an FHS env so the bundled Electron, and the generic Linux binaries
# the app downloads at runtime (Claude Code CLI, uv, ...), find their libraries.
#
# To update: bump `version`, then set `hash` to the output of
#   nix store prefetch-file https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_<version>_amd64.deb
# Available versions are listed in
#   https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
{
  lib,
  stdenvNoCC,
  fetchurl,
  binutils,
  buildFHSEnv,
  makeDesktopItem,
}:

let
  pname = "claude-desktop";
  version = "19.9903.1";

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
      hash = "sha256-i2Fb7nNWBjZIq8yvjoITv9C+oJX1f7JUFdCrIHozOuM=";
    };

    nativeBuildInputs = [ binutils ];

    # Not dpkg-deb: it tries to restore the setuid bit on chrome-sandbox,
    # which the Nix sandbox forbids.
    unpackPhase = ''
      ar x $src
      tar xf data.tar.xz --no-same-permissions
    '';

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;

    installPhase = ''
      mkdir -p $out/lib $out/share/applications $out/share/icons/hicolor/512x512/apps
      cp -a usr/lib/claude-desktop $out/lib/claude-desktop
      [ -d usr/share/icons ] && cp -a usr/share/icons/. $out/share/icons/
      cp usr/lib/claude-desktop/resources/icon.png \
        $out/share/icons/hicolor/512x512/apps/claude-desktop.png
      cp ${desktopItem}/share/applications/*.desktop $out/share/applications/
    '';
  };

  # xdg-desktop-portal wants the .desktop file named after the app ID.
  desktopItem = makeDesktopItem {
    name = "com.anthropic.Claude";
    desktopName = "Claude";
    genericName = "AI Assistant";
    exec = "claude-desktop %U";
    icon = "claude-desktop";
    categories = [ "Utility" "Development" ];
    startupWMClass = "com.anthropic.Claude";
    mimeTypes = [ "x-scheme-handler/claude" ]; # OAuth sign-in callback
  };
in
buildFHSEnv {
  inherit pname version;

  targetPkgs = pkgs: with pkgs; [
    unwrapped
    # Electron runtime
    alsa-lib at-spi2-atk at-spi2-core atk cairo cups dbus expat glib gtk3
    libdrm libgbm libxkbcommon nspr nss pango systemd stdenv.cc.cc.lib
    libx11 libxcb libxcomposite libxcursor libxdamage libxext libxfixes
    libxrandr libxtst libxshmfence util-linux
    # dlopen'd at runtime
    libglvnd mesa vulkan-loader libnotify libsecret libpulseaudio pipewire
    wayland libayatana-appindicator xdg-utils
  ];

  runScript = "${unwrapped}/lib/claude-desktop/claude-desktop";

  extraInstallCommands = ''
    ln -s ${unwrapped}/share $out/share
  '';

  meta = {
    description = "Claude Desktop (official Linux build)";
    homepage = "https://claude.ai";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
