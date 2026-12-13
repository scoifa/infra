# Contributing to infrastructure

1. Read the [community guidelines](https://github.com/scoifa/.github).
2. Fork or clone the repository and create a topic branch. Enable Nix's
   `nix-command` and `flakes` features if your installation requires it.
3. Start with the shared module or host example. Add opt-in service modules in
   `modules/services/` and describe how to operate them.
4. Stage new files so the Git-backed flake can see them. Run `nix fmt`,
   `nix flake check --all-systems --no-build`, and `nix flake check`.
5. Open a pull request with the change, checks, and any deployment or rollback
   implications. State which checks need a real device.

Start with the [local web server lab](first-lab.md) to practice Linux
networking and troubleshoot HTTP responses. Use the [NixOS VM lab](nixos-lab.md)
to build a service change and run the previous build again. For data recovery,
work through the [synthetic backup and restore drill](backups.md#rehearse-without-a-device)
and read the script that runs it. The CI workflow runs the same drill.

Run `nix flake update` when intentionally updating dependencies. Review and
commit the lockfile in a dedicated PR so operators can track the update.
Keep keys, passwords, tokens and plaintext secrets outside Git.
