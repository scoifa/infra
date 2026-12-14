{ config, lib, ... }:
let
  cfg = config.scoifa.k3s;
  inherit (config.scoifa.management) interface;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  server = cfg.role == "server";
  octet = "([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])";
  privateIPv4 = types.strMatching "(10[.]${octet}|172[.](1[6-9]|2[0-9]|3[01])|192[.]168)[.]${octet}[.]${octet}";
  runtimeToken =
    cfg.tokenFile != null
    && lib.hasPrefix "/run/" cfg.tokenFile
    && lib.all (part: part != "" && part != "." && part != "..") (
      lib.splitString "/" (lib.removePrefix "/run/" cfg.tokenFile)
    );
in
{
  options.scoifa.k3s = {
    enable = mkEnableOption "K3s on the private management link";
    role = mkOption {
      type = types.enum [
        "server"
        "agent"
      ];
      default = "server";
      description = "K3s topology role. A server runs workloads by default.";
    };
    nodeAddress = mkOption {
      type = types.nullOr privateIPv4;
      default = null;
      example = "192.168.77.10";
      description = "Private IPv4 address assigned to the management interface.";
    };
    serverAddress = mkOption {
      type = types.nullOr privateIPv4;
      default = null;
      description = "Private IPv4 address of the server an agent should join.";
    };
    tokenFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/secrets/k3s-token";
      description = "Absolute runtime path under /run to a root-owned K3s token file.";
    };
    allowPeers = mkEnableOption "K3s worker and VXLAN traffic on the private cluster link";
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = interface != null && interface != "lo" && cfg.nodeAddress != null;
        message = "K3s requires a private IPv4 address on a dedicated SCOIFA management interface.";
      }
      {
        assertion =
          if server then
            cfg.serverAddress == null
          else
            cfg.serverAddress != null && runtimeToken && cfg.allowPeers;
        message = "Agents require a private server address, a runtime token and explicitly enabled peer traffic. The initial server is standalone.";
      }
      {
        assertion = cfg.tokenFile == null || runtimeToken;
        message = "Provide K3s tokens through an absolute runtime path under /run.";
      }
    ];

    services.k3s = {
      inherit (cfg) enable role tokenFile;
      serverAddr = lib.optionalString (cfg.serverAddress != null) "https://${cfg.serverAddress}:6443";
      disable = lib.optionals server [
        "servicelb"
        "traefik"
      ];
      extraFlags = [
        "--node-ip=${toString cfg.nodeAddress}"
        "--flannel-iface=${toString interface}"
      ]
      ++ lib.optionals server [
        "--bind-address=${toString cfg.nodeAddress}"
        "--advertise-address=${toString cfg.nodeAddress}"
        "--tls-san=${toString cfg.nodeAddress}"
        "--write-kubeconfig-mode=0600"
      ];
    };

    networking.firewall.interfaces.${interface} = {
      allowedTCPPorts = lib.optional server 6443 ++ lib.optional cfg.allowPeers 10250;
      allowedUDPPorts = lib.optional cfg.allowPeers 8472;
    };
  };
}
