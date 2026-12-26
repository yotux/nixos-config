{ config, ... }: {

  imports = [ ../../modules/services/mcp-grafana.nix ];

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
}
