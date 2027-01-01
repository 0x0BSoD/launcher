{
  description = "Small application launcher for Wayland";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    packages.${system}.default = import ./nix/package.nix {inherit pkgs;};
    devShells.${system}.default = import ./shell.nix {inherit pkgs;};
  };
}
