# SCOIFA infrastructure

NixOS configuration for [SCOIFA](https://github.com/scoifa), an independent
student-run open-source computing collective.

`node-01` is a Raspberry Pi awaiting hardware confirmation. The flake exports
a reusable host module and a policy check. A deployable host configuration
will be added after the model, boot path and storage are confirmed.

## Work locally

With Nix installed and flakes enabled, run:

```sh
nix fmt
nix flake check --all-systems --no-build
nix flake check
```

The policy check evaluates the example with NixOS's container setting on
x86_64 Linux. It checks firewall and SSH defaults and confirms that the sample
needs no secrets. Actual Pi boot and service behavior require a device.

## Layout

- [hosts/node-01](hosts/node-01) defines the host's hardware-independent settings.
- [modules/common.nix](modules/common.nix) defines shared defaults.
- [modules/services](modules/services) holds opt-in service modules.
- [docs](docs) holds the operator and contributor guides.

## Contribute

Start with [contributor onboarding](docs/contributing.md) and the
[community guidelines](https://github.com/scoifa/.github). Operators can
follow the [commissioning checklist](docs/node-01.md),
[deployment and rollback guide](docs/operations.md), and
[secrets guide](docs/secrets.md).

## License

[MIT](LICENSE).
