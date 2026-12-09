{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.myModules.mygarageSync;
  docker = "${pkgs.docker}/bin/docker";
  src = cfg.source;
  dst = "mygarage-rc";   # fixed on purpose: this job can only ever overwrite RC
in {
  options.myModules.mygarageSync = {
    enable = mkEnableOption "one-way copy of MyGarage data into the RC instance";
    source = mkOption {
      type = types.enum [ "mygarage" "mygarage-test" ];
      default = "mygarage";
      description = "Instance that holds your real data. Only read from.";
    };
    schedule = mkOption {
      type = types.nullOr types.str;
      default = null;    # manual only
      example = "Sun 03:00";
    };
  };

  config = mkIf cfg.enable {
    systemd.services.mygarage-sync = {
      description = "Copy ${src} data into ${dst}";
      after = [ "docker-${src}-postgres.service" "docker-${dst}-postgres.service" ];
      requires = [ "docker-${src}-postgres.service" "docker-${dst}-postgres.service" ];
      serviceConfig.Type = "oneshot";
      script = ''
        umask 077
        mkdir -p /var/backups/mygarage-sync
        dump=/var/backups/mygarage-sync/latest.sql

        # Dump first; if this fails, RC is left untouched.
        ${docker} exec ${src}-postgres pg_dump -U mygarage -d mygarage > "$dump.tmp"
        test -s "$dump.tmp"
        mv "$dump.tmp" "$dump"

        ${pkgs.systemd}/bin/systemctl stop docker-${dst}.service

        ${docker} exec ${dst}-postgres dropdb -U mygarage --force --maintenance-db=postgres mygarage
        ${docker} exec ${dst}-postgres createdb -U mygarage --maintenance-db=postgres mygarage
        ${docker} exec -i ${dst}-postgres psql -q -U mygarage -d mygarage -v ON_ERROR_STOP=1 < "$dump"

        ${pkgs.rsync}/bin/rsync -a --delete /var/lib/${src}/data/ /var/lib/${dst}/data/

        ${pkgs.systemd}/bin/systemctl start docker-${dst}.service
      '';
    };

    systemd.timers.mygarage-sync = mkIf (cfg.schedule != null) {
      wantedBy = [ "timers.target" ];
      timerConfig = { OnCalendar = cfg.schedule; Persistent = true; };
    };
  };
}
