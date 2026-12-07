#!/usr/bin/env bash
# Unified Linux release packager with mandatory post-extract verification gates.
# Used by both .github/workflows/release.yml and local release verification so
# what gets verified is ALWAYS the exact unpacked release tarball.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: $0 <BUILD_BIN_DIR> <OUT_DIR> [ASSET_NAME]" >&2
  exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
BUILD_BIN_DIR="$(cd "$1" && pwd)"
OUT_DIR="$2"
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

SHA_FULL="$(git -C "$SRC_DIR" rev-parse HEAD)"
SHA_SHORT="$(git -C "$SRC_DIR" rev-parse --short=12 HEAD)"
BUILD_DATE="$(date +'%Y%m%d')"

read -r VERSION_FULL VERSION_SHORT < <(python3 - "$SRC_DIR/source/blender/blenkernel/BKE_blender_version.h" <<'PY'
import re, sys
from pathlib import Path
header = Path(sys.argv[1]).read_text()
version = int(re.search(r"^#define BLENDER_VERSION\s+(\d+)\s*$", header, re.M).group(1))
patch = int(re.search(r"^#define BLENDER_VERSION_PATCH\s+(\d+)\s*$", header, re.M).group(1))
major, minor = version // 100, version % 100
print(f"{major}.{minor}.{patch} {major}.{minor}")
PY
)

ASSET_NAME="${3:-blender-${VERSION_FULL}-npr-port-linux64-${SHA_SHORT}-${BUILD_DATE}}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/npr-linux-pkg-XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

STAGE="${WORK}/stage/${ASSET_NAME}"
CHECK="${WORK}/check"
SANDBOX="${WORK}/sandbox"
TMP_TAR="${WORK}/${ASSET_NAME}.tar.xz"
mkdir -p "$STAGE" "$CHECK" "$SANDBOX"/{resources,config,scripts,datafiles,extensions,temp}

# 1. Stage runtime payload ONLY using cp -a (preserves all relative symlinks verbatim;
#    explicitly excludes CMake build-time tools like makesdna/makesrna/datatoc/shader_tool).
RUNTIME_ITEMS=(
  "$VERSION_SHORT"
  "blender"
  "blender-launcher"
  "blender-system-info.sh"
  "blender-thumbnailer"
  "blender.desktop"
  "blender.svg"
  "blender-symbolic.svg"
  "lib"
  "license"
  "readme.html"
  "README-MODIFICATIONS.txt"
)

for item in "${RUNTIME_ITEMS[@]}"; do
  if [ ! -e "${BUILD_BIN_DIR}/${item}" ]; then
    echo "ERROR: Required runtime item missing in ${BUILD_BIN_DIR}: ${item}" >&2
    exit 1
  fi
  cp -a "${BUILD_BIN_DIR}/${item}" "${STAGE}/"
done

# 2. Create tarball without --transform so symlink targets are NEVER rewritten.
tar -C "${WORK}/stage" -cf - "$ASSET_NAME" | xz -T0 -6 > "$TMP_TAR"
tar -tJf "$TMP_TAR" >/dev/null

# 3. Unpack into completely isolated directory and run ALL mandatory gates on the unpacked package.
tar -xJf "$TMP_TAR" -C "$CHECK"
UNPACKED="${CHECK}/${ASSET_NAME}"

echo "[GATE 1/6] Checking for broken symlinks across entire unpacked archive..."
BROKEN="$(find "$UNPACKED" -xtype l)"
if [ -n "$BROKEN" ]; then
  echo "FAIL: Broken symlinks found in unpacked archive:" >&2
  echo "$BROKEN" >&2
  exit 1
fi

echo "[GATE 2/6] Checking shared library resolution via ldd..."
MISSING_LDD="$(ldd "${UNPACKED}/blender" | grep 'not found' || true)"
if [ -n "$MISSING_LDD" ]; then
  echo "FAIL: Unresolved shared libraries in unpacked binary:" >&2
  echo "$MISSING_LDD" >&2
  exit 1
fi

echo "[GATE 3/6] Checking GPLv3 §5(a) modification notice and license directory..."
test -s "${UNPACKED}/README-MODIFICATIONS.txt"
test -d "${UNPACKED}/license"

echo "[GATE 4/6] Checking binary integrity against build directory..."
cmp "${BUILD_BIN_DIR}/blender" "${UNPACKED}/blender"

echo "[GATE 5/6] Checking --version identity and embedded commit hash..."
VER_OUT="$("${UNPACKED}/blender" -b --factory-startup --disable-autoexec --version)"
echo "$VER_OUT" | head -n 7
grep -q "NPR Port" <<< "$VER_OUT" || { echo "FAIL: --version missing 'NPR Port' identifier" >&2; exit 1; }
grep -q "$SHA_SHORT" <<< "$VER_OUT" || { echo "FAIL: --version hash mismatch (expected ${SHA_SHORT})" >&2; exit 1; }

echo "[GATE 6/6] Running release_program_smoke.py inside isolated sandbox..."
env \
  NPR_RELEASE_EXPECTED_COMMIT="$SHA_FULL" \
  BLENDER_USER_RESOURCES="${SANDBOX}/resources" \
  BLENDER_USER_CONFIG="${SANDBOX}/config" \
  BLENDER_USER_SCRIPTS="${SANDBOX}/scripts" \
  BLENDER_USER_DATAFILES="${SANDBOX}/datafiles" \
  BLENDER_USER_EXTENSIONS="${SANDBOX}/extensions" \
  TEMP="${SANDBOX}/temp" TMP="${SANDBOX}/temp" TMPDIR="${SANDBOX}/temp" \
  "${UNPACKED}/blender" --background --factory-startup --disable-autoexec \
    --threads 2 --python-exit-code 1 \
    --python "${SRC_DIR}/.github/scripts/release_program_smoke.py"

if [ -n "${NPR_SMOKE_GPU_SCRIPT:-}" ]; then
  echo "[EXTRA GPU GATE] Running headless Vulkan EEVEE render on unpacked archive..."
  GPU_PNG="${WORK}/smoke_vk.png"
  env \
    BLENDER_USER_RESOURCES="${SANDBOX}/resources" \
    BLENDER_USER_CONFIG="${SANDBOX}/config" \
    BLENDER_USER_SCRIPTS="${SANDBOX}/scripts" \
    BLENDER_USER_DATAFILES="${SANDBOX}/datafiles" \
    BLENDER_USER_EXTENSIONS="${SANDBOX}/extensions" \
    TEMP="${SANDBOX}/temp" TMP="${SANDBOX}/temp" TMPDIR="${SANDBOX}/temp" \
    "${UNPACKED}/blender" --background --factory-startup --disable-autoexec \
      --gpu-backend vulkan --python-exit-code 1 \
      --python "${NPR_SMOKE_GPU_SCRIPT}" -- "$GPU_PNG"
  test -s "$GPU_PNG"
  echo "GPU_SMOKE_PNG_OK: $(stat -c%s "$GPU_PNG") bytes"
fi

# 4. All gates passed — publish atomically to OUT_DIR with SHA256SUMS.txt
FINAL_TAR="${OUT_DIR}/${ASSET_NAME}.tar.xz"
mv "$TMP_TAR" "$FINAL_TAR"
(cd "$OUT_DIR" && sha256sum "${ASSET_NAME}.tar.xz" > SHA256SUMS.txt)
echo "=== PACKAGE_VERIFIED_AND_WRITTEN ==="
echo "TAR_PATH=${FINAL_TAR}"
cat "${OUT_DIR}/SHA256SUMS.txt"
