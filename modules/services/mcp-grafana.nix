{ config, lib, pkgs, ... }:
with lib;
let cfg = config.myModules.mcpGrafana;
in {
  options.myModules.mcpGrafana = {
    enable = mkEnableOption "Grafana MCP server (read-only, streamable HTTP)";
    allowedHosts = mkOption {
      type = types.listOf types.str;
      description = "Host header values clients may use, including the port";
    };
  };

  config = mkIf cfg.enable {
    # Holds GRAFANA_SERVICE_ACCOUNT_TOKEN=... and MCP_GRAFANA_SERVER_TOKEN=...
    sops.secrets.mcp_grafana_env = {
      sopsFile = ../../secrets/mcp/grafana.yaml;
    };

    systemd.services.mcp-grafana = {
      description = "Grafana MCP server";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      environment.GRAFANA_URL = "http://10.10.40.41:3000";
      serviceConfig = {
        ExecStart = concatStringsSep " " [
          "${pkgs.mcp-grafana}/bin/mcp-grafana"
          "--transport streamable-http"
          "--address 0.0.0.0:8000"
          "--allowed-hosts ${concatStringsSep "," cfg.allowedHosts}"
          "--enabled-tools search,datasource,dashboard,influxdb"
          "--disable-write"
        ];
        EnvironmentFile = config.sops.secrets.mcp_grafana_env.path;
        DynamicUser = true;
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    networking.firewall.allowedTCPPorts = [ 8000 ];
  };
}
