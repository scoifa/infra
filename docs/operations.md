# Deployment and rollback

Use this procedure after completing [node-01 commissioning](node-01.md) and
adding a reviewed `nixosConfigurations.node-01` output. Run the infrastructure
checks from the infra checkout. Run the build and rebuild commands below
from the deployment flake, using the exact reviewed commit. Keep a console
available while testing boot, storage and network changes.

## Before a service pilot

Record the student need, pilot scope, a primary and backup operator, an
approved network boundary, data held, and a procedure to pause the service
or export user data. Verify health checks, restricted access and recovery
using the [backup and restore guide](backups.md). Approve public exposure
explicitly before changing a private service’s network boundary.

## Apply a change

1. Record the current deployed Git revision and NixOS generation. Back up
   persistent service data and check that you can restore it.
2. Run `nix flake check` in the infra checkout at the locked revision. Build
   the deployment flake for the confirmed platform using a native or
   configured remote builder:

   ```sh
   nix build .#nixosConfigurations.node-01.config.system.build.toplevel
   ```

3. On the device, test from the same reviewed checkout:

   ```sh
   sudo nixos-rebuild test --flake .#node-01
   systemctl --failed
   ```

   Check local health, management access from a separate session, and any
   services or secret files touched by the change.
4. Activate and set the default boot generation:

   ```sh
   sudo nixos-rebuild switch --flake .#node-01
   ```

   Record the commit, generation and smoke-test results. Verify a supervised
   reboot for changes to boot, mounts or persistent networking.

## Recover

For a failed `test` with the previous default still intact, reboot from the
console to return to that default, or run
`sudo /nix/var/nix/profiles/system/bin/switch-to-configuration test` to
reactivate it without rebooting.

After a failed `switch`, run `sudo nixos-rebuild switch --rollback` on the
device. If access is lost, use the console and select a known-good system
generation from the boot menu if the chosen boot path offers one. Keep
known-good generations and recovery media available. System rollback restores
configuration and packages. Recover mutable data from the appropriate backup
if the change involved a data migration.

## Replace a host

1. Confirm the replacement hardware and authorized network before the move.
   Inventory the reviewed deployment revision, services, data and backup
   snapshot. Record which host keys and secrets need to change.
2. Keep the existing service’s backup available. Review the new machine’s
   hardware configuration, storage and install state version. Build its
   configuration and verify it from the console on a private link.
3. Restore data to a fresh private location using the
   [restore procedure](backups.md). Run the service checks on the replacement
   and verify permissions, operator access and the new SSH host fingerprint.
   Where writes are active, pause them for a final snapshot and restore
   before redirecting users.
4. Record who owns the cutover and how to return to the previous service.
   Verify access after switching. Retire old host keys, credentials and
   access once the recovery period is over.
