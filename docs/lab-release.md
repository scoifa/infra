# SCOIFA Lab v0.1 walkthrough

SCOIFA Lab has two local exercises. The infrastructure guest serves bundled
pages through Caddy and can recover from a controlled service outage. The
publishing experiment runs separately on the workstation and demonstrates
what a local approval step would add to a static site workflow.

For review, use the `scoifa-lab-v0.1` branch in each checkout. After review,
use the merged revisions in the four repositories.

## Present the demo

1. From the infrastructure checkout, run `nix run .#lab --no-update-lock-file`.
   In the guest run `lab-health`, `ip -br link`, and
   `curl -fsS http://127.0.0.1:8080/`. Point out the two sample pages and the
   guest's sole `lo` interface.
2. Follow [the outage commands](nixos-lab.md#diagnose-an-outage-and-recover).
   Show the failed check in the journal, restart Caddy and show the healthy
   response. Run `lab-resources` to inspect the guest, or `lab-restore-drill`
   to show the tagged known-good snapshot recovering a lost sample file.
3. Shut down the guest. From a sibling checkout of
   [scoifa/services](https://github.com/scoifa/services), run
   `nix develop ../infra#lab --no-update-lock-file` to enter the pinned Python
   shell. Use the Services README to submit the sample, preview it at the
   printed loopback URL, approve and publish it, and compare its output after
   a rollback. Export the source to a new local directory.
4. Point contributors to [Workshops](https://github.com/scoifa/workshops) for a
   declarative-change exercise with a clean-boot rollback. Point operators to
   the [VM runbook](nixos-lab.md) for shutdown and cleanup.

## Verify a candidate

- Run `nix fmt`, `nix flake check --all-systems --no-build --no-update-lock-file`,
  and `nix flake check --no-update-lock-file` in the infrastructure checkout.
  These cover formatting, option evaluation, the guest isolation assertions
  and a synthetic encrypted restore. Follow the runbook for actual boot,
  service and rollback checks.
- In the pinned shell, run `python3 -B -m unittest discover -s tests` from
  the Services checkout. The tests use synthetic files and loopback.
- Run `python3 scripts/check_site.py` in the Website checkout and check the
  Lab section on a narrow screen and by keyboard.

## Candidate evidence

| Check | Observed result |
| --- | --- |
| Nix source and build | Formatting, all-system flake evaluation, x86-64 Linux checks, and the x86-64 VM build passed using the pinned lockfile. |
| Guest boundary | A clean WSL2 checkout booted with only `lo` and one TCP listener at `127.0.0.1:8080`. Both fixture pages and the index were served. The guest denied a systemctl command outside the recorded sudo allowlist. |
| Recovery | Stopping Caddy made the probe exit 1 and log a connection failure. Starting Caddy restored a healthy probe. The guest recovered the earlier restic snapshot after a synthetic loss, including the checked permissions. |
| Resources | The bounded temporary file increased guest filesystem use by 8192 KiB. The exercise removed it after measuring. |
| Workshop rollback | An independent learner rehearsal went from two guest CPUs to one and back to two using the retained build. Caddy was healthy in all three boots. Each orderly shutdown returned to the host and removed the launcher scratch directory. |
| Publishing | Six service tests passed in the pinned Python 3.14.10 shell and in GitHub Actions. A loopback Edge session applied the sample stylesheet, blocked a submitted script, and verified preview cleanup. |
| Website | Local and hosted site checks passed. Desktop and narrow Edge checks covered keyboard navigation and reflow with zero automated accessibility violations. |

## Where this release stops

The full VM supports x86-64 Linux, including suitable WSL2 installations.
The package and dependencies are pinned by the infrastructure lockfile.
Guest state is temporary and the Caddy listener is inside guest loopback.
The publishing proof of concept uses one local operator and synthetic files.
It demonstrates review and recovery mechanics. The
[self-service publishing guide](https://scoifa.github.io/website/publish/)
remains the path for publishing a public student site.

Physical deployment still requires the actual node's hardware module, storage
and boot verification, console recovery, an authorized private management
link and operator access. See [node-01 commissioning](node-01.md) and the
[deployment and rollback guide](operations.md). Verify those prerequisites
on node-01 before any physical deployment.
