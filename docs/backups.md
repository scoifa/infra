# Backup and restore

The public site and infrastructure code can be rebuilt from a
[verified Git source archive](source-recovery.md). Before a managed service
accepts data, identify each part that can’t be recreated from Git.
This usually includes uploaded files, database
exports, deployment overrides and any keys required to recover encrypted
data. Keep recovery credentials in a separate, access-controlled location.

## Rehearse without a device

Run `nix flake check -L` from the infra checkout. The
[`backup-restore` check](../flake.nix) uses the restic version pinned by the
flake. It takes a snapshot of synthetic files, checks the repository, restores
to a new directory and compares files, directories and a symlink. It also
verifies that the restored settings file remains owner-only and that the
project directory and README retain their group permissions. The drill takes
two snapshots, removes a file in the scratch fixture, and uses the
`lab-known-good` tag to recover the earlier snapshot.

With restic, GNU coreutils and GNU diffutils installed, run
`bash scripts/rehearse-restore.sh` from the repository root to see the same
steps directly. The exercise uses a temporary repository and requires no
production credentials, hardware or network. It verifies the procedure with
a fixture. Service recovery also needs a drill with that service’s approved
backup target and data format.

## Before storing student data

1. Record the data owner, source directories or consistent export procedure,
   the maximum acceptable data loss and downtime, and who can restore the
   data. Keep the inventory private if it includes sensitive paths or
   service details.
2. Choose an encrypted backup target on separate storage that remains
   available if the Pi or its SSD fails. Verify both capacity and access.
   Arrange recovery key access for a second approved operator.
3. Select a schedule, retention and alerting based on the service’s needs.
   For a small pilot, consider daily snapshots with a week of daily copies
   and a month of weekly copies, subject to data minimization and deletion
   obligations. Document how you’ll detect a missed or partial backup.
4. Take a snapshot and record the snapshot ID. Restore to a fresh, private
   location, check representative data and test the service with those
   files. Record duration and results. Repeat after changing storage,
   encryption or data format and when handing the service over.

## Recover a service

Stop affected writers if needed and preserve the current state for recovery.
Use `restic snapshots` to select a verified snapshot for the affected host and
data path. Use `restic restore SNAPSHOT_ID --target NEW_DIRECTORY` with an
empty private destination. Verify the expected files, ownership and
permissions, and import database dumps into a scratch instance before
switching the service to recovered data. Clean up recovered copies after
the incident. Record which data was recovered and any gap between the
snapshot and the incident.

Restic documents [snapshot selection and restore options](https://restic.readthedocs.io/en/stable/050_restore.html)
and [repository integrity checks](https://restic.readthedocs.io/en/stable/045_working_with_repos.html#checking-integrity-and-consistency).
