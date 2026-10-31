#!/usr/bin/env bash
# fetch-kbase.sh — build the PanVK-kbase driver tree for libvulkan_panfrost.so.
#
# RESEARCH.md §13.1 only described the driver layer in prose ("apply
# github.com/zenithblue-oss/panvk-kbase-android @5b87b74d series in order").
# That layer IS the zenithblue-oss fork itself. The simplest reproducible way
# to get it is to check out the exact fork commit and apply my 20 fixes on top
# — no reconstructing the series, no `git merge-base`.
#
#   1. clone the zenithblue-oss PanVK-kbase fork
#   2. check out the exact commit I used (RC3-lowmem, 5b87b74d)
#   3. apply my 20 fixes (patches/mesa/00*.patch) with a 3-way git am
#
# Then build per RESEARCH.md §13.1 (meson + ninja).
#
# Note: I originally rebased this fork series onto newer upstream Mesa
# (5a07217f) to get commit 49d500b; that extra step is optional and is
# documented at the bottom. Building straight from the fork commit gives a
# feature-equivalent driver and is far more robust to fetch away from me.
set -euo pipefail

# --- pin everything -------------------------------------------------------
FORK_URL="https://github.com/zenithblue-oss/panvk-kbase-android.git"
FORK_COMMIT="5b87b74d3e2580d5816e7f2c629f6f016a462f28"   # "RC3-lowmem"
WORKDIR="${WORKDIR:-panvk-kbase}"
# directory holding my 0001..0020 patches. Defaults to the copy committed
# next to this script; override to point at the research bundle if you prefer.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXES_DIR="${FIXES_DIR:-$SCRIPT_DIR/patches/mesa}"

# --- 1-2. clone the fork and check out the exact commit -------------------
if [ ! -d "$WORKDIR/.git" ]; then
  # full (non-shallow) clone so the commit and its history are present;
  # a by-SHA shallow fetch is exactly what leaves you with no usable tree.
  git clone "$FORK_URL" "$WORKDIR"
fi
cd "$WORKDIR"
git fetch origin
if ! git cat-file -e "${FORK_COMMIT}^{commit}" 2>/dev/null; then
  echo "!! commit $FORK_COMMIT not found in the fork." >&2
  echo "!! The fork may have been force-pushed/rewritten; check its history" >&2
  echo "!! or ask me for a mirror of that commit." >&2
  exit 1
fi
git checkout -B kbase-applied "$FORK_COMMIT"
echo ">> driver tree at fork commit $(git rev-parse --short HEAD)"

# --- 3. my 20 fixes on top ------------------------------------------------
# -3 (three-way) so small upstream differences don't block a clean apply.
if ! git am -3 "$FIXES_DIR"/00*.patch; then
  echo "!! a fix did not apply. Resolve the conflict, 'git am --continue'," >&2
  echo "!! or 'git am --skip' if the fork already carries that change." >&2
  exit 1
fi
echo ">> 20 fixes applied; HEAD = $(git rev-parse --short HEAD)"
echo ">> now build per RESEARCH.md §13.1 (meson setup build ... && ninja -C build install)"

# --- optional: rebase onto newer upstream Mesa (what I did) ---------------
# My measured tree (commit 49d500b) was this fork series replayed onto upstream
# Mesa 5a07217f. It is NOT required for a working driver. If you want it:
#   git remote add upstream https://gitlab.freedesktop.org/mesa/mesa.git
#   git fetch upstream
#   UP_BASE="$(git merge-base kbase-applied upstream/main)"   # may be empty if
#                                                             # histories are unrelated
#   git rebase --onto 5a07217f "$UP_BASE" kbase-applied
# Expect conflicts; this is advanced and only matters for matching my exact tree.
