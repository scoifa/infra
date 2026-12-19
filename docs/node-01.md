# Commission node-01

## Recorded deployment

node-01 is a Raspberry Pi 4 with 4 GB RAM and a 256 GB USB SSD running
ARM64 NixOS. Operators previously used Wi-Fi and private ZeroTier remote
administration with a declarative deployment flake. The node ran Shaky Bot
under systemd with SQLite persistence. Slash-command registration succeeded,
and a separate guild provisioning apply converged to an empty diff.

These observations establish the earlier headless deployment. Current
reachability, service health, and recovery after reboot need a fresh check
during an authorized operator session. Use the approved private access
route or a local console. Keep addresses, network identifiers, token files,
and full logs in private operator records. For application operations,
use the [Discord deployment runbook](https://github.com/scoifa/discord/blob/main/docs/deployment.md).

## Verify the node before changes

For a fresh installation or recovery, use these checks with a local console
and a known-good configuration.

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

## Initial or fallback management link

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

## Optional USB recovery investigation

In an earlier test a host enumerated the Pi’s USB Ethernet gadget, but IP
connectivity remained unresolved. Use these steps when investigating that
separate fallback path.

The Pi 4's USB-C connector supports device mode and is also its power input.
During an authorized test, repeated USB resets or disconnects make power and
the data cable worth checking before IP settings, especially with the SSD
attached. Keep the link point to point with no sharing, bridging or default
route over USB. [Raspberry Pi USB gadget documentation](https://www.raspberrypi.com/news/usb-gadget-mode-in-raspberry-pi-os-ssh-over-usb/)

1. On the founder's NixOS workstation, compare the output of `lsusb` (from
   `usbutils`), `ip -br link` and `ip -br -4 addr` before and during the
   test. Identify the USB adapter and any corresponding network interface
   from the differences. If only the USB device appears, check for driver
   attachment or disconnects in the workstation's kernel log with
   `journalctl -k -b -n 50 --no-pager`.
2. Confirm the Pi's expected IPv4 address and prefix from the private
   configuration or at a console. For static addressing, use two different
   addresses in the same unused private subnet. If the Pi address remains
   unknown, record the observed interface and wait for console access
   before changing the configuration.
3. Once both sides are configured, use `ip -4 route get PI_ADDRESS` and
   confirm it selects the identified USB interface. Replace `PI_ADDRESS`
   with the verified address and `USB_IF` with the workstation interface.
   Then try `ping -I USB_IF -c 2 PI_ADDRESS` and inspect
   `ip -4 neigh show dev USB_IF`. Check the entry for the Pi address.
   An incomplete or failed entry indicates an address resolution problem.
   A fresh entry matching the Pi's interface MAC shows that address
   resolution worked. ICMP timeouts can also reflect firewall policy.
   [Linux neighbour table reference](https://man7.org/linux/man-pages/man8/ip-neighbour.8.html)
4. With reachability established, confirm SSH is listening and the
   firewall permits it only on the intended interface. Use the
   [operator SSH setup](#operator-ssh) to verify the host key and login.
   Record the adapter, reachability, login and supervised reboot results
   privately.

For a subsequent NixOS change, check the running system's boot mechanism and
pinned hardware modules before choosing a DWC2 overlay or gadget module.
The Raspberry Pi OS Imager setup assumes that OS's networking services.
Recent `nixos-hardware` revisions direct users of the former Pi 4 DWC2 option
to a firmware overlay. Check the installed revision's options before
proposing a change. [NixOS hardware module source](https://github.com/NixOS/nixos-hardware/blob/30df15cf202a5afb53eb10139ae6b8dc7ab2c920/raspberry-pi/4/dwc2.nix)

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
login, interface and key marker. Choose the interface dedicated to the private
management link. The operator module enables key-only SSH on this link.

```nix
{
  scoifa.management.interface = "enp2s0";
  scoifa.operator = {
    enable = true;
    user = "operator";
    publicKey = "REPLACE_WITH_VERIFIED_PUBLIC_KEY";
  };
}
```

For private Wi-Fi, use a [runtime NetworkManager profile](node-provisioning.md#management-access).
At the console, run `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` and
compare its output with the fingerprint displayed by the connecting client.

Set the operator's local password from the console for password-protected
`sudo`. Test the host key fingerprint, key-only login, `sudo -v` and access
from a second management session before closing the console. Remove an
operator's key and account when access ends.
