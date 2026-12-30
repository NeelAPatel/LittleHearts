#!/usr/bin/env bash
# Run through with-local-relay.sh. Each peer runs in its own test process.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
platform="${1:?windows or mac}"
case "$platform" in windows|mac) ;; *) echo "Expected windows or mac" >&2; exit 1;; esac
tags="$(git -C "$root" tag --list 'v[0-9]*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)"
[ -n "$tags" ] || { echo '::error::No release tags found.'; exit 1; }
tmp="$(mktemp -d)"
old="$tmp/old"
old_peer="$tmp/old-peer"
current="$tmp/current"
cleanup() {
  git -C "$root" worktree remove --force "$old" 2>/dev/null || true
  git -C "$root" worktree remove --force "$old_peer" 2>/dev/null || true
  git -C "$root" worktree remove --force "$current" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT
git -C "$root" worktree add --quiet --detach "$current" HEAD
prepare() {
  local tree="$1" kind="$2"
  if [ "$kind" = windows ]; then
    cp "$root/.github/upgrade/MixedVersionTests.cs" "$tree/windows/LittleHearts.Core.Tests/"
    dotnet build "$tree/windows/LittleHearts.Core.Tests" -c Release
  else
    cp "$root/.github/upgrade/MixedVersionTests.swift" "$tree/macos/Tests/CoupleCoreTests/"
    swift build --build-tests --package-path "$tree/macos"
  fi
}
run_peer() {
  local tree="$1" kind="$2" side="$3"
  export LH_MIX_SIDE="$side"
  if [ "$kind" = windows ]; then
    "$root/.github/scripts/no-skips.sh" dotnet test "$tree/windows/LittleHearts.Core.Tests" -c Release --no-build --filter 'FullyQualifiedName~MixedVersionTests'
  else
    "$root/.github/scripts/no-skips.sh" swift test --skip-build --package-path "$tree/macos" --filter MixedVersionTests
  fi
}
run_pair() {
  local tree_a="$1" kind_a="$2" tree_b="$3" kind_b="$4" status=0 pid_a pid_b
  run_peer "$tree_a" "$kind_a" a & pid_a=$!
  run_peer "$tree_b" "$kind_b" b & pid_b=$!
  wait "$pid_a" || status=1
  wait "$pid_b" || status=1
  return "$status"
}
new_round() {
  LH_MIX_DIR="$(mktemp -d "$tmp/round.XXXXXX")"
  if command -v cygpath >/dev/null; then LH_MIX_DIR="$(cygpath -m "$LH_MIX_DIR")"; fi
  export LH_MIX_DIR
}
prepare "$current" "$platform"
if [ "$platform" = mac ]; then prepare "$current" windows; fi
for tag in $tags; do
  echo "== Mixed versions: $tag and HEAD ($platform)"
  git -C "$root" worktree add --quiet --detach "$old" "$tag"
  git -C "$root" worktree add --quiet --detach "$old_peer" "$tag"
  prepare "$old" "$platform"
  prepare "$old_peer" "$platform"
  if [ "$platform" = mac ]; then prepare "$old" windows; fi
  for creator in a b; do
    new_round
    export LH_MIX_PHASE=pair LH_MIX_CREATOR="$creator" LH_MIX_UNLINK="$creator"
    run_pair "$old" "$platform" "$current" "$platform"
  done
  for upgraded in a b; do
    new_round
    export LH_MIX_PHASE=prepare LH_MIX_CREATOR=a LH_MIX_UNLINK="$upgraded"
    run_pair "$old" "$platform" "$old_peer" "$platform"
    export LH_MIX_PHASE=resume
    if [ "$upgraded" = a ]; then
      run_pair "$current" "$platform" "$old" "$platform"
    else
      run_pair "$old" "$platform" "$current" "$platform"
    fi
  done
  if [ "$platform" = mac ]; then
    for direction in mac windows; do
      for creator in a b; do
        new_round
        export LH_MIX_PHASE=pair LH_MIX_CREATOR="$creator" LH_MIX_UNLINK="$creator"
        if [ "$direction" = mac ]; then
          run_pair "$old" mac "$current" windows
        else
          run_pair "$old" windows "$current" mac
        fi
      done
    done
  fi
  git -C "$root" worktree remove --force "$old"
  git -C "$root" worktree remove --force "$old_peer"
done
