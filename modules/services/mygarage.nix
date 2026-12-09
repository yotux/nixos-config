{ config, lib, pkgs, ... }:
with lib;
let cfg = config.myModules.mygarage;
in {
  options.myModules.mygarage = {
    enable = mkEnableOption "mygarage vehicle tracker (docker, bundled postgres)";
    image = mkOption {
      type = types.str;
      description = "Pinned upstream image";
    };
    autoStartApp = mkOption {
      type = types.bool;
      default = false;   # keep false until the dump is loaded
    };
  };

  config = mkIf cfg.enable {
    virtualisation.docker.enable = true;
    virtualisation.oci-containers.backend = "docker";

    sops.secrets."mygarage_env" = {
      sopsFile = ../../secrets/mygarage/env.yaml;
      owner = "root";
    };

    systemd.tmpfiles.rules = [
      "d /var/lib/mygarage 0755 root root -"
      "d /var/lib/mygarage/data 0777 root root -"
    ];

    systemd.services.docker-network-mygarage = {
      description = "Create mygarage docker network";
      after = [ "docker.service" ];
      requires = [ "docker.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
      script = ''
        ${pkgs.docker}/bin/docker network inspect mygarage-net >/dev/null 2>&1 || \
        ${pkgs.docker}/bin/docker network create mygarage-net
      '';
    };

    virtualisation.oci-containers.containers = {
      mygarage-postgres = {
        image = "postgres:16-alpine";
        environment = { POSTGRES_DB = "mygarage"; POSTGRES_USER = "mygarage"; };
        environmentFiles = [ config.sops.secrets."mygarage_env".path ];
        volumes = [ "/var/lib/mygarage/postgres:/var/lib/postgresql/data" ];
        extraOptions = [ "--network=mygarage-net" "--network-alias=postgres" ];
      };
      mygarage = {
        image = cfg.image;
        autoStart = cfg.autoStartApp;
        dependsOn = [ "mygarage-postgres" ];
        ports = [ "8686:8686" ];
        volumes = [ "/var/lib/mygarage/data:/data" ];
        environment = { SCHEDULER_ENABLED = "true"; };   # add this
        environmentFiles = [ config.sops.secrets."mygarage_env".path ];
        extraOptions = [ "--network=mygarage-net" ];
      };
    };

    systemd.services.docker-mygarage-postgres = {
      after = [ "docker-network-mygarage.service" ];
      requires = [ "docker-network-mygarage.service" ];
    };
    systemd.services.docker-mygarage = {
      after = [ "docker-network-mygarage.service" ];
      requires = [ "docker-network-mygarage.service" ];
    };

    networking.firewall.allowedTCPPorts = [ 8686 ];
  };
}
