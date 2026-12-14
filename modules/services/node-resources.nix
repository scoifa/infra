{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.scoifa.resources.enable = lib.mkEnableOption "local CPU, memory and I/O activity collection";

  config = lib.mkIf config.scoifa.resources.enable {
    services.sysstat.enable = true;
    environment.systemPackages = [ pkgs.sysstat ];
  };
}
