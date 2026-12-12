# Secrets

Keep plaintext and private identities outside the checkout. The ignore rules
allow explicitly named `*.enc.yaml` files. Before staging one, verify that
SOPS encrypted its secret values and used the intended recipients. See
[secrets management](../docs/secrets.md).
