# Run SCOIFA Lab locally

The lab boots a disposable NixOS guest and serves two sample student projects
through Caddy. Use it to test a declarative change, diagnose an outage, and
practice recovery with synthetic data.

## Start the guest

Use an x86-64 Linux computer with Nix and flakes enabled. On WSL2, keep the
checkout in the Linux filesystem. Allow several GiB for the Nix store and a
temporary boot image. The first build may download dependencies. Hardware
virtualization speeds up the guest when available.

From the infrastructure checkout, run:

```sh
git rev-parse HEAD
nix run .#lab --no-update-lock-file
```

The serial console logs in as `student`. The guest has no network card or
persistent disk. The host has no forwarded guest ports or shared directories.
The guest mounts a temporary read-only image of the needed Nix store paths.
Caddy listens only on guest IPv4 loopback. The Lab launcher uses its fixed
guest configuration and removes the temporary VM image when the guest exits.
Run the following commands in the guest console:

```sh
lab-health
ip -br link
ss -ltn
curl -fsS http://127.0.0.1:8080/
curl -fsS http://127.0.0.1:8080/tree-guide.html
curl -fsS http://127.0.0.1:8080/repair-notes.html
```

Expect `Lab is healthy.`, the `lo` interface, a listener at `127.0.0.1:8080`,
and the sample pages. SSH is disabled. If Caddy is still starting, use
`systemctl status caddy.service --no-pager` and retry once it is active.

## Diagnose an outage and recover

Stop Caddy using the guest's scoped console permission. Start the health
check as a one-shot unit to create a failed check that systemd can report.

```sh
sudo /run/current-system/sw/bin/systemctl stop caddy.service
sudo /run/current-system/sw/bin/systemctl start scoifa-lab-health.service
systemctl show scoifa-lab-health.service -p Result -p ExecMainStatus
journalctl -u scoifa-lab-health.service -n 10 --no-pager
```

Expect the second command to fail, `Result=exit-code`, `ExecMainStatus=1`,
and a journal entry reporting the loopback connection failure. Restore Caddy
and run the check again:

```sh
sudo /run/current-system/sw/bin/systemctl start caddy.service
sudo /run/current-system/sw/bin/systemctl start scoifa-lab-health.service
systemctl show scoifa-lab-health.service -p Result -p ExecMainStatus
lab-health
```

Expect `Result=success`, `ExecMainStatus=0`, and a healthy HTTP response.
A successful one-shot probe exits after it completes.

## Inspect resources and restore a backup

Run `lab-resources` for vCPU count, load average, available memory, filesystem
use, and service state. Load average reflects recent activity. Filesystem
use and available memory help check whether the guest has room for a task.
When investigating a failure, start with service state and HTTP health,
then use resource readings and the journal to narrow the cause.

Compare an idle reading with one temporary file written in the guest:

```sh
lab-resources
(
  sample=$(mktemp)
  trap 'rm -f -- "$sample"' EXIT
  head -c 8388608 /dev/zero > "$sample"
  lab-resources
)
```

Look for about 8 MiB more use on the filesystem containing `/tmp`. Load and
available memory can vary between readings. The subshell removes the file.

Run `lab-restore-drill` to take two encrypted snapshots of sample data,
simulate losing a file, and restore the tagged known-good version into a new
directory. Expect the restored project note, version 1, symlink and checked
permissions to match the original fixture. The drill removes its scratch
directory on exit. See the [backup guide](backups.md#rehearse-without-a-device).

## Rebuild and roll back

Shut the guest down from its console:

```sh
sudo /run/current-system/sw/bin/systemctl poweroff
```

Wait for the prompt to return to the host. Use Ctrl+A then X if the guest
console becomes unresponsive. Each boot starts with clean guest state.

On the host, build and retain the baseline before making a change:

```sh
nix build .#lab-vm --no-update-lock-file --out-link result-lab-baseline
./result-lab-baseline/bin/run-scoifa-lab-vm
```

Confirm the baseline and power it off. Change the heading in
[the sample tree guide](../hosts/lab/projects/tree-guide.html)
or a setting in [the guest declaration](../hosts/lab/default.nix). Review
the diff and build the changed guest under a different output link:

```sh
git diff
nix build .#lab-vm --no-update-lock-file --out-link result-lab-change
./result-lab-change/bin/run-scoifa-lab-vm
```

Check the changed output and run `lab-health`. Power off and boot
`./result-lab-baseline/bin/run-scoifa-lab-vm` to verify that the earlier output
and service health return. Remove the two build links when you no longer need
them. Leave shared Nix store cleanup to your usual Nix maintenance process.

The guest exercise rehearses boot and application recovery. Use the
[operations guide](operations.md#recover) for real NixOS generations and
mutable service data. See the [release walkthrough](lab-release.md) for the
separate host-local publishing experiment and physical-node boundaries.
