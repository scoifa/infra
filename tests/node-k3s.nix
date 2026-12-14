{ pkgs, nodeModule }:
pkgs.testers.runNixOSTest {
  name = "scoifa-private-k3s";

  defaults = {
    virtualisation = {
      restrictNetwork = true;
      vlans = [
        1
        2
      ];
    };
    networking.useDHCP = false;
  };

  nodes = {
    server =
      { config, ... }:
      {
        imports = [ nodeModule ];
        virtualisation = {
          cores = 2;
          memorySize = 2048;
        };
        scoifa = {
          management.interface = "eth1";
          k3s = {
            enable = true;
            nodeAddress = (builtins.head config.networking.interfaces.eth1.ipv4.addresses).address;
          };
        };
      };
    client = { pkgs, ... }: { environment.systemPackages = [ pkgs.netcat-openbsd ]; };
  };

  testScript =
    { nodes, ... }:
    let
      management = (builtins.head nodes.server.networking.interfaces.eth1.ipv4.addresses).address;
      other = (builtins.head nodes.server.networking.interfaces.eth2.ipv4.addresses).address;
    in
    ''
      start_all()
      server.wait_for_unit("k3s.service", timeout=240)
      kubectl = "k3s kubectl --server https://${management}:6443"
      server.wait_until_succeeds(f"{kubectl} get --raw=/readyz | grep -qx ok", timeout=120)
      server.succeed(f"{kubectl} wait --for=condition=Ready node/server --timeout=90s")
      server.succeed("test $(stat -c %a /etc/rancher/k3s/k3s.yaml) = 600")
      listeners = set(server.succeed("ss -Hltn sport = :6443 | awk '{print $4}'").split())
      assert "${management}:6443" in listeners, listeners
      assert listeners <= {"${management}:6443", "127.0.0.1:6443", "[::1]:6443"}, listeners
      client.succeed("ping -c 1 ${other}")
      client.succeed("nc -z -w 3 ${management} 6443")
      client.fail("nc -z -w 3 ${other} 6443")

      with subtest("firewall allows the API port on the management link only"):
          server.succeed("systemctl stop k3s.service")
          server.succeed("systemd-run --unit=scoifa-firewall-check --service-type=exec ${pkgs.netcat-openbsd}/bin/nc -4 -lk 0.0.0.0 6443")
          server.wait_until_succeeds("ss -Hltn sport = :6443 | grep -F 0.0.0.0:6443")
          client.succeed("nc -z -w 3 ${management} 6443")
          client.fail("nc -z -w 3 ${other} 6443")
    '';
}
