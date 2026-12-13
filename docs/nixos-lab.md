# NixOS lab · Build, inspect and roll back a change

Use the local VM to learn how an operator builds a reviewed configuration,
checks a service and returns to a known-good build. The VM uses the pinned
Nix inputs and the same shared firewall and SSH defaults as the Pi.

You need an x86-64 Linux environment with Nix and flakes enabled. WSL users
should keep the clone in the Linux filesystem. The current build occupies
about 2.3 GiB in the Nix store, plus temporary space for the boot image.
The first build downloads its dependencies. Hardware virtualization speeds
up the lab, and software emulation may take a minute or two to boot.

## Boot a known-good build

From a clone of the infrastructure repository, run:

```sh
git rev-parse HEAD
nix build .#lab-vm --no-update-lock-file --out-link result-lab-baseline
./result-lab-baseline/bin/run-scoifa-lab-vm
```

The serial console logs in as `student`. The guest has no network card,
persistent disk or shared host directories. Caddy listens on guest loopback.
The VM mounts a temporary, read-only image of its Nix store paths.
Keep all exercise data in the repository or on the host.

In the guest terminal, check the configuration and service:

```sh
whoami
ip -br addr
systemctl is-active caddy
ss -ltn 'sport = :8080'
curl --fail --silent --show-error http://127.0.0.1:8080/ && printf '\n'
```

Look for user `student`, the `lo` interface, an active Caddy service, and
`127.0.0.1:8080` as the listening address. The response should be
`SCOIFA lab is running`. If Caddy is still starting, recheck its status
before retrying the request. Use Ctrl+A followed by X to exit to the host.

## Build a change

On the host, edit the response text in [the lab configuration](../hosts/lab/default.nix).
Build the changed VM under a new output link so you can keep the original.

```sh
git diff -- hosts/lab/default.nix
nix build .#lab-vm --no-update-lock-file --out-link result-lab-change
./result-lab-change/bin/run-scoifa-lab-vm
```

Check the service and response again. If you see an error, use
`systemctl status caddy --no-pager` and check the listening address before
editing the configuration again. Record which configuration and response
you verified.

## Return to the known-good build

Exit the changed VM and run
`./result-lab-baseline/bin/run-scoifa-lab-vm`. Confirm the original response
and listening address. The original output link still names the previous
build even while the source file is edited. On a real host,
[deployment and rollback](operations.md) uses NixOS system generations and
requires separate handling for mutable service data.

Share what you observed and anything that could make the instructions clearer
using the [contribution guide](https://github.com/scoifa/.github/blob/HEAD/CONTRIBUTING.md).
See the [NixOS manual](https://nixos.org/manual/nixos/stable/#sec-changing-config)
for VM builds and the [QEMU console keys](https://qemu.readthedocs.io/en/v11.1.2/system/mux-chardev.html)
for terminal controls.
