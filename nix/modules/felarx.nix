{ flake }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.felarx;
  dbUrl = "postgresql:///felarx?host=/run/postgresql";
  backupScript = pkgs.writeShellScript "felarx-backup" ''
    exec ${pkgs.nushell}/bin/nu ${./scripts/backup.nu} \
      --db-url "${dbUrl}" \
      --backup-dir "${cfg.backup.directory}" \
      --keep ${toString cfg.backup.keep}
  '';
in
{
  options.services.felarx = {
    enable = lib.mkEnableOption "Felarx project management server";

    package = lib.mkOption {
      type = lib.types.package;
      default = flake.packages.${pkgs.stdenv.hostPlatform.system}.felarx;
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
    };

    rootSecretKeyFile = lib.mkOption {
      type = lib.types.path;
      description = "Path to a file containing the root secret key (never put plaintext in Nix store).";
    };

    backup = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
      directory = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/felarx/backups";
      };
      keep = lib.mkOption {
        type = lib.types.int;
        default = 2;
      };
      schedule = lib.mkOption {
        type = lib.types.str;
        default = "daily";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    services.postgresql = {
      enable = true;
      ensureDatabases = [ "felarx" ];
      ensureUsers = [
        {
          name = "felarx";
          ensureDBOwnership = true;
        }
      ];
    };

    users.users.felarx = {
      isSystemUser = true;
      group = "felarx";
      home = "/var/lib/felarx";
      createHome = true;
    };
    users.groups.felarx = { };

    systemd.services.felarx = {
      description = "Felarx Project Management Server";
      after = [
        "network.target"
        "postgresql.service"
      ];
      requires = [ "postgresql.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        User = "felarx";
        Group = "felarx";
        StateDirectory = "felarx";
        LoadCredential = "root_key:${cfg.rootSecretKeyFile}";
        Restart = "on-failure";
      };
      environment = {
        FELARX_HOST = cfg.host;
        FELARX_PORT = toString cfg.port;
        FELARX_DATABASE_URL = dbUrl;
        FELARX_PUBLIC_DIR = "${cfg.package}/share/felarx/public";
      };
      script = ''
        export FELARX_ROOT_SECRET_KEY="$(cat "$CREDENTIALS_DIRECTORY/root_key")"
        exec ${cfg.package}/bin/felarx
      '';
    };

    systemd.services.felarx-backup = lib.mkIf cfg.backup.enable {
      description = "Felarx rolling keep-${toString cfg.backup.keep} Postgres backup";
      after = [ "postgresql.service" ];
      serviceConfig = {
        Type = "oneshot";
        User = "felarx";
        Group = "felarx";
        ExecStart = backupScript;
      };
    };

    systemd.timers.felarx-backup = lib.mkIf cfg.backup.enable {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.backup.schedule;
        Persistent = true;
      };
    };
  };
}
