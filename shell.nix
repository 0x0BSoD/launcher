# Development shell for the Blood port: the pinned compiler plus what Blood's `ui` needs on Linux.
{pkgs ? import <nixpkgs> {}}: let
  lib = pkgs.lib;
  version = "0.0.29";
  blood = pkgs.stdenv.mkDerivation {
    pname = "blood";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
      sha256 = "9b79537d6096747979ea1d63d92a14aacd4a041ab8e1b4c6e8e74329ab421083";
    };
    sourceRoot = ".";
    nativeBuildInputs = [pkgs.autoPatchelfHook];
    buildInputs = [pkgs.stdenv.cc.cc.lib];
    dontStrip = true;
    installPhase = ''
      mkdir -p $out/libexec/blood $out/bin
      cp -r blood blood-dev std-store share $out/libexec/blood/
      ln -s $out/libexec/blood/blood $out/bin/blood
    '';
  };
  libs = with pkgs; [
    wgpu-native wayland libxkbcommon libxcb freetype harfbuzz fontconfig dbus vulkan-loader
  ];
  # Blood lets a fetched package include headers only from the compiler's own prefix. So this is a copy
  # of the nixpkgs clang wrapper with every header it needs inside. wgpu-native opens libvulkan with
  # dlopen and ignores our rpath, so libvulkan is linked outright.
  clang = pkgs.runCommand "blood-clang" {} ''
    cp -rL --no-preserve=ownership ${pkgs.clang} $out
    chmod -R u+w $out
    grep -rlF ${pkgs.clang} $out/bin $out/nix-support | xargs sed -i "s|${pkgs.clang}|$out|g"
    mkdir -p $out/include $out/lib
    ln -s ../resource-root $out/lib/clang
    for dir in ${lib.concatMapStringsSep " " (l: "${lib.getDev l}/include") ([pkgs.stdenv.cc.libc] ++ libs)} \
      ${lib.getLib pkgs.dbus}/lib/dbus-1.0/include; do
      if [ -d $dir ]; then cp -rL --no-preserve=mode $dir/. $out/include/; fi
    done
    echo "-idirafter $out/include" > $out/nix-support/libc-cflags
    echo " -DUI_LINUX_HAS_WGPU=1 -I$out/include/freetype2 -I$out/include/harfbuzz \
      -I$out/include/dbus-1.0 ${lib.concatMapStringsSep " " (l: "-L${lib.getLib l}/lib -Wl,-rpath,${lib.getLib l}/lib") libs} \
      -Wl,--push-state,--no-as-needed -lvulkan -Wl,--pop-state -Wno-unused-command-line-argument" \
      | tr -d '\n' >> $out/nix-support/cc-cflags
  '';
in
  pkgs.mkShellNoCC {
    packages = [blood clang pkgs.lld];
    BLOOD_CC = "${clang}/bin/clang";
  }
