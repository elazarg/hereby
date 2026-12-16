# Shared by the live trial scripts. Each suite owns its generated fixtures and Lean modules.
setup() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.."
  root="$PWD"
  lake build "$@"
  tmpdir="$(mktemp -d)"
  trap 'rm -rf -- "$tmpdir"' EXIT
  leanbin="$(lake env which lean)"
  LEAN_PATH="$tmpdir:$(lake env printenv LEAN_PATH)"
  export LEAN_PATH
}

check_outputs() {
  local d="$1" fixture out
  shift
  for fixture in "$@"; do
    out=${fixture,,}
    if [[ "$fixture" == Control ]]; then out=development; fi
    "$leanbin" --run "$d/$fixture.lean" | tee "$tmpdir/$out.txt"
    diff -u "$d/$out.txt" "$tmpdir/$out.txt"
  done
}
