{ lib, pkgs, ... }:

let
  resources = pkgs.writeShellScriptBin "lab-resources" ''
    set -e
    printf 'Guest CPUs: %s\n' "$(${pkgs.coreutils}/bin/nproc)"
    ${pkgs.procps}/bin/uptime
    ${pkgs.procps}/bin/free -m
    ${pkgs.coreutils}/bin/df -h / /tmp
    printf 'Caddy: '
    ${pkgs.systemd}/bin/systemctl is-active caddy.service || true
  '';
  restoreDrill = pkgs.writeShellScriptBin "lab-restore-drill" ''
    export PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.diffutils
        pkgs.restic
      ]
    }
    exec ${pkgs.bash}/bin/bash ${../../scripts/rehearse-restore.sh}
  '';
in

{
  networking.hostName = "scoifa-lab";
  system.stateVersion = "26.11";

  virtualisation.vmVariant = {
    virtualisation = {
      cores = 2;
      memorySize = 1024;
      graphics = false;
      diskImage = null;
      useNixStoreImage = true;
      sharedDirectories = lib.mkForce { };
      qemu = {
        package = pkgs.qemu_test;
        networkingOptions = lib.mkForce [ "-nic none" ];
      };
    };

    networking.useDHCP = false;
    imports = [ ../../modules/services/lab-site.nix ];

    users.users.student = {
      isNormalUser = true;
      extraGroups = [ "systemd-journal" ];
    };
    services.getty.autologinUser = "student";
    environment.systemPackages = [
      pkgs.curl
      resources
      restoreDrill
    ];
    documentation.nixos.enable = false;

    scoifa.labSite = {
      enable = true;
      root = ./projects;
    };
    security.sudo.extraRules = [
      {
        users = [ "student" ];
        commands =
          map
            (args: {
              command = "/run/current-system/sw/bin/systemctl ${args}";
              options = [
                "NOPASSWD"
                "NOSETENV"
              ];
            })
            [
              "stop caddy.service"
              "start caddy.service"
              "start scoifa-lab-health.service"
              "poweroff"
            ];
      }
    ];
  };
}
