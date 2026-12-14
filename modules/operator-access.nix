{ config, lib, ... }:
let
  cfg = config.scoifa.operator;
  inherit (config.scoifa.management) interface;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
in
{
  options.scoifa.operator = {
    enable = mkEnableOption "key-only SSH for a named operator on the management link";
    user = mkOption {
      type = types.nullOr (types.strMatching "[a-z_][a-z0-9_-]{0,30}");
      default = null;
      description = "Named local operator account.";
    };
    publicKey = mkOption {
      type = types.nullOr (
        types.strMatching "(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519@openssh.com|sk-ecdsa-sha2-nistp256@openssh.com) [A-Za-z0-9+/]+={0,2}( [^[:cntrl:]]*)?"
      );
      default = null;
      description = "Verified OpenSSH public key for the operator.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = interface != null && interface != "lo";
        message = "Set scoifa.management.interface before enabling SCOIFA operator SSH.";
      }
      {
        assertion = cfg.user != null && cfg.user != "root" && cfg.publicKey != null;
        message = "SCOIFA operator SSH requires a named non-root user and a public key.";
      }
    ];

    services.openssh = {
      enable = true;
      openFirewall = false;
      settings.PubkeyAuthentication = true;
    };
    networking.firewall.interfaces.${interface}.allowedTCPPorts = config.services.openssh.ports;
    users.users.${cfg.user} = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      openssh.authorizedKeys.keys = lib.optional (cfg.publicKey != null) cfg.publicKey;
    };
  };
}
