# Image build key

`authorized_keys` in this directory is **generated** by `scripts/keys.sh` and is
git-ignored. It contains the public half of `secrets/id_ed25519_rig`, the key
Hauru uses to reach the rig as `lab`.

Do not commit it: the private half must never enter git, and keeping the public
half out of the tree avoids silently shipping a key you no longer control.

The Docker build context includes this file (see `make image`).
