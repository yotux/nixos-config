{ config, lib, pkgs, ... }:
with lib;
let cfg = config.myModules.mqtt;
in {
  options.myModules.mqtt = {
    enable = mkEnableOption "Mosquitto MQTT broker";
  };

  config = mkIf cfg.enable {
    sops.secrets.telegraf_wican_mqtt_password = {
      sopsFile = ../../secrets/mqtt/telegraf-wican.yaml;
    };
    sops.secrets.frigate_mqtt_password = {
      sopsFile = ../../secrets/mqtt/frigate.yaml;
    };
    sops.secrets.homeassistant_mqtt_password = {
      sopsFile = ../../secrets/mqtt/homeassistant.yaml;
    };
    sops.secrets.iot_devices_mqtt_password = {
      sopsFile = ../../secrets/mqtt/iot-devices.yaml;
    };
    sops.secrets.nmurray_mqtt_password = {
      sopsFile = ../../secrets/mqtt/nmurray.yaml;
    };
    sops.secrets.shelly_mqtt_password = {
      sopsFile = ../../secrets/mqtt/shelly.yaml;
    };
    sops.secrets.wican_mqtt_password = {
      sopsFile = ../../secrets/mqtt/wican.yaml;
    };
    sops.secrets.mygarage_mqtt_password = {
      sopsFile = ../../secrets/mqtt/mygarage.yaml;
    };
    sops.secrets.ai_agent_mqtt_password = {
      sopsFile = ../../secrets/mqtt/ai-agent.yaml;
    };

    services.mosquitto = {
      enable = true;
      listeners = [
        {
          port = 1883;
          users = {
            telegraf-wican = {
              passwordFile = config.sops.secrets.telegraf_wican_mqtt_password.path;
              acl = [ "read wican/#" ];
            };
            # Full admin - Home Assistant core instance
            homeassistant = {
              passwordFile = config.sops.secrets.homeassistant_mqtt_password.path;
              acl = [ "readwrite #" ];
            };

            # Frigate - its own namespace, plus read access to HA's status topic
            frigate = {
              passwordFile = config.sops.secrets.frigate_mqtt_password.path;
              acl = [
                "readwrite frigate/#"
                "read homeassistant/status"
              ];
            };

            # Shared account for low-risk IoT devices (smart plugs, sensors, lights)
            # NOTE: adjust topic prefix below to match your actual device naming
            iot_devices = {
              passwordFile = config.sops.secrets.iot_devices_mqtt_password.path;
              acl = [ "readwrite iot/#" ];
            };

            # Shelly plug - own topic namespace under iot/
            shelly = {
              passwordFile = config.sops.secrets.shelly_mqtt_password.path;
              acl = [ 
                "readwrite iot/shelly/#"
                "readwrite shellies/#"
              ];
            };

            # Read-only account for the AI agent
            ai-agent = {
              passwordFile = config.sops.secrets.ai_agent_mqtt_password.path;
              acl = [ "read #" ];
            };

            # Personal/admin account - full access, for manual debugging and
            # monitoring from titan (renamed from the earlier "titan" test user)
            nmurray = {
              passwordFile = config.sops.secrets.nmurray_mqtt_password.path;
              acl = [ "readwrite #" ];
            };

            # WiCAN-PRO in the Cruze
	    wican = {
              passwordFile = config.sops.secrets.wican_mqtt_password.path;
              acl = [ "readwrite wican/#" ];
           };

            # MyGarage LiveLink (publishes battery/poll/reboot commands)
            mygarage = {
              passwordFile = config.sops.secrets.mygarage_mqtt_password.path;
              acl = [ "readwrite wican/#" ];
           };
          };
          settings.allow_anonymous = true;  # keep for HA/testing for now
        }
      ];
    };
    networking.firewall.allowedTCPPorts = [ 1883 ];
  };
}
