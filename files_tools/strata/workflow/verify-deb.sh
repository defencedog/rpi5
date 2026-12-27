#!/usr/bin/env bash
# Static verification of the built .deb inside the arm64 Debian 12 bookworm container.
# Required env:
#   VERSION             (e.g. 1.5.1)
# Optional env:
#   DEB_REV             (default: 1~bookworm1)
#   MAX_GLIBC_MAJOR_MINOR (default: 2.36)
#   STRICT_LINTIAN      (default: 0; set 1 to fail on any lintian tag)
set -Eeuo pipefail

VERSION="${VERSION:?Set VERSION (e.g. 1.5.1)}"
DEB_REV="${DEB_REV:-1~bookworm1}"
VER="${VERSION}-${DEB_REV}"
MAX_GLIBC="${MAX_GLIBC_MAJOR_MINOR:-2.36}"
STRICT_LINTIAN="${STRICT_LINTIAN:-0}"
DEB="${1:-/work/out/strata_${VER}_arm64.deb}"

if [ ! -f "${DEB}" ]; then
  echo "ERROR: package not found: ${DEB}" >&2
  exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

echo "== dpkg-deb -I =="
dpkg-deb -I "${DEB}"
echo "== dpkg-deb -c =="
dpkg-deb -c "${DEB}"
dpkg-deb -x "${DEB}" "${TMP}"
BIN="${TMP}/usr/bin/strata"

echo "== file / ELF header =="
file "${BIN}"
readelf -h "${BIN}" | grep -E 'Class:|Machine:|Type:'

echo "== dynamic =="
readelf -d "${BIN}" | grep -E 'NEEDED|RPATH|RUNPATH' || true

echo "== max GLIBC symbols =="
GLIBC_LIST="$(objdump -T "${BIN}" | grep -oE 'GLIBC_[0-9.]+' | sort -Vu)"
GLIBC_MAX="$(echo "${GLIBC_LIST}" | tail -1)"
echo "${GLIBC_LIST}" | tail -10
if [ -n "${GLIBC_MAX}" ]; then
  if [ "$(printf '%s\n' "${GLIBC_MAX#GLIBC_}" "${MAX_GLIBC}" | sort -V | tail -1)" != "${MAX_GLIBC}" ]; then
    echo "FAIL: max GLIBC symbol ${GLIBC_MAX} exceeds allowed GLIBC_${MAX_GLIBC}" >&2
    exit 1
  fi
  echo "GLIBC_CHECK_OK (${GLIBC_MAX} <= GLIBC_${MAX_GLIBC})"
fi

echo "== desktop-file-validate =="
desktop-file-validate "${TMP}/usr/share/applications/io.github.lgse.Strata.desktop"

echo "== version =="
"${BIN}" --version || true

echo "== strings checks =="
if strings "${BIN}" | grep -F 'usage: strata --qa'; then echo FAIL_QA; exit 1; fi
if strings "${BIN}" | grep -F 'usage: strata --rune'; then echo FAIL_RUNE; exit 1; fi
echo "STRINGS_OK"

echo "== plugin checks =="
for plugin in "${TMP}"/usr/share/strata/plugins/*; do
  [ -d "${plugin}" ] || continue
  out="$("${BIN}" --check-plugin "${plugin}" 2>&1 || true)"
  echo "${out}"
  if [ "${out}" != "ok" ] && ! printf '%s\n' "${out}" | grep -qE ': ok$'; then
    echo "FAIL_PLUGIN ${plugin##*/}" >&2
    exit 1
  fi
done

echo "== lintian =="
if [ "${STRICT_LINTIAN}" = "1" ]; then
  lintian --fail-on error "${DEB}"
else
  lintian "${DEB}" || true
fi
echo "VERIFY_DEB_OK (${DEB})"
