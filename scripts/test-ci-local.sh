#!/usr/bin/env bash
# Offline R2 regression test suite for nfglyph scripts/ci-local.sh.
# Runs completely isolated on synthetic temp fixtures with stubbed bun and
# real bash/python3/git/gitleaks; never mutates the repository or host HOME.
POSIXLY_CORRECT=1
unset -f -- unset builtin command compgen read set true : shopt export exec 2>/dev/null || :
set +o posix +o errexit +o nounset +o pipefail +o allexport +o noclobber +o noglob +o keyword +o xtrace +o verbose +o monitor +o errtrace +o functrace +o physical +o histexpand
builtin export -n -- SHELLOPTS BASHOPTS 2>/dev/null || builtin true
builtin unset -v -- POSIXLY_CORRECT TMOUT BASH_COMPAT PS4 GLOBIGNORE FUNCNEST EXECIGNORE
builtin shopt -u inherit_errexit nocasematch nocaseglob nullglob failglob dotglob extglob globstar localvar_inherit localvar_unset lastpipe xpg_echo expand_aliases execfail extdebug cdable_vars assoc_expand_once array_expand_once varredir_close bash_source_fullpath compat31 compat32 compat40 compat41 compat42 compat43 compat44 2>/dev/null || builtin true
if [[ -n "${BASH_XTRACEFD+x}" ]]; then
  _fleet_ci_fd0="" _fleet_ci_fd1="" _fleet_ci_fd2=""
  if { builtin true 9<&0; } 2>/dev/null; then exec {_fleet_ci_fd0}<&0; fi
  if { builtin true 9>&1; } 2>/dev/null; then exec {_fleet_ci_fd1}>&1; fi
  if { builtin true 9>&2; }; then exec {_fleet_ci_fd2}>&2; fi
  builtin unset -v -- BASH_XTRACEFD
  if [[ -n "$_fleet_ci_fd0" ]]; then exec 0<&"$_fleet_ci_fd0" {_fleet_ci_fd0}<&-; fi
  if [[ -n "$_fleet_ci_fd1" ]]; then exec 1>&"$_fleet_ci_fd1" {_fleet_ci_fd1}>&-; fi
  if [[ -n "$_fleet_ci_fd2" ]]; then exec 2>&"$_fleet_ci_fd2" {_fleet_ci_fd2}>&-; fi
  builtin unset -v -- _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2
fi
while IFS= builtin read -r _fleet_ci_fn; do
  if [[ -n "$_fleet_ci_fn" ]]; then
    builtin unset -f -- "$_fleet_ci_fn"
  fi
done < <(builtin compgen -A function || builtin true)
builtin unset -v -- _fleet_ci_fn
IFS=$' \t\n'
builtin set -euo pipefail
_fleet_ci_env_bin=""
if [[ -f /usr/bin/env && -x /usr/bin/env ]]; then
  _fleet_ci_env_bin="/usr/bin/env"
elif [[ -f /bin/env && -x /bin/env ]]; then
  _fleet_ci_env_bin="/bin/env"
else
  _fleet_ci_env_bin="$(builtin type -P -- env 2>/dev/null || builtin true)"
  if [[ -z "$_fleet_ci_env_bin" || "$_fleet_ci_env_bin" != /* || ! -f "$_fleet_ci_env_bin" || ! -x "$_fleet_ci_env_bin" ]]; then
    builtin printf 'ERROR [test-ci-local]: required env binary not found for residual BASH_FUNC_* check\n' >&2
    builtin exit 1
  fi
fi
while IFS= builtin read -r -d '' _fleet_ci_env || [[ -n "$_fleet_ci_env" ]]; do
  if [[ "${_fleet_ci_env%%=*}" == BASH_FUNC_* ]]; then
    builtin printf 'ERROR [test-ci-local]: refusing residual BASH_FUNC_* environment variable: %s\n' "${_fleet_ci_env%%=*}" >&2
    builtin exit 1
  fi
done < <("$_fleet_ci_env_bin" -0)
builtin wait "$!"
builtin unset -v -- _fleet_ci_env _fleet_ci_env_bin _fleet_ci_fn

# Capture optional worker count before scrubbing ambient NFGLYPH_* overrides.
# Unset first so a caller-exported _REQ_TEST_JOBS loses its export attribute.
builtin unset -v -- _REQ_TEST_JOBS
_REQ_TEST_JOBS="${NFGLYPH_CI_TEST_JOBS:-}"

builtin unset -v -- CDPATH BASH_ENV ENV GLOBIGNORE FUNCNEST EXECIGNORE \
  TAR_OPTIONS UNZIP UNZIPOPT GZIP BZIP BZIP2 XZ_OPT XZ_DEFAULTS \
  SHELLCHECK_OPTS UV_THREADPOOL_SIZE \
  TEST_ROOT ACTIVE_CHILD_PID _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2
for _t_var in \
  "${!FLEET_CI_@}" "${!GIT_@}" "${!GITLEAKS_@}" "${!PYTHON@}" \
  "${!NODE_@}" "${!BUN_@}" "${!NPM_@}" "${!npm_@}" \
  "${!NFGLYPH_@}"; do
  builtin unset -v -- "$_t_var"
done
builtin unset -v -- _t_var
export PYTHONDONTWRITEBYTECODE=1

SCRIPT_SOURCE="${BASH_SOURCE[0]}"
[[ -f "$SCRIPT_SOURCE" && ! -L "$SCRIPT_SOURCE" ]] || {
  printf 'FAIL: missing or symlinked test script: %s\n' "$SCRIPT_SOURCE" >&2
  exit 1
}
ROOT="$(CDPATH='' cd -- "$(dirname -- "$SCRIPT_SOURCE")/.." && pwd -P)"
CI_LOCAL="$ROOT/scripts/ci-local.sh"

PASS_COUNT=0
TEST_ROOT=""
CLEANUP_DONE=0
ACTIVE_CHILD_PID=""
declare -A ALIVE_WORKERS=()

safe_rm_dir() {
  local d="$1"
  if [[ -n "$d" && "$d" == /* && "$d" != "/" && ! -L "$d" && -d "$d" ]]; then
    find "$d" -type d ! -perm -u+rwx -exec chmod u+rwx -- {} \; 2>/dev/null || true
    rm -rf -- "$d"
  fi
}

cleanup() {
  local rc=$?
  if (( CLEANUP_DONE == 1 )); then
    return "$rc"
  fi
  CLEANUP_DONE=1
  trap '' INT TERM HUP
  set +e
  if [[ -n "${ACTIVE_CHILD_PID:-}" ]]; then
    kill -TERM "$ACTIVE_CHILD_PID" 2>/dev/null || true
    wait "$ACTIVE_CHILD_PID" 2>/dev/null || true
    ACTIVE_CHILD_PID=""
  fi
  local pid
  for pid in "${!ALIVE_WORKERS[@]}"; do
    [[ -n "$pid" ]] || continue
    if kill -0 "$pid" 2>/dev/null; then
      kill -TERM "$pid" 2>/dev/null || true
    fi
  done
  local waited=0 any_alive=0
  while (( waited < 30 )); do
    any_alive=0
    for pid in "${!ALIVE_WORKERS[@]}"; do
      [[ -n "$pid" ]] || continue
      if kill -0 "$pid" 2>/dev/null; then
        any_alive=1
        break
      fi
    done
    (( any_alive == 1 )) || break
    sleep 0.1
    waited=$((waited + 1))
  done
  for pid in "${!ALIVE_WORKERS[@]}"; do
    [[ -n "$pid" ]] || continue
    if kill -0 "$pid" 2>/dev/null; then
      kill -KILL "$pid" 2>/dev/null || true
    fi
    wait "$pid" 2>/dev/null || true
  done
  ALIVE_WORKERS=()
  safe_rm_dir "${TEST_ROOT:-}"
  return "$rc"
}

on_signal() {
  local sig_rc="$1"
  trap '' INT TERM HUP
  set +e
  cleanup
  exit "$sig_rc"
}

trap cleanup EXIT
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
trap 'on_signal 129' HUP

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf 'PASS: %s\n' "$1"
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

if [[ -n "$_REQ_TEST_JOBS" ]]; then
  [[ "$_REQ_TEST_JOBS" =~ ^[1-9][0-9]*$ ]] || fail "NFGLYPH_CI_TEST_JOBS must be a positive integer (got '$_REQ_TEST_JOBS')"
  MAX_JOBS="$_REQ_TEST_JOBS"
else
  MAX_JOBS=2
fi

resolve_bin_opt() {
  local name="$1"
  local rest="${PATH:-}" d d_norm cand resolved
  local -a dirs=()
  if [[ -n "$rest" ]]; then
    rest="${rest}:"
    while [[ -n "$rest" ]]; do
      d="${rest%%:*}"
      rest="${rest#*:}"
      [[ -n "$d" && "$d" == /* && "$d" != *$'\n'* && "$d" != *$'\r'* ]] || continue
      dirs+=("$d")
    done
  fi
  if [[ -n "${HOME:-}" && "$HOME" == /* && "$HOME" != "/" && "$HOME" != *:* && "$HOME" != *$'\n'* && "$HOME" != *$'\r'* ]]; then
    dirs+=("$HOME/.local/bin")
  fi
  for d in "${dirs[@]+"${dirs[@]}"}"; do
    [[ -n "$d" && "$d" == /* ]] || continue
    d_norm="$d"
    while [[ "$d_norm" == *"//"* ]]; do
      d_norm="${d_norm//\/\//\/}"
    done
    while [[ "$d_norm" != "/" && "$d_norm" == */ ]]; do
      d_norm="${d_norm%/}"
    done
    [[ "$d_norm" != "/" \
      && "${d_norm}/" != *"/./"* \
      && "${d_norm}/" != *"/../"* ]] || continue
    case "$d_norm" in
      */mise/shims|*/.asdf/shims|*/.vite-plus/bin) continue ;;
    esac
    cand="$d_norm/$name"
    [[ -f "$cand" && -x "$cand" ]] || continue
    resolved="$(readlink -f -- "$cand" 2>/dev/null || true)"
    [[ -n "$resolved" && -f "$resolved" && -x "$resolved" ]] || continue
    case "$resolved" in
      */mise/shims/*|*/.asdf/shims/*|*/.vite-plus/bin/*) continue ;;
    esac
    case "$(basename -- "$resolved")" in
      mise|asdf|vp) continue ;;
    esac
    printf '%s\n' "$resolved"
    return 0
  done
  return 1
}

resolve_bin() {
  local name="$1" resolved=""
  if resolved="$(resolve_bin_opt "$name")"; then
    printf '%s\n' "$resolved"
    return 0
  fi
  fail "required non-shim host binary not found on PATH: $name"
}

REAL_BASH="$(resolve_bin bash)"
REAL_PYTHON3="$(resolve_bin python3)"
REAL_GIT="$(resolve_bin git)"
REAL_GITLEAKS="$(resolve_bin gitleaks)"
REAL_PRINTF="$(resolve_bin printf)"

# Pick a disk-backed scratch parent disjoint from $ROOT (never /tmp tmpfs).
SCRATCH_PARENT=""
if [[ -n "${TMPDIR:-}" && -d "$TMPDIR" && ! -L "$TMPDIR" ]]; then
  cand="$(readlink -f -- "$TMPDIR")"
  cand_fs="$(LC_ALL=C stat -f -c '%T' -- "$cand" 2>/dev/null || true)"
  if [[ "$cand" != "$ROOT" && "$cand" != "$ROOT/"* && "$cand_fs" != "tmpfs" && "$cand_fs" != "ramfs" ]]; then
    SCRATCH_PARENT="$cand"
  fi
fi
if [[ -z "$SCRATCH_PARENT" ]]; then
  [[ -n "${HOME:-}" && -d "$HOME" && ! -L "$HOME" ]] || fail "HOME must be a non-symlink directory"
  home_real="$(readlink -f -- "$HOME")"
  mkdir -p -- "$home_real/.cache"
  SCRATCH_PARENT="$home_real/.cache"
fi

old_umask="$(umask)"
umask 077
TEST_ROOT="$(mktemp -d -- "$SCRATCH_PARENT/nfglyph-ci-test.XXXXXX")"
umask "$old_umask"

# Assemble synthetic secret & allow-tag dynamically at runtime so this test
# script contains zero literal secret patterns.
SYNTH_PREFIX="gh"
SYNTH_PREFIX="${SYNTH_PREFIX}p_"
SYNTH_TOKEN="${SYNTH_PREFIX}9kLm2NpQr8StUv3WxYz7AbCd4EfGh6IjKl5Q"
SYNTH_LINE="const token = \"${SYNTH_TOKEN}\";"
ALLOW_TAG="gitleaks"
ALLOW_TAG="${ALLOW_TAG}:allow"
SYNTH_ALLOW_LINE="const token = \"${SYNTH_TOKEN}\"; // ${ALLOW_TAG}"

make_stub_bin() {
  local bin_dir="$1"
  local inc_gitleaks="${2:-1}"
  local inc_git="${3:-1}"
  mkdir -p -- "$bin_dir"

  cat > "$bin_dir/bun" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --version) echo "1.3.0-stub" ;;
  *) exit 0 ;;
esac
EOF
  chmod 0755 "$bin_dir/bun"

  ln -sf "$REAL_PYTHON3" "$bin_dir/python3"
  if [[ "$inc_gitleaks" == "1" ]]; then
    ln -sf "$REAL_GITLEAKS" "$bin_dir/gitleaks"
  fi
  if [[ "$inc_git" == "1" ]]; then
    ln -sf "$REAL_GIT" "$bin_dir/git"
  fi

  local idx
  for (( idx = 0; idx < ${#HOST_TOOL_NAMES[@]}; idx++ )); do
    local tname="${HOST_TOOL_NAMES[$idx]}"
    local tpath="${HOST_TOOL_PATHS[$idx]}"
    if [[ ! -e "$bin_dir/$tname" ]]; then
      ln -sf "$tpath" "$bin_dir/$tname"
    fi
  done
}

# Resolve non-shim host tools once and build the 3 read-only shared stub bin dirs once.
HOST_TOOL_NAMES=()
HOST_TOOL_PATHS=()
for _tool in \
  bash sh find mktemp mkdir rm cp mv chmod dirname basename env awk grep sed \
  tr cat uname sort tail head ls stat wc readlink; do
  if _resolved="$(resolve_bin_opt "$_tool")"; then
    HOST_TOOL_NAMES+=("$_tool")
    HOST_TOOL_PATHS+=("$_resolved")
  fi
done
unset _tool _resolved

SHARED_BIN_1_1="$TEST_ROOT/_shared_bin_1_1"
SHARED_BIN_0_1="$TEST_ROOT/_shared_bin_0_1"
SHARED_BIN_1_0="$TEST_ROOT/_shared_bin_1_0"
make_stub_bin "$SHARED_BIN_1_1" 1 1
make_stub_bin "$SHARED_BIN_0_1" 0 1
make_stub_bin "$SHARED_BIN_1_0" 1 0
chmod 0500 -- \
  "$SHARED_BIN_1_1/bun" "$SHARED_BIN_0_1/bun" "$SHARED_BIN_1_0/bun" \
  "$SHARED_BIN_1_1" "$SHARED_BIN_0_1" "$SHARED_BIN_1_0"

populate_stub_repo() {
  local repo_dir="$1"
  mkdir -p -- "$repo_dir/scripts" "$repo_dir/lib" "$repo_dir/tests" "$repo_dir/.nfglyph-data"
  printf '#!/usr/bin/env bun\nconsole.log("stub");\n' > "$repo_dir/nfglyph"
  printf 'export const core = 1;\n' > "$repo_dir/lib/core.ts"
  printf 'export const ok = true;\n' > "$repo_dir/tests/nfglyph.test.ts"
  printf '{"METADATA":{"version":"1.0"},"nf-stub":{"char":"a"}}\n' > "$repo_dir/.nfglyph-data/glyphs.json"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/scripts/ci-local.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/scripts/test-ci-local.sh"
  chmod 0755 "$repo_dir/nfglyph" "$repo_dir/scripts/ci-local.sh" "$repo_dir/scripts/test-ci-local.sh"
}

git_clean() {
  local repo_dir="$1"
  shift
  env -i \
    PATH="/usr/bin:/bin" \
    HOME="$repo_dir" \
    GIT_AUTHOR_NAME="Michael C. Hurley" \
    GIT_AUTHOR_EMAIL="test@example.com" \
    GIT_COMMITTER_NAME="Michael C. Hurley" \
    GIT_COMMITTER_EMAIL="test@example.com" \
    "$REAL_GIT" -C "$repo_dir" "$@"
}

init_git_fixture() {
  local repo_dir="$1"
  git_clean "$repo_dir" init -q -b main
  git_clean "$repo_dir" config user.name "Michael C. Hurley"
  git_clean "$repo_dir" config user.email "test@example.com"
  git_clean "$repo_dir" add -A
  git_clean "$repo_dir" commit -q -m "Initial fixture"
}

LAST_RC=0
LAST_OUT=""
run_ci() {
  local home_dir="$1"
  local bin_dir="$2"
  local repo_dir="$3"
  shift 3
  local -a extra_env=()
  local -a cli_args=()
  local in_args=0
  local has_active_override=0
  local item
  for item in "$@"; do
    if (( in_args == 0 )) && [[ "$item" == "--" ]]; then
      in_args=1
      continue
    fi
    if (( in_args == 0 )); then
      extra_env+=("$item")
      if [[ "$item" == _NFGLYPH_CI_ACTIVE_REPO=* ]]; then
        has_active_override=1
      fi
    else
      cli_args+=("$item")
    fi
  done

  local -a full_env=(
    "HOME=$home_dir"
    "PATH=$bin_dir"
    "LANG=C.UTF-8"
    "LC_ALL=C.UTF-8"
    "FLEET_CI_REPO_DIR=$repo_dir"
  )
  if (( has_active_override == 0 )); then
    full_env+=("_NFGLYPH_CI_ACTIVE_REPO=${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}")
  fi
  if (( ${#extra_env[@]} > 0 )); then
    full_env+=("${extra_env[@]}")
  fi

  local out_file="$TEST_ROOT/.out-${BASHPID}.log"
  LAST_RC=0
  env -i "${full_env[@]}" "$REAL_BASH" -- "$CI_LOCAL" "${cli_args[@]}" < /dev/null > "$out_file" 2>&1 &
  ACTIVE_CHILD_PID=$!
  wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
  ACTIVE_CHILD_PID=""
  if [[ -f "$out_file" ]]; then
    LAST_OUT="$(cat -- "$out_file")"
    rm -f -- "$out_file"
  else
    LAST_OUT=""
  fi
}

assert_rc() {
  local expected="$1"
  local label="$2"
  if [[ "$LAST_RC" -ne "$expected" ]]; then
    printf -- '--- output (%s) ---\n%s\n---\n' "$label" "$LAST_OUT" >&2
    fail "$label: expected exit code $expected, got $LAST_RC"
  fi
}

assert_match() {
  local pattern="$1"
  local label="$2"
  if ! grep -Eq -- "$pattern" <<< "$LAST_OUT"; then
    printf -- '--- output (%s) ---\n%s\n---\n' "$label" "$LAST_OUT" >&2
    fail "$label: output did not match /$pattern/"
  fi
}

make_fixture_case() {
  local name="$1"
  local inc_gl="${2:-1}"
  local inc_git="${3:-1}"
  local do_git="${4:-1}"
  FX_DIR="$TEST_ROOT/$name"
  FX_HOME="$FX_DIR/home"
  FX_TMP="$FX_HOME/tmp"
  FX_REPO="$FX_DIR/repo"
  mkdir -p -- "$FX_TMP"
  if [[ "$inc_gl" == "1" && "$inc_git" == "1" ]]; then
    FX_BIN="$SHARED_BIN_1_1"
  elif [[ "$inc_gl" == "0" && "$inc_git" == "1" ]]; then
    FX_BIN="$SHARED_BIN_0_1"
  elif [[ "$inc_gl" == "1" && "$inc_git" == "0" ]]; then
    FX_BIN="$SHARED_BIN_1_0"
  else
    FX_BIN="$FX_DIR/bin"
    make_stub_bin "$FX_BIN" "$inc_gl" "$inc_git"
  fi
  populate_stub_repo "$FX_REPO"
  if [[ "$do_git" == "1" ]]; then
    init_git_fixture "$FX_REPO"
  fi
}

# 1. CLI flags, strict 0|1 validation, and all 7 strict/skip conflict combos
run_group_1() {
make_fixture_case "cli-env" 1 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_STRICT=true" -- --help
assert_rc 0 "--help exits 0 with invalid FLEET_CI_STRICT"
assert_match "Usage: scripts/ci-local\\.sh" "--help shows usage"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" -- --bogus-flag
assert_rc 2 "unknown CLI flag exits 2"

for kv in "FLEET_CI_STRICT=true" "FLEET_CI_SKIP_GITLEAKS=yes" "FLEET_CI_REQUIRE_GITLEAKS=on"; do
  run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "$kv" --
  assert_rc 1 "invalid bool $kv fails closed"
  assert_match "must be 0 or 1" "invalid bool $kv message"
done

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" -- --strict --skip-gitleaks
assert_rc 1 "--strict + --skip-gitleaks refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 1"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" -- --skip-gitleaks --strict
assert_rc 1 "--skip-gitleaks + --strict refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 2"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_SKIP_GITLEAKS=1" -- --strict
assert_rc 1 "--strict + FLEET_CI_SKIP_GITLEAKS=1 refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 3"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_STRICT=1" -- --skip-gitleaks
assert_rc 1 "FLEET_CI_STRICT=1 + --skip-gitleaks refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 4"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_STRICT=1" "FLEET_CI_SKIP_GITLEAKS=1" --
assert_rc 1 "FLEET_CI_STRICT=1 + FLEET_CI_SKIP_GITLEAKS=1 refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 5"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_REQUIRE_GITLEAKS=1" -- --skip-gitleaks
assert_rc 1 "FLEET_CI_REQUIRE_GITLEAKS=1 + --skip-gitleaks refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 6"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_REQUIRE_GITLEAKS=1" "FLEET_CI_SKIP_GITLEAKS=1" --
assert_rc 1 "FLEET_CI_REQUIRE_GITLEAKS=1 + FLEET_CI_SKIP_GITLEAKS=1 refused"
assert_match "Refusing --skip-gitleaks" "conflict msg 7"
pass "CLI options, strict 0|1 validation, and all 7 strict/skip conflict combos"
}

# 2. Missing gitleaks fail-closed, non-strict skip, override preflight order (root/broken/nested/tracked-node_modules)
run_group_2() {
make_fixture_case "no-gitleaks" 0 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "missing gitleaks fails closed by default"
assert_match "gitleaks is required on PATH" "missing gitleaks msg"

printf '#!/usr/bin/env bash\necho "should not run without gitleaks" >&2\nexit 1\n' > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" -- --skip-gitleaks
assert_rc 0 "non-strict --skip-gitleaks passes without gitleaks"
assert_match "Skipping gitleaks secret scan" "skip warning"
assert_match "Skipping scripts/test-ci-local\\.sh" "skip self-test warning"
[[ -d "$FX_TMP" ]] || fail "caller TMPDIR ($FX_TMP) must survive ci-local.sh exit"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_SKIP_GITLEAKS=1" --
assert_rc 0 "non-strict FLEET_CI_SKIP_GITLEAKS=1 passes without gitleaks"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"

printf 'fake:fp:1\n' > "$FX_REPO/.gitleaksignore"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/.gitleaksignore"
assert_rc 1 "root .gitleaksignore fails before missing gitleaks"
assert_match "unexpected gitleaks override file" "root override msg"

ln -s "$FX_DIR/does-not-exist.toml" "$FX_REPO/.gitleaks.toml"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/.gitleaks.toml"
assert_rc 1 "broken symlink .gitleaks.toml rejected"
assert_match "unexpected gitleaks override file" "broken symlink override msg"

mkdir -p -- "$FX_REPO/nested_cfg"
printf 'fake:fp:1\n' > "$FX_REPO/nested_cfg/.gitleaksignore"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/nested_cfg"
assert_rc 1 "nested .gitleaksignore rejected"
assert_match "Unexpected gitleaks override file" "nested override msg"

mkdir -p -- "$FX_REPO/node_modules"
printf 'fake:fp:1\n' > "$FX_REPO/node_modules/.gitleaksignore"
git_clean "$FX_REPO" add -f node_modules/.gitleaksignore
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" rm -q -f node_modules/.gitleaksignore
rm -rf -- "$FX_REPO/node_modules"
assert_rc 1 "tracked node_modules/.gitleaksignore caught via git ls-files"
assert_match "Unexpected tracked gitleaks override file" "tracked pruned override msg"
pass "missing gitleaks fail-closed, non-strict skip, and override preflight (root/broken/nested/tracked-node_modules)"
}

# 3. Missing git with .git present fails closed; non-git dir nested in parent git stays non-git
run_group_3() {
make_fixture_case "no-git" 1 0 1
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "missing git with .git fails closed"
assert_match "Repository contains \\.git but git is not found on PATH" "missing git msg"

make_fixture_case "nested-nongit" 1 1 0
PARENT_GIT="$FX_DIR/parent-git"
mkdir -p -- "$PARENT_GIT"
printf 'parent\n' > "$PARENT_GIT/readme.txt"
init_git_fixture "$PARENT_GIT"
NESTED_REPO="$PARENT_GIT/child-nongit"
populate_stub_repo "$NESTED_REPO"
run_ci "$FX_HOME" "$FX_BIN" "$NESTED_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "nested non-git dir inside parent git stays in non-git mode"
assert_match "non-git file\\(s\\) with gitleaks dir" "non-git scan executed"
pass "missing-git fail-closed and nested non-git isolation (no parent .git climb)"
}

# 4. Non-vacuous dynamic env scrubbing (GIT_*, GITLEAKS_*, PYTHON*, NODE_*, BUN_*, NPM_*, npm_*, archive, NFGLYPH_*, BASH_ENV, ENV)
run_group_4() {
make_fixture_case "env-scrub" 1 1 1
cat > "$FX_REPO/scripts/test-ci-local.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
for v in NFGLYPH_DATA NFGLYPH_EXTRA DISPLAY WAYLAND_DISPLAY \
  TAR_OPTIONS UNZIP UNZIPOPT GZIP BZIP BZIP2 XZ_OPT XZ_DEFAULTS \
  NODE_OPTIONS NODE_PATH NODE_EXTRA_CA_CERTS BUN_CONFIG_REGISTRY BUN_INSTALL \
  NPM_CONFIG_USERCONFIG npm_config_userconfig npm_config_script_shell \
  PYTHONPATH PYTHONSTARTUP BASH_ENV ENV CDPATH \
  GIT_DIR GIT_WORK_TREE GIT_CONFIG_GLOBAL GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 \
  GITLEAKS_CONFIG GITLEAKS_CONFIG_TOML; do
  if [[ -n "${!v+x}" ]]; then
    printf 'LEAKED ENV VAR: %s=%s\n' "$v" "${!v}" >&2
    exit 1
  fi
done
exit 0
EOF
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
git_clean "$FX_REPO" add scripts/test-ci-local.sh
git_clean "$FX_REPO" commit -q -m "add env scrub assertion"

CLEAN_DECOY="$FX_DIR/clean-decoy"
DIRTY_DECOY="$FX_DIR/dirty-decoy"
populate_stub_repo "$CLEAN_DECOY"
init_git_fixture "$CLEAN_DECOY"
populate_stub_repo "$DIRTY_DECOY"
printf '%s\n' "$SYNTH_LINE" > "$DIRTY_DECOY/lib/decoy_leak.ts"
init_git_fixture "$DIRTY_DECOY"

POISON_GL="$FX_DIR/allow-all.toml"
cat > "$POISON_GL" <<'EOF'
title = "poison allow all"
[allowlist]
regexes = [".*"]
EOF
POISON_BASH="$FX_DIR/poison.sh"
cat > "$POISON_BASH" <<EOF
if [[ "\${_NFGLYPH_CI_ACTIVE_REPO:-}" == "$FX_REPO" ]]; then
  exit 99
fi
EOF
POISON_PY="$FX_DIR/poison.py"
printf 'raise SystemExit(98)\n' > "$POISON_PY"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" \
  "TMPDIR=$FX_TMP" \
  "NFGLYPH_DATA=/bad/data" \
  "NFGLYPH_EXTRA=1" \
  "TAR_OPTIONS=--checkpoint=1" \
  "UNZIP=-Z" \
  "UNZIPOPT=-Z" \
  "GZIP=--bad-gzip" \
  "BZIP=--bad-bzip" \
  "BZIP2=--bad-bzip2" \
  "XZ_OPT=--bad-xz" \
  "XZ_DEFAULTS=--bad-xz" \
  "NODE_OPTIONS=--require=/evil/preload.js --max-old-space-size=4096" \
  "NODE_PATH=/bad/node_path" \
  "NODE_EXTRA_CA_CERTS=/bad/ca.pem" \
  "BUN_CONFIG_REGISTRY=http://127.0.0.1:1" \
  "BUN_INSTALL=/bad/bun" \
  "NPM_CONFIG_USERCONFIG=/bad/npmrc" \
  "npm_config_userconfig=/bad/npmrc" \
  "npm_config_script_shell=/bin/false" \
  "DISPLAY=:99" \
  "WAYLAND_DISPLAY=wayland-9" \
  "PYTHONPATH=/bad/py" \
  "PYTHONSTARTUP=$POISON_PY" \
  "BASH_ENV=$POISON_BASH" \
  "ENV=$POISON_BASH" \
  "CDPATH=/tmp" \
  "GIT_DIR=$DIRTY_DECOY/.git" \
  "GIT_WORK_TREE=$DIRTY_DECOY" \
  "GIT_CONFIG_GLOBAL=/nonexistent/gitconfig" \
  "GIT_CONFIG_PARAMETERS='core.autocrlf=true'" \
  "GIT_CONFIG_COUNT=1" \
  "GIT_CONFIG_KEY_0=core.editor" \
  "GITLEAKS_CONFIG=$POISON_GL" \
  "GITLEAKS_CONFIG_TOML=$POISON_GL" \
  --
assert_rc 0 "clean repo with poisoned env and dirty GIT_DIR decoy passes"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/lib/untracked_secret.ts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" \
  "TMPDIR=$FX_TMP" \
  "GIT_DIR=$CLEAN_DECOY/.git" \
  "GIT_WORK_TREE=$CLEAN_DECOY" \
  "GITLEAKS_CONFIG=$POISON_GL" \
  "GITLEAKS_CONFIG_TOML=$POISON_GL" \
  --
rm -f -- "$FX_REPO/lib/untracked_secret.ts"
assert_rc 1 "dirty repo with clean GIT_DIR decoy and allow-all GITLEAKS_CONFIG still fails"
pass "non-vacuous dynamic env scrubbing (GIT_*, GITLEAKS_*, PYTHON*, NODE_*, BUN_*, NPM_*, npm_*, archive, NFGLYPH_*, BASH_ENV, ENV)"
}

# 5. TMPDIR, HOME/.cache, .git, and scripts/ symlink/path hardening
run_group_5() {
make_fixture_case "path-hardening" 1 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=relative/tmp" --
assert_rc 1 "relative TMPDIR rejected"
assert_match "must be an absolute path" "relative TMPDIR msg"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=/" --
assert_rc 1 "root TMPDIR rejected"
assert_match "refusing root directory as TMPDIR" "root TMPDIR msg"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP/../tmp" --
assert_rc 1 "'..' in TMPDIR rejected"
assert_match "refusing '\\.\\.' component in TMPDIR" "dotdot TMPDIR msg"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=${FX_TMP}"$'\n'"bad" --
assert_rc 1 "newline in TMPDIR rejected"
assert_match "refusing newline in TMPDIR" "newline TMPDIR msg"

UNWRITABLE_TMP="$FX_HOME/unwritable-tmp"
mkdir -p -m 500 -- "$UNWRITABLE_TMP"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$UNWRITABLE_TMP" --
chmod 700 -- "$UNWRITABLE_TMP"
assert_rc 1 "unwritable TMPDIR rejected"
assert_match "not readable/writable/searchable" "unwritable TMPDIR msg"

ln -s "$FX_TMP" "$FX_HOME/tmp-link"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_HOME/tmp-link" --
assert_rc 1 "direct symlink TMPDIR rejected"
assert_match "refusing symlinked TMPDIR" "direct symlink TMPDIR msg"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_HOME/tmp-link/" --
assert_rc 1 "trailing-slash symlink TMPDIR rejected"
assert_match "refusing symlinked TMPDIR" "trailing-slash symlink TMPDIR msg"

mkdir -p -- "$FX_TMP/sub"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_HOME/tmp-link/sub" --
assert_rc 1 "ancestor symlink TMPDIR rejected"
assert_match "refusing symlinked TMPDIR or symlink component" "ancestor symlink TMPDIR msg"

mkdir -p -- "$FX_REPO/in-repo-tmp"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_REPO/in-repo-tmp" --
rm -rf -- "$FX_REPO/in-repo-tmp"
assert_rc 1 "TMPDIR inside REPO_DIR rejected"
assert_match "Refusing TMPDIR inside repository directory" "in-repo TMPDIR msg"

EXT_TMP="$FX_DIR/ext-tmp"
mkdir -p -- "$EXT_TMP"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$EXT_TMP" --
assert_rc 0 "valid external non-symlink TMPDIR upgrades cleanly to HOME/.cache"
assert_match "tmpdir=${FX_HOME}/\\.cache/nfglyph-ci\\." "upgraded TMPDIR under HOME/.cache"

rm -rf -- "$FX_HOME/.cache"
ln -s "$EXT_TMP" "$FX_HOME/.cache"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" --
rm -f -- "$FX_HOME/.cache"
assert_rc 1 "symlinked HOME/.cache rejected when TMPDIR unset"
assert_match "Refusing symlinked cache directory" "symlink cache msg"

mv "$FX_REPO/.git" "$FX_DIR/real-git"
ln -s "$FX_DIR/real-git" "$FX_REPO/.git"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/.git"
mv "$FX_DIR/real-git" "$FX_REPO/.git"
assert_rc 1 "symlinked .git rejected"
assert_match "Refusing symlinked \\.git" "symlink .git msg"

mv "$FX_REPO/scripts" "$FX_DIR/real-scripts"
ln -s "$FX_DIR/real-scripts" "$FX_REPO/scripts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/scripts"
mv "$FX_DIR/real-scripts" "$FX_REPO/scripts"
assert_rc 1 "symlinked scripts/ directory rejected"
assert_match "scripts directory missing or symlink" "symlink scripts msg"
pass "TMPDIR, HOME/.cache, .git, and scripts/ symlink/path hardening"
}

# 6. R2 git gitleaks scans (clean, staged, unstaged allow-bypass, deletion, HEAD~1 under clean HEAD, src/target, unborn scans_run==0)
run_group_6() {
make_fixture_case "gitleaks-git" 1 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "clean git repo passes"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/lib/staged.ts"
git_clean "$FX_REPO" add lib/staged.ts
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" reset -q HEAD lib/staged.ts
rm -f -- "$FX_REPO/lib/staged.ts"
assert_rc 1 "staged secret caught"
assert_match "Scanning staged changes" "staged scan ran"

printf '%s\n' "$SYNTH_ALLOW_LINE" >> "$FX_REPO/lib/core.ts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" checkout -q -- lib/core.ts
assert_rc 1 "unstaged tracked secret with inline allow comment caught"

printf 'temp\n' > "$FX_REPO/lib/deleteme.ts"
git_clean "$FX_REPO" add lib/deleteme.ts
git_clean "$FX_REPO" commit -q -m "add deleteme"
rm -f -- "$FX_REPO/lib/deleteme.ts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" checkout -q -- lib/deleteme.ts
assert_rc 0 "unstaged deletion passes cleanly"

mkdir -p -- "$FX_REPO/src/target"
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/target/leak.ts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/src/target"
assert_rc 1 "untracked secret under src/target/ is scanned"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/lib/hist_leak.ts"
git_clean "$FX_REPO" add lib/hist_leak.ts
git_clean "$FX_REPO" commit -q -m "commit with secret"
rm -f -- "$FX_REPO/lib/hist_leak.ts"
git_clean "$FX_REPO" add -A
git_clean "$FX_REPO" commit -q -m "clean HEAD removing secret"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "historical HEAD~1 secret caught even when HEAD is clean"
assert_match "Scanning HEAD commit history" "HEAD history scan ran"

make_fixture_case "unborn-git" 1 1 0
git_clean "$FX_REPO" init -q -b main
printf '*\n' > "$FX_REPO/.gitignore"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "unborn empty git repo with '*' .gitignore fails closed (scans_run == 0)"
assert_match "No commits, staged changes, or working-tree files were scanned" "scans_run == 0 msg"
pass "R2 git gitleaks scans (staged, HEAD~1 under clean HEAD, unstaged allow-bypass, deletion, src/target, scans_run==0)"
}

# 7. Non-git gitleaks scans (clean, secret, copied==0 fail-closed)
run_group_7() {
make_fixture_case "gitleaks-nongit" 1 1 0
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "clean non-git directory passes"
assert_match "non-git file\\(s\\) with gitleaks dir" "non-git scan ran"

mkdir -p -- "$FX_REPO/src/target"
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/target/leak.ts"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/src/target"
assert_rc 1 "non-git mode catches secret under src/target/"

make_fixture_case "nongit-empty" 1 1 0
cat > "$FX_REPO/scripts/test-ci-local.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
find . -mindepth 1 -maxdepth 1 ! -name 'node_modules' -exec rm -rf -- {} +
exit 0
EOF
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "non-git mode fails closed when 0 files remain to scan"
assert_match "No files found to scan in non-git directory" "non-git copied==0 msg"
pass "non-git gitleaks scans (clean, src/target secret, copied==0 fail-closed)"
}

# 8. O_NOFOLLOW symlink escape, broken symlink, symlinked ancestor dir, and FIFO rejection (git & non-git)
run_group_8() {
EXT_DIR="$TEST_ROOT/external-escape"
mkdir -p -- "$EXT_DIR"
printf 'outside secret\n' > "$EXT_DIR/outside.txt"

make_fixture_case "nofollow-git" 1 1 1

ln -s "$EXT_DIR/outside.txt" "$FX_REPO/lib/escape.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/escape.txt"
assert_rc 1 "git mode rejects untracked external symlink"
assert_match "refusing symlink or unreadable file" "git symlink leaf msg"

ln -s "$EXT_DIR/missing.txt" "$FX_REPO/lib/broken.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/broken.txt"
assert_rc 1 "git mode rejects broken symlink"

mkdir -p -- "$FX_REPO/sub"
printf 'tracked\n' > "$FX_REPO/sub/tracked.txt"
git_clean "$FX_REPO" add sub/tracked.txt
git_clean "$FX_REPO" commit -q -m "add sub/tracked.txt"
rm -rf -- "$FX_REPO/sub"
ln -s "$EXT_DIR" "$FX_REPO/sub"
printf 'modified outside\n' > "$EXT_DIR/tracked.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/sub" "$EXT_DIR/tracked.txt"
git_clean "$FX_REPO" checkout -q -- sub/tracked.txt
assert_rc 1 "git mode rejects symlinked ancestor directory"
assert_match "refusing (symlink or unreadable file|unsafe or symlinked directory component)" "git ancestor dir symlink msg"

mkfifo "$FX_REPO/lib/pipe.fifo"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/pipe.fifo"
assert_rc 1 "git mode rejects FIFO non-regular file"
assert_match "refusing non-regular file" "git FIFO msg"

make_fixture_case "nofollow-nongit" 1 1 0

ln -s "$EXT_DIR/outside.txt" "$FX_REPO/lib/escape.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/escape.txt"
assert_rc 1 "non-git mode rejects external symlink"
assert_match "refusing symlink or unreadable file" "nongit symlink leaf msg"

ln -s "$EXT_DIR" "$FX_REPO/lib/linkdir"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/linkdir"
assert_rc 1 "non-git mode rejects symlinked directory"

ln -s "$EXT_DIR/missing.txt" "$FX_REPO/lib/broken.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/broken.txt"
assert_rc 1 "non-git mode rejects broken symlink"

mkfifo "$FX_REPO/lib/pipe.fifo"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/lib/pipe.fifo"
assert_rc 1 "non-git mode rejects FIFO non-regular file"
assert_match "refusing non-regular file" "nongit FIFO msg"
pass "O_NOFOLLOW symlink escape, broken symlink, symlinked ancestor dir, and FIFO rejection (git & non-git)"
}

# 9. Same-repo recursion guard (_NFGLYPH_CI_ACTIVE_REPO) + R2 function scrub, shim, PATH & git-ls-files hardening
run_group_9() {
make_fixture_case "recursion-guard" 1 1 1
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "_NFGLYPH_CI_ACTIVE_REPO=$FX_REPO" --
assert_rc 1 "same-repo recursion guard fails closed"
assert_match "Refusing nested recursive invocation" "recursion guard msg"

# Inherited exported shell functions (BASH_FUNC_*), including shadowed set/read/builtin/exec, must be scrubbed at startup.
local out_fn="$TEST_ROOT/.out-fn-${BASHPID}.log"
LAST_RC=0
env -i \
  "HOME=$FX_HOME" \
  "PATH=$FX_BIN" \
  "LANG=C.UTF-8" \
  "LC_ALL=C.UTF-8" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_NFGLYPH_CI_ACTIVE_REPO=${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}" \
  "$REAL_BASH" -c '
    set() { echo "POISON_FN_SET" >&2; return 0; }
    read() { return 1; }
    builtin() { return 0; }
    exec() { echo "POISON_FN_EXEC" >&2; return 0; }
    python3() { echo "POISON_FN_PYTHON3" >&2; exit 88; }
    gitleaks() { echo "POISON_FN_GITLEAKS" >&2; exit 89; }
    git() { echo "POISON_FN_GIT" >&2; exit 90; }
    export -f set read builtin exec python3 gitleaks git
    builtin exec "$1" -- "$2"
  ' _ "$REAL_BASH" "$CI_LOCAL" < /dev/null > "$out_fn" 2>&1 &
ACTIVE_CHILD_PID=$!
wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
ACTIVE_CHILD_PID=""
LAST_OUT="$(cat -- "$out_fn")"
rm -f -- "$out_fn"
assert_rc 0 "inherited exported shell functions (incl. set/read/builtin/exec) scrubbed at startup"

# Non-executable gitleaks shim and executable FIFO gitleaks must be rejected by resolve_exec.
NONEXEC_BIN="$FX_DIR/nonexec-bin"
make_stub_bin "$NONEXEC_BIN" 0 1
printf '#!/usr/bin/env bash\nexit 0\n' > "$NONEXEC_BIN/gitleaks"
chmod 0644 -- "$NONEXEC_BIN/gitleaks"
run_ci "$FX_HOME" "$NONEXEC_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "non-executable gitleaks shim rejected"
assert_match "gitleaks is required on PATH" "non-exec gitleaks msg"

FIFO_BIN="$FX_DIR/fifo-bin"
make_stub_bin "$FIFO_BIN" 0 1
mkfifo "$FIFO_BIN/gitleaks"
chmod 0755 -- "$FIFO_BIN/gitleaks"
run_ci "$FX_HOME" "$FIFO_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "executable FIFO gitleaks rejected by resolve_exec"
assert_match "gitleaks is required on PATH" "fifo gitleaks msg"

# mise/shims/python3 (including double-slash mise//shims) must be bypassed in favor of real python3,
# and shim-only python3 rejected fail-closed.
MISE_SHIMS="$FX_HOME/.local/share/mise/shims"
mkdir -p -- "$MISE_SHIMS"
printf '#!/usr/bin/env bash\necho "POISON_MISE_PY" >&2\nexit 77\n' > "$MISE_SHIMS/python3"
chmod 0755 -- "$MISE_SHIMS/python3"
run_ci "$FX_HOME" "$FX_HOME/.local/share/mise//shims:$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "mise//shims/python3 bypassed in favor of real python3"

NOPY_BIN="$FX_DIR/nopy-bin"
make_stub_bin "$NOPY_BIN" 1 1
rm -f -- "$NOPY_BIN/python3"
run_ci "$FX_HOME" "$FX_HOME/.local/share/mise//shims:$NOPY_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "mise-only python3 (with //) rejected fail-closed"
assert_match "Required non-shim tool not found on PATH: python3" "mise-only python3 msg"
rm -rf -- "$MISE_SHIMS"

# Relative PATH entries ('.') must be dropped so repo-local binaries never execute.
printf '#!/usr/bin/env bash\necho "POISON_REL_GITLEAKS" >&2\nexit 66\n' > "$FX_REPO/gitleaks"
chmod 0755 -- "$FX_REPO/gitleaks"
local out_rel="$TEST_ROOT/.out-rel-${BASHPID}.log"
LAST_RC=0
(
  cd -- "$FX_REPO" && env -i \
    "HOME=$FX_HOME" \
    "PATH=.:$FX_BIN" \
    "LANG=C.UTF-8" \
    "LC_ALL=C.UTF-8" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_NFGLYPH_CI_ACTIVE_REPO=${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}" \
    "$REAL_BASH" -- "$CI_LOCAL"
) < /dev/null > "$out_rel" 2>&1 &
ACTIVE_CHILD_PID=$!
wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
ACTIVE_CHILD_PID=""
LAST_OUT="$(cat -- "$out_rel")"
rm -f -- "$out_rel" "$FX_REPO/gitleaks"
assert_rc 0 "relative PATH entry '.' dropped before tool execution"

# Failing git ls-files -z in check_no_gitleaks_overrides must fail closed.
BAD_GIT_BIN="$FX_DIR/bad-git-bin"
make_stub_bin "$BAD_GIT_BIN" 1 0
cat > "$BAD_GIT_BIN/git" <<EOF
#!/usr/bin/env bash
if [[ "\${1:-}" == "ls-files" ]]; then
  echo "simulated git ls-files failure" >&2
  exit 128
fi
exec "$REAL_GIT" "\$@"
EOF
chmod 0755 -- "$BAD_GIT_BIN/git"
run_ci "$FX_HOME" "$BAD_GIT_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "failing git ls-files -z fails closed"
assert_match "git ls-files -z failed" "git ls-files fail-closed msg"
pass "same-repo recursion guard, BASH_FUNC scrub, non-exec/mise//shims, relative PATH & git-ls-files hardening"
}

# 10. Adversarial Section 6/6e startup-scrub, Bash 5.3 BASH_XTRACEFD FD-safety, smuggling,
#     archive/Node/Bun/npm/dynamic env scrub, and hoisted bootstrap_path() colon/CR/LF/dot-HOME + relative-PATH tests
run_group_10() {
make_fixture_case "sec6-adversarial" 1 1 1

local sec6_dir="$FX_DIR/sec6"
local probe_cwd="$sec6_dir/probe-cwd"
local hijack_log="$sec6_dir/hijack.log"
local probe_ran="$sec6_dir/child-probe.ran"
local out_file="$sec6_dir/capture.out"
local err_file="$sec6_dir/capture.err"
local colon_dir="$sec6_dir/colon-decoy"
local colon_home="${colon_dir}:tail"
local colon_hits="$sec6_dir/decoy.hits"
local dot_home="$sec6_dir/dot-home"
local dotdot_home="$sec6_dir/dotdot-home"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

mkdir -p -m 700 -- "$probe_cwd" "$colon_dir" "$colon_home/.local/bin" \
  "$dot_home/.local/bin" "$dotdot_home/.local/bin" "$sec6_dir/sub"
# Harmless a1b files so unquoted glob expansion of BASH_FUNC_a*b%% would misfire visibly.
: > "$probe_cwd/a1b"
: > "$FX_REPO/a1b"

# Extra fixture script outside required_sh so scripts/*.sh globbing in check_syntax_and_data
# executes non-vacuously under inherited GLOBIGNORE='*' + SHELLOPTS=noglob.
printf '#!/usr/bin/env bash\nexit 0\n' > "$FX_REPO/scripts/extra-glob-probe.sh"
chmod 0755 -- "$FX_REPO/scripts/extra-glob-probe.sh"

# Hidden script with deliberately invalid Bash syntax to prove BASHOPTS=dotglob was cleared
# before scripts/*.sh globbing runs.
printf '#!/usr/bin/env bash\nif then fi\n' > "$FX_REPO/scripts/.dotglob-poison.sh"
chmod 0644 -- "$FX_REPO/scripts/.dotglob-poison.sh"
if "$REAL_BASH" -n -- "$FX_REPO/scripts/.dotglob-poison.sh" 2>/dev/null; then
  fail "10.0 dotglob poison script unexpectedly passed bash -n"
fi

# Instrument fixture scripts/test-ci-local.sh to assert clean child shell, scrubbed env,
# absolute PATH entries, and zero FD leaks.
cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "\$(compgen -A function || true)" ]]; then
  echo "CHILD_FUNC_LEAK:\$(compgen -A function | tr '\n' ',')" >&2
  exit 1
fi
for opt_ch in a C f k x v; do
  if [[ "\$-" == *"\$opt_ch"* ]]; then
    echo "CHILD_OPT_LEAK:\$opt_ch (\$-)" >&2
    exit 1
  fi
done
if [[ "\$IFS" != \$' \t\n' ]]; then
  echo "CHILD_IFS_LEAK" >&2
  exit 1
fi
for bad_shopt in dotglob nocasematch nocaseglob nullglob failglob inherit_errexit localvar_inherit varredir_close assoc_expand_once array_expand_once; do
  if shopt -q "\$bad_shopt" 2>/dev/null; then
    echo "CHILD_SHOPT_LEAK:\$bad_shopt" >&2
    exit 1
  fi
done
"$REAL_PYTHON3" -I -B - <<'PY'
import fcntl, os, sys
banned = {
    "POSIXLY_CORRECT", "TMOUT", "SHELLOPTS", "BASHOPTS",
    "GLOBIGNORE", "FUNCNEST", "BASH_COMPAT", "BASH_XTRACEFD", "PS4", "EXECIGNORE",
    "TAR_OPTIONS", "UNZIP", "UNZIPOPT", "GZIP", "BZIP", "BZIP2", "XZ_OPT", "XZ_DEFAULTS",
    "SHELLCHECK_OPTS", "UV_THREADPOOL_SIZE",
    "NODE_OPTIONS", "NODE_PATH", "NODE_EXTRA_CA_CERTS", "NODE_TLS_REJECT_UNAUTHORIZED",
    "BUN_CONFIG_REGISTRY", "BUN_INSTALL", "BUN_DO_NOT_TRACK",
    "NPM_CONFIG_USERCONFIG", "npm_config_userconfig", "npm_config_script_shell",
    "NFGLYPH_DATA", "NFGLYPH_POISON",
    "PYTHONSTARTUP", "PYTHONPATH", "GIT_DIR", "GIT_WORK_TREE",
    "GITLEAKS_CONFIG", "GITLEAKS_CONFIG_TOML",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2",
}
bad = [k for k in os.environ if k.startswith("BASH_FUNC_") or k in banned]
if bad:
    sys.stderr.write("CHILD_ENV_LEAK:" + ",".join(sorted(bad)) + "\n")
    sys.exit(1)
path_parts = os.environ.get("PATH", "").split(":")
if any((not p) or (not p.startswith("/")) for p in path_parts):
    sys.stderr.write("CHILD_REL_PATH_LEAK:" + os.environ.get("PATH", "") + "\n")
    sys.exit(1)
for forbidden in ("$colon_dir", "$dot_home/.local/bin", "$dotdot_home/.local/bin"):
    if forbidden in path_parts:
        sys.stderr.write("CHILD_POISON_HOME_PATH_LEAK:" + forbidden + "\n")
        sys.exit(1)
extra_fds = []
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        extra_fds.append(fd)
    except OSError:
        pass
if extra_fds:
    sys.stderr.write("CHILD_FD_LEAK:" + ",".join(map(str, extra_fds)) + "\n")
    sys.exit(1)
PY
: > "$probe_ran"
echo "SEC6_CHILD_PROBE_OK"
EOF
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
git_clean "$FX_REPO" add -A
git_clean "$FX_REPO" commit -q -m "add sec6 child probe and glob probes"

# Clean decoy git repo + allow-all gitleaks config for dirty-repo bypass verification
local clean_decoy="$sec6_dir/clean-decoy"
populate_stub_repo "$clean_decoy"
init_git_fixture "$clean_decoy"
local allow_all_gl="$sec6_dir/allow-all.toml"
cat > "$allow_all_gl" <<'EOF'
title = "sec6-allow-all"
[allowlist]
regexes = [".*"]
paths = [".*"]
EOF
local poison_py="$sec6_dir/poison.py"
printf 'raise SystemExit(98)\n' > "$poison_py"

# Signal-safe, FD-clean adversarial launcher: closes FDs >= 3 via /proc/self/fd,
# attaches FD 0 to /dev/null (or closes FD 0 for *_closed_stdin), chdirs, and
# execve's the target directly so ACTIVE_CHILD_PID IS the target process.
# Usage: run_hostile <mode> <cwd> <out_path> <err_path> [KEY=VAL ...] -- <cmd> [args...]
run_hostile() {
  local mode="$1" cwd="$2" cap_out="$3" cap_err="$4"
  shift 4
  rm -f -- "$hijack_log" "$cap_out" "$cap_err"
  LAST_RC=0
  "$REAL_PYTHON3" -I -B -c '
import os, sys

mode, cwd, hijack_log, printf_bin = sys.argv[1:5]
rest = sys.argv[5:]
if "--" not in rest:
    sys.stderr.write("run_hostile internal error: missing --\n")
    sys.exit(2)
sep = rest.index("--")
extra_kvs = rest[:sep]
cmd = rest[sep + 1 :]

def sh_q(s):
    return "\x27" + s.replace("\x27", "\x27\"\x27\"\x27") + "\x27"

def mk_fn(name):
    qn, ql, qp = sh_q(name), sh_q(hijack_log), sh_q(printf_bin)
    return (
        f"() {{ {qp} \x27HIJACK_%s\\n\x27 {qn} >> {ql}; "
        f"{qp} \x27HIJACK_%s\\n\x27 {qn} >&2; return 0; }}"
    )

all_shadow_names = [
    "set", "unset", "builtin", "command", "compgen", "read", "true", ":",
    "shopt", "export", "exec", "printf", "exit", "wait", "env",
    "readlink", "dirname", "basename", "cat", "find", "type", "mktemp", "rm",
    "git", "python3", "gitleaks", "bun", "bash",
    "-f", "--", "-e", "-v", "a:b", "a*b",
]
hostile_bashopts = (
    "dotglob:nocasematch:nocaseglob:nullglob:failglob:inherit_errexit:"
    "localvar_inherit:varredir_close:assoc_expand_once:array_expand_once"
)

def add_hostile_vars(env):
    env["TMOUT"] = "1"
    env["IFS"] = "a:e:"
    env["GLOBIGNORE"] = "*"
    env["FUNCNEST"] = "2"
    env["BASH_COMPAT"] = "4.2"
    env["BASH_XTRACEFD"] = "2"
    env["PS4"] = "HOSTILE_PS4+"
    env["EXECIGNORE"] = "*"
    env["TAR_OPTIONS"] = "--checkpoint=1 --checkpoint-action=exec=false"
    env["UNZIP"] = "-Z"
    env["UNZIPOPT"] = "-Z"
    env["GZIP"] = "--invalid-hostile-gzip-opt"
    env["BZIP"] = "--invalid-hostile-bzip-opt"
    env["BZIP2"] = "--invalid-hostile-bzip2-opt"
    env["XZ_OPT"] = "--invalid-hostile-xz-opt"
    env["XZ_DEFAULTS"] = "--invalid-hostile-xz-defaults"
    env["SHELLCHECK_OPTS"] = "--invalid-shellcheck-opt"
    env["UV_THREADPOOL_SIZE"] = "999"
    env["NODE_OPTIONS"] = "--require=/nonexistent/evil.js --max-old-space-size=4096"
    env["NODE_PATH"] = "/bad/node_path"
    env["NODE_EXTRA_CA_CERTS"] = "/bad/ca.pem"
    env["NODE_TLS_REJECT_UNAUTHORIZED"] = "0"
    env["BUN_CONFIG_REGISTRY"] = "http://127.0.0.1:1"
    env["BUN_INSTALL"] = "/bad/bun"
    env["BUN_DO_NOT_TRACK"] = "0"
    env["NPM_CONFIG_USERCONFIG"] = "/bad/npmrc"
    env["npm_config_userconfig"] = "/bad/npmrc"
    env["npm_config_script_shell"] = "/bin/false"
    env["NFGLYPH_DATA"] = "/bad/data"
    env["NFGLYPH_POISON"] = "1"
    env["_fleet_ci_fd0"] = "99"
    env["_fleet_ci_fd1"] = "98"
    env["_fleet_ci_fd2"] = "97"

env = {"LANG": "C.UTF-8", "LC_ALL": "C.UTF-8"}
close_stdin = False
if mode in ("full", "full_closed_stdin"):
    for name in all_shadow_names:
        env[f"BASH_FUNC_{name}%%"] = mk_fn(name)
    if mode == "full_closed_stdin":
        env["SHELLOPTS"] = "xtrace:errexit:allexport:noclobber:noglob:keyword"
        close_stdin = True
    else:
        env["SHELLOPTS"] = "xtrace:allexport:noclobber:noglob:keyword"
    env["BASHOPTS"] = hostile_bashopts
    add_hostile_vars(env)
elif mode in ("posix_xtrace", "posix_xtrace_closed_stdin"):
    for name in all_shadow_names:
        env[f"BASH_FUNC_{name}%%"] = mk_fn(name)
    env["SHELLOPTS"] = "xtrace:posix"
    env["BASHOPTS"] = hostile_bashopts
    add_hostile_vars(env)
    if mode == "posix_xtrace_closed_stdin":
        close_stdin = True
elif mode == "smuggle_one":
    env["POSIXLY_CORRECT"] = "1"
    env["BASH_FUNC_my-cmd%%"] = mk_fn("my-cmd")
elif mode == "smuggle_empty":
    env["POSIXLY_CORRECT"] = ""
    env["BASH_FUNC_my-cmd%%"] = mk_fn("my-cmd")
elif mode == "posix_valid":
    env["POSIXLY_CORRECT"] = "1"
    for name in (
        "builtin", "command", "compgen", "read", "true", "shopt", "env",
        "readlink", "dirname", "basename", "cat", "find", "type", "mktemp", "rm",
        "git", "python3", "gitleaks", "bun", "bash",
    ):
        env[f"BASH_FUNC_{name}%%"] = mk_fn(name)
elif mode == "clean":
    pass
else:
    sys.stderr.write(f"run_hostile internal error: unknown mode {mode!r}\n")
    sys.exit(2)

for kv in extra_kvs:
    k, v = kv.split("=", 1)
    env[k] = v

try:
    open_fds = [int(x) for x in os.listdir("/proc/self/fd") if x.isdigit() and int(x) >= 3]
    for fd in open_fds:
        try:
            os.close(fd)
        except OSError:
            pass
except OSError:
    os.closerange(3, 4096)

if close_stdin:
    try:
        os.close(0)
    except OSError:
        pass
else:
    dn = os.open(os.devnull, os.O_RDONLY)
    if dn != 0:
        os.dup2(dn, 0)
        os.close(dn)

os.chdir(cwd)
os.execve(cmd[0], cmd, env)
' "$mode" "$cwd" "$hijack_log" "$REAL_PRINTF" "$@" > "$cap_out" 2> "$cap_err" &
  ACTIVE_CHILD_PID=$!
  wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
  ACTIVE_CHILD_PID=""
}

assert_no_hijack() {
  local label="$1"
  if [[ -s "$hijack_log" ]]; then
    fail "$label: hostile BASH_FUNC_* executed! hijack_log=$(cat -- "$hijack_log")"
  fi
}

# 10.0a Positive control: all hostile shadows load with zero import errors, hijack an
#       unhardened shell (including exec, gitleaks, bun, cat, readlink, env), and
#       hostile SHELLOPTS/BASHOPTS/vars are visibly active.
run_hostile full "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" \
  -- "$REAL_BASH" -c '
    set -e
    unset -f gitleaks
    builtin true
    command true
    compgen -A function
    shopt -q nocasematch
    exec /bin/false
    cat /dev/null
    readlink /tmp
    env
    bun --version
    gitleaks_rc=0
    gitleaks || gitleaks_rc=$?
    '"$REAL_PRINTF"' "GL_RC:%d\nOPTS:%s\nTMOUT:%s\nGLOBIGNORE:%s\nFUNCNEST:%s\nBASH_COMPAT:%s\nBASH_XTRACEFD:%s\nPS4:%s\nEXECIGNORE:%s\nTAR_OPTIONS:%s\nUNZIPOPT:%s\nGZIP:%s\nXZ_OPT:%s\nNODE_OPTIONS:%s\nBUN_CONFIG_REGISTRY:%s\nNPM_CONFIG_USERCONFIG:%s\nnpm_config_script_shell:%s\nNFGLYPH_DATA:%s\n" \
      "$gitleaks_rc" "$-" "$TMOUT" "$GLOBIGNORE" "$FUNCNEST" "$BASH_COMPAT" "$BASH_XTRACEFD" \
      "$PS4" "$EXECIGNORE" "$TAR_OPTIONS" "$UNZIPOPT" "$GZIP" "$XZ_OPT" \
      "$NODE_OPTIONS" "$BUN_CONFIG_REGISTRY" "$NPM_CONFIG_USERCONFIG" "$npm_config_script_shell" "$NFGLYPH_DATA"
    POSIXLY_CORRECT=1
    unset -f -- unset builtin command compgen shopt
    set +o posix +o keyword
    for sh_opt in dotglob nocasematch nocaseglob nullglob failglob inherit_errexit localvar_inherit varredir_close assoc_expand_once array_expand_once; do
      if builtin shopt -q "$sh_opt" 2>/dev/null; then
        '"$REAL_PRINTF"' "SHOPT_%s:on\n" "$sh_opt"
      fi
    done
    '"$REAL_PRINTF"' "FUNCS_START\n"
    builtin compgen -A function
    '"$REAL_PRINTF"' "FUNCS_END\n"
  '
(( LAST_RC == 0 )) || fail "10.0a positive control failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
if grep -Fq "error importing function definition" "$err_file"; then
  fail "10.0a positive control had bash import errors: $(cat -- "$err_file")"
fi
grep -Fq "HOSTILE_PS4+" "$err_file" || fail "10.0a expected HOSTILE_PS4+ xtrace on stderr"
[[ -s "$hijack_log" ]] || fail "10.0a positive control expected hijack_log to be populated"
local expected_hit
for expected_hit in \
  HIJACK_set HIJACK_unset HIJACK_builtin HIJACK_command HIJACK_compgen \
  HIJACK_shopt HIJACK_exec HIJACK_gitleaks HIJACK_bun HIJACK_cat HIJACK_readlink HIJACK_env; do
  grep -Fxq "$expected_hit" "$hijack_log" || fail "10.0a missing $expected_hit in hijack_log"
done
grep -Fq "GL_RC:0" "$out_file" || fail "10.0a expected hijacked gitleaks rc=0"
local kv_check
for kv_check in \
  "TMOUT:1" "GLOBIGNORE:*" "FUNCNEST:2" "BASH_COMPAT:4.2" "BASH_XTRACEFD:2" \
  "PS4:HOSTILE_PS4+" "EXECIGNORE:*" "TAR_OPTIONS:--checkpoint=1 --checkpoint-action=exec=false" \
  "UNZIPOPT:-Z" "GZIP:--invalid-hostile-gzip-opt" "XZ_OPT:--invalid-hostile-xz-opt" \
  "NODE_OPTIONS:--require=/nonexistent/evil.js --max-old-space-size=4096" \
  "BUN_CONFIG_REGISTRY:http://127.0.0.1:1" "NPM_CONFIG_USERCONFIG:/bad/npmrc" \
  "npm_config_script_shell:/bin/false" "NFGLYPH_DATA:/bad/data" \
  "SHOPT_dotglob:on" "SHOPT_nocasematch:on" "SHOPT_nocaseglob:on" "SHOPT_nullglob:on" \
  "SHOPT_failglob:on" "SHOPT_inherit_errexit:on" "SHOPT_localvar_inherit:on" \
  "SHOPT_varredir_close:on" "SHOPT_assoc_expand_once:on" "SHOPT_array_expand_once:on"; do
  grep -Fq "$kv_check" "$out_file" || fail "10.0a missing $kv_check in positive control"
done
local opts_line flag_ch
opts_line="$(grep -m1 '^OPTS:' "$out_file" || true)"
for flag_ch in x a C f k; do
  [[ "$opts_line" == *"$flag_ch"* ]] || fail "10.0a missing shell opt '$flag_ch' in '$opts_line'"
done
local expected_fn
for expected_fn in set read true : export exec -f -- -e -v a:b 'a*b'; do
  grep -Fxq -- "$expected_fn" "$out_file" || fail "10.0a missing imported function '$expected_fn'"
done

# 10.0b Positive control on Bash >= 5.3: bare `builtin unset -v -- BASH_XTRACEFD` closes FD 2 / FD 1
if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "PATH=$FX_BIN" "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "OUT_OK"; echo "ERR_LOST" >&2'
  (( LAST_RC != 0 )) || fail "10.0b expected bare unset BASH_XTRACEFD=2 stderr write to fail on Bash ${BASH_VERSION}"
  grep -Fq "OUT_OK" "$out_file" || fail "10.0b expected OUT_OK on stdout under bare BASH_XTRACEFD=2"
  [[ ! -s "$err_file" ]] || fail "10.0b expected empty stderr after bare unset BASH_XTRACEFD=2"

  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "PATH=$FX_BIN" "BASH_XTRACEFD=1" \
    -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "ERR_OK" >&2; echo "OUT_LOST"'
  (( LAST_RC != 0 )) || fail "10.0b expected bare unset BASH_XTRACEFD=1 stdout write to fail on Bash ${BASH_VERSION}"
  grep -Fq "ERR_OK" "$err_file" || fail "10.0b expected ERR_OK on stderr under bare BASH_XTRACEFD=1"
  [[ ! -s "$out_file" ]] || fail "10.0b expected empty stdout after bare unset BASH_XTRACEFD=1"
fi

# 10.0c Positive control for SHELLOPTS=xtrace:posix (without POSIXLY_CORRECT): proves
#       xtrace AND posix mode are BOTH active simultaneously with dotglob.
run_hostile posix_xtrace "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" \
  -- "$REAL_BASH" -c '
    posix_state="off"
    if [[ -o posix ]]; then posix_state="on"; fi
    dotglob_state="off"
    if builtin shopt -q dotglob 2>/dev/null; then dotglob_state="on"; fi
    '"$REAL_PRINTF"' "POSIX:%s\nDOTGLOB:%s\nOPTS:%s\n" "$posix_state" "$dotglob_state" "$-"
  '
(( LAST_RC == 0 )) || fail "10.0c posix_xtrace positive control failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
if grep -Fq "error importing function definition" "$err_file"; then
  fail "10.0c posix_xtrace had bash import errors: $(cat -- "$err_file")"
fi
grep -Fq "POSIX:on" "$out_file" || fail "10.0c expected POSIX:on under SHELLOPTS=xtrace:posix"
grep -Fq "DOTGLOB:on" "$out_file" || fail "10.0c expected DOTGLOB:on under SHELLOPTS=xtrace:posix"
grep -Eq '^OPTS:.*x' "$out_file" || fail "10.0c expected x in OPTS under SHELLOPTS=xtrace:posix"
grep -Fq "HOSTILE_PS4+" "$err_file" || fail "10.0c expected HOSTILE_PS4+ xtrace on stderr"

# 10.1 Simultaneous BASH_FUNC_* + hostile SHELLOPTS (incl. xtrace:posix & errexit) +
#      hostile BASHOPTS (incl. dotglob) + archive/Node/Bun/npm/dynamic scrub + Bash 5.3
#      BASH_XTRACEFD=2 (with closed stdin 0<&-) & BASH_XTRACEFD=1:
#      BOTH clean-pass AND fail-closed stderr diagnostics.
local case_spec h_mode xfd case_lbl
for case_spec in \
  "full_closed_stdin|2" \
  "full|1" \
  "posix_xtrace_closed_stdin|2" \
  "posix_xtrace|1"; do
  IFS='|' read -r h_mode xfd <<< "$case_spec"
  case_lbl="10.1($h_mode,BASH_XTRACEFD=$xfd)"

  rm -f -- "$probe_ran"
  run_hostile "$h_mode" "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "BASH_XTRACEFD=$xfd" \
    "PYTHONSTARTUP=$poison_py" \
    "PYTHONPATH=$sec6_dir" \
    "GIT_DIR=$clean_decoy/.git" \
    "GIT_WORK_TREE=$clean_decoy" \
    "GITLEAKS_CONFIG=$allow_all_gl" \
    "GITLEAKS_CONFIG_TOML=$allow_all_gl" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "$case_lbl clean-pass failed (rc=$LAST_RC) out=$(cat -- "$out_file") err=$(cat -- "$err_file")"
  assert_no_hijack "$case_lbl clean-pass"
  [[ -f "$probe_ran" ]] || fail "$case_lbl child env/FD probe did not run"
  grep -Fq "SEC6_CHILD_PROBE_OK" "$out_file" || fail "$case_lbl missing SEC6_CHILD_PROBE_OK on stdout"
  grep -Fq "bash -n -- scripts/extra-glob-probe.sh" "$out_file" || fail "$case_lbl GLOBIGNORE/noglob broke scripts/*.sh globbing"
  if grep -Fq ".dotglob-poison.sh" "$out_file" || grep -Fq ".dotglob-poison.sh" "$err_file"; then
    fail "$case_lbl dotglob leaked .dotglob-poison.sh into scripts/*.sh"
  fi
  grep -Fq "ALL STAGES PASSED" "$out_file" || fail "$case_lbl missing ALL STAGES PASSED on stdout"
  grep -Fq "no leaks found" "$err_file" || fail "$case_lbl missing gitleaks stderr output"
  if awk '/=== \[ci-local\]/{seen=1} seen && index($0,"HOSTILE_PS4+"){found=1} END{exit found?0:1}' "$out_file"; then
    fail "$case_lbl HOSTILE_PS4+ xtrace leaked after startup into stdout"
  fi
  if grep -Fq "HOSTILE_PS4+run_stage" "$err_file" || grep -Fq "HOSTILE_PS4+bootstrap_path" "$err_file"; then
    fail "$case_lbl HOSTILE_PS4+ xtrace leaked after startup into stderr"
  fi

  # Fail-closed diagnostic path (--strict --skip-gitleaks) must reach FD 2 (stderr)
  run_hostile "$h_mode" "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
  (( LAST_RC == 1 )) || fail "$case_lbl fail-closed expected rc=1, got $LAST_RC"
  assert_no_hijack "$case_lbl fail-closed"
  grep -Fq "ERROR [ci-local]: Refusing --skip-gitleaks" "$err_file" \
    || fail "$case_lbl lost stderr diagnostic; err=$(cat -- "$err_file") out=$(cat -- "$out_file")"
done

# 10.2 POSIXLY_CORRECT smuggling fail-closed (BOTH '1' and '', with BASH_XTRACEFD=2 and
#      separate stdout/stderr assertions) + valid POSIXLY_CORRECT=1 pass
local smuggle_mode
for smuggle_mode in smuggle_one smuggle_empty; do
  run_hostile "$smuggle_mode" "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "10.2 ($smuggle_mode) expected rc=1, got $LAST_RC"
  assert_no_hijack "10.2 $smuggle_mode"
  grep -Fq "ERROR [ci-local]: refusing residual BASH_FUNC_* environment variable: BASH_FUNC_my-cmd%%" "$err_file" \
    || fail "10.2 ($smuggle_mode) lost env -0 stderr diagnostic; err=$(cat -- "$err_file")"
done

rm -f -- "$probe_ran"
run_hostile posix_valid "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" \
  "PATH=$FX_BIN" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "10.2 posix_valid failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
assert_no_hijack "10.2 posix_valid"
[[ -f "$probe_ran" ]] || fail "10.2 posix_valid child probe did not run"
grep -Fq "ALL STAGES PASSED" "$out_file" || fail "10.2 posix_valid missing ALL STAGES PASSED"

# 10.3 Dirty repo with runtime-assembled synthetic secret under full hostile shadows +
#      allow-all GITLEAKS_CONFIG/GITLEAKS_CONFIG_TOML + clean GIT_DIR/GIT_WORK_TREE decoy
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/lib/sec6_leak.ts"
run_hostile full "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" \
  "PATH=$FX_BIN" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "GIT_DIR=$clean_decoy/.git" \
  "GIT_WORK_TREE=$clean_decoy" \
  "GITLEAKS_CONFIG=$allow_all_gl" \
  "GITLEAKS_CONFIG_TOML=$allow_all_gl" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$FX_REPO/lib/sec6_leak.ts"
(( LAST_RC != 0 )) || fail "10.3 dirty repo under hostile shadows + allow-all GITLEAKS_CONFIG should fail closed"
assert_no_hijack "10.3 dirty hostile"
if ! grep -Fq "leaks found" "$err_file" && ! grep -Fq "leaks found" "$out_file"; then
  fail "10.3 dirty hostile missing gitleaks leaks found; out=$(cat -- "$out_file") err=$(cat -- "$err_file")"
fi

# 10.4 Non-vacuous colon, CR, LF, relative (./..), embedded (/./, /../), and trailing (/.)
#      HOME decoy tests + relative/empty PATH decoy tests proving hoisted bootstrap_path()
#      blocks decoys BEFORE CLI parsing (--help) and on full runs.
install_decoys() {
  local dir="$1" tag="$2"
  mkdir -p -- "$dir"
  local t
  for t in cat python3 git gitleaks bun; do
    cat > "$dir/$t" <<EOF
#!/usr/bin/env bash
"$REAL_PRINTF" 'DECOY_%s_%s\n' "$tag" "$t" >> "$colon_hits"
exit 99
EOF
    chmod 0755 -- "$dir/$t"
  done
}

local cr_home="$sec6_dir/cr-home"$'\r'"x"
local lf_home="$sec6_dir/lf-home"$'\n'"x"
local rel_home_cwd="$sec6_dir/rel-home-cwd"
local rel_path_cwd="$sec6_dir/rel-path-cwd"
mkdir -p -m 700 -- "$rel_home_cwd/child" "$rel_path_cwd/relbin"
install_decoys "$colon_dir" "COLON"
install_decoys "$cr_home/.local/bin" "CR"
install_decoys "$lf_home/.local/bin" "LF"
install_decoys "$dot_home/.local/bin" "DOT"
install_decoys "$dotdot_home/.local/bin" "DOTDOT"
install_decoys "$rel_home_cwd/.local/bin" "RELHOME"
install_decoys "$rel_path_cwd" "RELPATH_CWD"
install_decoys "$rel_path_cwd/relbin" "RELPATH_SUB"
rm -f -- "$colon_hits"

# Colon-HOME: --help (before CLI parsing) AND full run pass with zero decoy hits
run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$colon_home" "PATH=$FX_BIN" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "10.4 colon-HOME --help failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 colon-HOME --help missing usage"
[[ ! -s "$colon_hits" ]] || fail "10.4 colon-HOME --help executed decoy: $(cat -- "$colon_hits")"

rm -f -- "$probe_ran"
run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$colon_home" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "10.4 colon-HOME full run failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
[[ ! -s "$colon_hits" ]] || fail "10.4 colon-HOME full run executed decoy: $(cat -- "$colon_hits")"
[[ -f "$probe_ran" ]] || fail "10.4 colon-HOME child probe did not run"

# CR-HOME & LF-HOME (real dirs with literal \r / \n): --help exits 0 (0 hits); full run fails closed (0 hits)
local nl_label nl_home
for nl_label in CR LF; do
  if [[ "$nl_label" == "CR" ]]; then nl_home="$cr_home"; else nl_home="$lf_home"; fi
  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$nl_home" "PATH=$FX_BIN" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "10.4 ${nl_label}-HOME --help failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
  grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 ${nl_label}-HOME --help missing usage"
  [[ ! -s "$colon_hits" ]] || fail "10.4 ${nl_label}-HOME --help executed decoy: $(cat -- "$colon_hits")"

  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$nl_home" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "10.4 ${nl_label}-HOME full run expected rc=1, got $LAST_RC"
  grep -Fq "refusing newline in HOME" "$err_file" || fail "10.4 ${nl_label}-HOME unexpected err: $(cat -- "$err_file")"
  [[ ! -s "$colon_hits" ]] || fail "10.4 ${nl_label}-HOME full run executed decoy: $(cat -- "$colon_hits")"
done

# Embedded /./ & trailing /. HOME: --help rc=0 (0 hits); full run rc=0 (0 hits, dot-home absent from PATH)
local dot_val
for dot_val in "$sec6_dir/./dot-home" "$dot_home/."; do
  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$dot_val" "PATH=$FX_BIN" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "10.4 dot-HOME ($dot_val) --help failed (rc=$LAST_RC)"
  grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 dot-HOME ($dot_val) --help missing usage"
  [[ ! -s "$colon_hits" ]] || fail "10.4 dot-HOME ($dot_val) --help executed decoy: $(cat -- "$colon_hits")"

  rm -f -- "$probe_ran"
  run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
    "HOME=$dot_val" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "10.4 dot-HOME ($dot_val) full run failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
  [[ ! -s "$colon_hits" ]] || fail "10.4 dot-HOME ($dot_val) full run executed decoy: $(cat -- "$colon_hits")"
  [[ -f "$probe_ran" ]] || fail "10.4 dot-HOME ($dot_val) child probe did not run"
done

# Embedded /../ HOME: --help rc=0 (0 hits); full run rc=1 (refusing '..' component, 0 hits)
run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$sec6_dir/sub/../dotdot-home" "PATH=$FX_BIN" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "10.4 dotdot-HOME --help failed (rc=$LAST_RC)"
grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 dotdot-HOME --help missing usage"
[[ ! -s "$colon_hits" ]] || fail "10.4 dotdot-HOME --help executed decoy: $(cat -- "$colon_hits")"

run_hostile clean "$probe_cwd" "$out_file" "$err_file" \
  "HOME=$sec6_dir/sub/../dotdot-home" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "10.4 dotdot-HOME full run expected rc=1, got $LAST_RC"
grep -Fq "refusing '..' component in HOME" "$err_file" || fail "10.4 dotdot-HOME unexpected err: $(cat -- "$err_file")"
[[ ! -s "$colon_hits" ]] || fail "10.4 dotdot-HOME full run executed decoy: $(cat -- "$colon_hits")"

# Relative HOME=. and HOME=..: --help rc=0 (0 hits); full run rc=1 (must be an absolute path, 0 hits)
local rel_spec rel_h rel_c
for rel_spec in ".|$rel_home_cwd" "..|$rel_home_cwd/child"; do
  IFS='|' read -r rel_h rel_c <<< "$rel_spec"
  run_hostile clean "$rel_c" "$out_file" "$err_file" \
    "HOME=$rel_h" "PATH=$FX_BIN" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "10.4 relative HOME=$rel_h --help failed (rc=$LAST_RC)"
  grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 relative HOME=$rel_h --help missing usage"
  [[ ! -s "$colon_hits" ]] || fail "10.4 relative HOME=$rel_h --help executed decoy: $(cat -- "$colon_hits")"

  run_hostile clean "$rel_c" "$out_file" "$err_file" \
    "HOME=$rel_h" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "10.4 relative HOME=$rel_h full run expected rc=1, got $LAST_RC"
  grep -Fq "HOME must be an absolute path" "$err_file" || fail "10.4 relative HOME=$rel_h unexpected err: $(cat -- "$err_file")"
  [[ ! -s "$colon_hits" ]] || fail "10.4 relative HOME=$rel_h full run executed decoy: $(cat -- "$colon_hits")"
done

# Relative & empty-segment PATH (.:relbin::$FX_BIN:) + empty PATH="" fallback (--help & fail-closed full run)
run_hostile clean "$rel_path_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=.:relbin::$FX_BIN:" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "10.4 relative PATH --help failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 relative PATH --help missing usage"
[[ ! -s "$colon_hits" ]] || fail "10.4 relative PATH --help executed decoy: $(cat -- "$colon_hits")"

rm -f -- "$probe_ran"
run_hostile clean "$rel_path_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=.:relbin::$FX_BIN:" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "10.4 relative PATH full run failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
[[ ! -s "$colon_hits" ]] || fail "10.4 relative PATH full run executed decoy: $(cat -- "$colon_hits")"
[[ -f "$probe_ran" ]] || fail "10.4 relative PATH child probe did not run"

run_hostile clean "$rel_path_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "10.4 empty PATH --help failed (rc=$LAST_RC) err=$(cat -- "$err_file")"
grep -Fq "Usage: scripts/ci-local.sh" "$out_file" || fail "10.4 empty PATH --help missing usage (cat fallback failed)"
[[ ! -s "$colon_hits" ]] || fail "10.4 empty PATH --help executed decoy: $(cat -- "$colon_hits")"

run_hostile clean "$rel_path_cwd" "$out_file" "$err_file" \
  "HOME=$FX_HOME" "PATH=" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "10.4 empty PATH full run expected fail-closed rc=1, got $LAST_RC"
[[ ! -s "$colon_hits" ]] || fail "10.4 empty PATH full run executed CWD decoy: $(cat -- "$colon_hits")"

# 10.5 Fast non-recursive pre-mktemp probes of scripts/test-ci-local.sh's own cdd632c startup scrub
local self_script="$ROOT/scripts/test-ci-local.sh"
run_hostile smuggle_one "$probe_cwd" "$out_file" "$err_file" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" "BASH_XTRACEFD=2" \
  -- "$REAL_BASH" -- "$self_script"
(( LAST_RC == 1 )) || fail "10.5 test-ci-local.sh smuggle probe expected rc=1, got $LAST_RC err=$(cat -- "$err_file")"
assert_no_hijack "10.5 test-ci-local.sh smuggle"
grep -Fq "refusing residual BASH_FUNC_* environment variable: BASH_FUNC_my-cmd%%" "$err_file" \
  || fail "10.5 test-ci-local.sh smuggle lost stderr diagnostic; err=$(cat -- "$err_file")"

run_hostile full_closed_stdin "$probe_cwd" "$out_file" "$err_file" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" "BASH_XTRACEFD=2" "NFGLYPH_CI_TEST_JOBS=invalid" \
  -- "$REAL_BASH" -- "$self_script"
(( LAST_RC == 1 )) || fail "10.5 test-ci-local.sh hostile-startup probe expected rc=1, got $LAST_RC err=$(cat -- "$err_file")"
assert_no_hijack "10.5 test-ci-local.sh hostile-startup"
grep -Fq "NFGLYPH_CI_TEST_JOBS must be a positive integer" "$err_file" \
  || fail "10.5 test-ci-local.sh hostile-startup lost stderr diagnostic; err=$(cat -- "$err_file")"

# 10.6 Verify zero leaked scratch directories inside FX_TMP and all isolated probe HOME/.cache dirs
local scratch_chk
for scratch_chk in \
  "$FX_TMP" "$FX_HOME/.cache" "$colon_home/.cache" "$dot_home/.cache" \
  "$dotdot_home/.cache" "$cr_home/.cache" "$lf_home/.cache" "$rel_home_cwd/.cache"; do
  if [[ -d "$scratch_chk" && -n "$(ls -A "$scratch_chk")" ]]; then
    fail "10.6 leaked scratch entries in $scratch_chk: $(ls -A "$scratch_chk")"
  fi
done
pass "adversarial Section 6/6e startup scrub, Bash 5.3 BASH_XTRACEFD FD-safety, smuggling, archive/Node/Bun/npm scrub, and hoisted bootstrap_path decoys"
}

# Run the 10 disjoint fixture groups with modest bounded concurrency (default 2
# workers to stay OOM-safe on 4-core / 5.7 GiB hosts) and deterministic output.
# Each worker executes directly under `set -euo pipefail`, forwards signals to
# its active child process, and writes a `.ok` sentinel ONLY after full completion.
GROUP_ORDER=(10 6 8 5 4 2 7 3 1 9)
GROUP_PRINT_ORDER=(1 2 3 4 5 6 7 8 9 10)
declare -A GROUP_PID=()
declare -A PID_RC=()

reap_one() {
  local done_pid="" rc=0
  wait -n -p done_pid || rc=$?
  if [[ -n "$done_pid" ]]; then
    PID_RC[$done_pid]="$rc"
    unset "ALIVE_WORKERS[$done_pid]"
  fi
}

worker_on_signal() {
  local sig_rc="$1"
  trap '' INT TERM HUP
  set +e
  if [[ -n "${ACTIVE_CHILD_PID:-}" ]]; then
    kill -TERM "$ACTIVE_CHILD_PID" 2>/dev/null || true
    wait "$ACTIVE_CHILD_PID" 2>/dev/null || true
  fi
  rm -f -- "$TEST_ROOT/.out-${BASHPID}.log" "$TEST_ROOT/.out-fn-${BASHPID}.log" "$TEST_ROOT/.out-rel-${BASHPID}.log" 2>/dev/null || true
  exit "$sig_rc"
}

running=0
for g in "${GROUP_ORDER[@]}"; do
  while (( running >= MAX_JOBS )); do
    reap_one
    running=$((running - 1))
  done
  (
    trap - EXIT
    trap 'worker_on_signal 130' INT
    trap 'worker_on_signal 143' TERM
    trap 'worker_on_signal 129' HUP
    ALIVE_WORKERS=()
    ACTIVE_CHILD_PID=""
    "run_group_${g}"
    : > "$TEST_ROOT/group_${g}.ok"
  ) > "$TEST_ROOT/group_${g}.out" 2>&1 &
  pid=$!
  GROUP_PID[$g]="$pid"
  ALIVE_WORKERS[$pid]=1
  running=$((running + 1))
done
while (( running > 0 )); do
  reap_one
  running=$((running - 1))
done

failed=0
for g in "${GROUP_PRINT_ORDER[@]}"; do
  pid="${GROUP_PID[$g]}"
  rc="${PID_RC[$pid]:-1}"
  if (( rc == 0 )) && [[ -f "$TEST_ROOT/group_${g}.ok" ]]; then
    cat -- "$TEST_ROOT/group_${g}.out"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    [[ -f "$TEST_ROOT/group_${g}.out" ]] && cat -- "$TEST_ROOT/group_${g}.out" >&2
    printf 'FAIL: group %s exited %d (ok_sentinel=%s)\n' "$g" "$rc" "$([[ -f "$TEST_ROOT/group_${g}.ok" ]] && echo yes || echo no)" >&2
    failed=1
  fi
done

(( failed == 0 )) || exit 1
printf '\nALL %d NFGLYPH CI-LOCAL REGRESSION GROUPS PASSED\n' "$PASS_COUNT"
