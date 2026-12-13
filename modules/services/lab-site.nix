{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.scoifa.labSite;
  health = pkgs.writeShellScriptBin "lab-health" ''
    if ! ${lib.getExe pkgs.curl} --noproxy '*' --fail --silent --show-error --max-time 3 \
      http://127.0.0.1:8080/healthz > /dev/null; then
      echo 'Lab is unhealthy. Check caddy.service and its journal in the guest.' >&2
      exit 1
    fi
    echo 'Lab is healthy.'
  '';
in
{
  options.scoifa.labSite = {
    enable = lib.mkEnableOption "the loopback-only SCOIFA lab site";
    root = lib.mkOption {
      type = lib.types.path;
      description = "Static fixture directory to copy into the Nix store.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ health ];

    services.caddy = {
      enable = true;
      globalConfig = "admin off";
      virtualHosts."http://127.0.0.1:8080".extraConfig = ''
        bind 127.0.0.1
        respond /healthz "ok" 200
        root * ${cfg.root}
        file_server
      '';
    };

    systemd.services.scoifa-lab-health = {
      description = "Check the SCOIFA lab loopback listener";
      after = [ "caddy.service" ];
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        NoNewPrivileges = true;
        ExecStart = "${health}/bin/lab-health";
      };
    };
  };
}
