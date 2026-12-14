{
  pkgs,
  nixosSystem,
  nodeModule,
  pi,
  x86,
}:
let
  cluster =
    k3s:
    (nixosSystem {
      modules = [
        nodeModule
        {
          nixpkgs.hostPlatform = "x86_64-linux";
          system.stateVersion = "26.11";
          scoifa.management.interface = "enp2s0";
          scoifa.k3s = k3s;
        }
      ];
    }).config;
  server = cluster {
    enable = true;
    nodeAddress = "192.168.77.10";
  };
  agent = cluster {
    enable = true;
    role = "agent";
    nodeAddress = "192.168.77.11";
    serverAddress = "192.168.77.10";
    tokenFile = "/run/secrets/k3s-token";
    allowPeers = true;
  };
  defaultSecure =
    config:
    config.networking.firewall.enable
    && config.networking.firewall.allowedTCPPorts == [ ]
    && config.networking.firewall.interfaces == { }
    && !config.services.openssh.enable
    && !config.services.k3s.enable
    && !config.services.sysstat.enable
    && config.services.restic.backups == { };
in
assert pi.nixpkgs.hostPlatform.system == "aarch64-linux";
assert x86.nixpkgs.hostPlatform.system == "x86_64-linux";
assert pi.boot.loader.generic-extlinux-compatible.enable;
assert x86.boot.loader.systemd-boot.enable;
assert defaultSecure pi && defaultSecure x86;
assert server.services.k3s.enable && server.services.k3s.role == "server";
assert server.networking.firewall.allowedTCPPorts == [ ];
assert server.networking.firewall.interfaces.enp2s0.allowedTCPPorts == [ 6443 ];
assert builtins.elem "--bind-address=192.168.77.10" server.services.k3s.extraFlags;
assert builtins.elem "--write-kubeconfig-mode=0600" server.services.k3s.extraFlags;
assert
  server.services.k3s.disable == [
    "servicelb"
    "traefik"
  ];
assert agent.services.k3s.enable && agent.services.k3s.role == "agent";
assert agent.services.k3s.serverAddr == "https://192.168.77.10:6443";
assert agent.services.k3s.tokenFile == "/run/secrets/k3s-token";
assert agent.networking.firewall.allowedTCPPorts == [ ];
assert agent.networking.firewall.interfaces.enp2s0.allowedTCPPorts == [ 10250 ];
assert agent.networking.firewall.interfaces.enp2s0.allowedUDPPorts == [ 8472 ];
pkgs.runCommand "node-kit-policy" { } "touch $out"
