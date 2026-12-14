{
  boot.loader.grub.enable = false;
  boot.loader.systemd-boot.enable = true;

  fileSystems."/" = {
    device = "/dev/disk/by-label/scoifa-example-root";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/scoifa-example-boot";
    fsType = "vfat";
  };
}
