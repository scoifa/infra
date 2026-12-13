# Commission node-01

The Raspberry Pi 4 has booted NixOS and has a 256 GB USB SSD. The existing
installation is the reference for boot, data and state version. Headless
networking is unverified. Run commissioning from the local console when you
have physical access.

1. Record the board revision, architecture, current NixOS release, boot
   method and mounted filesystems. Useful read-only commands are
   `nixos-version`, `uname -m`, `lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS` and
   `findmnt`. Review the existing NixOS configuration and confirm it matches
   the running installation. Check that you have a console and a way to boot
   a known-good generation.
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

## First management link

Start with a direct Ethernet connection between the Pi and an operator
workstation, or use a private network you are authorized to administer.
Use `ip -br link` and `ip -br addr` from the Pi console to identify the
interface and addresses. For a direct cable with no DHCP server, assign
static addresses in the same unused private subnet on the two ends, with
no default gateway on that link. Keep the console open while you verify
reachability and configure SSH on the dedicated interface.

The college Wi-Fi uses a captive portal. Ask campus IT which wired, device
registration or other sanctioned option is available before using the Pi
on that network. Keep a locally reachable console or private link for
recovery. Record the approved access method in the private operator notes.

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
