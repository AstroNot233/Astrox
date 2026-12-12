{
  description = "Flake of kay@astrox for AstroNot233";
  inputs = {
    nixpkgs = {
      type = "git";
      url = "ssh://git@github.com/NixOS/nixpkgs.git";
      ref = "nixos-unstable";
      shallow = true;
    };
    home-manager = {
      type = "git";
      url = "ssh://git@github.com/nix-community/home-manager.git";
      ref = "master";
      shallow = true;
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plangothic = {
      type = "git";
      url = "ssh://git@codeberg.org/AstroNot233/Plangothic.nix.git";
      shallow = true;
      inputs.nixpkgs.follows = "nixpkgs";
    };
    kbdstat = {
      type = "git";
      url = "ssh://git@codeberg.org/AstroNot233/KbdStat.git";
      shallow = true;
      inputs.nixpkgs.follows = "nixpkgs";
    };
    axlmc = {
      type = "git";
      url = "ssh://git@github.com/Axolotl-Launcher/Axolotl.git";
      rev = "f0e995afb03a757da3833caf0d625df26522df89";
      shallow = true;
    };
    qq = {
      type = "git";
      url = "ssh://git@github.com/SHORiN-KiWATA/linuxqq-wayland-fix.git";
      shallow = true;
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs:
    let
      globalArgs = inputs // {
        assets = import ./assets;
        hostPlatform = "x86_64-linux";
      };
    in
    with globalArgs;
    {
      nixosConfigurations = {
        astrox = nixpkgs.lib.nixosSystem {
          specialArgs = globalArgs;
          modules = [
            ./nixpkgs
            ./hardware-config.nix
            ./os
          ];
        };
      };
      homeConfigurations = {
        kay = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${hostPlatform};
          extraSpecialArgs = globalArgs;
          modules = [
            ./nixpkgs
            axlmc.homeModules
            kbdstat.homeModules.default
            qq.homeModules.default
            ./home
          ];
        };
      };
      devShells = {
        ${hostPlatform}.default = nixpkgs.legacyPackages.${hostPlatform}.mkShell {
          packages = with nixpkgs.legacyPackages.${hostPlatform}; [
            go
            pnpm
            python3
          ];
        };
      };
      formatter = {
        ${hostPlatform} = nixpkgs.legacyPackages.${hostPlatform}.nixfmt;
      };
    };
}
