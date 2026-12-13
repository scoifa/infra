{ lib, pkgs, ... }:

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
    users.users.student.isNormalUser = true;
    services.getty.autologinUser = "student";
    environment.systemPackages = [ pkgs.curl ];
    documentation.nixos.enable = false;

    services.caddy = {
      enable = true;
      globalConfig = "admin off";
      virtualHosts."http://127.0.0.1:8080".extraConfig = ''
        bind 127.0.0.1
        respond "SCOIFA lab is running"
      '';
    };
  };
}
