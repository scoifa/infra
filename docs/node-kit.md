# SCOIFA Node Kit v0.2

Use a Linux workstation with Nix and flakes enabled. The kit supports
Linux AMD64 and ARM64. The Nix build uses Go 1.26.12 and the flake lock.

```sh
git clone https://github.com/scoifa/infra.git
cd infra
kit_bin=$(nix build .#scoifactl --no-link --print-out-paths)/bin/scoifactl
"$kit_bin" doctor --arch amd64
"$kit_bin" node inspect
```

`doctor` checks Nix evaluation and reports SSH client and journal reader
availability. A different target architecture requires cross-build or an
appropriate builder. Live inspection reads Linux system information and
queries local service state without opening a remote connection.

## Prepare a disposable configuration

Use a generated exercise key. Keep the private module and any local key outside
the Git checkout. On the Pi, use `--arch arm64` and identify the interface from
the node console before using it as the management link.

```sh
nodekit_private=$(mktemp -d)
ssh-keygen -q -t ed25519 -N '' -f "$nodekit_private/operator"

"$kit_bin" node prepare --arch amd64 --hostname training-node --operator student \
  --public-key "$nodekit_private/operator.pub" --interface enp0s1
"$kit_bin" node prepare --arch amd64 --hostname training-node --operator student \
  --public-key "$nodekit_private/operator.pub" --interface enp0s1 \
  --output "$nodekit_private/configuration.nix"
"$kit_bin" node validate --arch amd64 --flake . \
  --config "$nodekit_private/configuration.nix"
```

The first invocation previews the module. `--output` creates a new `0600`
file and fails if the destination exists. A wired link uses DHCP. Select
`--network-manager` for a link configured with a separate runtime profile.
For an existing node, set `--state-version` to its recorded first-install
release, which can differ from the Nixpkgs version used for this build.
Keep the Wi-Fi profile and credentials out of Nix expressions and the Nix
store. The module may contain an operator's public key and private site names.

Validation evaluates a trusted local module with the selected platform profile
and pinned inputs. It does not activate the result, write an image, or test how
that board boots. Use the [provisioning guide](node-provisioning.md) for platform
outputs, image builds and management settings. Remove the temporary exercise
files when finished.

## Diagnose an offline node

Mount the installation root read-only from the Linux workstation using an
operator-verified device. Check that any nested mounts also belong to the
installation. Inspect the mounted root explicitly:

```sh
sudo "$kit_bin" node inspect --root /mnt/scoifa-node
```

Look for the system generation, Wi-Fi profile ownership and permissions, the
SSH unit and authentication directives, authorized and host public-key
fingerprints, firewall artifacts, and commissioning overrides. Absolute guest
symlinks resolve inside the selected mount. The report omits Wi-Fi names and
values, SSH key comments, host private keys, and journal messages.

`sshConfigConditional` indicates that includes or connection-based rules may
change the displayed directives. For the pinned NixOS iptables generator, the
report identifies the input and deny chains and counts port 22 accept rules
without an interface selector. Use the console to confirm the effective rules.
Journal results sample up to six system journal files and 150 entries
per file. A journal can require a newer `journalctl` than the workstation's
default. If read failures occur, retry with a reader compatible with the guest
journal format. Use the console and the isolated VM rehearsal to verify
effective SSH and firewall behavior.

## Inspect a private K3s cluster

```sh
"$kit_bin" cluster status --kubeconfig "$nodekit_private/kubeconfig"
```

Use a trusted kubeconfig for the intended private API. The command uses the
configured current context unless `--context` is set. It reports the server
version and each node's architecture and Ready condition. The credential needs
permission to read the Kubernetes version and list nodes.

## Founder checklist for the Raspberry Pi

1. Rehearse the [operator-access VM check](node-provisioning.md) and the
   [backup and recovery procedure](backups.md) before starting on the Pi.
2. At the console, record the actual storage and boot configuration. Confirm
   the intended private management interface and current system generation.
3. Record the node's SSH host public-key fingerprint at the console. Prepare
   a private module with the named operator's public key and evaluate it with
   the reviewed hardware settings before requesting activation approval.
4. Keep console access during any separately approved activation. Verify the
   host fingerprint from the workstation, authorized key login, and denied
   access from an unintended interface. Verify login again after reboot.
5. Remove commissioning overrides and confirm recovery to the known-good
   generation. Record the results in [the node-01 runbook](node-01.md). Keep K3s
   disabled until operator access is reliable and deployment is approved.
