{ config, lib, ... }:
let
  cfg = config.scoifa.management;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
in
{
  options.scoifa.management = {
    interface = mkOption {
      type = types.nullOr (types.strMatching "[A-Za-z][A-Za-z0-9_.-]{0,14}");
      default = null;
      example = "enp2s0";
      description = "Dedicated private management interface.";
    };
    useDHCP = mkEnableOption "DHCP on the management interface";
    networkManager = mkEnableOption "NetworkManager for a private runtime profile on the management interface";
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.interface != "lo" && ((cfg.useDHCP || cfg.networkManager) -> cfg.interface != null);
          message = "SCOIFA management networking requires a dedicated non-loopback interface.";
        }
        {
          assertion = !(cfg.useDHCP && cfg.networkManager);
          message = "Configure DHCP in the NetworkManager profile when using NetworkManager.";
        }
      ];
    }
    (mkIf (cfg.interface != null) {
      networking = {
        useDHCP = lib.mkDefault false;
        interfaces.${cfg.interface} = mkIf (!cfg.networkManager) { inherit (cfg) useDHCP; };
        networkmanager = mkIf cfg.networkManager {
          enable = true;
          unmanaged = [
            "*"
            "except:interface-name:${cfg.interface}"
          ];
        };
      };
    })
  ];
}
