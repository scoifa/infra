{
  pkgs,
  nodeModule,
  sshKeys,
}:
let
  inherit (import sshKeys pkgs)
    snakeOilEd25519PrivateKey
    snakeOilEd25519PublicKey
    snakeOilPrivateKey
    ;
in
pkgs.testers.runNixOSTest {
  name = "scoifa-node-operator";

  defaults =
    { lib, ... }:
    {
      networking.useDHCP = false;
      virtualisation.restrictNetwork = lib.mkForce true;
    };

  nodes = {
    target =
      { pkgs, lib, ... }:
      {
        imports = [ nodeModule ];
        virtualisation.vlans = [
          1
          2
        ];

        environment.systemPackages = [ pkgs.diffutils ];
        users.mutableUsers = false;

        specialisation.commissioning.configuration = {
          scoifa = {
            management.interface = "eth1";
            operator = {
              enable = true;
              user = "operator";
              publicKey = snakeOilEd25519PublicKey;
            };
            resources.enable = true;
            backup = {
              enable = true;
              paths = [ "/var/lib/scoifa-fixture" ];
              repositoryFile = "/run/scoifa-fixture/repository";
              passwordFile = "/run/scoifa-fixture/password";
            };
          };
          users.users = {
            operator.extraGroups = lib.mkForce [ ];
            root.openssh.authorizedKeys.keys = [ snakeOilEd25519PublicKey ];
          };
          environment.etc."scoifa-commissioning".text = "temporary";
        };
      };

    client =
      { pkgs, ... }:
      {
        virtualisation.vlans = [
          1
          2
        ];
        environment.systemPackages = [ pkgs.netcat-openbsd ];
      };
  };

  testScript =
    { nodes, ... }:
    let
      management = (builtins.head nodes.target.networking.interfaces.eth1.ipv4.addresses).address;
      other = (builtins.head nodes.target.networking.interfaces.eth2.ipv4.addresses).address;
    in
    ''
      start_all()
      target.wait_for_unit("multi-user.target")
      client.wait_for_unit("multi-user.target")

      baseline = target.succeed("readlink -f /run/current-system").strip()
      commissioning = f"{baseline}/specialisation/commissioning"
      ssh = (
          "ssh -F /dev/null -o BatchMode=yes -o ConnectTimeout=4 "
          "-o StrictHostKeyChecking=yes -o UserKnownHostsFile=/root/test_hosts "
          "-o IdentitiesOnly=yes"
      )
      expected_login = f"{ssh} -i /root/operator operator@${management} id -un"
      client.succeed("install -m 0600 ${snakeOilEd25519PrivateKey} /root/operator")
      client.succeed("install -m 0600 ${snakeOilPrivateKey} /root/untrusted")

      with subtest("Default boot has no listener"):
          client.wait_until_succeeds("ping -c 1 ${management}", timeout=30)
          client.wait_until_succeeds("ping -c 1 ${other}", timeout=30)
          target.succeed("test -z \"$(ss -H -ltn sport = :22)\"")
          client.fail("nc -z -w 3 ${management} 22")

      with subtest("Activate and authenticate on the management link"):
          target.succeed(f"{commissioning}/bin/switch-to-configuration test")
          target.wait_for_unit("sshd.service")
          target.succeed("grep -qx temporary /etc/scoifa-commissioning")
          host_key = target.succeed("cat /etc/ssh/ssh_host_ed25519_key.pub").strip()
          client.succeed(f"printf '%s %s\\n' '${management}' '{host_key}' > /root/test_hosts")
          assert client.succeed(expected_login).strip() == "operator"

      with subtest("Reject root, unknown keys, password authentication and the other link"):
          client.fail(
              f"{ssh} -i /root/operator root@${management} true",
              f"{ssh} -i /root/untrusted operator@${management} true",
              "nc -z -w 3 ${other} 22",
          )
          policy = target.succeed(
              "${pkgs.lib.getExe' pkgs.openssh "sshd"} -T -f /etc/ssh/sshd_config"
          ).lower().splitlines()
          for expected in (
              "permitrootlogin no",
              "passwordauthentication no",
              "kbdinteractiveauthentication no",
              "pubkeyauthentication yes",
          ):
              assert expected in policy, f"Missing effective sshd setting: {expected}"

      with subtest("Restart SSH and rehearse backup and recovery"):
          target.succeed("systemctl restart sshd.service")
          assert client.succeed(expected_login).strip() == "operator"
          target.wait_for_unit("sysstat.service")
          target.succeed(
              "install -d -m 0700 /run/scoifa-fixture /var/lib/scoifa-fixture",
              "umask 077; echo /run/scoifa-fixture/archive > /run/scoifa-fixture/repository",
              "umask 077; echo fixture-only > /run/scoifa-fixture/password",
              "echo 'Synthetic node backup' > /var/lib/scoifa-fixture/example.txt",
              "restic-scoifa init",
              "systemctl start restic-backups-scoifa.service",
              "restic-scoifa restore latest --target /run/scoifa-fixture/restore",
              "cmp /var/lib/scoifa-fixture/example.txt /run/scoifa-fixture/restore/var/lib/scoifa-fixture/example.txt",
          )
          target.succeed(f"{baseline}/bin/switch-to-configuration test")
          target.succeed(
              "test ! -e /etc/scoifa-commissioning",
              "test ! -e /etc/ssh/authorized_keys.d/operator",
              "test -z \"$(ss -H -ltn sport = :22)\"",
          )
          target.fail("getent passwd operator")
          client.fail("nc -z -w 3 ${management} 22")

      with subtest("Clean reboot returns to the default generation"):
          target.succeed(f"{commissioning}/bin/switch-to-configuration test")
          target.wait_for_unit("sshd.service")
          before = target.succeed("cat /proc/sys/kernel/random/boot_id")
          target.reboot()
          target.wait_for_shutdown()
          target.start()
          target.wait_for_unit("multi-user.target")

          client.wait_until_succeeds("ping -c 1 ${management}", timeout=30)
          assert target.succeed("cat /proc/sys/kernel/random/boot_id") != before
          assert target.succeed("readlink -f /run/current-system").strip() == baseline
          target.succeed(
              "test ! -e /etc/scoifa-commissioning",
              "test ! -e /etc/ssh/authorized_keys.d/operator",
              "test -z \"$(ss -H -ltn sport = :22)\"",
          )
          target.fail("getent passwd operator")
          client.fail("nc -z -w 3 ${management} 22")
    '';
}
