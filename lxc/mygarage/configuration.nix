{ config, ... }: {

  imports = [
    ../../modules/services/mygarage.nix
    ../../modules/services/mygarage-rc.nix
    ../../modules/services/mygarage-sync.nix
  ];

  systemd.network.networks."50-eth0" = {
    matchConfig.Name = "eth0";
    networkConfig = {
      Address = "10.10.40.60/24";
      Gateway = "10.10.40.1";
      DNS = "10.10.40.1";
    };
    linkConfig.RequiredForOnline = "routable";
  };

  users.users.nmurray.extraGroups = [ "docker" ];

  # Stable: everyday data, port 8686
  myModules.mygarage = {
    enable = true;
    image = "ghcr.io/homelabforge/mygarage:3.11.3";
    autoStartApp = true;
  };

  # RC: testing, port 8688
  myModules.mygarageRc = {
    enable = true;
    image = "ghcr.io/homelabforge/mygarage:3.11.3";
    autoStartApp = true;
  };
  myModules.mygarageSync.enable = true;
}
