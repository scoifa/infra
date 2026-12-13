# Infrastructure repository

- Use the pinned flake and existing NixOS module layout. Keep site-specific deployment overrides and credentials private.
- Run `nix fmt`, `nix flake check --all-systems --no-build --no-update-lock-file` and `nix flake check` for Nix changes. Use `statix check` and `deadnix --fail` when available. Run `bash -n` and ShellCheck on changed shell scripts.
- Record evaluation, builds, VM runtime checks and real deployments separately. Keep the Pi module hardware-independent until the device’s boot and storage configuration can be verified.
- Use console-backed commissioning on an authorized management link. Physical disk changes, campus network changes and public service exposure require explicit approval.
- Stage specific files, check the diff and make a local commit. Push only an approved feature branch.
