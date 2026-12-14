{ config, lib, ... }:
let
  cfg = config.scoifa.backup;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  runtimePath =
    path:
    path != null
    && lib.hasPrefix "/" path
    && path != "/nix/store"
    && !lib.hasPrefix "/nix/store/" path
    && lib.all (part: part != "" && part != "." && part != "..") (
      lib.splitString "/" (lib.removePrefix "/" path)
    );
in
{
  options.scoifa.backup = {
    enable = mkEnableOption "daily restic snapshots to a reviewed repository";
    paths = mkOption {
      type = types.listOf (types.strMatching "/[^[:cntrl:]]+");
      default = [ ];
      description = "Absolute paths to include in the backup.";
    };
    repositoryFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Runtime file that contains the restic repository location.";
    };
    passwordFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Runtime file that contains the restic repository password.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.paths != [ ] && runtimePath cfg.repositoryFile && runtimePath cfg.passwordFile;
        message = "SCOIFA backup requires data paths and absolute runtime repository and password files outside the Nix store.";
      }
    ];
    services.restic.backups.scoifa = {
      inherit (cfg) paths repositoryFile passwordFile;
      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
