# crashplan-pro

AUR package that repackages the upstream CrashPlan Linux installer.

## Updating to a new version

1. Find the latest version. The filename has the form
   `CrashPlan_<pkgver>_<_pkgbuild>_Linux.tgz`:

   ```sh
   curl -sSIL https://download.crashplan.com/installs/agent/latest-smb-linux.tgz | grep -i '^location'
   ```

   The URL redirects twice; the last `location` names the tarball. The
   `checkupdate` script reads only the first redirect, so it fails with
   "regex match failed". It also compares against the version in the AUR,
   which can be behind this repo.
2. Download the new tarball and the current one (about 290 MB each, in
   parallel) to a temporary directory outside the repo.
3. Diff `crashplan-install/` between the two, above all `install.sh`,
   `uninstall.sh` and `install.defaults`. `PKGBUILD` and `upgrade.sh` both
   comment out calls in these scripts with `sed` patterns, which silently do
   nothing if upstream renames a function. Keep the two files in sync.
4. Diff the file lists of the inner `CrashPlan.tgz`. Changed jar versions are
   routine; look for changes outside `lib/`, such as `bin/icon_app4.png`,
   whose name is hardcoded in `PKGBUILD`.
5. In `PKGBUILD`, set `pkgver`, `_pkgbuild` and the first `sha1sums` entry, and
   reset `pkgrel` to 1. Make the same changes in `.SRCINFO`. Changing
   `upgrade.sh` or a systemd unit also changes its checksum in both files.
6. Test the build as described below.
7. Commit `PKGBUILD` and `.SRCINFO` as "Upgrade to <version>".

## Testing the build

`makepkg` is not available in the airlock sandbox (Alpine), but Docker is. Use
the `archlinux:base-devel` image with a copy of the package files, not the repo
itself:

- Run with `--network host` and mount the sandbox's
  `/etc/ssl/certs/ca-certificates.crt` read-only over the same path in the
  container, so that pacman trusts the airlock proxy.
- `makepkg` refuses to run as root: create a user with passwordless sudo, run
  `pacman -Syu --noconfirm`, then `makepkg -s --noconfirm` as that user.
- Put the downloaded tarball next to `PKGBUILD` to skip the download, and set
  `PKGEXT=.pkg.tar` to skip compression. The whole run takes under a minute.
- Compare `makepkg --printsrcinfo` with `.SRCINFO`.
- Install the package with `pacman -U` and run `ldd` on the binaries in
  `/opt/crashplan` to find missing dependencies. `libjvm.so => not found` for
  libraries in `jre/lib` is expected. The bundled JRE has no `bin/java`.

This does not cover running the service or the desktop app, which needs a real
Arch machine.
