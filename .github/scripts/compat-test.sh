#!/usr/bin/env bash
# Run through with-local-relay.sh; released binaries may be restored by actions/cache.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
platform="${1:?windows or mac}"
mode="${2:?delta or full}"
case "$platform:$mode" in windows:delta|windows:full|mac:delta|mac:full) ;; *) echo 'Expected <windows|mac> <delta|full>' >&2; exit 1;; esac
cd "$root"
tags=()
while IFS= read -r tag; do [ -z "$tag" ] || tags+=("$tag"); done < <(git tag --sort=-version:refname --list 'v[0-9]*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)
tmp="$(mktemp -d)"
cache="${COMPAT_CACHE:-$tmp/cache}"
mkdir -p "$cache"
pairs=0
failed=0
build_seconds=0
test_seconds=0
start_build=$SECONDS
testing=0
summary() {
  if [ "$testing" = 0 ]; then build_seconds=$((SECONDS - start_build)); else test_seconds=$((SECONDS - start_test)); fi
  line="Compatibility: pairs run $pairs, pairs failed $failed, build seconds $build_seconds, test seconds $test_seconds"
  echo "$line"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then echo "$line" >> "$GITHUB_STEP_SUMMARY"; fi
  rm -rf "$tmp"
}
trap summary EXIT
[ "${#tags[@]}" -gt 0 ] || { echo '::error::No release tags found.'; exit 1; }
build_peer() {
  local version="$1" kind="$2" out tree
  if [ "$version" = HEAD ]; then out="$tmp/head/$kind"; else out="$cache/$version/$kind"; fi
  if [ -f "$out/complete" ]; then return; fi
  tree="$tmp/src-$version-$kind"
  mkdir -p "$tree" "$out" "$tree/.github/compat"
  if [ "$version" = HEAD ]; then
    git archive HEAD "$( [ "$kind" = windows ] && echo windows/LittleHearts.Core || echo macos/Sources/CoupleCore )" | tar -x -C "$tree"
  else
    git archive "$version" "$( [ "$kind" = windows ] && echo windows/LittleHearts.Core || echo macos/Sources/CoupleCore )" | tar -x -C "$tree"
  fi
  if [ "$kind" = windows ]; then
    cp -R "$root/.github/compat/windows" "$tree/.github/compat/windows"
    dotnet build "$tree/.github/compat/windows/Peer.csproj" -c Release -o "$out"
  else
    mkdir -p "$tree/package/Sources" "$tree/package/Peer"
    cp -R "$tree/macos/Sources/CoupleCore" "$tree/package/Sources/"
    cp "$root/.github/compat/mac/Package.swift" "$tree/package/Package.swift"
    cp "$root/.github/compat/mac/Peer.swift" "$tree/package/Peer/"
    swift build -c release --package-path "$tree/package"
    cp "$tree/package/.build/release/Peer" "$out/Peer"
  fi
  touch "$out/complete"
}
for version in "${tags[@]}" HEAD; do
  build_peer "$version" windows
  if [ "$platform" = mac ]; then build_peer "$version" mac; fi
done
build_seconds=$((SECONDS - start_build))
testing=1
start_test=$SECONDS
peer() {
  local version="$1" kind="$2" side="$3" out
  if [ "$version" = HEAD ]; then out="$tmp/head/$kind"; else out="$cache/$version/$kind"; fi
  export LH_MIX_SIDE="$side"
  if [ "$kind" = windows ]; then dotnet "$out/Peer.dll"; else "$out/Peer"; fi
}
run_peers() {
  local va="$1" ka="$2" vb="$3" kb="$4" status=0 pa pb
  peer "$va" "$ka" a & pa=$!
  peer "$vb" "$kb" b & pb=$!
  wait "$pa" || status=1
  wait "$pb" || status=1
  return "$status"
}
round() {
  LH_MIX_DIR="$(mktemp -d "$tmp/round.XXXXXX")"
  if command -v cygpath >/dev/null; then LH_MIX_DIR="$(cygpath -m "$LH_MIX_DIR")"; fi
  export LH_MIX_DIR
}
pair() {
  local va="$1" ka="$2" vb="$3" kb="$4" upgrade="$5" status=0 creator
  pairs=$((pairs + 1))
  echo "== Pair $pairs: $ka/$va vs $kb/$vb${upgrade:+ (upgrade $upgrade)}"
  for creator in a b; do
    # A pair that already failed only waits out more timeouts.
    [ "$status" = 0 ] || break
    if [ "$creator" = b ] && [ "$va:$ka" = "$vb:$kb" ] && [ "$mode" = full ]; then continue; fi
    round
    export LH_MIX_PHASE=pair LH_MIX_CREATOR="$creator" LH_MIX_UNLINK="$creator"
    run_peers "$va" "$ka" "$vb" "$kb" || status=1
  done
  if [ -n "$upgrade" ]; then
    if [ "$upgrade" = a ]; then old="$vb"; else old="$va"; fi
    # Once with each side as the creator, so both roles get upgraded.
    for creator in a b; do
      [ "$status" = 0 ] || break
      round
      export LH_MIX_PHASE=prepare LH_MIX_CREATOR="$creator" LH_MIX_UNLINK="$upgrade"
      if run_peers "$old" "$ka" "$old" "$kb"; then
        export LH_MIX_PHASE=resume
        run_peers "$va" "$ka" "$vb" "$kb" || status=1
      else status=1; fi
    done
  fi
  if [ "$status" != 0 ]; then failed=$((failed + 1)); echo "::error::Pair $pairs failed"; fi
}
if [ "$mode" = delta ]; then
  for tag in "${tags[@]}"; do
    if [ "$platform" = windows ]; then pair HEAD windows "$tag" windows a
    else
      pair HEAD mac "$tag" mac a
      pair HEAD mac "$tag" windows a
      pair "$tag" mac HEAD windows b
    fi
  done
  if ! git diff --quiet "${tags[0]}" HEAD -- server/; then
    for tag in "${tags[@]}"; do
      if [ "$platform" = windows ]; then pair "$tag" windows "$tag" windows ''
      else pair "$tag" mac "$tag" mac ''; pair "$tag" mac "$tag" windows ''; fi
    done
  fi
else
  versions=(HEAD "${tags[@]}")
  for ((i=0; i<${#versions[@]}; i++)); do
    for ((j=i; j<${#versions[@]}; j++)); do
      if [ "$platform" = windows ]; then pair "${versions[i]}" windows "${versions[j]}" windows ''
      else pair "${versions[i]}" mac "${versions[j]}" mac ''; fi
    done
    if [ "$platform" = mac ]; then
      for ((j=0; j<${#versions[@]}; j++)); do pair "${versions[i]}" mac "${versions[j]}" windows ''; done
    fi
  done
fi
[ "$pairs" -gt 0 ] && [ "$failed" -eq 0 ]
