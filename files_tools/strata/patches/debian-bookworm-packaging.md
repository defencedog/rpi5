# Debian 12 bookworm arm64 Packaging Notes

This package is a **custom local `.deb`** built from unmodified Strata 1.5.1 source; upstream does not currently publish official Debian packaging (`docs/packaging.md` lists Debian/Ubuntu as future work).

## Packaging files and scripts

- [workflow/stage-and-deb.sh](../workflow/stage-and-deb.sh) — stages binary/assets under `/work/stage/strata-${VERSION}`, strips the binary, generates separate debug symbols with GNU debuglink, runs `dpkg-shlibdeps`, writes `DEBIAN/control` (with `Installed-Size`), `DEBIAN/md5sums`, and builds the `.deb`
- [workflow/verify-deb.sh](../workflow/verify-deb.sh) — inspects metadata/contents, ELF header/dynamic tags, max GLIBC symbol (`<= 2.36`), desktop file, `--version`, strings checks, plugin validation, and `lintian`
- [workflow/install-rust.sh](../workflow/install-rust.sh) — verifies and unpacks the prebuilt aarch64 Rust toolchain into `/usr/local`
- [debian/changelog](../debian/changelog) and [debian/copyright](../debian/copyright) — installed as `/usr/share/doc/strata/changelog.Debian.gz` and `/usr/share/doc/strata/copyright`

## Package metadata

- Package: `strata`
- Version: `1.5.1-1~bookworm1` (`~bookworm1` marks a local bookworm build and sorts before native Debian revisions)
- Architecture: `arm64`
- Maintainer: local package maintainer identity (`*@localhost`; may trigger lintian `bogus-mail-host` notices)
- Homepage: `https://github.com/lgse/strata`
- Installed files (`dpkg -L strata`):
  - `/usr/bin/strata`
  - `/usr/share/applications/io.github.lgse.Strata.desktop` (`Exec=strata %U`, `StartupWMClass=io.github.lgse.Strata`)
  - `/usr/share/icons/hicolor/scalable/apps/io.github.lgse.Strata.svg`
  - `/usr/share/strata/io.github.lgse.Strata.FileManager1.service` (inactive template)
  - `/usr/share/strata/plugins/{strata.cert-preview,strata.font-preview,strata.git-status,strata.hex-inspector,strata.sqlite-preview}/...`
  - `/usr/share/doc/strata/{README.md,portal-file-chooser.md,copyright,changelog.Debian.gz}`
  - `/usr/share/licenses/strata/{LICENSE,THIRD_PARTY_LICENSES.md,*.txt}` excluding `UnRAR.txt` (RAR-free build)

## Dependencies

The final `DEBIAN/control` generated with `dpkg-shlibdeps -O` gave:

```text
Depends: libc6 (>= 2.35), libgcc-s1 (>= 4.2), libgdk-pixbuf-2.0-0 (>= 2.22.0), libglib2.0-0 (>= 2.71.2), libstdc++6 (>= 11), libxkbcommon0 (>= 1.0.0), bubblewrap, gvfs, hicolor-icon-theme, xdg-utils, fontconfig
Recommends: ffmpeg, ffmpegthumbnailer, gvfs-backends, imagemagick, libraw20, dcraw, libgtk-4-1, libgtksourceview-5-0, gstreamer1.0-libav, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, gstreamer1.0-gtk3, libpoppler-glib8, libpulse0, libvulkan1, mesa-vulkan-drivers
Suggests: desktop-file-utils, squashfs-tools, xdg-desktop-portal, xdg-desktop-portal-gtk
```

Notes:

- `gvfs-smb` was initially considered for `Recommends` but is not available in Debian 12 bookworm arm64, so it was omitted.
- `libvulkan1` remains in `Recommends`; on our rpi5 it was not pulled automatically because `mesa-vulkan-drivers` was already installed, but it is not needed for the xrdp CPU workaround.
- On rpi5 install, `apt-get` automatically pulled optional `Recommends`: `dcraw`, `ffmpegthumbnailer`, `libffmpegthumbnailer4v5`, `libgtksourceview-5-0`, `libgtksourceview-5-common`.
- `DEBIAN/control` does not include an `Installed-Size` field (measured installed size ~110,328 KiB). This is valid for dpkg/apt; lintian may not complain, but `dpkg-query` prints it blank. Future builds can add `Installed-Size` with `du -sk` if desired.

## Debug symbols

The package does not ship debug symbols inside the `.deb`. Instead `stage-and-deb.sh` creates:

- `strata_1.5.1-1~bookworm1_arm64.debug` (`objcopy --only-keep-debug --compress-debug-sections=zlib`)
- stripped `/usr/bin/strata` (`strip --strip-unneeded` + `objcopy --add-gnu-debuglink`)

The debug file is distributed as a separate artifact alongside the `.deb`.

## Lintian summary

Expected messages for this custom local package (no structural/ABI errors):

- Errors: `bogus-mail-host` / `bogus-mail-host-in-debian-changelog` for the local `localhost` maintainer address; `embedded-library libyaml` (Rust `serde_norway` dependency)
- Warnings: `copyright-without-copyright-notice`, `debian-changelog-line-too-long`, `no-manual-page`
- `desktop-file-validate` passes (only an informational hint about the `FileManager` category; see upstream desktop file).

## rpi5 install summary

```sh
apt-get install -s ./strata_1.5.1-1~bookworm1_arm64.deb
sudo apt-get install -y ./strata_1.5.1-1~bookworm1_arm64.deb
dpkg -s strata
strata --version
ldd /usr/bin/strata | grep 'not found' || echo NO_MISSING_LIBS
desktop-file-validate /usr/share/applications/io.github.lgse.Strata.desktop
for p in /usr/share/strata/plugins/*; do /usr/bin/strata --check-plugin "$p"; done
```

Rollback: `sudo apt-get remove --purge strata` (Strata is not in Debian bookworm repositories, so there is no distribution version to restore).
