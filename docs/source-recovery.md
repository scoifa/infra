# Recover SCOIFA’s public source

The source archive contains the branch and tag histories of `.github`,
`infra`, `website`, `workshops`, `cluster`, `services`, `scoifactl`, `discord` and
`compute`. It can be restored from local files if GitHub or an organizational
account becomes unavailable.

## Create a verified copy

From the infrastructure checkout on Linux or WSL, pass an existing archive
directory outside the Git checkouts:

```sh
bash scripts/archive-public-repos.sh /path/to/archives
```

The script fetches these public repositories, bundles their Git
histories, and restores each bundle into a fresh bare repository. It compares
the branch and tag references, checks Git object integrity, and records
the captured default branches and commit IDs in `HEADS.tsv`. Keep the
resulting directory together with `SHA256SUMS`.

Before a handover, compare `HEADS.tsv` with the organization's
[public repositories](https://github.com/orgs/scoifa/repositories).
The script uses an explicit list. Review newly public repositories and
renames, update `public_repositories` and repeat the archive if any are
missing. For example, the Discord entry should point to
`https://github.com/scoifa/discord.git` and `discord.bundle`.

Keep a copy in an approved location that remains accessible if the
maintainer’s workstation fails. Make a fresh copy at semester handover
or after a major release. The source archive covers tracked public Git
content. Review GitHub configuration and private recovery material
through the [maintainer handbook](https://github.com/scoifa/.github/blob/HEAD/docs/maintainers.md)
and [service backup guide](backups.md).

## Prepare an offline review copy

From a clean checkout on the review branch, create a bundle of the committed
revision. Put it in an approved local archive directory outside the checkout.
For the website, use:

```sh
git status --short
branch=$(git symbolic-ref --short HEAD)
git bundle create /path/to/archives/website-review.bundle HEAD "refs/heads/$branch"
git bundle verify /path/to/archives/website-review.bundle
git rev-parse HEAD
```

Record the branch and commit alongside the bundle. Run the release checks in
the community repository’s `docs/maintainers.md` and obtain approval for
the destination before sharing review material.
The reviewer can clone the bundle with `git clone --branch BRANCH PATH DESTINATION`,
compare the commit ID, and follow the repository’s local checks.

## Restore to a clean checkout

Check the archive and inspect its recorded revisions:

```sh
cd /path/to/archives/scoifa-source-EXAMPLE
sha256sum -c SHA256SUMS
cat HEADS.tsv
```

Clone from the bundle into a new directory. Use the branch recorded in
`HEADS.tsv` (currently `main`):

```sh
git clone --branch main ./website.bundle ./website-recovery
git -C website-recovery fsck --full --strict --no-dangling
git -C website-recovery rev-parse HEAD
python3 website-recovery/scripts/check_site.py
python3 -m http.server 8080 --bind 127.0.0.1 --directory website-recovery/public
```

Compare the commit ID to `HEADS.tsv`, then open
`http://127.0.0.1:8080` and the publishing guide. For each remaining
checkout, use the bundle filename and branch in `HEADS.tsv` and verify the
recovered commit the same way. The community archive is `github.bundle`.

For infrastructure, use the restored `flake.lock` when running the
[Nix checks](../README.md#work-locally). A cold Nix store needs network
access to fetch locked inputs and build dependencies. For an offline Git
recovery rehearsal, verify the commits and run the website checks with
Python 3. To rehearse data recovery offline as well, have restic and the
other [restore prerequisites](backups.md#rehearse-without-a-device) installed
before disconnecting.

If the site needs to move to a different provider, serve the restored
`public/` directory on a reviewed static host. A maintainer restoring
GitHub Pages should confirm the branch and configuration in the
[website README](https://github.com/scoifa/website/blob/HEAD/README.md#publish).
Review any destination with the maintainers before pushing recovered history.
[Git’s bundle documentation](https://git-scm.com/docs/git-bundle) and
[GitHub’s backup documentation](https://docs.github.com/en/repositories/archiving-a-github-repository/backing-up-a-repository)
explain the archive format and GitHub-specific records.
