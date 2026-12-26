{ config, lib, ... }: {

  imports = [ ../../modules/services/mcp-grafana.nix ];

  # let Nix set the hostname instead of Proxmox
  proxmoxLXC.manageHostName = true;
  networking.hostName = lib.mkForce "mcp";

  systemd.network.networks."50-eth0" = {
    matchConfig.Name = "eth0";
    networkConfig = {
      Address = "10.10.40.80/24";
      Gateway = "10.10.40.1";
      DNS = "10.10.40.1";
    };
    linkConfig.RequiredForOnline = "routable";
  };

  myModules.mcpGrafana = {
    enable = true;
    allowedHosts = [ "10.10.40.80:8000" "mcp:8000" ];
  };
  systemd.services.mcp-grafana.environment.GRAFANA_USAGE_STATS = "disabled";
}
