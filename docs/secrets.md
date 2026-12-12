# Secrets management

The node module imports [sops-nix](https://github.com/Mic92/sops-nix). It
declares no secrets until an operator configures them in the deployment
flake.

1. Generate a dedicated age identity on the host. Store it outside the
   checkout at `/var/lib/sops-nix/key.txt` with root ownership and mode
   `0600`. Protect its parent directory and arrange a secure recovery copy.
2. Record the host's public recipient and the authorized maintainers' public
   recovery recipients in a reviewed SOPS policy. Keep local policy in an
   ignored `.sops.yaml` or version it in the private deployment repository.
3. Create ciphertext with SOPS directly, for example
   `sops secrets/example.enc.yaml`. Inspect the encrypted file and recipient
   list before staging. Restrict access to any editor backups or temporary
   files. Keep sensitive secret names and metadata in a private deployment
   repository.
4. In the deployment module, declare the encrypted file and required key:

   ```nix
   {
     sops.age.keyFile = "/var/lib/sops-nix/key.txt";
     sops.defaultSopsFile = ./secrets/example.enc.yaml;
     sops.secrets.example = {};
   }
   ```

5. Pass the runtime secret path from `config.sops.secrets.example.path` to the
   service. Grant only the service account the needed access. Keep decrypted
   values out of Nix expressions, the Nix store, logs and the checkout.

When access changes, update recipients with `sops updatekeys` and rotate the
underlying service credentials if the departing person or lost identity
could decrypt earlier revisions.
