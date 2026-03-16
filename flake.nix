{
  description = "Null — Quickshell dashboard";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, quickshell }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # Custom Quickshell build
      qs = quickshell.packages.${system}.default.override {
        withWayland   = true;
        withX11       = false;
        withPipewire  = true;
        withHyprland  = true;
        withJemalloc  = true;
        withQtSvg     = true;
      };

      runtimeDeps = with pkgs; [
        playerctl
        networkmanager
        bluez
        curl
        jq
        brightnessctl
        alsa-utils        # amixer
        libnotify         # notify-send
        grim              # screenshots
        slurp
        wl-clipboard
      ];

      fontconfig = pkgs.makeFontsConf {
        fontDirectories = with pkgs; [
          inter
          nerd-fonts.fira-code
        ];
      };

    in {
      packages.${system}.default =
        pkgs.runCommand "null-qs" {
          buildInputs = [ pkgs.makeWrapper ];
        } ''
          mkdir -p $out/bin

          makeWrapper ${qs}/bin/qs $out/bin/null-qs \
            --prefix PATH : ${pkgs.lib.makeBinPath runtimeDeps} \
            --prefix QML2_IMPORT_PATH : ${pkgs.qt6.qtbase}/lib/qt-6/qml \
            --prefix QML2_IMPORT_PATH : ${pkgs.qt6.qt5compat}/lib/qt-6/qml \
            --prefix QML2_IMPORT_PATH : ${pkgs.qt6.qtdeclarative}/lib/qt-6/qml \
            --set FONTCONFIG_FILE "${fontconfig}" \
            --set QT_LOGGING_RULES "qt.network.*=true" \
            --add-flags "-p \$PWD"

          makeWrapper ${qs}/bin/qs $out/bin/null-qs-lock \
            --add-flags "ipc call lock lock"
        '';

      devShells.${system}.default =
        pkgs.mkShellNoCC {
          packages = [ qs ] ++ runtimeDeps;

          shellHook = ''
            export QML2_IMPORT_PATH=${pkgs.qt6.qtbase}/lib/qt-6/qml:${pkgs.qt6.qt5compat}/lib/qt-6/qml:${pkgs.qt6.qtdeclarative}/lib/qt-6/qml:$QML2_IMPORT_PATH
            export FONTCONFIG_FILE="${fontconfig}"
            echo "╭─────────────────────────────────╮"
            echo "│  Null-QS dev shell              │"
            echo "│  Run: qs -p .                   │"
            echo "╰─────────────────────────────────╯"
          '';
        };
    };
}