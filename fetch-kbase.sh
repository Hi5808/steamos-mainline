#!/usr/bin/env bash
# fetch-kbase.sh — reconstruct the PanVK-kbase driver tree that builds
# libvulkan_panfrost.so, i.e. the layer the RESEARCH.md §13.1 repro only
# described in prose ("apply github.com/zenithblue-oss/panvk-kbase-android
# @5b87b74d series in order").
#
# What this does:
#   1. clones upstream Mesa and checks out the exact base commit I built on
#   2. adds the zenithblue-oss PanVK-kbase fork as a remote and fetches the
#      exact fork commit (RC3-lowmem, 5b87b74d)
#   3. rebases the fork's own ~144-commit series onto that base commit, giving
#      the "kbase series applied" tree
#   4. applies my 20 fixes (patches/mesa/00*.patch) on top
#
# After it finishes you have the tree to run the meson/ninja build from §13.2.
# This is a best-effort reconstruction of what I actually did; the commit
# counts are asserted so you'll know immediately if the fork history drifts.
set -euo pipefail

# --- pin everything -------------------------------------------------------
MESA_URL="https://gitlab.freedesktop.org/mesa/mesa.git"
BASE_COMMIT="5a07217f034b3e50d8c7c7794f97a2df1742613b"   # my upstream base
FORK_URL="https://github.com/zenithblue-oss/panvk-kbase-android.git"
FORK_COMMIT="5b87b74d3e2580d5816e7f2c629f6f016a462f28"   # "RC3-lowmem"
EXPECTED_SERIES=144                                       # 1+4+10+1+2+2+124
WORKDIR="${WORKDIR:-mesa-full}"
# directory holding my 0001..0020 patches. Defaults to the copy committed
# next to this script; override to point at the research bundle if you prefer.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXES_DIR="${FIXES_DIR:-$SCRIPT_DIR/patches/mesa}"

# --- 1. upstream base -----------------------------------------------------
if [ ! -d "$WORKDIR/.git" ]; then
  git clone "$MESA_URL" "$WORKDIR"
fi
cd "$WORKDIR"
git fetch origin
git checkout -B kbase-applied "$BASE_COMMIT"

# --- 2. fetch the fork commit --------------------------------------------
git remote remove zenithblue 2>/dev/null || true
git remote add zenithblue "$FORK_URL"
# fetch just the one commit's history (needs a reasonably new git for the
# sha1 fetch; if your server rejects it, drop the SHA and fetch all branches)
git fetch zenithblue "$FORK_COMMIT" || git fetch zenithblue

# --- 3. isolate the fork's own series and rebase it onto BASE_COMMIT ------
# The fork is itself a Mesa fork; its own commits are everything since it last
# diverged from upstream Mesa. We replay exactly those onto my base commit.
FORK_BASE="$(git merge-base "$FORK_COMMIT" "$BASE_COMMIT")"
SERIES_COUNT="$(git rev-list --count "${FORK_BASE}..${FORK_COMMIT}")"
echo ">> fork series = ${SERIES_COUNT} commits (expected ${EXPECTED_SERIES})"
if [ "$SERIES_COUNT" -ne "$EXPECTED_SERIES" ]; then
  echo "!! commit count differs from what I used — the fork or upstream moved."
  echo "!! Inspect 'git log --oneline ${FORK_BASE}..${FORK_COMMIT}' before trusting the build." >&2
fi

# cherry-pick the whole series onto kbase-applied (currently at BASE_COMMIT).
# --keep-redundant-commits keeps empty/no-op picks so the count stays honest.
git cherry-pick --keep-redundant-commits "${FORK_BASE}..${FORK_COMMIT}"
# If a pick conflicts: the fork didn't apply cleanly onto this base for you.
# Resolve, `git cherry-pick --continue`, or rebase the fork onto BASE_COMMIT
# with `git rebase --onto $BASE_COMMIT $FORK_BASE $FORK_COMMIT` instead.

echo ">> kbase series applied; tree now at $(git rev-parse --short HEAD)"

# --- 4. my 20 fixes on top ------------------------------------------------
git am "$FIXES_DIR"/00*.patch
echo ">> 20 fixes applied; HEAD = $(git rev-parse --short HEAD)"
echo ">> now build per RESEARCH.md §13.1 (meson setup build ... && ninja -C build install)"
