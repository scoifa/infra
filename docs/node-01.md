# Commission node-01

1. Confirm the Pi model and board revision, supported system architecture,
   storage medium, firmware and boot method. Verify console access and prepare
   recovery media appropriate to that model.
2. Record the installation release for `system.stateVersion`. Keep that value
   on later upgrades. Create and review a hardware module on the device with
   its actual boot settings and filesystems. Redact private deployment details
   before sharing. Keep site-specific overrides in a local or private flake.
3. Wire a NixOS configuration in the deployment flake with the confirmed
   `nixpkgs.hostPlatform`. Import `infra.nixosModules.node-01`, the hardware
   module, and an operator module that sets the installation state version.
4. From the console, create named operator accounts and configure any SSH
   access as described below. Keep SSH disabled until keys and the management
   network are ready.
5. Set up [SOPS](secrets.md) only when a service needs secrets. Verify the
   firewall and rehearse [deployment and rollback](operations.md) with console
   access. Record the working configuration and test recovery after reboot.

## Deployment flake

Once you have reviewed the device's hardware configuration, use a flake like
this in the deployment checkout. Put the confirmed `nixpkgs.hostPlatform` in
the hardware module and the installation state version in the operator
module. Commit the deployment lockfile to pin the reviewed inputs.

```nix
{
  inputs = {
    infra.url = "github:scoifa/infra";
    nixpkgs.follows = "infra/nixpkgs";
  };

  outputs = { infra, nixpkgs, ... }: {
    nixosConfigurations.node-01 = nixpkgs.lib.nixosSystem {
      modules = [
        infra.nixosModules.node-01
        ./hardware-configuration.nix
        ./operator.nix
      ];
    };
  };
}
```

## Operator SSH

Each operator generates a passphrase-protected key on their own workstation
with `ssh-keygen -t ed25519` and shares only the `.pub` file. Verify ownership
and the fingerprint over a trusted channel before accepting the key.

Add a named operator in the deployment's private module. Replace the example
login, interface and key marker. Use an interface dedicated to a trusted
management network. The shared default keeps SSH's automatic firewall opening
disabled.

```nix
{
  users.users.operator = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [ "REPLACE_WITH_VERIFIED_PUBLIC_KEY" ];
  };

  services.openssh.enable = true;
  networking.firewall.interfaces."MANAGEMENT_INTERFACE".allowedTCPPorts = [ 22 ];
}
```

Set the operator's local password from the console for password-protected
`sudo`. Test the host key fingerprint, key-only login, `sudo -v` and access
from a second management session before closing the console. Remove an
operator's key and account when access ends.
