{ lib, ... }:
{
  nixpkgs.hostPlatform = "aarch64-linux";

  # The deployed hardware module supplies the boot loader and filesystem layout.
  boot.loader.grub.enable = lib.mkDefault false;
}
