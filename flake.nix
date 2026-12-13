{
  description = "SCOIFA NixOS infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      sops-nix,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      evaluation = lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          self.nixosModules.node-01
          ./hosts/node-01/configuration.example.nix
          { boot.isContainer = true; }
        ];
      };
      inherit (evaluation) config;
    in
    {
      nixosModules = {
        common = ./modules/common.nix;
        node-01 = {
          imports = [
            self.nixosModules.common
            sops-nix.nixosModules.sops
            ./hosts/node-01
          ];
        };
      };

      formatter = lib.genAttrs systems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      packages.x86_64-linux.lab-vm =
        (lib.nixosSystem {
          modules = [
            { nixpkgs.hostPlatform = "x86_64-linux"; }
            self.nixosModules.common
            ./hosts/lab
          ];
        }).config.system.build.vm;

      checks = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          node-01-policy =
            assert config.system.build.toplevel.drvPath != "";
            assert config.networking.hostName == "node-01";
            assert config.networking.firewall.enable;
            assert config.networking.firewall.allowedTCPPorts == [ ];
            assert config.networking.firewall.allowedUDPPorts == [ ];
            assert config.networking.firewall.trustedInterfaces == [ "lo" ];
            assert config.networking.firewall.interfaces == { };
            assert !config.services.openssh.enable;
            assert !config.services.openssh.openFirewall;
            assert !config.services.openssh.settings.PasswordAuthentication;
            assert !config.services.openssh.settings.KbdInteractiveAuthentication;
            assert config.services.openssh.settings.PermitRootLogin == "no";
            assert config.sops.secrets == { };
            pkgs.runCommand "node-01-policy" { } "touch $out";

          backup-restore =
            pkgs.runCommand "backup-restore"
              {
                nativeBuildInputs = [
                  pkgs.diffutils
                  pkgs.restic
                ];
              }
              ''
                bash ${./scripts/rehearse-restore.sh}
                touch "$out"
              '';
        }
      );
    };
}
