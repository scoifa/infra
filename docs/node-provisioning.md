# Provision a SCOIFA node

Use the pinned infrastructure flake with a private deployment flake. Import `nixosModules.node`, the matching platform module, and a separate hardware module for the actual machine. For node-01, use `nixosModules.node-01` in place of `nixosModules.node`. It supplies the shared node modules plus the existing hostname and SOPS integration. Set `system.stateVersion` to the release used for that machine's first installation.

| Platform | Import | Evaluate an example |
| --- | --- | --- |
| Raspberry Pi 4, ARM64 | `nixosModules.raspberry-pi-4` | `nix eval .#nixosConfigurations.node-pi-image.config.system.build.sdImage.drvPath` |
| Generic x86-64 | `nixosModules.generic-x86_64` | `nix eval .#nixosConfigurations.node-x86-example.config.system.build.toplevel.drvPath` |

The x86 example uses synthetic filesystem labels and UEFI with systemd-boot. Select the installed machine's boot mode and filesystem identifiers in its private hardware module. The Pi platform imports no storage configuration. Its separate image output uses upstream NixOS ARM64 SD image tooling with Raspberry Pi firmware and U-Boot. An ARM64 builder can produce an ordinary compressed image in the Nix store:

```sh
nix build .#packages.aarch64-linux.raspberry-pi-4-image --no-link --print-out-paths
```

The image is an example with SSH and K3s disabled. Building it does not verify the Pi's existing USB SSD boot path. Keep the known-good install and use the [console and storage checks](node-01.md) before commissioning hardware.

## Management access

The shared defaults enable the firewall and leave SSH off. Add the private interface and a verified public key to the private deployment module, then use the existing [access procedure](node-01.md#operator-ssh). The SSH port is allowed only on the configured interface. Use a dedicated private management link. Password and keyboard-interactive SSH authentication and root SSH login remain disabled.

On a directly connected link, configure its address through `networking.interfaces.<interface>.ipv4.addresses`. If the authorized link has a DHCP server, set `scoifa.management.useDHCP = true`. For a private Wi-Fi interface, instead set `scoifa.management.networkManager = true` and configure DHCP or the static address in the runtime NetworkManager profile. Keep the profile outside the flake and Nix store. When commissioning with a console, install it as a root-owned mode-0600 file under `/etc/NetworkManager/system-connections/`. The module restricts NetworkManager to the selected interface.

## Prepare for a Pi commissioning session

Verify the downloaded or locally built image on a Linux workstation with
about 8 GiB of available scratch space. The verification reads the compressed
image, partition layout, Pi 4 device tree, U-Boot and extlinux boot entries.
Record the printed SHA-256 with the pinned flake revision and builder platform.

```sh
image=$(nix build .#packages.aarch64-linux.raspberry-pi-4-image --no-link --print-out-paths)
nix run .#verify-pi-image -- "$image"/sd-image/*.img.zst
```

Before asking for activation approval, record these checks privately:

- Identify the device and current boot and root filesystems at the console.
  Record the known-good NixOS generation and confirm recovery access. Follow
  the [node-01 procedure](node-01.md).
- Inspect RAM, disk space and SSH state with `scoifactl node inspect`. For a
  future K3s trial, look for at least 4 GB RAM and the SSD, and measure cooling
  and available space under the intended workload. Upstream's server baseline
  is 2 cores and 2 GB RAM before workloads. [K3s requirements](https://docs.k3s.io/installation/requirements)
- Verify the private management interface, named operator and console-derived
  host key. Recheck key-only login and firewall behavior in the operator VM.
- Restore a sample from the separately stored backup and confirm which
  known-good generation the console can select. Use the [restore drill](backups.md)
  and [activation checklist](node-kit.md#founder-checklist-for-the-raspberry-pi).

The image check and x86-64 VM rehearsals are workstation evidence. Actual SSD
boot, operator login and recovery on node-01 require the approved console
session before enabling K3s on that device.

## Optional services

- Set `scoifa.resources.enable = true` to collect local activity data. Use `sar` or the node inspection command to check resource usage.
- Set `scoifa.backup.enable = true` and supply `paths`, `repositoryFile`, and `passwordFile` for an encrypted, separately stored restic repository. The two file values are absolute runtime paths. Put the credentials in root-readable files outside the Nix store. Initialize the repository deliberately and use the [restore drill](backups.md) before relying on the daily timer.
- K3s is opt-in. An approved single-node installation can set `scoifa.k3s.enable = true` and `nodeAddress` to the private IPv4 address on the selected management interface. The server uses the default embedded SQLite datastore, exposes the API on that interface and disables packaged Traefik and ServiceLB. The local root-owned administrator kubeconfig uses mode `0600`. From a local console, target the configured private endpoint with `sudo k3s kubectl --server https://PRIVATE_ADDRESS:6443 get nodes`.
- An agent sets `role = "agent"`, `nodeAddress`, `serverAddress` and its root-owned token file under `/run`. Enable `allowPeers` on each node that needs cluster peer traffic. This allows kubelet and Flannel VXLAN traffic on the private management link. Use a dedicated cluster link or properly isolated private segment. The physical Pi remains subject to the same console, access, capacity and deployment checks.

## Run the disposable operator rehearsal

On x86-64 Linux with read/write access to `/dev/kvm`, run:

```sh
nix build -L .#node-operator-test --no-link
nix build -L .#node-k3s-test --no-link
```

The test uses two separate disposable NixOS guests on isolated virtual links. It checks the default SSH state, console-verified host identity, named key-only authentication, firewall separation, temporary activation and rollback, service restart, a synthetic backup and restore, and a clean reboot. The existing Lab VM is independent of these test guests.

The K3s test boots a separate pair of guests. It checks an authenticated health
request and a Ready node, verifies the KubeConfig file mode, and confirms the
API is reachable through the management VLAN. A synthetic listener on both
links verifies that the firewall blocks the API port on the other VLAN.
