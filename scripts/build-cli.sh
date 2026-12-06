#!/usr/bin/env bash
set -euo pipefail

mode=${1:-build}
target=${AKROS_RUST_TARGET:-}
tag=${AKROS_RELEASE_TAG:-}
export VERSION
VERSION=${VERSION:-dev}
if [[ -n "$tag" ]]; then VERSION=${tag#v}; fi
export COMMIT
COMMIT=${COMMIT:-$(git rev-parse HEAD)}
export DATE=${AKROS_RELEASE_DATE:-${DATE:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}}
case "$target:$(uname -s)" in
  *-windows-*:*|*:MINGW*|*:MSYS*|*:CYGWIN*) binary=pxlb.exe ;;
  *) binary=pxlb ;;
esac
target_args=()
if [[ -n "$target" ]]; then
  target_args=(--target "$target")
fi
directory=${CARGO_TARGET_DIR:-target}
case "$mode" in
  install)
    cargo install --path . --locked
    ;;
  test)
    cargo build --locked --offline "${target_args[@]}"
    output="$directory/${target:+$target/}debug/$binary"
    PXLB_TEST_BINARY="$output" python3 tests/cli_test.py
    ;;
  build)
    if [[ "$binary" == *.exe ]]; then
      export RUSTFLAGS="${RUSTFLAGS:+$RUSTFLAGS }-C target-feature=+crt-static"
    fi
    cargo build --release --locked --offline "${target_args[@]}"
    output="$directory/${target:+$target/}release/$binary"
    expected=$(printf 'pxlb %s\ncommit: %s\nbuilt: %s' "$VERSION" "$COMMIT" "$DATE")
    [[ $("$output" --version | tr -d '\r') == "$expected" ]]
    mkdir -p bin
    install -m 755 "$output" "bin/$binary"
    if [[ -n "$target" ]]; then
      python3 scripts/package-cli.py "$output" "$target"
    fi
    akros package --tag "${tag:-build}" --binary pxlb "${target_args[@]}" --output dist \
      --archive-files README.md --static-windows-crt true
    ;;
  *) printf 'Expected build, test, or install\n' >&2; exit 64 ;;
esac
