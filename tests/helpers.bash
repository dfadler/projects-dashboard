# Shared setup for this repo's bats suites.
#
# Every test runs HERMETICALLY — no network, no writes outside the sandbox.
#
#   * A shim bin/ is prepended to PATH with hard blockers for curl/wget/nc/ssh,
#     so an accidental network call fails loudly (exit 97) instead of leaving
#     the machine.
#   * HOME is redirected into the sandbox.
#   * REPO_ROOT points at the real repo, read-only — tests run the real
#     scripts as shipped rather than a copy.

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

make_sandbox() {
  SANDBOX="$(mktemp -d)"
  # Canonicalize: macOS maps /var -> /private/var.
  SANDBOX="$(cd "$SANDBOX" && pwd -P)"
  _make_shims
  export HOME="$SANDBOX/home"
  mkdir -p "$HOME"
}

destroy_sandbox() {
  [ -n "${SANDBOX:-}" ] && rm -rf "$SANDBOX"
}

_make_shims() {
  SHIM_BIN="$SANDBOX/shim-bin"
  mkdir -p "$SHIM_BIN"
  local tool
  for tool in curl wget nc ssh scp gh; do
    cat > "$SHIM_BIN/$tool" <<'EOF'
#!/usr/bin/env bash
echo "network blocked in tests: $(basename "$0") $*" >&2
exit 97
EOF
    chmod +x "$SHIM_BIN/$tool"
  done
  export PATH="$SHIM_BIN:$PATH"
}

assert_success() {
  if [ "$status" -ne 0 ]; then
    echo "expected exit 0, got $status" >&2
    echo "$output" >&2
    return 1
  fi
}

# Pin an exact exit code, per this repo's exit-code taxonomy (EXIT_USAGE=2,
# EXIT_DEPENDENCY=4, etc.).
assert_status() {
  if [ "$status" -ne "$1" ]; then
    echo "expected exit $1, got $status" >&2
    echo "$output" >&2
    return 1
  fi
}

assert_output_contains() {
  if [[ "$output" != *"$1"* ]]; then
    echo "output does not contain: $1" >&2
    echo "--- output ---" >&2
    echo "$output" >&2
    return 1
  fi
}

refute_output_contains() {
  if [[ "$output" == *"$1"* ]]; then
    echo "output should NOT contain: $1" >&2
    echo "--- output ---" >&2
    echo "$output" >&2
    return 1
  fi
}
