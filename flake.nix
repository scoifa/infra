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
      piImage = lib.nixosSystem {
        modules = [
          self.nixosModules.node
          self.nixosModules.raspberry-pi-4
          (nixpkgs + "/nixos/modules/installer/sd-card/sd-image-aarch64.nix")
          {
            networking.hostName = "scoifa-pi-image";
            system.stateVersion = "26.11";
          }
        ];
      };
      x86Example = lib.nixosSystem {
        modules = [
          self.nixosModules.node
          self.nixosModules.generic-x86_64
          ./hosts/node-profiles/x86_64-example.nix
          {
            networking.hostName = "scoifa-node-example";
            system.stateVersion = "26.11";
          }
        ];
      };
      lab = lib.nixosSystem {
        modules = [
          { nixpkgs.hostPlatform = "x86_64-linux"; }
          self.nixosModules.common
          ./hosts/lab
        ];
      };
      guest = lab.config.virtualisation.vmVariant;
      labPkgs = nixpkgs.legacyPackages.x86_64-linux;
      nodeKitShell =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.mkShell {
          packages = [ pkgs.go_1_26 ];
          GOTOOLCHAIN = "local";
        };
      scoifactl =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.buildGo126Module {
          pname = "scoifactl";
          version = "0.2.0-dev";
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./cmd
              ./internal
              ./go.mod
              ./go.sum
            ];
          };
          vendorHash = "sha256-QmZ50YKBqVJzBjeczf/Sy1VRhNcS9fHaqOZZKx2RB0o=";
          subPackages = [ "cmd/scoifactl" ];
          env.CGO_ENABLED = "0";
        };
      labRunner = labPkgs.writeShellScriptBin "run-scoifa-lab-vm" ''
        set -eu
        if (( $# )); then
          echo 'This launch uses the fixed SCOIFA guest configuration and accepts no arguments.' >&2
          exit 2
        fi

        unset NIX_DISK_IMAGE QEMU_OPTS QEMU_NET_OPTS QEMU_KERNEL_PARAMS NIXPKGS_QEMU_KERNEL_scoifa_lab
        TMPDIR=$(${labPkgs.coreutils}/bin/mktemp -d scoifa-lab.XXXXXXXX --tmpdir)
        export TMPDIR USE_TMPDIR=1
        trap '${labPkgs.coreutils}/bin/rm -rf -- "$TMPDIR"' EXIT
        ${lab.config.system.build.vm}/bin/run-scoifa-lab-vm
      '';
      piImageVerifier =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.writeShellApplication {
          name = "verify-pi-image";
          runtimeInputs = with pkgs; [
            coreutils
            e2fsprogs
            gnugrep
            gawk
            jq
            mtools
            util-linux
            zstd
          ];
          text = builtins.readFile ./scripts/verify-pi-image.sh;
        };
    in
    {
      nixosModules = {
        common = ./modules/common.nix;
        node = ./modules/node.nix;
        raspberry-pi-4 = ./hosts/node-profiles/raspberry-pi-4.nix;
        generic-x86_64 = ./hosts/node-profiles/generic-x86_64.nix;
        node-01 = {
          imports = [
            self.nixosModules.node
            sops-nix.nixosModules.sops
            ./hosts/node-01
          ];
        };
      };

      nixosConfigurations = {
        node-pi-image = piImage;
        node-x86-example = x86Example;
      };

      formatter = lib.genAttrs systems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      packages = {
        x86_64-linux = {
          verify-pi-image = piImageVerifier "x86_64-linux";
          node-k3s-test = import ./tests/node-k3s.nix {
            pkgs = labPkgs;
            nodeModule = self.nixosModules.node;
          };
          lab-vm = labRunner;
          scoifactl = scoifactl "x86_64-linux";
          node-operator-test = import ./tests/node-operator.nix {
            pkgs = labPkgs;
            nodeModule = self.nixosModules.node;
            sshKeys = nixpkgs + "/nixos/tests/ssh-keys.nix";
          };
        };
        aarch64-linux = {
          scoifactl = scoifactl "aarch64-linux";
          raspberry-pi-4-image = piImage.config.system.build.sdImage;
          verify-pi-image = piImageVerifier "aarch64-linux";
        };
      };

      apps.x86_64-linux.lab = {
        type = "app";
        program = "${self.packages.x86_64-linux.lab-vm}/bin/run-scoifa-lab-vm";
        meta.description = "Start the isolated SCOIFA Lab VM";
      };

      devShells = {
        x86_64-linux = {
          lab = labPkgs.mkShellNoCC {
            packages = [ labPkgs.python3 ];
          };
          node-kit = nodeKitShell "x86_64-linux";
        };
        aarch64-linux.node-kit = nodeKitShell "aarch64-linux";
      };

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

          node-kit-policy = import ./tests/node-policy.nix {
            inherit pkgs;
            inherit (lib) nixosSystem;
            nodeModule = self.nixosModules.node;
            pi = piImage.config;
            x86 = x86Example.config;
          };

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
        // lib.optionalAttrs (lib.hasSuffix "-linux" system) {
          pi-image-verifier = self.packages.${system}.verify-pi-image;
        }
        // lib.optionalAttrs (system == "x86_64-linux") {
          lab-isolation =
            assert guest.virtualisation.qemu.networkingOptions == [ "-nic none" ];
            assert guest.virtualisation.sharedDirectories == { };
            assert guest.virtualisation.diskImage == null;
            assert guest.virtualisation.useNixStoreImage;
            assert !guest.services.openssh.enable;
            assert guest.networking.firewall.allowedTCPPorts == [ ];
            assert guest.services.caddy.enable;
            assert lib.elem "admin off" (lib.splitString "\n" guest.services.caddy.globalConfig);
            pkgs.runCommand "lab-isolation" { } "touch $out";
        }
      );
    };
}
