# Development shell for the Blood port.
{pkgs ? import <nixpkgs> {}}: let
  inherit (import ./nix/toolchain.nix {inherit pkgs;}) blood clang;
in
  pkgs.mkShellNoCC {
    packages = [blood clang pkgs.lld];
    BLOOD_CC = "${clang}/bin/clang";
  }
