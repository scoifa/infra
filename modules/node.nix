{
  imports = [
    ./common.nix
    ./management-network.nix
    ./operator-access.nix
    ./services/node-resources.nix
    ./services/node-backup.nix
    ./services/k3s.nix
  ];
}
