# SCOIFA infrastructure

NixOS configuration for [SCOIFA](https://github.com/scoifa), an independent
student-run open-source computing collective.

`node-01` is a Raspberry Pi 4 with a 256 GB USB SSD and a booted NixOS
installation. Private headless access and a systemd-managed Discord bot were
observed in the first deployment. See the [node record](docs/node-01.md) for
current verification and recovery steps. The flake exports a
reusable host module for use with the installation’s reviewed hardware and
operator configuration.

## Commission a node

Start with the [Node Kit setup and commissioning checklist](docs/node-kit.md).
Use `scoifactl` to prepare and evaluate a private module, inspect a running
Linux host or mounted NixOS installation, and read a private K3s cluster's
status.

[scoifa/scoifactl](https://github.com/scoifa/scoifactl) owns the CLI source and
tests. This flake exposes its pinned build at `.#scoifactl`.

## Start SCOIFA Lab

On x86-64 Linux with Nix and flakes enabled, run `nix run .#lab` from this
checkout. Follow the [lab runbook](docs/nixos-lab.md) for service health,
failure diagnosis, synthetic recovery and clean shutdown.

## Work locally

With Nix installed and flakes enabled, run:

```sh
nix fmt
nix flake check --all-systems --no-build
nix flake check
```

The policy check evaluates the example as an ARM64 NixOS system with the
container setting and checks firewall, SSH and secret defaults. The backup
check creates an encrypted restic repository and restores synthetic data.
[GitHub Actions](.github/workflows/check.yml) runs the checks on x86-64 Linux
without Pi access. Pi boot and management access require on-device checks.

## Layout

- [hosts/node-01](hosts/node-01) defines the host's hardware-independent settings.
- [hosts/lab](hosts/lab) defines the [local NixOS VM exercise](docs/nixos-lab.md).
- [modules/common.nix](modules/common.nix) defines shared defaults.
- [modules/services](modules/services) holds opt-in service modules.
- [docs](docs) holds the operator and contributor guides.
- [Borrowed equipment checklist](docs/borrowed-equipment-checklist.md) covers
  operator acceptance before bringing a loan into service.

## Contribute

Start with [contributor onboarding](docs/contributing.md) and the
[community guidelines](https://github.com/scoifa/.github). Operators can
follow the [commissioning checklist](docs/node-01.md),
[deployment and rollback guide](docs/operations.md),
[backup and restore guide](docs/backups.md), and
[secrets guide](docs/secrets.md).

## License

[MIT](LICENSE).
