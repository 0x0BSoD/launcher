{pkgs}: let
  inherit (pkgs) lib;
  inherit (import ./toolchain.nix {inherit pkgs;}) blood clang;

  # The build sandbox has no network, so the packages in package.lock are fetched here.
  # After changing package.lock, set outputHash to lib.fakeHash and copy the hash Nix reports.
  deps = pkgs.stdenvNoCC.mkDerivation {
    name = "launcher-deps";
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [../package.blood ../package.lock];
    };
    nativeBuildInputs = [blood pkgs.gitMinimal pkgs.cacert];
    buildPhase = ''
      export HOME=$TMPDIR XDG_CACHE_HOME=$TMPDIR/cache
      blood pkg fetch
    '';
    # The git clones are not reproducible, and the build does not need them.
    installPhase = ''
      rm -rf $TMPDIR/cache/blood/v1/pkgs/git
      cp -r $TMPDIR/cache/blood/v1/pkgs $out
    '';
    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = "sha256-01xtfqfF1BbKh4Ed5Quv8n4irDDh1PDU7EuNEKY6uCo=";
  };
in
  pkgs.stdenvNoCC.mkDerivation {
    name = "launcher";
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [../package.blood ../package.lock ../config ../src];
    };
    nativeBuildInputs = [blood clang pkgs.lld];
    BLOOD_CC = "${clang}/bin/clang";
    BLOOD_OFFLINE = 1;
    configurePhase = ''
      export HOME=$TMPDIR XDG_CACHE_HOME=$TMPDIR/cache BLOOD_JOBS=$NIX_BUILD_CORES
      mkdir -p $XDG_CACHE_HOME/blood/v1
      cp -r ${deps} $XDG_CACHE_HOME/blood/v1/pkgs
      chmod -R u+w $XDG_CACHE_HOME
    '';
    buildPhase = "blood --frozen build launcher.main -o launcher";
    doCheck = true;
    checkPhase = "blood --frozen test";
    installPhase = "install -Dm755 launcher $out/bin/launcher";
    # Keep the rpath that the clang wrapper sets: some libraries are opened with dlopen.
    dontPatchELF = true;
    # cliphist and wl-copy are looked up in PATH at run time.
    meta = {
      description = "Small application launcher for Wayland";
      homepage = "https://github.com/0x0BSoD/launcher";
      mainProgram = "launcher";
      platforms = ["x86_64-linux"];
    };
  }
