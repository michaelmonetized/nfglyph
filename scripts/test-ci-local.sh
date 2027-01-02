#!/usr/bin/env bash
# Offline R2 regression test suite for nfglyph scripts/ci-local.sh.
# Runs completely isolated on synthetic temp fixtures with stubbed bun and
# real bash/python3/git/gitleaks; never mutates the repository or host HOME.
POSIXLY_CORRECT=1
unset -f -- unset builtin command compgen read set true : shopt export exec break 2>/dev/null || :
set +o posix +o errexit +o nounset +o pipefail +o allexport +o noclobber +o noglob +o keyword +o xtrace +o verbose +o monitor +o errtrace +o functrace +o physical +o histexpand
builtin export -n -- SHELLOPTS BASHOPTS 2>/dev/null || builtin true
builtin unset -v -- POSIXLY_CORRECT TMOUT BASH_COMPAT PS4 GLOBIGNORE FUNCNEST EXECIGNORE _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2 _fleet_ci_fd2_closed _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin
builtin shopt -u inherit_errexit nocasematch nocaseglob nullglob failglob dotglob extglob globstar localvar_inherit localvar_unset lastpipe xpg_echo expand_aliases execfail extdebug cdable_vars assoc_expand_once array_expand_once varredir_close bash_source_fullpath compat31 compat32 compat40 compat41 compat42 compat43 compat44 2>/dev/null || builtin true
_fleet_ci_fd2_closed=0
if ! { builtin true 9>&2; }; then
  _fleet_ci_fd2_closed=1
elif [[ -r /proc/self/fdinfo/2 ]]; then
  while IFS=$' \t' builtin read -r _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin; do
    if [[ "$_fleet_ci_fn" == "flags:" ]]; then
      case "$_fleet_ci_env" in
        ''|*[!0-7]*) ;;
        *) if (( (8#"$_fleet_ci_env" & 3) == 0 )); then _fleet_ci_fd2_closed=1; fi ;;
      esac
      builtin break
    fi
  done < /proc/self/fdinfo/2
  builtin unset -v -- _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin
fi
if [[ -n "${BASH_XTRACEFD+x}" ]]; then
  _fleet_ci_fd0="" _fleet_ci_fd1="" _fleet_ci_fd2=""
  if { builtin true 9<&0; } 2>/dev/null; then exec {_fleet_ci_fd0}<&0; fi
  if { builtin true 9>&1; } 2>/dev/null; then exec {_fleet_ci_fd1}>&1; fi
  if (( _fleet_ci_fd2_closed == 0 )) && { builtin true 9>&2; }; then exec {_fleet_ci_fd2}>&2; fi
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
builtin wait "$!" 2>/dev/null || builtin true
builtin unset -v -- _fleet_ci_fn
builtin export -n -- IFS 2>/dev/null || builtin true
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
    builtin printf 'ERROR [test-ci-local]: required env binary not found for residual BASH_FUNC_* check\n' >&2 || builtin true
    builtin exit 1
  fi
fi
while IFS= builtin read -r -d '' _fleet_ci_env || [[ -n "$_fleet_ci_env" ]]; do
  if [[ "${_fleet_ci_env%%=*}" == BASH_FUNC_* ]]; then
    builtin printf 'ERROR [test-ci-local]: refusing residual BASH_FUNC_* environment variable: %s\n' "${_fleet_ci_env%%=*}" >&2 || builtin true
    builtin exit 1
  fi
done < <("$_fleet_ci_env_bin" -0)
builtin wait "$!"
if (( _fleet_ci_fd2_closed == 1 )); then
  exec 2>&-
fi
builtin unset -v -- _fleet_ci_env _fleet_ci_env_bin _fleet_ci_fn _fleet_ci_fd2_closed

# Capture optional worker count before scrubbing ambient NFGLYPH_* overrides.
# Unset first so a caller-exported _REQ_TEST_JOBS loses its export attribute.
builtin unset -v -- _REQ_TEST_JOBS
_REQ_TEST_JOBS="${NFGLYPH_CI_TEST_JOBS:-}"

builtin unset -v -- CDPATH BASH_ENV ENV GLOBIGNORE FUNCNEST EXECIGNORE BASH_COMPAT \
  TAR_OPTIONS UNZIP UNZIPOPT GZIP BZIP BZIP2 XZ_OPT XZ_DEFAULTS \
  SHELLCHECK_OPTS UV_THREADPOOL_SIZE \
  TMP TEMP TEST_ROOT ACTIVE_CHILD_PID CLEANUP_DONE \
  _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin \
  _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2 _fleet_ci_fd2_closed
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
  printf 'FAIL: missing or symlinked test script: %s\n' "$SCRIPT_SOURCE" >&2 || true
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
    find "$d" -type d ! -perm -u+rwx -exec chmod u+rwx -- {} + 2>/dev/null || true
    rm -rf -- "$d"
  fi
}

cleanup() {
  local rc=$?
  trap '' INT TERM HUP
  set +e
  if (( CLEANUP_DONE == 1 )); then
    return "$rc"
  fi
  CLEANUP_DONE=1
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
  printf 'FAIL: %s\n' "$1" >&2 || true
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
  local rest="${PATH:-}" d d_norm cand resolved home_clean="${HOME:-}"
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
  while [[ "$home_clean" == *"//"* ]]; do
    home_clean="${home_clean//\/\//\/}"
  done
  while [[ "$home_clean" != "/" && "$home_clean" == */ ]]; do
    home_clean="${home_clean%/}"
  done
  if [[ -n "$home_clean" \
    && "$home_clean" == /* \
    && "$home_clean" != "/" \
    && "$home_clean" != *:* \
    && "$home_clean" != *$'\n'* \
    && "$home_clean" != *$'\r'* \
    && "${home_clean}/" != *"/./"* \
    && "${home_clean}/" != *"/../"* \
    && ! -L "$home_clean" \
    && -d "$home_clean" ]]; then
    dirs+=("$home_clean/.local/bin")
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
      */mise/shims|*/.asdf/shims|*/asdf/shims|*/.vite-plus/bin) continue ;;
    esac
    cand="$d_norm/$name"
    [[ -f "$cand" && -x "$cand" ]] || continue
    resolved="$(readlink -f -- "$cand" 2>/dev/null || true)"
    [[ -n "$resolved" && -f "$resolved" && -x "$resolved" ]] || continue
    case "$resolved" in
      */mise/shims/*|*/.asdf/shims/*|*/asdf/shims/*|*/.vite-plus/bin/*) continue ;;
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
REAL_CAT="$(resolve_bin cat)"
REAL_RM="$(resolve_bin rm)"
REAL_SLEEP="$(resolve_bin sleep)"
REAL_MKFIFO="$(resolve_bin mkfifo)"
REAL_MKTEMP="$(resolve_bin mktemp)"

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

BEFORE_TMP_NF="$TEST_ROOT/.before-tmp-nfglyph.list"
AFTER_TMP_NF="$TEST_ROOT/.after-tmp-nfglyph.list"
find /tmp -maxdepth 1 -name 'nfglyph*' 2>/dev/null | LC_ALL=C sort > "$BEFORE_TMP_NF"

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

  {
    printf '#!%s\n' "$REAL_BASH"
    cat <<'EOF'
set -euo pipefail
case "${1:-}" in
  --version) echo "1.3.0-stub" ;;
  *) exit 0 ;;
esac
EOF
  } > "$bin_dir/bun"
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
  tr cat uname sort tail head ls stat wc readlink sleep mkfifo; do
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

# Timeout-guarded adversarial launcher with exact close_fd (none|0|1|2) and signal-safe
# process-group teardown (returns 124 on timeout, never leaves orphaned sessions).
# Usage: run_adv_impl <mode> <close_fd> <timeout_s> <cwd> <hijack_log> <cap_out> <cap_err> [KEY=VAL ...] -- <cmd> [args...]
run_adv_impl() {
  local mode="$1" close_fd="$2" timeout_s="$3" cwd="$4" hlog="$5" cap_out="$6" cap_err="$7"
  shift 7
  rm -f -- "$hlog" "$cap_out" "$cap_err"
  LAST_RC=0
  "$REAL_PYTHON3" -I -B -c '
import os, signal, subprocess, sys

mode, close_fd, timeout_s_raw, cwd, hijack_log, printf_bin, out_path, err_path = sys.argv[1:9]
timeout_s = float(timeout_s_raw)
rest = sys.argv[9:]
if "--" not in rest:
    sys.stderr.write("run_adv_impl internal error: missing --\n")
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

env = {"LANG": "C.UTF-8", "LC_ALL": "C.UTF-8"}
fds_to_close = []
if close_fd in ("0", "1", "2"):
    fds_to_close.append(int(close_fd))
elif close_fd != "none":
    sys.stderr.write(f"run_adv_impl internal error: bad close_fd={close_fd!r}\n")
    sys.exit(2)

if mode in ("full", "full_closed_stdin"):
    shadow_names = [
        "set", "unset", "builtin", "command", "compgen", "read", "true", ":",
        "shopt", "export", "exec", "break", "printf", "exit", "wait", "env",
        "readlink", "dirname", "basename", "cat", "find", "type", "mktemp", "rm",
        "git", "python3", "gitleaks", "bun", "bash",
        "-f", "--", "-e", "-v", "a:b", "a*b",
    ]
    for name in shadow_names:
        env[f"BASH_FUNC_{name}%%"] = mk_fn(name)
    if mode == "full_closed_stdin":
        env["SHELLOPTS"] = "errexit:allexport:noclobber:noglob:keyword"
        if 0 not in fds_to_close:
            fds_to_close.append(0)
    else:
        env["SHELLOPTS"] = "allexport:noclobber:noglob:keyword"
    env["BASHOPTS"] = "nocasematch:localvar_inherit:cdable_vars:varredir_close:bash_source_fullpath:assoc_expand_once:array_expand_once"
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
elif mode == "smuggle_one":
    env["POSIXLY_CORRECT"] = "1"
    env["BASH_FUNC_my-cmd%%"] = mk_fn("my-cmd")
elif mode == "clean":
    pass
else:
    sys.stderr.write(f"run_adv_impl internal error: unknown mode {mode!r}\n")
    sys.exit(2)

for kv in extra_kvs:
    k, v = kv.split("=", 1)
    env[k] = v

proc = None
def _on_sig(signum, _frame):
    raise SystemExit(128 + signum)

for _sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_sig, _on_sig)

def _preexec():
    for fd in fds_to_close:
        try:
            os.close(fd)
        except OSError:
            pass

preexec_cb = _preexec if fds_to_close else None

try:
    with open(out_path, "wb") as fout, open(err_path, "wb") as ferr:
        proc = subprocess.Popen(
            cmd,
            cwd=cwd,
            env=env,
            stdin=subprocess.DEVNULL,
            stdout=fout,
            stderr=ferr,
            close_fds=True,
            start_new_session=True,
            preexec_fn=preexec_cb,
        )
        try:
            rc = proc.wait(timeout=timeout_s)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                pass
            rc = 124
        proc = None
    sys.exit(rc if rc >= 0 else 128 + (-rc))
finally:
    if proc is not None and proc.poll() is None:
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                pass
' "$mode" "$close_fd" "$timeout_s" "$cwd" "$hlog" "$REAL_PRINTF" "$cap_out" "$cap_err" "$@" < /dev/null &
  ACTIVE_CHILD_PID=$!
  wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
  ACTIVE_CHILD_PID=""
}

run_adv() {
  local close_fd="$1" timeout_s="$2" cwd="$3" cap_out="$4" cap_err="$5"
  shift 5
  run_adv_impl clean "$close_fd" "$timeout_s" "$cwd" "$TEST_ROOT/.no-hijack-${BASHPID}.log" "$cap_out" "$cap_err" "$@"
}

# Timeout-guarded broken-pipe stderr launcher (SIGPIPE=SIG_IGN, read-end of stderr
# pipe closed before exec -> EPIPE on any stderr write; process-group killpg teardown).
run_adv_epipe() {
  local timeout_s="$1" cwd="$2" cap_out="$3"
  shift 3
  rm -f -- "$cap_out"
  LAST_RC=0
  "$REAL_PYTHON3" -I -B -c '
import os, signal, subprocess, sys

timeout_s, cwd, out_f = float(sys.argv[1]), sys.argv[2], sys.argv[3]
rest = sys.argv[4:]
if "--" not in rest:
    sys.stderr.write("run_adv_epipe internal error: missing --\n")
    sys.exit(2)
sep = rest.index("--")
env = {"LANG": "C.UTF-8", "LC_ALL": "C.UTF-8"}
for kv in rest[:sep]:
    k, v = kv.split("=", 1)
    env[k] = v
cmd = rest[sep + 1 :]

proc = None
def _on_sig(signum, _frame):
    raise SystemExit(128 + signum)

for _sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_sig, _on_sig)

def _preexec():
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)

r_fd, w_fd = os.pipe()
os.close(r_fd)
try:
    with open(out_f, "wb") as fout:
        proc = subprocess.Popen(
            cmd,
            cwd=cwd,
            env=env,
            stdin=subprocess.DEVNULL,
            stdout=fout,
            stderr=w_fd,
            close_fds=True,
            start_new_session=True,
            preexec_fn=_preexec,
        )
        os.close(w_fd)
        w_fd = -1
        try:
            rc = proc.wait(timeout=timeout_s)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                pass
            rc = 124
        proc = None
    sys.exit(128 - rc if rc < 0 else rc)
finally:
    if w_fd >= 0:
        try:
            os.close(w_fd)
        except OSError:
            pass
    if proc is not None and proc.poll() is None:
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                pass
' "$timeout_s" "$cwd" "$cap_out" "$@" < /dev/null &
  ACTIVE_CHILD_PID=$!
  wait "$ACTIVE_CHILD_PID" || LAST_RC=$?
  ACTIVE_CHILD_PID=""
}

make_decoy_dir() {
  local dir="$1" hits_file="$2" tag="$3"
  shift 3
  mkdir -p -m 700 -- "$dir"
  local t=""
  for t in "$@"; do
    cat > "$dir/$t" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'DECOY_%s_%s\n' "${tag}" "${t}" >> "${hits_file}"
exit 99
EOF
    chmod 0755 -- "$dir/$t"
  done
}

make_bin_without() {
  local src_bin="$1" dst_bin="$2" drop="$3"
  rm -rf -- "$dst_bin"
  mkdir -p -m 700 -- "$dst_bin"
  cp -a -- "$src_bin"/. "$dst_bin/"
  chmod 0700 -- "$dst_bin"
  rm -f -- "$dst_bin/$drop"
}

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
    printf -- '--- output (%s) ---\n%s\n---\n' "$label" "$LAST_OUT" >&2 || true
    fail "$label: expected exit code $expected, got $LAST_RC"
  fi
}

assert_match() {
  local pattern="$1"
  local label="$2"
  if ! grep -Eq -- "$pattern" <<< "$LAST_OUT"; then
    printf -- '--- output (%s) ---\n%s\n---\n' "$label" "$LAST_OUT" >&2 || true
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
    "IFS", "POSIXLY_CORRECT", "TMOUT", "SHELLOPTS", "BASHOPTS",
    "GLOBIGNORE", "FUNCNEST", "BASH_COMPAT", "BASH_XTRACEFD", "PS4", "EXECIGNORE",
    "TAR_OPTIONS", "UNZIP", "UNZIPOPT", "GZIP", "BZIP", "BZIP2", "XZ_OPT", "XZ_DEFAULTS",
    "SHELLCHECK_OPTS", "UV_THREADPOOL_SIZE",
    "NODE_OPTIONS", "NODE_PATH", "NODE_EXTRA_CA_CERTS", "NODE_TLS_REJECT_UNAUTHORIZED",
    "BUN_CONFIG_REGISTRY", "BUN_INSTALL", "BUN_DO_NOT_TRACK",
    "NPM_CONFIG_USERCONFIG", "npm_config_userconfig", "npm_config_script_shell",
    "NFGLYPH_DATA", "NFGLYPH_POISON",
    "PYTHONSTARTUP", "PYTHONPATH", "GIT_DIR", "GIT_WORK_TREE",
    "GITLEAKS_CONFIG", "GITLEAKS_CONFIG_TOML",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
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
    "shopt", "export", "exec", "break", "printf", "exit", "wait", "env",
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
    for _b in 1 2; do break; done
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
  HIJACK_shopt HIJACK_exec HIJACK_break HIJACK_gitleaks HIJACK_bun HIJACK_cat HIJACK_readlink HIJACK_env; do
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
for expected_fn in set read true : export exec break -f -- -e -v a:b 'a*b'; do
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

# Embedded /./ & trailing /. HOME: --help rc=0 (0 hits); full run fails closed (lstat('/sym/.') closure, 0 hits)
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
  (( LAST_RC == 1 )) || fail "10.4 dot-HOME ($dot_val) full run expected rc=1, got $LAST_RC"
  grep -Fq "refusing '.' component in HOME" "$err_file" \
    || fail "10.4 dot-HOME ($dot_val) unexpected err: $(cat -- "$err_file")"
  [[ ! -s "$colon_hits" ]] || fail "10.4 dot-HOME ($dot_val) full run executed decoy: $(cat -- "$colon_hits")"
  [[ ! -e "$probe_ran" ]] || fail "10.4 dot-HOME ($dot_val) child probe should not have run"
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

# 11. Structural fleet-ci 629c5c2 startup/cleanup invariants, pre-FD-save varredir_close &
#     bash_source_fullpath, EXECIGNORE scrub, and 2>&- / 1>&- + BASH_XTRACEFD=1|2 FD safety
run_group_11() {
make_fixture_case "sec11-preset-fd" 1 1 1

local out_f="$FX_DIR/g11.out"
local err_f="$FX_DIR/g11.err"
local hlog="$FX_DIR/g11.hijack"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

# 11.0 Static structural invariant audit on scripts/ci-local.sh and scripts/test-ci-local.sh
"$REAL_PYTHON3" -I -B - "$CI_LOCAL" "$ROOT/scripts/test-ci-local.sh" <<'PY' \
  || fail "11.0 structural startup/cleanup invariant audit failed"
import re
import sys

def check_common(path, label, is_ci_local):
    txt = open(path, encoding="utf-8").read()
    m_unset = re.search(r"^unset -f -- ([^\n]+)$", txt, re.M)
    assert m_unset, f"{label} missing pre-set unset -f line"
    unset_tokens = m_unset.group(1).split()
    for tok in (":", "exec", "break", "unset", "builtin", "shopt", "set", "export", "compgen", "read", "true", "command"):
        assert tok in unset_tokens, f"{label} unset -f missing {tok!r}"

    m_set = re.search(r"^set \+o posix [^\n]+$", txt, re.M)
    assert m_set, f"{label} missing pre-set set +o posix line"
    for flag in ("+o errexit", "+o nounset", "+o pipefail"):
        assert flag in m_set.group(0), f"{label} pre-set set line missing {flag}"

    m_pre_unset_v = re.search(r"^builtin unset -v -- POSIXLY_CORRECT[^\n]+$", txt, re.M)
    assert m_pre_unset_v, f"{label} missing pre-set builtin unset -v line"
    pre_vars = m_pre_unset_v.group(0).split()
    for var in (
        "GLOBIGNORE", "FUNCNEST", "EXECIGNORE",
        "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
        "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    ):
        assert var in pre_vars, f"{label} pre-set unset -v missing {var}"

    shopt_idx = txt.find("builtin shopt -u ")
    fd2_idx = txt.find("_fleet_ci_fd2_closed=0")
    xtrace_idx = txt.find('if [[ -n "${BASH_XTRACEFD+x}" ]]')
    assert 0 <= shopt_idx < fd2_idx < xtrace_idx, (
        f"{label} must order shopt -u < _fleet_ci_fd2_closed=0 < BASH_XTRACEFD"
    )
    shopt_line = txt[shopt_idx : txt.find("\n", shopt_idx)]
    for opt in (
        "inherit_errexit", "nocasematch", "localvar_inherit", "cdable_vars",
        "assoc_expand_once", "array_expand_once", "varredir_close", "bash_source_fullpath",
        "compat31", "compat32", "compat40", "compat41", "compat42", "compat43", "compat44",
    ):
        assert opt in shopt_line, f"{label} pre-FD-save shopt -u missing {opt}"

    fd2_slice = txt[fd2_idx:xtrace_idx]
    assert "/proc/self/fdinfo/2" in fd2_slice, f"{label} missing /proc/self/fdinfo/2 O_RDONLY FD-2 detection"
    assert "builtin break" in fd2_slice, f"{label} fdinfo/2 loop missing builtin break"
    assert not re.search(r"^\s*break\b", fd2_slice, re.M), f"{label} fdinfo/2 loop has unguarded bare break"
    assert "builtin unset -v -- _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin" in fd2_slice, (
        f"{label} fdinfo/2 block missing scratch var cleanup"
    )

    xtrace_end = txt.find("while IFS= builtin read -r _fleet_ci_fn", xtrace_idx)
    assert xtrace_end > xtrace_idx, f"{label} missing compgen loop after BASH_XTRACEFD"
    xtrace_slice = txt[xtrace_idx:xtrace_end]
    assert "(( _fleet_ci_fd2_closed == 0 )) && { builtin true 9>&2; }" in xtrace_slice, (
        f"{label} BASH_XTRACEFD FD-2 save not gated on _fleet_ci_fd2_closed == 0"
    )

    exp_ifs_idx = txt.find("builtin export -n -- IFS 2>/dev/null || builtin true")
    reset_ifs_idx = txt.find("IFS=$' \\t\\n'")
    assert 0 <= exp_ifs_idx < reset_ifs_idx, f"{label} missing builtin export -n -- IFS before IFS reset"

    assert "exec 2>&-" in txt, f"{label} missing closed FD 2 procsub teardown guard"

    compgen_idx = txt.find("builtin compgen -A function")
    env_done_idx = txt.find('done < <("$_fleet_ci_env_bin" -0)')
    exec_fd2_idx = txt.find("exec 2>&-", env_done_idx)
    assert compgen_idx >= 0 and env_done_idx >= 0 and exec_fd2_idx > env_done_idx, (
        f"{label} missing compgen, hardened env -0 loop, or post-env exec 2>&-"
    )
    assert 'builtin wait "$!"' in txt[compgen_idx : compgen_idx + 250], f"{label} missing builtin wait after compgen"
    env_wait_lines = txt[env_done_idx : env_done_idx + 120].splitlines()
    assert len(env_wait_lines) >= 2 and env_wait_lines[1].strip() == 'builtin wait "$!"', (
        f"{label} env -0 wait must be fail-closed builtin wait \"$!\", got {env_wait_lines[:3]!r}"
    )
    for snippet in (
        '[[ -f /usr/bin/env && -x /usr/bin/env ]]',
        '[[ -f /bin/env && -x /bin/env ]]',
        'builtin type -P -- env',
        '"$_fleet_ci_env_bin" != /*',
    ):
        assert snippet in txt[:env_done_idx], f"{label} missing hardened env snippet: {snippet}"

    cl_idx = txt.find("cleanup() {")
    os_idx = txt.find("on_signal() {")
    assert cl_idx >= 0 and os_idx >= 0, f"{label} missing cleanup() or on_signal()"
    cl_body = txt[cl_idx : cl_idx + 350]
    rc_idx = cl_body.find("local rc=$?")
    t_idx = cl_body.find("trap '' INT TERM HUP")
    se_idx = cl_body.find("set +e")
    d_idx = cl_body.find("CLEANUP_DONE=1")
    assert min(rc_idx, t_idx, se_idx, d_idx) >= 0 and rc_idx < t_idx < d_idx and se_idx < d_idx, (
        f"{label} cleanup() must mask signals + set +e strictly before CLEANUP_DONE=1"
    )
    os_body = txt[os_idx : os_idx + 200]
    assert "trap '' INT TERM HUP" in os_body and "trap - INT" not in os_body, (
        f"{label} on_signal() must use trap '' INT TERM HUP (never trap - INT)"
    )

    # Post-startup static builtin unset -v -- CDPATH block parity (both ci-local.sh and test-ci-local.sh).
    post_head = txt[exec_fd2_idx : txt.find("export PYTHONDONTWRITEBYTECODE=1")]
    m_post_static = re.search(r"^builtin unset -v -- CDPATH(?:[^\n]*\\\n)*[^\n]*$", post_head, re.M)
    assert m_post_static, f"{label} missing post-startup static builtin unset -v -- CDPATH block"
    for cvar in (
        "TMP", "TEMP",
        "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
        "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    ):
        assert re.search(rf"\b{re.escape(cvar)}\b", m_post_static.group(0)), (
            f"{label} post-startup static unset -v missing {cvar}"
        )
    if not is_ci_local:
        for pvar in ("TMPDIR", "_NFGLYPH_CI_ACTIVE_REPO"):
            assert not re.search(rf"\b{re.escape(pvar)}\b", m_post_static.group(0)), (
                f"{label} post-startup static unset -v must NOT unset {pvar}"
            )
        for env_diag in (
            "ERROR [test-ci-local]: required env binary not found for residual BASH_FUNC_* check",
            "ERROR [test-ci-local]: refusing residual BASH_FUNC_* environment variable:",
        ):
            m_ed = re.search(re.escape(env_diag) + r"[^\n]*", txt[:exec_fd2_idx])
            assert m_ed and ">&2 || builtin true" in m_ed.group(0), (
                f"{label} unguarded startup diagnostic: {env_diag}"
            )

    if is_ci_local:
        assert "trap - INT" not in txt, f"{label} must never contain trap - INT"
        assert "<<<" not in txt, f"{label} should contain zero <<< here-strings"
        post_startup = txt[exec_fd2_idx:]
        assert not re.search(r"<\s*<\(|>\s*>\(", post_startup), (
            f"{label} must contain zero post-startup process substitutions"
        )
        assert len(re.findall(r"<\s*<\(", txt[:exec_fd2_idx])) == 2, (
            f"{label} expected exactly 2 startup procsubs before exec 2>&-"
        )
        for ivar in (
            "SCRIPT_FILE", "INVOKED_FILE", "SCRIPT_DIR", "INVOKED_DIR",
            "SCRIPT_REPO_PARENT", "SCRIPT_REPO_DIR", "_active_norm",
            "_mk_dir", "_mk_rc", "_mk_canon", "_py_rc",
            "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
        ):
            assert re.search(rf"\b{re.escape(ivar)}\b", m_post_static.group(0)), (
                f"{label} post-startup static unset -v missing {ivar}"
            )
        assert 'INVOKED_SCRIPT="${0:-}"' in txt and 'validate_regular_file_py' in txt, (
            f"{label} missing validate_regular_file_py / INVOKED_SCRIPT guard"
        )
        assert '[[ "$INVOKED_DIR" == "$SCRIPT_DIR" && "$INVOKED_FILE" == "$SCRIPT_FILE" ]]' in txt, (
            f"{label} missing INVOKED_DIR + INVOKED_FILE equality check"
        )
        py_blocks = re.findall(r"<<'PY'[^\n]*\n(.*?)\nPY(?=\n|\Z)", txt, re.S)
        inv_count = len(re.findall(r'"\$PYTHON3_BIN"\s+-I\s+-B\b', txt))
        assert len(py_blocks) == 3 and len(py_blocks) == inv_count, (
            f"{label} expected 3 inline Python heredocs matching invocations, got blocks={len(py_blocks)} inv={inv_count}"
        )
        assert not re.search(r'"\$PYTHON3_BIN"\s+-I\s+-B\s+-c\b', txt), (
            f"{label} unexpected -I -B -c inline Python invocation"
        )
        assert "sys.stderr" not in txt, f"{label} must contain zero sys.stderr references"
        for idx, blk in enumerate(py_blocks, 1):
            assert "os.write(2, view)" in blk, f"{label} Python block {idx} missing direct os.write(2, view)"
            assert "sys.stderr" not in blk, f"{label} Python block {idx} must not reference sys.stderr"
            assert "SystemExit(" not in blk, f"{label} Python block {idx} must not raise string SystemExit"
            assert not re.search(r"sys\.exit\s*\(\s*f?['\"]", blk), (
                f"{label} Python block {idx} must not call string sys.exit"
            )
            hook_pos = blk.find("warnings.showwarning = _showwarning")
            assert hook_pos >= 0, f"{label} Python block {idx} missing warnings.showwarning = _showwarning"
            assert "sys.argv" not in blk[:hook_pos], (
                f"{label} Python block {idx} accesses sys.argv before warnings.showwarning hook"
            )
        assert 'heavy_nested_dirs = {".git", "node_modules"}' in txt, (
            f"{label} copy_for_scan_batch must preserve heavy_nested_dirs = {{'.git', 'node_modules'}}"
        )
        assert txt.count('"$REPO_DIR" == "$_mk_dir/"*') == 2, (
            f"{label} expected exactly 2 _mk_dir bidirectional repo-overlap checks"
        )
        assert '"${_mk_dir#"$cache_canon/"}" == */*' in txt and '"${_mk_dir#"$BASE_TMPDIR/"}" == */*' in txt, (
            f"{label} missing direct-child _mk_dir checks on both mktemp -d sites"
        )
        assert txt.count('[[ "$copied" =~ ^[0-9]+$ ]]') == 2, (
            f"{label} expected exactly 2 copied-count integer regex guards"
        )
        assert len(re.findall(r'\|\| die "find failed while enumerating|\|\| die "find failed while checking', txt)) == 3, (
            f"{label} expected 3 find ... || die guards"
        )
        txt_lines = txt.splitlines()
        git_sites = [i for i, l in enumerate(txt_lines) if 'GIT_BIN="$(resolve_nonshim git)"' in l]
        assert len(git_sites) == 1, f"{label} expected 1 resolve_nonshim git site, found {len(git_sites)}"
        for g_idx in git_sites:
            g_win = "\n".join(txt_lines[g_idx : min(len(txt_lines), g_idx + 3)])
            assert '[[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]]' in g_win, (
                f"{label}:{g_idx + 1} missing early GIT_BIN /*/* guard next to resolve_nonshim git"
            )
        m_rgg = re.search(r"^run_gitleaks_git\(\)\s*\{.*?^\}", txt, re.M | re.S)
        assert m_rgg and '[[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]]' in m_rgg.group(0), (
            f"{label} missing GIT_BIN /*/* guard in run_gitleaks_git()"
        )
        for lineno, line in enumerate(txt.splitlines(), 1):
            stripped = line.lstrip()
            if stripped.startswith("#"):
                continue
            cleaned = line.replace("9>&2", "").replace("{_fleet_ci_fd2}>&2", "")
            if ">&2" in cleaned:
                assert "|| true" in cleaned or "|| builtin true" in cleaned, (
                    f"{label}:{lineno} unguarded >&2 diagnostic: {line}"
                )

check_common(sys.argv[1], "ci-local.sh", True)
check_common(sys.argv[2], "test-ci-local.sh", False)
PY

# 11.1 Positive controls: ':' + 'exec' hijack, EXECIGNORE=* hides env, Bash >= 5.3 shopts & FD drop
run_adv_impl full none 10 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" -- "$REAL_BASH" -c ':; exec /bin/false'
(( LAST_RC == 0 )) || fail "11.1 positive control ':'+exec expected rc=0, got $LAST_RC"
grep -Fxq 'HIJACK_:' "$hlog" || fail "11.1 positive control missing HIJACK_:"
grep -Fxq 'HIJACK_exec' "$hlog" || fail "11.1 positive control missing HIJACK_exec"

run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" "EXECIGNORE=*" \
  -- "$REAL_BASH" -c '[[ "${EXECIGNORE:-}" == "*" ]] || exit 0; EXECIGNORE="$EXECIGNORE"; type -P env'
(( LAST_RC != 0 )) || fail "11.1 positive control expected EXECIGNORE=* to hide env"

if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
  run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "BASHOPTS=varredir_close:bash_source_fullpath" \
    -- "$REAL_BASH" -c 'shopt -q varredir_close && echo "VR_ON"; shopt -q bash_source_fullpath && echo "BSF_ON"'
  (( LAST_RC == 0 )) || fail "11.1 Bash 5.3 BASHOPTS positive control failed (rc=$LAST_RC)"
  grep -Fq 'VR_ON' "$out_f" || fail "11.1 missing VR_ON"
  grep -Fq 'BSF_ON' "$out_f" || fail "11.1 missing BSF_ON"

  run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "BASH_XTRACEFD=1" \
    -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "LOST_STDOUT"'
  (( LAST_RC != 0 )) || fail "11.1 Bash 5.3 2>&- + BASH_XTRACEFD=1 control expected failure"
  [[ ! -s "$out_f" ]] || fail "11.1 Bash 5.3 2>&- + BASH_XTRACEFD=1 control expected empty stdout"

  run_adv 1 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "LOST_STDERR" >&2'
  (( LAST_RC != 0 )) || fail "11.1 Bash 5.3 1>&- + BASH_XTRACEFD=2 control expected failure"
  [[ ! -s "$err_f" ]] || fail "11.1 Bash 5.3 1>&- + BASH_XTRACEFD=2 control expected empty stderr"
fi

# 11.2 Runtime child probe under varredir_close + bash_source_fullpath + EXECIGNORE=* + hostile shadows + BASH_XTRACEFD=2|1
cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
for opt_name in cdable_vars assoc_expand_once array_expand_once varredir_close bash_source_fullpath; do
  if shopt -q "\$opt_name"; then
    echo "11_SHOPT_LEAK:\$opt_name" >&2
    exit 1
  fi
done
if [[ -n "\${EXECIGNORE+x}" ]]; then
  echo "11_EXECIGNORE_LEAK:\$EXECIGNORE" >&2
  exit 1
fi
"${REAL_PYTHON3}" -I -B -c '
import fcntl, sys
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.stderr.write(f"11_FD_LEAK:{fd}\n")
        sys.exit(1)
    except OSError:
        pass
'
echo "11_CHILD_OK"
EOF
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
git_clean "$FX_REPO" add scripts/test-ci-local.sh
git_clean "$FX_REPO" commit -q -m "add group 11 child probe"

local c_spec="" hm="" xfd=""
for c_spec in "full_closed_stdin|2" "full|1"; do
  IFS='|' read -r hm xfd <<< "$c_spec"
  run_adv_impl "$hm" none 30 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "11.2 ($hm,BASH_XTRACEFD=$xfd) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ ! -s "$hlog" ]] || fail "11.2 ($hm,$xfd) hijack executed: $(cat -- "$hlog")"
  grep -Fq '11_CHILD_OK' "$out_f" || fail "11.2 ($hm,$xfd) missing 11_CHILD_OK"
  grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "11.2 ($hm,$xfd) missing ALL STAGES PASSED"
done

# 11.3 Closed stderr (2>&-) + BASH_XTRACEFD=1|2 + varredir_close + bash_source_fullpath + errexit
#      Use direct non-cmdsub #!python3 wrappers (`cat --help` and `bun test`) asserting true EBADF
#      via fcntl(2, F_GETFD) and absent /proc/self/fd/2, plus scrubbed IFS and zero leaked FDs.
local cat_fd2="$FX_DIR/cat-fd2-bin"
local bun_fd2="$FX_DIR/bun-fd2-bin"
mkdir -p -m 700 -- "$cat_fd2" "$bun_fd2"
cat > "$cat_fd2/cat" <<EOF
#!${REAL_PYTHON3}
import errno, fcntl, os, sys
try:
    fcntl.fcntl(2, fcntl.F_GETFD)
    sys.exit(91)
except OSError as exc:
    if exc.errno != errno.EBADF:
        sys.exit(92)
try:
    os.readlink("/proc/self/fd/2")
    sys.exit(94)
except OSError:
    pass
if "IFS" in os.environ:
    sys.exit(95)
if any(k.startswith("BASH_FUNC_") for k in os.environ):
    sys.exit(96)
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(93)
    except OSError:
        pass
with open("${FX_DIR}/cat-fd2.ran", "wb"):
    pass
os.execv("${REAL_CAT}", ["${REAL_CAT}"] + sys.argv[1:])
EOF
chmod 0755 -- "$cat_fd2/cat"

cat > "$bun_fd2/bun" <<EOF
#!${REAL_PYTHON3}
import errno, fcntl, os, sys
if "IFS" in os.environ:
    sys.exit(95)
if any(k.startswith("BASH_FUNC_") for k in os.environ):
    sys.exit(96)
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(93)
    except OSError:
        pass
if sys.argv[1:] == ["--version"]:
    sys.stdout.write("1.3.0-stub\n")
    sys.exit(0)
if sys.argv[1:] == ["test"]:
    try:
        fcntl.fcntl(2, fcntl.F_GETFD)
        sys.exit(91)
    except OSError as exc:
        if exc.errno != errno.EBADF:
            sys.exit(92)
    try:
        os.readlink("/proc/self/fd/2")
        sys.exit(94)
    except OSError:
        pass
    with open("${FX_DIR}/bun-fd2.ran", "wb"):
        pass
sys.exit(0)
EOF
chmod 0755 -- "$bun_fd2/bun"

for xfd in 1 2; do
  rm -f -- "$FX_DIR/cat-fd2.ran"
  run_adv 2 15 "$FX_DIR" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$cat_fd2:$FX_BIN" "IFS=a:e:" \
    "SHELLOPTS=errexit:allexport:noclobber:noglob" \
    "BASHOPTS=varredir_close:bash_source_fullpath" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "11.3 2>&- --help (xfd=$xfd) expected rc=0, got $LAST_RC"
  [[ -f "$FX_DIR/cat-fd2.ran" ]] || fail "11.3 2>&- --help (xfd=$xfd) cat-fd2 wrapper did not run"
  grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "11.3 2>&- --help (xfd=$xfd) missing usage"

  rm -f -- "$FX_DIR/bun-fd2.ran"
  run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$bun_fd2:$FX_BIN" "TMPDIR=$FX_TMP" "IFS=a:e:" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "SHELLOPTS=errexit:allexport:noclobber:noglob" \
    "BASHOPTS=varredir_close:bash_source_fullpath" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "11.3 2>&- full CI (xfd=$xfd) expected rc=0, got $LAST_RC out=$(cat -- "$out_f")"
  [[ -f "$FX_DIR/bun-fd2.ran" ]] || fail "11.3 2>&- full CI (xfd=$xfd) bun-fd2 wrapper did not run"
  grep -Fq '11_CHILD_OK' "$out_f" || fail "11.3 2>&- full CI (xfd=$xfd) missing 11_CHILD_OK"
  grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "11.3 2>&- full CI (xfd=$xfd) missing ALL STAGES PASSED"
done

# 11.3b Closed stderr (2>&-) preserves die_usage() exit 2 and non-fatal warn() exit 0 (--skip-gitleaks)
run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
(( LAST_RC == 2 )) || fail "11.3b 2>&- --bogus-flag expected rc=2 (die_usage || true), got $LAST_RC"

run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
(( LAST_RC == 0 )) || fail "11.3b 2>&- --skip-gitleaks expected rc=0 (warn || true), got $LAST_RC out=$(cat -- "$out_f")"
grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "11.3b 2>&- --skip-gitleaks missing ALL STAGES PASSED"

# 11.3c Fast pre-mktemp runtime probe of scripts/test-ci-local.sh itself under 2>&- + BASH_XTRACEFD=1
run_adv_impl smuggle_one 2 15 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" \
  "BASHOPTS=varredir_close:bash_source_fullpath" "BASH_XTRACEFD=1" \
  -- "$REAL_BASH" -- "$ROOT/scripts/test-ci-local.sh"
(( LAST_RC == 1 )) || fail "11.3c test-ci-local.sh 2>&- smuggle expected rc=1, got $LAST_RC"
[[ ! -s "$hlog" ]] || fail "11.3c test-ci-local.sh 2>&- smuggle hijack: $(cat -- "$hlog")"

run_adv 2 15 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" \
  "BASHOPTS=varredir_close:bash_source_fullpath" "BASH_XTRACEFD=1" \
  "NFGLYPH_CI_TEST_JOBS=invalid" \
  -- "$REAL_BASH" -- "$ROOT/scripts/test-ci-local.sh"
(( LAST_RC == 1 )) || fail "11.3c test-ci-local.sh 2>&- invalid jobs expected rc=1, got $LAST_RC"

# 11.4 Closed stdout (1>&-) + BASH_XTRACEFD=2|1 + varredir_close + bash_source_fullpath + errexit
for xfd in 2 1; do
  run_adv 1 15 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "SHELLOPTS=errexit:allexport:noclobber:noglob" \
    "BASHOPTS=varredir_close:bash_source_fullpath" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
  (( LAST_RC == 1 )) || fail "11.4 1>&- conflict (xfd=$xfd) expected rc=1, got $LAST_RC"
  grep -Fq 'ERROR [ci-local]: Refusing --skip-gitleaks' "$err_f" \
    || fail "11.4 1>&- conflict (xfd=$xfd) lost stderr diagnostic: $(cat -- "$err_f")"
  if grep -Eiq 'bad file descriptor|ambiguous redirect' "$err_f"; then
    fail "11.4 1>&- conflict (xfd=$xfd) had FD warning on stderr: $(cat -- "$err_f")"
  fi

  run_adv 1 15 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "SHELLOPTS=errexit:allexport:noclobber:noglob" \
    "BASHOPTS=varredir_close:bash_source_fullpath" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
  (( LAST_RC == 2 )) || fail "11.4 1>&- --bogus-flag (xfd=$xfd) expected rc=2, got $LAST_RC"
  grep -Fq 'ERROR [ci-local]: Unknown option: --bogus-flag' "$err_f" \
    || fail "11.4 1>&- --bogus-flag (xfd=$xfd) lost stderr diagnostic: $(cat -- "$err_f")"
  if grep -Eiq 'bad file descriptor|ambiguous redirect' "$err_f"; then
    fail "11.4 1>&- --bogus-flag (xfd=$xfd) had FD warning on stderr: $(cat -- "$err_f")"
  fi
done
pass "fleet-ci 629c5c2 startup/cleanup invariants, pre-FD-save varredir_close & bash_source_fullpath, EXECIGNORE scrub, and 2>&- / 1>&- FD safety"
}

# 12. Hoisted '//'-collapse caller & home_deferred_shims ordering, hostile/unset/trailing-slash HOME,
#     empty/relative PATH fallback, lstat('/sym/.') closure, and Bash 5.3 bash_source_fullpath $0 guard
run_group_12() {
make_fixture_case "sec12-path-home" 1 1 0

local out_f="$FX_DIR/g12.out"
local err_f="$FX_DIR/g12.err"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

# Copy real ci-local.sh into $FX_REPO/scripts/ci-local.sh so $0 & relative invocation tests are non-vacuous.
cp -- "$CI_LOCAL" "$FX_REPO/scripts/ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/ci-local.sh"

cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
if [[ -n "\${SEC12_ASSERT_DEFERRED:-}" ]]; then
  "${REAL_PYTHON3}" -I -B - "${FX_BIN}" "\$SEC12_ASSERT_DEFERRED" "\${SEC12_ASSERT_BEFORE:-}" <<'PY'
import os, sys

fx_bin, expected_raw, before_raw = sys.argv[1], sys.argv[2], sys.argv[3]
path_val = os.environ.get("PATH", "")
parts = [p for p in path_val.split(":") if p]
assert not any("//" in p for p in parts), f"12_UNCOLLAPSED_SLASH:{path_val}"
assert fx_bin in parts, f"12_MISSING_FX_BIN:{fx_bin} in {parts}"
fx_idx = parts.index(fx_bin)
if before_raw:
    assert before_raw in parts, f"12_MISSING_BEFORE:{before_raw} in {parts}"
    assert parts.index(before_raw) < fx_idx, f"12_BEFORE_NOT_AHEAD:{before_raw} idx={parts.index(before_raw)} >= fx_idx={fx_idx}"
for shim in expected_raw.split(":"):
    if not shim:
        continue
    assert shim in parts, f"12_MISSING_DEFERRED:{shim} in {parts}"
    assert parts.index(shim) > fx_idx, f"12_SHIM_NOT_DEFERRED:{shim} idx={parts.index(shim)} <= fx_idx={fx_idx}"
PY
fi
echo "12_CHILD_OK"
EOF
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# 12.1 Caller PATH duplicate-slash shims normalized (zero '//') and deferred strictly after $FX_BIN
local shim_hits="$FX_DIR/shim.hits"
local fake_mise="$FX_DIR/fake/mise/shims"
local fake_dotasdf="$FX_DIR/fake/.asdf/shims"
local fake_asdf="$FX_DIR/fake/asdf/shims"
local fake_vp="$FX_DIR/fake/.vite-plus/bin"
make_decoy_dir "$fake_mise" "$shim_hits" "CALLER_MISE" python3 git gitleaks bun bash find
make_decoy_dir "$fake_dotasdf" "$shim_hits" "CALLER_DOTASDF" python3 git gitleaks bun bash find
make_decoy_dir "$fake_asdf" "$shim_hits" "CALLER_ASDF" python3 git gitleaks bun bash find
make_decoy_dir "$fake_vp" "$shim_hits" "CALLER_VP" python3 git gitleaks bun bash find

rm -f -- "$shim_hits"
local caller_prefix="$FX_DIR/fake/mise//shims///:$FX_DIR/fake/.asdf//shims///:$FX_DIR/fake/asdf//shims:$FX_DIR/fake/.vite-plus//bin//"
local caller_expect="$fake_mise:$fake_dotasdf:$fake_asdf:$fake_vp"
run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=${caller_prefix}:${FX_BIN}" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "SEC12_ASSERT_DEFERRED=$caller_expect" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "12.1 caller mise//shims deferral failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
[[ ! -s "$shim_hits" ]] || fail "12.1 caller shim decoy executed: $(cat -- "$shim_hits")"
grep -Fq '12_CHILD_OK' "$out_f" || fail "12.1 missing 12_CHILD_OK"

# 12.2 home_deferred_shims deferred after $FX_BIN while ~/.bun/bin remains ahead of $FX_BIN
#      (verified for both clean HOME and duplicate/trailing-slash HOME="${FX_DIR}//shim-home///")
local shim_home="$FX_DIR/shim-home"
local shim_home_tmp="$shim_home/tmp"
mkdir -p -m 700 -- "$shim_home_tmp" "$shim_home/.bun/bin"
make_decoy_dir "$shim_home/.vite-plus/bin" "$shim_hits" "HOME_VP" python3 git gitleaks bun bash find
make_decoy_dir "$shim_home/.local/share/mise/shims" "$shim_hits" "HOME_MISE" python3 git gitleaks bun bash find
make_decoy_dir "$shim_home/.asdf/shims" "$shim_hits" "HOME_ASDF" python3 git gitleaks bun bash find
local home_expect="$shim_home/.vite-plus/bin:$shim_home/.local/share/mise/shims:$shim_home/.asdf/shims"
local sh_home_arg=""
for sh_home_arg in "$shim_home" "${FX_DIR}//shim-home///"; do
  rm -f -- "$shim_hits"
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$sh_home_arg" "PATH=$FX_BIN" "TMPDIR=$shim_home_tmp" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "SEC12_ASSERT_DEFERRED=$home_expect" \
    "SEC12_ASSERT_BEFORE=$shim_home/.bun/bin" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "12.2 home_deferred_shims ($sh_home_arg) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ ! -s "$shim_hits" ]] || fail "12.2 home_deferred_shims ($sh_home_arg) decoy executed: $(cat -- "$shim_hits")"
  grep -Fq '12_CHILD_OK' "$out_f" || fail "12.2 ($sh_home_arg) missing 12_CHILD_OK"
done

# 12.3 Shim-only PATH fails closed at resolve_python3 without invoking decoy
local no_py_bin="$FX_DIR/no-py-bin"
make_bin_without "$FX_BIN" "$no_py_bin" python3
local shim_only_path=""
for shim_only_path in "$FX_DIR/fake/mise//shims" "$FX_DIR/fake/mise//shims:$no_py_bin"; do
  rm -f -- "$shim_hits"
  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$shim_only_path" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "12.3 shim-only ($shim_only_path) expected rc=1, got $LAST_RC"
  [[ ! -s "$shim_hits" ]] || fail "12.3 shim-only executed decoy: $(cat -- "$shim_hits")"
  grep -Fq 'Required non-shim tool not found on PATH: python3' "$err_f" \
    || fail "12.3 shim-only unexpected stderr: $(cat -- "$err_f")"
done

# 12.4 Hostile/unset/trailing-slash HOME + lstat('/sym/.') closure across HOME, TMPDIR, FLEET_CI_REPO_DIR
local home_hits="$FX_DIR/home-decoy.hits"
local bad_home_dir="$FX_DIR/hostile-home-target"
local bad_home_sub="$bad_home_dir/sub"
local bad_home_sym="$FX_DIR/hostile-home-sym"
local bad_home_file="$FX_DIR/hostile-home-file"
local bad_colon_dir="$FX_DIR/hostile-colon-direct"
local bad_colon_home="${bad_colon_dir}:tail"
mkdir -p -m 700 -- "$bad_home_sub" "$bad_colon_dir" "$bad_colon_home/tmp"
ln -s "$bad_home_dir" "$bad_home_sym"
: > "$bad_home_file"
make_decoy_dir "$bad_home_dir/.local/bin" "$home_hits" "BAD_HOME" python3 git gitleaks bun cat
make_decoy_dir "$bad_colon_dir" "$home_hits" "BAD_COLON_DIRECT" python3 git gitleaks bun cat
make_decoy_dir "$bad_colon_home/.local/bin" "$home_hits" "BAD_COLON_LOCAL" python3 git gitleaks bun cat
rm -f -- "$home_hits"

# Unset HOME: --help passes, full run fails closed
run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=$FX_BIN" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "12.4 unset-HOME --help failed (rc=$LAST_RC)"
grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "12.4 unset-HOME --help missing usage"

run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
  "PATH=$FX_BIN" "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "12.4 unset-HOME full run expected rc=1, got $LAST_RC"
grep -Fq 'HOME is empty' "$err_f" || fail "12.4 unset-HOME unexpected stderr: $(cat -- "$err_f")"

local h_spec="" bad_home="" run_cwd=""
for h_spec in \
  "|$FX_DIR" \
  ".|$bad_home_dir" \
  "..|$bad_home_sub" \
  "$bad_home_dir/.|$FX_DIR" \
  "$bad_home_dir//./|$FX_DIR" \
  "$bad_home_sub/..|$FX_DIR" \
  "$bad_home_sub//../|$FX_DIR" \
  "$bad_home_sym|$FX_DIR" \
  "$bad_home_sym/|$FX_DIR" \
  "$bad_home_sym/.|$FX_DIR" \
  "$bad_home_sym/./|$FX_DIR" \
  "$FX_DIR//hostile-home-sym|$FX_DIR" \
  "//|$FX_DIR" \
  "$bad_home_file|$FX_DIR" \
  "$bad_colon_home|$FX_DIR" \
  "${bad_home_dir}"$'\r'"|$FX_DIR" \
  "${bad_home_dir}"$'\n'"|$FX_DIR"; do
  bad_home="${h_spec%%|*}"
  run_cwd="${h_spec#*|}"
  run_adv none 10 "$run_cwd" "$out_f" "$err_f" \
    "HOME=$bad_home" "PATH=$FX_BIN" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "12.4 hostile HOME --help failed (rc=$LAST_RC)"
  [[ ! -s "$home_hits" ]] || fail "12.4 hostile HOME --help executed decoy: $(cat -- "$home_hits")"
  grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "12.4 hostile HOME --help missing usage"

  if [[ "$bad_home" != "$bad_colon_home" ]]; then
    run_adv none 15 "$run_cwd" "$out_f" "$err_f" \
      "HOME=$bad_home" "PATH=$FX_BIN" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "12.4 invalid HOME full run expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
    [[ ! -s "$home_hits" ]] || fail "12.4 invalid HOME full run executed decoy: $(cat -- "$home_hits")"
    grep -Fq 'HOME' "$err_f" || fail "12.4 invalid HOME missing HOME diagnostic: $(cat -- "$err_f")"
    if [[ "$bad_home" == "$bad_home_sym/." || "$bad_home" == "$bad_home_sym/./" ]]; then
      grep -Fq "refusing '.' component in HOME" "$err_f" \
        || fail "12.4 HOME sym/. expected refusing '.' component, got: $(cat -- "$err_f")"
    fi
  fi
done
[[ ! -e "$bad_home_dir/.cache" ]] || fail "12.4 symlinked HOME created .cache through symlink"

# Colon-HOME passes full CI with zero decoy execution (excluded from PATH by normalize_safe_home)
run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$bad_colon_home" "PATH=$FX_BIN" "TMPDIR=$bad_colon_home/tmp" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "12.4 colon-HOME full run failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
[[ ! -s "$home_hits" ]] || fail "12.4 colon-HOME full run executed decoy: $(cat -- "$home_hits")"

# Valid trailing-slash HOME/ and HOME/// with TMPDIR unset pass cleanly with empty .cache
local valid_home="$FX_DIR/valid-slash-home"
mkdir -p -m 700 -- "$valid_home"
local vhome_arg=""
for vhome_arg in "${valid_home}/" "${valid_home}///"; do
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$vhome_arg" "PATH=$FX_BIN" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "12.4 trailing-slash HOME ($vhome_arg) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "tmpdir=${valid_home}/.cache/nfglyph-ci." "$out_f" \
    || fail "12.4 trailing-slash HOME unexpected tmpdir: $(cat -- "$out_f")"
  [[ -z "$(ls -A "$valid_home/.cache")" ]] || fail "12.4 leaked entries in $valid_home/.cache"
done

# Dedicated lstat('/sym/.') & '/sym/./' closure across TMPDIR and FLEET_CI_REPO_DIR
local real_tmp="$FX_HOME/sec12-real-tmp"
local sym_tmp="$FX_HOME/sec12-sym-tmp"
local sym_repo="$FX_DIR/sec12-sym-repo"
mkdir -p -m 700 -- "$real_tmp"
ln -s "$real_tmp" "$sym_tmp"
ln -s "$FX_REPO" "$sym_repo"

local dot_cand=""
for dot_cand in "$sym_tmp/." "$sym_tmp/./"; do
  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$dot_cand" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "12.4 TMPDIR ($dot_cand) expected rc=1, got $LAST_RC"
  grep -Fq "refusing '.' component in TMPDIR" "$err_f" \
    || fail "12.4 TMPDIR ($dot_cand) unexpected stderr: $(cat -- "$err_f")"
done

for dot_cand in "$sym_repo/." "$sym_repo/./" "./sec12-sym-repo/."; do
  run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$dot_cand" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "12.4 FLEET_CI_REPO_DIR ($dot_cand) expected rc=1, got $LAST_RC"
  grep -Fq "refusing '.' component in FLEET_CI_REPO_DIR" "$err_f" \
    || fail "12.4 FLEET_CI_REPO_DIR ($dot_cand) unexpected stderr: $(cat -- "$err_f")"
done

# 12.5 Bash 5.3 BASHOPTS=bash_source_fullpath $0 symlink & symlink-dir guard (against real copied ci-local.sh)
ln -s "$FX_REPO/scripts/ci-local.sh" "$FX_DIR/sym-ci-local.sh"
ln -s "$FX_REPO/scripts" "$FX_DIR/sym-scripts"
run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "BASHOPTS=bash_source_fullpath" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$FX_DIR/sym-ci-local.sh"
(( LAST_RC == 1 )) || fail "12.5 sym-ci-local.sh expected rc=1, got $LAST_RC"
grep -Fq 'Refusing missing or symlinked' "$err_f" \
  || fail "12.5 sym-ci-local.sh unexpected stderr: $(cat -- "$err_f")"

run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "BASHOPTS=bash_source_fullpath" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$FX_DIR/sym-scripts/ci-local.sh"
(( LAST_RC == 1 )) || fail "12.5 sym-scripts/ci-local.sh expected rc=1, got $LAST_RC"
grep -Fq 'refusing symlink' "$err_f" \
  || fail "12.5 sym-scripts/ci-local.sh unexpected stderr: $(cat -- "$err_f")"

run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "BASHOPTS=bash_source_fullpath" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$FX_DIR/sym-scripts/./ci-local.sh"
(( LAST_RC == 1 )) || fail "12.5 sym-scripts/./ci-local.sh expected rc=1, got $LAST_RC"
grep -Fq "refusing '.' component in invoked script path parent directory" "$err_f" \
  || fail "12.5 sym-scripts/./ci-local.sh unexpected stderr: $(cat -- "$err_f")"

# Valid relative ./scripts/ci-local.sh from cwd=$FX_REPO passes both without and with BASHOPTS=bash_source_fullpath
local bsf_opt=""
for bsf_opt in "" "bash_source_fullpath"; do
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "BASHOPTS=$bsf_opt" \
    "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- ./scripts/ci-local.sh
  (( LAST_RC == 0 )) || fail "12.5 relative ./scripts/ci-local.sh (BASHOPTS='$bsf_opt') failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  grep -Fq '12_CHILD_OK' "$out_f" || fail "12.5 relative ./scripts/ci-local.sh missing 12_CHILD_OK"
  grep -Fq "repo=$FX_REPO" "$out_f" || fail "12.5 relative ./scripts/ci-local.sh unexpected repo banner"
done

# 12.6 Hoisted bootstrap_path() unset/empty/relative/leading-colon/'/.'/'/..' PATH fallback to /usr/bin:/bin
local rel_cwd="$FX_DIR/rel-path-cwd"
local rel_hits="$FX_DIR/rel-path.hits"
make_decoy_dir "$rel_cwd" "$rel_hits" "CWD_DECOY" cat
make_decoy_dir "$rel_cwd/relative_bin" "$rel_hits" "REL_DECOY" cat
rm -f -- "$rel_hits"

run_adv none 10 "$rel_cwd" "$out_f" "$err_f" \
  "HOME=$FX_HOME" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help
(( LAST_RC == 0 )) || fail "12.6 unset PATH --help failed (rc=$LAST_RC)"
[[ ! -s "$rel_hits" ]] || fail "12.6 unset PATH executed decoy: $(cat -- "$rel_hits")"
grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "12.6 unset PATH missing usage"

local bad_path=""
for bad_path in \
  "" \
  ".:..:relative_bin" \
  ".:..:relative_bin:/usr/bin:/bin" \
  ":/usr/bin:/bin" \
  "$rel_cwd/." \
  "$rel_cwd/relative_bin/.."; do
  run_adv none 10 "$rel_cwd" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$bad_path" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "12.6 PATH='$bad_path' --help failed (rc=$LAST_RC)"
  [[ ! -s "$rel_hits" ]] || fail "12.6 PATH='$bad_path' executed decoy: $(cat -- "$rel_hits")"
  grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "12.6 PATH='$bad_path' missing usage"
done
pass "hoisted '//'-collapse caller & home_deferred_shims, hostile/unset/trailing-slash HOME, PATH fallback, lstat('/sym/.'), and bash_source_fullpath \$0 guard"
}

# 13. Timeout-guarded pure-Bash resolve_exec()/resolve_nonshim()/resolve_python3()/resolve_gitleaks()
#     decoy rejection (nonexec, dir, 0755 FIFO without hang, mise/asdf/vp symlinks), batched leading
#     decoys with GIT_BIN dir prepend, --skip-gitleaks shim handling, and /usr/bin/env fallback
run_group_13() {
make_fixture_case "sec13-decoys" 1 1 1

local out_f="$FX_DIR/g13.out"
local err_f="$FX_DIR/g13.err"
local hlog="$FX_DIR/g13.hijack"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

printf '#!%s\necho "13_CHILD_OK"\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
git_clean "$FX_REPO" add scripts/test-ci-local.sh
git_clean "$FX_REPO" commit -q -m "add group 13 child stub"

local shim_real="$FX_DIR/fake-shim-real"
local shim_hits="$FX_DIR/shim-link.hits"
mkdir -p -m 700 -- "$shim_real"
local sname=""
for sname in mise asdf vp; do
  cat > "$shim_real/$sname" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'SHIM_LINK_HIT:%s:%s\n' "${sname}" "\$0" >> "${shim_hits}"
exit 98
EOF
  chmod 0755 -- "$shim_real/$sname"
done
rm -f -- "$shim_hits"

# 13.1 Decoy-only fail-closed across required tools (no FIFO hangs / never exit 124)
local tool_spec="" tool_name="" err_expect="" base_no_tool="" kind="" d_dir="" dst=""
for tool_spec in \
  "python3|Required non-shim tool not found on PATH: python3" \
  "gitleaks|gitleaks is required on PATH" \
  "git|Repository contains .git but git is not found on PATH" \
  "bun|Required tool not found on PATH: bun" \
  "bash|Required tool not found on PATH: bash" \
  "find|Required tool not found on PATH: find" \
  "mktemp|Required tool not found on PATH: mktemp" \
  "dirname|Required tool not found on PATH: dirname"; do
  tool_name="${tool_spec%%|*}"
  err_expect="${tool_spec#*|}"
  base_no_tool="$FX_DIR/no-${tool_name}-bin"
  make_bin_without "$FX_BIN" "$base_no_tool" "$tool_name"

  local -a kinds=(nonexec dir fifo mise)
  if [[ "$tool_name" == "python3" || "$tool_name" == "gitleaks" || "$tool_name" == "git" || "$tool_name" == "bun" ]]; then
    kinds+=(asdf vp shimdir)
  fi

  for kind in "${kinds[@]}"; do
    if [[ "$kind" == "shimdir" ]]; then
      d_dir="$FX_DIR/only-${tool_name}-shimdir/mise/shims"
    else
      d_dir="$FX_DIR/only-${tool_name}-${kind}"
    fi
    mkdir -p -m 700 -- "$d_dir"
    dst="$d_dir/$tool_name"
    case "$kind" in
      nonexec)
        printf '#!%s\nexit 97\n' "$REAL_BASH" > "$dst"
        chmod 0644 -- "$dst"
        ;;
      dir)
        mkdir -p -m 755 -- "$dst"
        ;;
      fifo)
        "$REAL_MKFIFO" -m 0755 "$dst"
        ;;
      mise|asdf|vp)
        ln -s "$shim_real/$kind" "$dst"
        ;;
      shimdir)
        ln -s "$(readlink -f -- "$FX_BIN/$tool_name")" "$dst"
        ;;
    esac

    run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$d_dir:$base_no_tool" "TMPDIR=$FX_TMP" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC != 124 )) || fail "13.1 $tool_name ($kind) hung and timed out (rc=124)!"
    (( LAST_RC == 1 )) || fail "13.1 $tool_name ($kind) expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
    [[ ! -s "$shim_hits" ]] || fail "13.1 $tool_name ($kind) executed shim decoy: $(cat -- "$shim_hits")"
    grep -Fq "$err_expect" "$err_f" \
      || fail "13.1 $tool_name ($kind) unexpected stderr: $(cat -- "$err_f")"
  done
done

# 13.2 Batched leading decoys (fifo + nonexec + dir + mise-symlink BEFORE $FX_BIN) in git mode
#      Proves pure-Bash skip (incl. STAT_BIN adopting $FX_TMP) AND GIT_BIN dir prepend inside run_gitleaks_git().
local lead_fifo="$FX_DIR/lead-fifo"
local lead_nonexec="$FX_DIR/lead-nonexec"
local lead_dir="$FX_DIR/lead-dir"
local lead_mise="$FX_DIR/lead-mise"
mkdir -p -m 700 -- "$lead_fifo" "$lead_nonexec" "$lead_dir" "$lead_mise"
local lt=""
for lt in python3 gitleaks git bun bash find mktemp dirname stat env; do
  "$REAL_MKFIFO" -m 0755 "$lead_fifo/$lt"
  printf '#!%s\nexit 97\n' "$REAL_BASH" > "$lead_nonexec/$lt"
  chmod 0644 -- "$lead_nonexec/$lt"
  mkdir -p -m 755 -- "$lead_dir/$lt"
  ln -s "$shim_real/mise" "$lead_mise/$lt"
done

run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" \
  "PATH=$lead_fifo:$lead_nonexec:$lead_dir:$lead_mise:$FX_BIN" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC != 124 )) || fail "13.2 batched leading decoys hung (rc=124)"
(( LAST_RC == 0 )) || fail "13.2 batched leading decoys failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
[[ ! -s "$shim_hits" ]] || fail "13.2 batched leading decoys executed shim: $(cat -- "$shim_hits")"
grep -Fq '13_CHILD_OK' "$out_f" || fail "13.2 missing 13_CHILD_OK"
grep -Fq "tmpdir=${FX_TMP}/nfglyph-work." "$out_f" || fail "13.2 STAT_BIN failed to skip leading decoys and adopt FX_TMP: $(cat -- "$out_f")"
grep -Fq 'Scanning HEAD commit history with gitleaks...' "$out_f" || fail "13.2 missing gitleaks git scan"
grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "13.2 missing ALL STAGES PASSED"

# 13.3 Non-strict --skip-gitleaks with mise-symlink gitleaks non-vacuously skips Stage 3
printf '#!%s\necho "STAGE3_SHOULD_SKIP" >&2\nexit 99\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
run_adv none 20 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_DIR/only-gitleaks-mise:$FX_DIR/no-gitleaks-bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
git_clean "$FX_REPO" checkout -q -- scripts/test-ci-local.sh
(( LAST_RC == 0 )) || fail "13.3 --skip-gitleaks + mise-symlink gitleaks failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
[[ ! -s "$shim_hits" ]] || fail "13.3 --skip-gitleaks executed mise decoy"
grep -Fq 'Skipping scripts/test-ci-local.sh' "$err_f" \
  || fail "13.3 --skip-gitleaks did not skip Stage 3: $(cat -- "$err_f")"

# 13.4 /usr/bin/env fallback beats missing, nonexec, FIFO, dir, mise-symlink, and silent-0 env decoys
local no_env="$FX_DIR/no-env-bin"
local env_nonexec="$FX_DIR/env-nonexec"
local env_fifo="$FX_DIR/env-fifo"
local env_dir="$FX_DIR/env-dir"
local env_mise="$FX_DIR/env-mise"
local env_silent="$FX_DIR/env-silent"
local env_hits="$FX_DIR/env-decoy.hits"
make_bin_without "$FX_BIN" "$no_env" env
mkdir -p -m 700 -- "$env_nonexec" "$env_fifo" "$env_dir" "$env_mise" "$env_silent"
printf '#!%s\nexit 0\n' "$REAL_BASH" > "$env_nonexec/env"
chmod 0644 -- "$env_nonexec/env"
"$REAL_MKFIFO" -m 0755 "$env_fifo/env"
mkdir -p -m 755 -- "$env_dir/env"
ln -s "$shim_real/mise" "$env_mise/env"
cat > "$env_silent/env" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'ENV_SILENT_HIT\n' >> "${env_hits}"
exit 0
EOF
chmod 0755 -- "$env_silent/env"
rm -f -- "$env_hits"

local e_spec="" e_lbl="" e_path=""
for e_spec in \
  "no_env|$no_env" \
  "nonexec|$env_nonexec:$no_env" \
  "fifo|$env_fifo:$no_env" \
  "dir|$env_dir:$no_env" \
  "mise|$env_mise:$no_env" \
  "silent|$env_silent:$no_env"; do
  IFS='|' read -r e_lbl e_path <<< "$e_spec"
  run_adv_impl smuggle_one none 15 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$e_path" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC != 124 )) || fail "13.4 env $e_lbl hung (rc=124)"
  (( LAST_RC == 1 )) || fail "13.4 env $e_lbl expected rc=1, got $LAST_RC"
  [[ ! -s "$hlog" && ! -s "$env_hits" && ! -s "$shim_hits" ]] \
    || fail "13.4 env $e_lbl executed decoy"
  grep -Fq 'ERROR [ci-local]: refusing residual BASH_FUNC_* environment variable: BASH_FUNC_my-cmd%%' "$err_f" \
    || fail "13.4 env $e_lbl unexpected stderr: $(cat -- "$err_f")"
done
pass "timeout-guarded pure-Bash resolve_exec/resolve_nonshim/resolve_python3/resolve_gitleaks decoy rejection and /usr/bin/env fallback"
}

# 14. Dynamic/static env scrub (BASH_XTRACEFD UNSET) + caller sentinel survival +
#     deterministic zero-race double-signal SIGTERM+SIGINT cleanup() for unset & adopted TMPDIR
run_group_14() {
make_fixture_case "sec14-env-sig" 1 1 0

local out_f="$FX_DIR/g14.out"
local err_f="$FX_DIR/g14.err"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

local sent_tmp="$FX_DIR/caller-ci-tmpdir"
local sent_work="$FX_DIR/caller-ci-work"
local adopted_tmp="$FX_HOME/caller-adopted-tmp"
mkdir -p -m 700 -- "$sent_tmp" "$sent_work" "$adopted_tmp"
printf 'keep-tmp\n' > "$sent_tmp/keep.txt"
printf 'keep-work\n' > "$sent_work/keep.txt"
printf 'keep-caller\n' > "$adopted_tmp/caller-keep.txt"

cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
"${REAL_PYTHON3}" -I -B - "${adopted_tmp}" <<'PY'
import os, sys

adopted_tmp = sys.argv[1]
banned = {
    "IFS", "EXECIGNORE", "BASH_COMPAT", "SHELLCHECK_OPTS", "UV_THREADPOOL_SIZE",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "CI_TMPDIR", "CI_WORK", "BASE_TMPDIR", "CLEANUP_DONE", "EMPTY_IGNORE",
    "SCRIPT_SOURCE", "INVOKED_SCRIPT", "SCRIPT_FILE", "INVOKED_FILE",
    "SCRIPT_PARENT", "INVOKED_PARENT", "SCRIPT_DIR", "INVOKED_DIR",
    "SCRIPT_REPO_PARENT", "SCRIPT_REPO_DIR", "_active_norm",
    "CANON_HOME", "REPO_DIR", "tmp_canon",
    "READLINK_BIN", "PYTHON3_BIN", "ENV_BIN", "FIND_BIN", "MKTEMP_BIN", "DIRNAME_BIN", "STAT_BIN",
    "BASH_BIN", "BUN_BIN", "GIT_BIN", "GITLEAKS_BIN",
    "_mk_dir", "_mk_rc", "_mk_canon", "_py_rc",
    "TAR_OPTIONS", "UNZIP", "UNZIPOPT", "GZIP", "BZIP", "BZIP2", "XZ_OPT", "XZ_DEFAULTS",
    "DISPLAY", "WAYLAND_DISPLAY", "DBUS_SESSION_BUS_ADDRESS",
    "HYPRLAND_INSTANCE_SIGNATURE", "SWAYSOCK",
    "XDG_CURRENT_DESKTOP", "XDG_SESSION_TYPE", "DESKTOP_SESSION",
}
leaked = []
for k in os.environ:
    if k in banned or k.startswith((
        "GIT_", "GITLEAKS_", "NODE_", "BUN_", "NPM_", "npm_", "NFGLYPH_",
    )):
        leaked.append(k)
    elif k.startswith("PYTHON") and k != "PYTHONDONTWRITEBYTECODE":
        leaked.append(k)
if leaked:
    sys.stderr.write("14_ENV_LEAK:" + ",".join(sorted(leaked)) + "\n")
    sys.exit(1)

if os.environ.get("PYTHONDONTWRITEBYTECODE") != "1":
    sys.stderr.write("14_PYTHONDONTWRITEBYTECODE_MISMATCH\n")
    sys.exit(1)

tmpdir = os.environ.get("TMPDIR", "")
if not (tmpdir.startswith(adopted_tmp + "/nfglyph-work.") and tmpdir.endswith("/tmp")):
    sys.stderr.write(f"14_TMPDIR_NOT_ADOPTED:{tmpdir!r}\n")
    sys.exit(1)
if os.environ.get("TMP") != tmpdir or os.environ.get("TEMP") != tmpdir:
    sys.stderr.write("14_TMP_TEMP_MISMATCH\n")
    sys.exit(1)
ci_work = os.path.dirname(tmpdir)
for xdg_k, leaf in (
    ("XDG_CACHE_HOME", "cache"),
    ("XDG_STATE_HOME", "state"),
    ("XDG_CONFIG_HOME", "config"),
    ("XDG_DATA_HOME", "data"),
    ("XDG_RUNTIME_DIR", "runtime"),
):
    want = os.path.join(ci_work, "xdg", leaf)
    if os.environ.get(xdg_k) != want:
        sys.stderr.write(f"14_XDG_MISMATCH:{xdg_k}={os.environ.get(xdg_k)!r} (expected {want!r})\n")
        sys.exit(1)
print("14_ENV_PROBE_OK")
PY
EOF
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# 14.1 Dynamic & static env scrub with BASH_XTRACEFD UNSET + sentinel & adopted TMPDIR preservation
run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$adopted_tmp" "IFS=a:e:" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "TMP=/bad/tmp" "TEMP=/bad/temp" \
  "CI_TMPDIR=$sent_tmp" "CI_WORK=$sent_work" \
  "BASE_TMPDIR=/bad/base" "CLEANUP_DONE=1" "EMPTY_IGNORE=/bad/ig" \
  "SCRIPT_SOURCE=/bad/src" "INVOKED_SCRIPT=/bad/inv" "SCRIPT_FILE=/bad/sf" "INVOKED_FILE=/bad/if" \
  "SCRIPT_PARENT=/bad/sp" "INVOKED_PARENT=/bad/ip" "SCRIPT_DIR=/bad/sd" "INVOKED_DIR=/bad/id" \
  "SCRIPT_REPO_PARENT=/bad/srp" "SCRIPT_REPO_DIR=/bad/srd" "_active_norm=/bad/an" \
  "CANON_HOME=/bad/ch" "REPO_DIR=/bad/rd" "tmp_canon=/bad/tc" \
  "READLINK_BIN=/bad/rl" "PYTHON3_BIN=/bad/py" "ENV_BIN=/bad/env" "FIND_BIN=/bad/find" \
  "MKTEMP_BIN=/bad/mk" "DIRNAME_BIN=/bad/dn" "STAT_BIN=/bad/st" "BASH_BIN=/bad/bash" \
  "BUN_BIN=/bad/bun" "GIT_BIN=/bad/git" "GITLEAKS_BIN=/bad/gl" \
  "_mk_dir=/bad/mkd" "_mk_rc=99" "_mk_canon=/bad/mkc" "_py_rc=99" \
  "EXECIGNORE=*" "BASH_COMPAT=4.2" "SHELLCHECK_OPTS=--severity=error" "UV_THREADPOOL_SIZE=999" \
  "_fleet_ci_fn=bad" "_fleet_ci_env=bad" "_fleet_ci_env_bin=/bad/env" \
  "_fleet_ci_fd0=99" "_fleet_ci_fd1=99" "_fleet_ci_fd2=99" "_fleet_ci_fd2_closed=1" \
  "NODE_OPTIONS=--max-old-space-size=99999" "NODE_PATH=/bad/np" "NODE_POISON=1" \
  "BUN_INSTALL=/bad/bun" "BUN_POISON=1" "NPM_CONFIG_REGISTRY=http://bad" "npm_config_cache=/bad/npm" \
  "NFGLYPH_DATA=/bad/data" "NFGLYPH_POISON=1" \
  "XDG_CURRENT_DESKTOP=bad" "XDG_SESSION_TYPE=bad" "DESKTOP_SESSION=bad" \
  "TAR_OPTIONS=--checkpoint=1" "GZIP=--bad" "UNZIP=-Z" "UNZIPOPT=-Z" "BZIP=-9" "BZIP2=-9" "XZ_OPT=-9" "XZ_DEFAULTS=-9" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "14.1 env scrub (BASH_XTRACEFD unset) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
grep -Fq '14_ENV_PROBE_OK' "$out_f" || fail "14.1 missing 14_ENV_PROBE_OK"
[[ -f "$sent_tmp/keep.txt" && -f "$sent_work/keep.txt" ]] \
  || fail "14.1 caller CI_TMPDIR/CI_WORK sentinel was mutated"
[[ -f "$adopted_tmp/caller-keep.txt" && "$(ls -A "$adopted_tmp")" == "caller-keep.txt" ]] \
  || fail "14.1 adopted caller TMPDIR mutated or leaked entries: $(ls -A "$adopted_tmp")"

# Recursion guard (_NFGLYPH_CI_ACTIVE_REPO, incl. trailing '/') must survive NFGLYPH_* scrub
run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "NFGLYPH_POISON=1" \
  "_NFGLYPH_CI_ACTIVE_REPO=$(readlink -f -- "$FX_REPO")/" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "14.1 recursion guard expected rc=1, got $LAST_RC"
grep -Fq 'Refusing nested recursive invocation' "$err_f" \
  || fail "14.1 recursion guard unexpected stderr: $(cat -- "$err_f")"

# 14.2 Deterministic zero-race two-way handshake double-signal (SIGTERM + SIGINT storm during
#      cleanup()) for BOTH unset caller TMPDIR (cleans CI_WORK + CI_TMPDIR incl. 0500 subdirs)
#      and adopted caller TMPDIR (cleans CI_WORK, preserves caller TMPDIR + output.fifo).
local sig_bin="$FX_DIR/sig-bin"
make_bin_without "$FX_BIN" "$sig_bin" rm
local in_cleanup="$FX_DIR/in-cleanup.ready"
local storm_done="$FX_DIR/storm-done.ready"
cat > "$sig_bin/rm" <<EOF
#!${REAL_BASH}
set -euo pipefail
_pause=0
for _a in "\$@"; do
  case "\${_a##*/}" in
    nfglyph-work.*) _pause=1 ;;
  esac
done
if (( _pause == 1 )); then
  : > "${in_cleanup}.tmp"
  mv -- "${in_cleanup}.tmp" "${in_cleanup}"
  _w=0
  while (( _w < 100 )) && [[ ! -f "${storm_done}" ]]; do
    "${REAL_SLEEP}" 0.02
    _w=\$((_w + 1))
  done
fi
exec "${REAL_RM}" "\$@"
EOF
chmod 0755 -- "$sig_bin/rm"

local sig_mode=""
for sig_mode in unset adopted; do
  local sig_home="$FX_DIR/sig-home-${sig_mode}"
  local sig_stage="$FX_DIR/sig-stage-${sig_mode}.ready"
  local sig_caller_tmp="$sig_home/caller-tmp"
  mkdir -p -m 700 -- "$sig_home/.cache/keep-sentinel" "$sig_caller_tmp"
  printf 'keep-cache\n' > "$sig_home/.cache/keep-sentinel/ok.txt"
  printf 'keep-fifo\n' > "$sig_caller_tmp/output.fifo"

  cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
mkdir -p -m 700 -- "\$TMPDIR/ro-sub" "\$XDG_RUNTIME_DIR/ro-sub"
: > "\$TMPDIR/ro-sub/pinned"
: > "\$XDG_RUNTIME_DIR/ro-sub/pinned"
chmod 0500 -- "\$TMPDIR/ro-sub" "\$XDG_RUNTIME_DIR/ro-sub"
${REAL_PRINTF} '%s\n%s\n' "\$TMPDIR" "\$XDG_RUNTIME_DIR" > "${sig_stage}.tmp"
mv -- "${sig_stage}.tmp" "${sig_stage}"
exec "${REAL_SLEEP}" 30
EOF
  chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
  rm -f -- "$sig_stage" "${sig_stage}.tmp" "$in_cleanup" "${in_cleanup}.tmp" "$storm_done" "${storm_done}.tmp"

  local sig_rc=0
  "$REAL_PYTHON3" -I -B -c '
import os, signal, subprocess, sys, time

(
    sig_mode, bash_bin, ci_local, sig_home, sig_bin, fx_repo,
    active_repo, caller_tmp, stage_ready, in_cleanup_ready, storm_done_ready, out_path, err_path,
) = sys.argv[1:14]

env = {
    "HOME": sig_home,
    "PATH": sig_bin,
    "LANG": "C.UTF-8",
    "LC_ALL": "C.UTF-8",
    "FLEET_CI_REPO_DIR": fx_repo,
    "_NFGLYPH_CI_ACTIVE_REPO": active_repo,
}
if sig_mode == "adopted":
    env["TMPDIR"] = caller_tmp

proc = None
work_tmp = ""
xdg_rt = ""
ro_ci_tmp_dir = ""

def _on_sig(signum, _frame):
    raise SystemExit(128 + signum)

for _sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_sig, _on_sig)

try:
    with open(out_path, "wb") as fout, open(err_path, "wb") as ferr:
        proc = subprocess.Popen(
            [bash_bin, "--", ci_local],
            cwd=fx_repo,
            env=env,
            stdin=subprocess.DEVNULL,
            stdout=fout,
            stderr=ferr,
            close_fds=True,
            start_new_session=True,
        )
        deadline = time.monotonic() + 20.0
        while time.monotonic() < deadline:
            if os.path.exists(stage_ready):
                break
            if proc.poll() is not None:
                fout.flush()
                ferr.flush()
                out_s = open(out_path, encoding="utf-8", errors="replace").read()
                err_s = open(err_path, encoding="utf-8", errors="replace").read()
                sys.stderr.write(f"14.2({sig_mode}) exited early before Stage 3 ready (rc={proc.returncode})\nout={out_s}\nerr={err_s}\n")
                sys.exit(1)
            time.sleep(0.05)

        if not os.path.exists(stage_ready):
            sys.stderr.write(f"14.2({sig_mode}) timed out waiting for Stage 3 ready\n")
            sys.exit(1)

        lines = open(stage_ready, encoding="utf-8").read().splitlines()
        assert len(lines) == 2, f"14.2({sig_mode}) bad stage_ready lines: {lines!r}"
        work_tmp, xdg_rt = lines[0].strip(), lines[1].strip()
        ci_work = os.path.dirname(work_tmp)
        ro_work = os.path.join(work_tmp, "ro-sub", "pinned")
        ro_rt = os.path.join(xdg_rt, "ro-sub", "pinned")
        cache_dir = os.path.join(sig_home, ".cache")
        keep_sentinel = os.path.join(cache_dir, "keep-sentinel", "ok.txt")
        caller_keep = os.path.join(caller_tmp, "output.fifo")

        assert os.path.isdir(ci_work) and os.path.basename(ci_work).startswith("nfglyph-work."), f"bad ci_work={ci_work}"
        assert xdg_rt == os.path.join(ci_work, "xdg", "runtime"), f"bad xdg_rt={xdg_rt}"
        assert os.path.isfile(ro_work) and os.path.isfile(ro_rt), "missing 0500 ro-sub/pinned files"
        if sig_mode == "adopted":
            assert ci_work.startswith(caller_tmp + "/nfglyph-work."), f"adopted ci_work mismatch: {ci_work}"
            ci_tmpdirs = []
        else:
            ci_tmpdirs = [
                os.path.join(cache_dir, e)
                for e in os.listdir(cache_dir)
                if e.startswith("nfglyph-ci.")
            ]
            assert len(ci_tmpdirs) == 1, f"expected 1 CI_TMPDIR, got {ci_tmpdirs}"
            ro_ci_tmp_dir = os.path.join(ci_tmpdirs[0], "ro-sibling")
            os.makedirs(ro_ci_tmp_dir, mode=0o700, exist_ok=True)
            with open(os.path.join(ro_ci_tmp_dir, "pinned"), "wb"):
                pass
            os.chmod(ro_ci_tmp_dir, 0o500)

        os.killpg(proc.pid, signal.SIGTERM)

        c_deadline = time.monotonic() + 10.0
        while time.monotonic() < c_deadline:
            if os.path.exists(in_cleanup_ready) or proc.poll() is not None:
                break
            time.sleep(0.01)

        assert os.path.exists(in_cleanup_ready), f"14.2({sig_mode}) in-cleanup sentinel never observed"

        # Deliver SIGINT storm while cleanup() is actively held inside sig-bin/rm;
        # require killpg to succeed (no ESRCH) proving ci-local.sh is alive & masked.
        for _ in range(2):
            os.killpg(proc.pid, signal.SIGINT)
            time.sleep(0.02)

        with open(storm_done_ready + ".tmp", "wb"):
            pass
        os.replace(storm_done_ready + ".tmp", storm_done_ready)

        rc = proc.wait(timeout=15)
        proc = None

    assert rc == 143, f"14.2({sig_mode}) expected exit 143 under SIGTERM+SIGINT, got {rc}"
    for p in ci_tmpdirs + [ci_work]:
        assert not os.path.lexists(p), f"14.2({sig_mode}) leaked temp dir: {p}"
    assert sorted(os.listdir(cache_dir)) == ["keep-sentinel"], f"14.2({sig_mode}) cache drift: {os.listdir(cache_dir)}"
    assert os.path.isfile(keep_sentinel), f"14.2({sig_mode}) keep-sentinel deleted!"
    assert os.path.isdir(caller_tmp) and os.path.isfile(caller_keep), f"14.2({sig_mode}) caller TMPDIR mutated!"
    assert sorted(os.listdir(caller_tmp)) == ["output.fifo"], f"14.2({sig_mode}) caller TMPDIR drift: {os.listdir(caller_tmp)}"
finally:
    if proc is not None and proc.poll() is None:
        try:
            with open(storm_done_ready + ".tmp", "wb"):
                pass
            os.replace(storm_done_ready + ".tmp", storm_done_ready)
        except OSError:
            pass
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                pass
    for base in (work_tmp, xdg_rt):
        if base and os.path.isdir(os.path.join(base, "ro-sub")):
            try:
                os.chmod(os.path.join(base, "ro-sub"), 0o700)
            except OSError:
                pass
    if ro_ci_tmp_dir and os.path.isdir(ro_ci_tmp_dir):
        try:
            os.chmod(ro_ci_tmp_dir, 0o700)
        except OSError:
            pass
' "$sig_mode" "$REAL_BASH" "$CI_LOCAL" "$sig_home" "$sig_bin" "$FX_REPO" \
    "$active_repo" "$sig_caller_tmp" "$sig_stage" "$in_cleanup" "$storm_done" "$out_f" "$err_f" < /dev/null &
  ACTIVE_CHILD_PID=$!
  wait "$ACTIVE_CHILD_PID" || sig_rc=$?
  ACTIVE_CHILD_PID=""
  (( sig_rc == 0 )) || fail "14.2 double-signal cleanup() test ($sig_mode) failed (rc=$sig_rc)"
done
pass "dynamic/static env scrub (BASH_XTRACEFD unset) and deterministic double-signal SIGTERM+SIGINT cleanup (unset & adopted TMPDIR)"
}

# 15. BASH_FUNC_break%% + /proc/self/fdinfo/2 O_RDONLY FD-2 builtin break, builtin export -n -- IFS,
#     POSIXLY_CORRECT smuggling & die/die_usage/warn under 2>&-/EPIPE, pure-Bash git ls-files -z,
#     and non-vacuous ${GIT_BIN%/*} PATH prepend decoy resistance
run_group_15() {
make_fixture_case "sec15-break-ifs" 1 1 0

local out_f="$FX_DIR/g15.out"
local err_f="$FX_DIR/g15.err"
local hlog="$FX_DIR/g15.hijack"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

# Benign tracked file with spaces and glob metacharacters proves pure-Bash git ls-files -z safety.
printf 'export const benign = "spaces and brackets";\n' > "$FX_REPO/lib/keep * [1].ts"
printf '#!%s\nset -euo pipefail\necho "15_CHILD_OK"\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# Direct non-cmdsub #!python3 probes (never copying read-only 0500 $SHARED_BIN_1_1).
local cat_probe_bin="$FX_DIR/g15-cat-bin"
local bun_probe_bin="$FX_DIR/g15-bun-bin"
local cat_probe_ran="$FX_DIR/g15-cat.ran"
local bun_probe_ran="$FX_DIR/g15-bun.ran"
mkdir -p -m 700 -- "$cat_probe_bin" "$bun_probe_bin"

cat > "$cat_probe_bin/cat" <<EOF
#!${REAL_PYTHON3}
import errno, fcntl, os, sys
try:
    fcntl.fcntl(2, fcntl.F_GETFD)
    sys.exit(91)
except OSError as exc:
    if exc.errno != errno.EBADF:
        sys.exit(92)
try:
    os.readlink("/proc/self/fd/2")
    sys.exit(93)
except OSError:
    pass
if "IFS" in os.environ:
    sys.exit(94)
if any(k.startswith("BASH_FUNC_") for k in os.environ):
    sys.exit(95)
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(96)
    except OSError:
        pass
with open("${cat_probe_ran}", "wb"):
    pass
os.execv("${REAL_CAT}", ["${REAL_CAT}"] + sys.argv[1:])
EOF
chmod 0755 -- "$cat_probe_bin/cat"

cat > "$bun_probe_bin/bun" <<EOF
#!${REAL_PYTHON3}
import errno, fcntl, os, sys
if "IFS" in os.environ:
    sys.exit(94)
if any(k.startswith("BASH_FUNC_") for k in os.environ):
    sys.exit(95)
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(96)
    except OSError:
        pass
if sys.argv[1:] == ["--version"]:
    sys.stdout.write("1.3.0-stub\n")
    sys.exit(0)
if sys.argv[1:] == ["test"]:
    if os.environ.get("G15_EXPECT_CLOSED_FD2") == "1":
        try:
            fcntl.fcntl(2, fcntl.F_GETFD)
            sys.exit(91)
        except OSError as exc:
            if exc.errno != errno.EBADF:
                sys.exit(92)
        try:
            os.readlink("/proc/self/fd/2")
            sys.exit(93)
        except OSError:
            pass
    with open("${bun_probe_ran}", "wb"):
        pass
sys.exit(0)
EOF
chmod 0755 -- "$bun_probe_bin/bun"

# Silent verifying gitleaks stub for EPIPE tests (avoids Go gitleaks EPIPE stderr failure
# while asserting invocation and zero symlinks in staged wt-scan dir).
local epipe_gl_bin="$FX_DIR/g15-epipe-gl-bin"
local epipe_gl_log="$FX_DIR/g15-epipe-gl.log"
make_bin_without "$FX_BIN" "$epipe_gl_bin" gitleaks
cat > "$epipe_gl_bin/gitleaks" <<EOF
#!${REAL_PYTHON3}
import os, stat, sys
args = sys.argv[1:]
with open("${epipe_gl_log}", "a", encoding="utf-8") as f:
    f.write("GL:" + " ".join(args) + "\n")
if args and args[0] == "dir":
    target = args[-1]
    for root, dirs, files in os.walk(target, followlinks=False):
        for name in dirs + files:
            p = os.path.join(root, name)
            if stat.S_ISLNK(os.lstat(p).st_mode):
                sys.exit(88)
sys.exit(0)
EOF
chmod 0755 -- "$epipe_gl_bin/gitleaks"

# 15.0a Positive control (Bash >= 5.3): script file (NOT bash -c) under 2>&- opens script file
#       O_RDONLY onto FD 2, enters /proc/self/fdinfo/2, and bare `break` is hijacked by BASH_FUNC_break%%.
if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
  local pos_break_sh="$FX_DIR/pos-break-fd2.sh"
  cat > "$pos_break_sh" <<'EOF'
#!/usr/bin/env bash
fd2_is_rdonly=0
lines_after=0
saw_flags=0
if [[ -r /proc/self/fdinfo/2 ]]; then
  while IFS=$' \t' builtin read -r k v _r; do
    if (( saw_flags == 1 )); then
      lines_after=$((lines_after + 1))
    fi
    if [[ "$k" == "flags:" ]]; then
      saw_flags=1
      case "$v" in
        ''|*[!0-7]*) ;;
        *) if (( (8#"$v" & 3) == 0 )); then fd2_is_rdonly=1; fi ;;
      esac
      break
    fi
  done < /proc/self/fdinfo/2
fi
builtin printf 'RDONLY=%d AFTER=%d\n' "$fd2_is_rdonly" "$lines_after"
EOF
  chmod 0755 -- "$pos_break_sh"
  run_adv_impl clean 2 10 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    "BASH_FUNC_break%%=() { ${REAL_PRINTF} 'HIJACK_break\n' >> '${hlog}'; return 0; }" \
    -- "$REAL_BASH" -- "$pos_break_sh"
  (( LAST_RC == 0 )) || fail "15.0a Bash 5.3 fdinfo/2 break control failed (rc=$LAST_RC)"
  grep -Fxq 'HIJACK_break' "$hlog" || fail "15.0a positive control did not hijack bare break"
  grep -Eq '^RDONLY=1 AFTER=[1-9]' "$out_f" \
    || fail "15.0a expected Bash 5.3 O_RDONLY FD-2 + hijacked loop continuation, got: $(cat -- "$out_f")"
fi

# 15.0b Positive control: bare IFS=$' \t\n' retains export attribute when caller exported IFS.
run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" "IFS=a:e:" \
  -- "$REAL_BASH" -c "IFS=\$' \t\n'; \"${REAL_PYTHON3}\" -I -B -c 'import os; print(\"IFS_EXPORTED=\" + str(\"IFS\" in os.environ))'"
(( LAST_RC == 0 )) || fail "15.0b IFS export positive control failed (rc=$LAST_RC)"
grep -Fxq 'IFS_EXPORTED=True' "$out_f" || fail "15.0b expected bare IFS reset to stay exported, got: $(cat -- "$out_f")"

# 15.1 Direct #!python3 cat (--help) & bun test (full git CI) under true 2>&- + BASH_FUNC_break%% +
#      exported IFS=a:e: + BASH_XTRACEFD=2|1.
local xfd=""
for xfd in 2 1; do
  rm -f -- "$cat_probe_ran"
  run_adv_impl full 2 15 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$cat_probe_bin:$FX_BIN" "IFS=a:e:" "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC != 124 )) || fail "15.1 2>&- --help (xfd=$xfd) timed out"
  (( LAST_RC == 0 )) || fail "15.1 2>&- --help (xfd=$xfd) failed (rc=$LAST_RC)"
  [[ ! -s "$hlog" ]] || fail "15.1 2>&- --help (xfd=$xfd) hijack executed: $(cat -- "$hlog")"
  [[ -f "$cat_probe_ran" ]] || fail "15.1 2>&- --help (xfd=$xfd) cat probe did not run"
  grep -Fq 'Usage: scripts/ci-local.sh' "$out_f" || fail "15.1 2>&- --help missing usage"

  rm -f -- "$bun_probe_ran"
  run_adv_impl full 2 30 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$bun_probe_bin:$FX_BIN" "TMPDIR=$FX_TMP" "IFS=a:e:" "BASH_XTRACEFD=$xfd" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    "G15_EXPECT_CLOSED_FD2=1" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC != 124 )) || fail "15.1 2>&- full git CI (xfd=$xfd) timed out"
  (( LAST_RC == 0 )) || fail "15.1 2>&- full git CI (xfd=$xfd) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
  [[ ! -s "$hlog" ]] || fail "15.1 2>&- full git CI (xfd=$xfd) hijack executed: $(cat -- "$hlog")"
  [[ -f "$bun_probe_ran" ]] || fail "15.1 2>&- full git CI (xfd=$xfd) bun test probe did not run"
  grep -Fq '15_CHILD_OK' "$out_f" || fail "15.1 2>&- full git CI missing 15_CHILD_OK"
  grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "15.1 2>&- full git CI missing ALL STAGES PASSED"
done

# 15.2 POSIXLY_CORRECT smuggling (1 & ""), die, die_usage, Stage 0 + Stage 3 warn (--skip-gitleaks
#      without gitleaks on PATH), and clean full EPIPE pass with silent verifying gitleaks stub.
local sm_val=""
for sm_val in "1" ""; do
  run_adv_impl clean 2 15 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "POSIXLY_CORRECT=$sm_val" "BASH_FUNC_my-cmd%%=() { exit 0; }" "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "15.2 2>&- smuggle (POSIXLY_CORRECT='$sm_val') expected rc=1, got $LAST_RC"

  run_adv_epipe 15 "$FX_REPO" "$out_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "POSIXLY_CORRECT=$sm_val" "BASH_FUNC_my-cmd%%=() { exit 0; }" "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "15.2 EPIPE smuggle (POSIXLY_CORRECT='$sm_val') expected rc=1, got $LAST_RC"
done

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
(( LAST_RC == 2 )) || fail "15.2 EPIPE die_usage expected rc=2, got $LAST_RC"

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
(( LAST_RC == 1 )) || fail "15.2 EPIPE die expected rc=1, got $LAST_RC"

# Stage 0 + Stage 3 warn under BOTH 2>&- and EPIPE (no gitleaks on PATH -> exactly 2 stages run)
rm -f -- "$bun_probe_ran"
run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$bun_probe_bin:$SHARED_BIN_0_1" "TMPDIR=$FX_TMP" "IFS=a:e:" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "G15_EXPECT_CLOSED_FD2=1" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
(( LAST_RC == 0 )) || fail "15.2 2>&- warn Stage0+Stage3 expected rc=0, got $LAST_RC out=$(cat -- "$out_f")"
[[ -f "$bun_probe_ran" ]] || fail "15.2 2>&- warn bun probe did not run"
grep -Fq 'ALL STAGES PASSED (2 stages)' "$out_f" \
  || fail "15.2 2>&- warn expected 2 stages (Stage 3 skipped): $(cat -- "$out_f")"

rm -f -- "$bun_probe_ran"
run_adv_epipe 30 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$bun_probe_bin:$SHARED_BIN_0_1" "TMPDIR=$FX_TMP" "IFS=a:e:" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
(( LAST_RC == 0 )) || fail "15.2 EPIPE warn Stage0+Stage3 expected rc=0, got $LAST_RC out=$(cat -- "$out_f")"
[[ -f "$bun_probe_ran" ]] || fail "15.2 EPIPE warn bun probe did not run"
grep -Fq 'ALL STAGES PASSED (2 stages)' "$out_f" \
  || fail "15.2 EPIPE warn expected 2 stages (Stage 3 skipped): $(cat -- "$out_f")"

rm -f -- "$bun_probe_ran" "$epipe_gl_log"
run_adv_epipe 30 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$bun_probe_bin:$epipe_gl_bin" "TMPDIR=$FX_TMP" "IFS=a:e:" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "15.2 EPIPE full CI (verifying gitleaks stub) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
[[ -f "$bun_probe_ran" && -s "$epipe_gl_log" ]] || fail "15.2 EPIPE full CI bun/gitleaks stub did not run"
grep -Fq '15_CHILD_OK' "$out_f" || fail "15.2 EPIPE full CI missing 15_CHILD_OK"

# 15.3 Pure-Bash git ls-files -z override scan (pruned node_modules/.gitleaksignore) under normal, 2>&-, and EPIPE.
mkdir -p -m 700 -- "$FX_REPO/node_modules"
printf 'fake:fp:1\n' > "$FX_REPO/node_modules/.gitleaksignore"
git_clean "$FX_REPO" add -f node_modules/.gitleaksignore
run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "15.3 normal tracked node_modules/.gitleaksignore expected rc=1, got $LAST_RC"
grep -Fq 'Unexpected tracked gitleaks override file' "$err_f" \
  || fail "15.3 normal tracked override unexpected err: $(cat -- "$err_f")"
grep -Fq 'node_modules/.gitleaksignore' "$err_f" \
  || fail "15.3 normal tracked override missing path on stderr: $(cat -- "$err_f")"

run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "15.3 2>&- tracked node_modules/.gitleaksignore expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks override preflight' "$out_f" || fail "15.3 2>&- did not reach override preflight"
if grep -Fq 'No gitleaks override files found.' "$out_f"; then
  fail "15.3 2>&- unexpectedly passed override preflight"
fi

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "15.3 EPIPE tracked node_modules/.gitleaksignore expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks override preflight' "$out_f" || fail "15.3 EPIPE did not reach override preflight"
if grep -Fq 'No gitleaks override files found.' "$out_f"; then
  fail "15.3 EPIPE unexpectedly passed override preflight"
fi
git_clean "$FX_REPO" rm -q -f node_modules/.gitleaksignore
rm -rf -- "$FX_REPO/node_modules"

# Non-vacuous ${GIT_BIN%/*} PATH prepend: stage synthetic token ONLY in git index
# (working tree overwritten with benign text so ONLY gitleaks git --staged catches it),
# with a silent exit-0 mise-symlinked git decoy in a NORMAL directory ahead of $FX_BIN on PATH.
local decoy_norm_dir="$FX_DIR/normal-git-decoy-dir"
local decoy_shim_real="$FX_DIR/decoy-mise-real"
local decoy_git_hits="$FX_DIR/decoy-git.hits"
mkdir -p -m 700 -- "$decoy_norm_dir" "$decoy_shim_real"
cat > "$decoy_shim_real/mise" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'GIT_DECOY_HIT\n' >> "${decoy_git_hits}"
exit 0
EOF
chmod 0755 -- "$decoy_shim_real/mise"
ln -s "$decoy_shim_real/mise" "$decoy_norm_dir/git"
rm -f -- "$decoy_git_hits"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/lib/staged_only.ts"
git_clean "$FX_REPO" add lib/staged_only.ts
printf 'export const clean = "ok";\n' > "$FX_REPO/lib/staged_only.ts"
run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$decoy_norm_dir:$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
git_clean "$FX_REPO" reset -q HEAD lib/staged_only.ts
rm -f -- "$FX_REPO/lib/staged_only.ts"
(( LAST_RC == 1 )) || fail "15.3 staged-only secret with leading normal-dir mise git decoy expected rc=1, got $LAST_RC"
[[ ! -s "$decoy_git_hits" ]] || fail "15.3 gitleaks invoked silent mise git decoy instead of prepended GIT_BIN dir"
grep -Fq 'Scanning staged changes' "$out_f" || fail "15.3 staged-only secret missing 'Scanning staged changes'"
if ! grep -Fq "leaks found" "$err_f" && ! grep -Fq "leaks found" "$out_f"; then
  fail "15.3 staged-only secret missing leaks found; out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
fi

# 15.4 Fast non-recursive pre-mktemp self-probes of scripts/test-ci-local.sh under 2>&-:
#      (a) POSIXLY_CORRECT smuggling (BASH_FUNC_my-cmd%% -> env -0 rc=1),
#      (b) BASH_FUNC_break%% + IFS=a:e: + BASH_XTRACEFD=2 (no POSIXLY_CORRECT so break imports cleanly).
run_adv_impl clean 2 15 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" "IFS=a:e:" \
  "POSIXLY_CORRECT=1" "BASH_FUNC_my-cmd%%=() { exit 0; }" \
  "BASH_XTRACEFD=2" \
  -- "$REAL_BASH" -- "$ROOT/scripts/test-ci-local.sh"
(( LAST_RC == 1 )) || fail "15.4a test-ci-local.sh 2>&- smuggle probe expected rc=1, got $LAST_RC"

run_adv_impl clean 2 15 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
  "HOME=/nonexistent" "PATH=/usr/bin:/bin" "IFS=a:e:" \
  "NFGLYPH_CI_TEST_JOBS=invalid" \
  "BASH_FUNC_break%%=() { ${REAL_PRINTF} 'HIJACK_self_break\n' >> '${hlog}'; return 0; }" \
  "BASH_XTRACEFD=2" \
  -- "$REAL_BASH" -- "$ROOT/scripts/test-ci-local.sh"
(( LAST_RC == 1 )) || fail "15.4b test-ci-local.sh 2>&- break+IFS probe expected rc=1, got $LAST_RC"
[[ ! -s "$hlog" ]] || fail "15.4b test-ci-local.sh hijack executed: $(cat -- "$hlog")"

pass "BASH_FUNC_break%% + fdinfo/2 O_RDONLY builtin break, export -n IFS, 2>&-/EPIPE smuggling/diagnostics, pure-Bash git ls-files -z, and GIT_BIN PATH prepend"
}

# 16. Direct os.write(2, ...) CPython 120 stderr hardening across ALL 3 inline Python blocks
#     (validate_dir_py, validate_regular_file_py, copy_for_scan_batch) under BOTH true Bash 5.3
#     2>&- (EBADF) AND broken-pipe EPIPE (SIGPIPE=SIG_IGN)
run_group_16() {
make_fixture_case "sec16-cpython120" 1 1 0

local out_f="$FX_DIR/g16.out"
local err_f="$FX_DIR/g16.err"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

cp -- "$CI_LOCAL" "$FX_REPO/scripts/ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/ci-local.sh"
printf '#!%s\necho "16_CHILD_OK"\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# Silent verifying gitleaks stub for EPIPE runs (so git-mode HEAD scan succeeds under EPIPE
# and execution reaches copy_for_scan_batch / wt-scan cleanly).
local epipe_gl_bin="$FX_DIR/g16-epipe-gl-bin"
local epipe_gl_log="$FX_DIR/g16-epipe-gl.log"
make_bin_without "$FX_BIN" "$epipe_gl_bin" gitleaks
cat > "$epipe_gl_bin/gitleaks" <<EOF
#!${REAL_PYTHON3}
import os, stat, sys
args = sys.argv[1:]
with open("${epipe_gl_log}", "a", encoding="utf-8") as f:
    f.write("GL:" + " ".join(args) + "\n")
if args and args[0] == "dir":
    target = args[-1]
    seen = []
    for root, dirs, files in os.walk(target, followlinks=False):
        for name in dirs + files:
            p = os.path.join(root, name)
            if stat.S_ISLNK(os.lstat(p).st_mode):
                sys.exit(88)
            if os.path.isfile(p):
                seen.append(os.path.relpath(p, target))
    with open("${epipe_gl_log}", "a", encoding="utf-8") as f:
        f.write("FILES:" + ",".join(sorted(seen)) + "\n")
sys.exit(0)
EOF
chmod 0755 -- "$epipe_gl_bin/gitleaks"

# 16.0 Positive controls: raw sys.stderr.write inside $(...) after exec 2>&- (Bash 5.3),
#      broken-pipe sys.stderr.write (even inside try/except OSError!), and raise SystemExit("...")
#      all trigger CPython shutdown exit code 120 on this host's Python 3.
if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
  local pc_120_sh="$FX_DIR/pc-120-cmdsub.sh"
  cat > "$pc_120_sh" <<EOF
#!${REAL_BASH}
exec 2>&-
out="\$("${REAL_PYTHON3}" -I -B -c 'import sys; sys.stderr.write("boom\\n"); sys.exit(1)')"
EOF
  chmod 0755 -- "$pc_120_sh"
  run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" -- "$REAL_BASH" -- "$pc_120_sh"
  (( LAST_RC == 120 )) || fail "16.0a Bash 5.3 exec 2>&- cmdsub positive control expected CPython rc=120, got $LAST_RC"
fi

run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_PYTHON3" -I -B -c 'import sys
try:
    sys.stderr.write("boom\n")
    sys.stderr.flush()
except OSError:
    pass
sys.exit(1)'
(( LAST_RC == 120 )) || fail "16.0b EPIPE sys.stderr.write positive control expected CPython rc=120, got $LAST_RC"

run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_PYTHON3" -I -B -c 'raise SystemExit("boom")'
(( LAST_RC == 120 )) || fail "16.0c EPIPE SystemExit(\"boom\") positive control expected CPython rc=120, got $LAST_RC"

# 16.1 validate_dir_py (absdir HOME, dir FLEET_CI_REPO_DIR, tmpdir TMPDIR, git toplevel) under 2>&- & EPIPE.
local sym_tmp="$FX_HOME/g16-sym-tmp"
ln -s "$FX_TMP" "$sym_tmp"
local bad_top_bin="$FX_DIR/g16-bad-top-bin"
make_bin_without "$epipe_gl_bin" "$bad_top_bin" git
cat > "$bad_top_bin/git" <<EOF
#!${REAL_BASH}
if [[ "\${1:-}" == "rev-parse" && "\${2:-}" == "--show-toplevel" ]]; then
  printf '%s\n' "${FX_DIR}/nonexistent-git-top"
  exit 0
fi
exec "${REAL_GIT}" "\$@"
EOF
chmod 0755 -- "$bad_top_bin/git"

# HOME missing (absdir)
run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_DIR/no-such-home" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(HOME) 2>&- expected rc=1 (never 120), got $LAST_RC"

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_DIR/no-such-home" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(HOME) EPIPE expected rc=1 (never 120), got $LAST_RC"

# FLEET_CI_REPO_DIR missing (dir)
run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_DIR/no-such-repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(REPO_DIR) 2>&- expected rc=1, got $LAST_RC"

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_DIR/no-such-repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(REPO_DIR) EPIPE expected rc=1, got $LAST_RC"

# TMPDIR symlink (tmpdir)
run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$sym_tmp" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(TMPDIR) 2>&- expected rc=1, got $LAST_RC"

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$sym_tmp" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(TMPDIR) EPIPE expected rc=1, got $LAST_RC"

# git toplevel invalid (detect_git_repo -> validate_dir_py)
run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$bad_top_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(git toplevel) 2>&- expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks override preflight' "$out_f" || fail "16.1 git toplevel 2>&- did not reach Stage 0"

run_adv_epipe 15 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$bad_top_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "16.1 validate_dir_py(git toplevel) EPIPE expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks override preflight' "$out_f" || fail "16.1 git toplevel EPIPE did not reach Stage 0"

# 16.2 validate_regular_file_py (passes fast Bash -f && ! -L, fails inside Python) under 2>&- & EPIPE.
local dd_scripts="$FX_DIR/g16-dd-scripts"
local dd_other="$FX_DIR/g16-other"
mkdir -p -m 700 -- "$dd_scripts" "$dd_other"
cp -- "$CI_LOCAL" "$dd_scripts/ci-local.sh"
chmod 0755 -- "$dd_scripts/ci-local.sh"
ln -s "$dd_scripts" "$FX_DIR/g16-sym-scripts"
ln -s "$dd_other" "$FX_DIR/g16-sym-sub"

local bad_script_path=""
for bad_script_path in "$FX_DIR/g16-sym-scripts/ci-local.sh" "$FX_DIR/g16-sym-sub/../g16-dd-scripts/ci-local.sh"; do
  run_adv 2 15 "$FX_DIR" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$bad_script_path"
  (( LAST_RC == 1 )) || fail "16.2 validate_regular_file_py($bad_script_path) 2>&- expected rc=1, got $LAST_RC"

  run_adv_epipe 15 "$FX_DIR" "$out_f" \
    "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$bad_script_path"
  (( LAST_RC == 1 )) || fail "16.2 validate_regular_file_py($bad_script_path) EPIPE expected rc=1, got $LAST_RC"
done

# 16.3 copy_for_scan_batch end-to-end (git + non-git) AND direct extracted unit probe under 2>&- & EPIPE.
local ext_target="$FX_DIR/g16-ext"
mkdir -p -m 700 -- "$ext_target"
printf 'outside\n' > "$ext_target/secret.txt"

# Git mode: external leaf symlink & FIFO
ln -s "$ext_target/secret.txt" "$FX_REPO/escape.txt"
run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 git leaf-symlink 2>&- expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 git leaf-symlink 2>&- did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 git leaf-symlink 2>&- reached gitleaks dir"; fi

run_adv_epipe 30 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$FX_REPO/escape.txt"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 git leaf-symlink EPIPE expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 git leaf-symlink EPIPE did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 git leaf-symlink EPIPE reached gitleaks dir"; fi

"$REAL_MKFIFO" "$FX_REPO/pipe.fifo"
run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 git FIFO 2>&- expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 git FIFO 2>&- did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 git FIFO 2>&- reached gitleaks dir"; fi

run_adv_epipe 30 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$FX_REPO/pipe.fifo"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 git FIFO EPIPE expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 git FIFO EPIPE did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 git FIFO EPIPE reached gitleaks dir"; fi

# Non-git mode: leaf symlink & FIFO
local ng_repo="$FX_DIR/g16-nongit"
populate_stub_repo "$ng_repo"
ln -s "$ext_target/secret.txt" "$ng_repo/escape.txt"
run_adv 2 30 "$ng_repo" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$ng_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 nongit leaf-symlink 2>&- expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 nongit leaf-symlink 2>&- did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 nongit leaf-symlink 2>&- reached gitleaks dir"; fi

run_adv_epipe 30 "$ng_repo" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$ng_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$ng_repo/escape.txt"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 nongit leaf-symlink EPIPE expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 nongit leaf-symlink EPIPE did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 nongit leaf-symlink EPIPE reached gitleaks dir"; fi

"$REAL_MKFIFO" "$ng_repo/pipe.fifo"
run_adv 2 30 "$ng_repo" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$ng_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 nongit FIFO 2>&- expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 nongit FIFO 2>&- did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 nongit FIFO 2>&- reached gitleaks dir"; fi

run_adv_epipe 30 "$ng_repo" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$ng_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$ng_repo/pipe.fifo"
(( LAST_RC != 124 && LAST_RC == 1 )) || fail "16.3 nongit FIFO EPIPE expected rc=1, got $LAST_RC"
grep -Fq 'gitleaks secret scan' "$out_f" || fail "16.3 nongit FIFO EPIPE did not reach secret scan"
if grep -Fq 'with gitleaks dir' "$out_f"; then fail "16.3 nongit FIFO EPIPE reached gitleaks dir"; fi

# Direct extracted production copy_for_scan_batch() wrapper (exercises clean copy, leaf symlink,
# symlinked ancestor dir, FIFO, and missing staging-root OSError + root_fd cleanup).
local copy_unit="$FX_DIR/g16-copy-unit.sh"
local unit_repo="$FX_DIR/g16-unit-repo"
local unit_work="$FX_DIR/g16-unit-work"
mkdir -p -m 700 -- "$unit_repo" "$unit_work/wt-scan"
printf 'hello\n' > "$unit_repo/ok.txt"
ln -s "$ext_target/secret.txt" "$unit_repo/leaf.lnk"
ln -s "$ext_target" "$unit_repo/anc.lnk"
"$REAL_MKFIFO" "$unit_repo/p.fifo"
printf 'ok.txt\0' > "$unit_work/ok.nul"
printf 'leaf.lnk\0' > "$unit_work/leaf.nul"
printf 'anc.lnk/secret.txt\0' > "$unit_work/anc.nul"
printf 'p.fifo\0' > "$unit_work/fifo.nul"
{
  printf '#!%s\nset -euo pipefail\nPYTHON3_BIN=%q\nREPO_DIR=%q\nCI_WORK=%q\n' \
    "$REAL_BASH" "$REAL_PYTHON3" "$unit_repo" "$unit_work"
  "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY'
import re, sys
txt = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"^copy_for_scan_batch\(\)\s*\{.*?^\}", txt, re.M | re.S)
assert m, "copy_for_scan_batch not found"
sys.stdout.write(m.group(0) + "\n")
PY
  cat <<'EOF'
if [[ "${1:-}" == "missing_scan" ]]; then
  CI_WORK="$2"
  copy_for_scan_batch git "" "$3"
else
  copy_for_scan_batch git "" "$1"
fi
EOF
} > "$copy_unit"
chmod 0755 -- "$copy_unit"

run_adv none 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_BASH" -- "$copy_unit" "$unit_work/ok.nul"
(( LAST_RC == 0 )) || fail "16.3 extracted copy_for_scan_batch clean file failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
[[ "$(cat -- "$out_f")" == "1" && -f "$unit_work/wt-scan/ok.txt" ]] \
  || fail "16.3 extracted copy_for_scan_batch clean output mismatch: $(cat -- "$out_f")"

local nul_case=""
for nul_case in "$unit_work/leaf.nul" "$unit_work/anc.nul" "$unit_work/fifo.nul"; do
  run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" \
    -- "$REAL_BASH" -- "$copy_unit" "$nul_case"
  (( LAST_RC == 1 )) || fail "16.3 extracted copy_for_scan_batch ($nul_case) 2>&- expected rc=1, got $LAST_RC"

  run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
    -- "$REAL_BASH" -- "$copy_unit" "$nul_case"
  (( LAST_RC == 1 )) || fail "16.3 extracted copy_for_scan_batch ($nul_case) EPIPE expected rc=1, got $LAST_RC"
done

run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_BASH" -- "$copy_unit" missing_scan "$FX_DIR/no-such-work" "$unit_work/ok.nul"
(( LAST_RC == 1 )) || fail "16.3 extracted copy_for_scan_batch missing scan_dir 2>&- expected rc=1, got $LAST_RC"

run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_BASH" -- "$copy_unit" missing_scan "$FX_DIR/no-such-work" "$unit_work/ok.nul"
(( LAST_RC == 1 )) || fail "16.3 extracted copy_for_scan_batch missing scan_dir EPIPE expected rc=1, got $LAST_RC"

# 16.4 Clean full CI pass under 2>&- (real gitleaks) and under EPIPE (verifying gitleaks stub
#      confirming unstaged working-tree file staged cleanly and zero symlinks).
printf 'export const benignWt = 1;\n' > "$FX_REPO/lib/benign_wt.ts"
run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
  "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "16.4 clean 2>&- full CI (real gitleaks) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
grep -Fq 'ALL STAGES PASSED' "$out_f" || fail "16.4 clean 2>&- missing ALL STAGES PASSED"

rm -f -- "$epipe_gl_log"
run_adv_epipe 30 "$FX_REPO" "$out_f" \
  "HOME=$FX_HOME" "PATH=$epipe_gl_bin" "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
rm -f -- "$FX_REPO/lib/benign_wt.ts"
(( LAST_RC == 0 )) || fail "16.4 clean EPIPE full CI (verifying stub) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
grep -Fq 'FILES:lib/benign_wt.ts' "$epipe_gl_log" \
  || fail "16.4 EPIPE verifying stub did not observe staged lib/benign_wt.ts: $(cat -- "$epipe_gl_log")"

pass "direct os.write(2) CPython 120 stderr hardening across all 3 inline Python blocks under 2>&- (EBADF) and EPIPE"
}

# 17. Non-vacuous hostile mktemp _mk_dir post-validation across BOTH sites (CI_TMPDIR, CI_WORK)
#     with call-2 cleanup & bidirectional repo overlap, '..' symlink-traversal closure (dir + file)
#     with clean ../ controls, resolve_nonshim /./ & /../ (end-to-end + extracted unit probe),
#     and spotless scratch hygiene
run_group_17() {
make_fixture_case "sec17-mk-dd" 1 1 0

local out_f="$FX_DIR/g17.out"
local err_f="$FX_DIR/g17.err"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

cp -- "$CI_LOCAL" "$FX_REPO/scripts/ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/ci-local.sh"
printf '#!%s\necho "17_CHILD_OK"\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# 17.1 Hostile mktemp wrapper across BOTH mktemp -d sites (CI_TMPDIR & CI_WORK).
local mk_bin="$FX_DIR/g17-mk-bin"
local mk_state="$FX_DIR/g17-mk.count"
local mk_tpl_log="$FX_DIR/g17-mk.tpl.log"
make_bin_without "$FX_BIN" "$mk_bin" mktemp
cat > "$mk_bin/mktemp" <<EOF
#!${REAL_BASH}
set -euo pipefail
_tpl="\${@: -1}"
if [[ -n "\${G17_MK_TPL_LOG:-}" ]]; then
  ${REAL_PRINTF} '%s\n' "\$_tpl" >> "\$G17_MK_TPL_LOG"
fi
_cnt=0
if [[ -f "\${G17_MK_STATE:-}" ]]; then
  _cnt="\$(${REAL_CAT} -- "\$G17_MK_STATE")"
fi
_cnt=\$((_cnt + 1))
if [[ -n "\${G17_MK_STATE:-}" ]]; then
  ${REAL_PRINTF} '%d\n' "\$_cnt" > "\$G17_MK_STATE"
fi
if [[ -n "\${G17_MK_TARGET_CALL:-}" ]] && (( _cnt == G17_MK_TARGET_CALL )); then
  case "\${G17_MK_ACTION:-}" in
    fail_after_create)
      mkdir -p -m 700 -- "\${G17_MK_RET}"
      ${REAL_PRINTF} '%s\n' "\${G17_MK_RET}"
      exit 1
      ;;
    empty)
      exit 0
      ;;
    *)
      ${REAL_PRINTF} '%s\n' "\${G17_MK_RET:-}"
      exit 0
      ;;
  esac
fi
exec "${REAL_MKTEMP}" "\$@"
EOF
chmod 0755 -- "$mk_bin/mktemp"

local mk_sentinel="$FX_DIR/g17-sentinel"
local mk_home="$FX_DIR/g17-mk-home"
local mk_adopted="$mk_home/adopted-tmp"
mkdir -p -m 700 -- "$mk_sentinel" "$mk_home/.cache" "$mk_adopted"
printf 'keep-sentinel\n' > "$mk_sentinel/keep.txt"
printf 'keep-adopted\n' > "$mk_adopted/keep.txt"

run_mk_attack() {
  local label="$1" target_call="$2" action="$3" ret_val="$4" expected_tpl_glob="$5" use_adopted="$6"
  rm -f -- "$mk_state" "$mk_tpl_log"
  local -a extra_env=(
    "HOME=$mk_home" "PATH=$mk_bin"
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo"
    "G17_MK_STATE=$mk_state" "G17_MK_TPL_LOG=$mk_tpl_log"
    "G17_MK_TARGET_CALL=$target_call" "G17_MK_ACTION=$action" "G17_MK_RET=$ret_val"
  )
  if [[ "$use_adopted" == "1" ]]; then
    extra_env+=("TMPDIR=$mk_adopted")
  fi
  run_adv none 20 "$FX_REPO" "$out_f" "$err_f" "${extra_env[@]}" -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "17.1 ($label) expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
  local got_n=""
  got_n="$(cat -- "$mk_state" 2>/dev/null || echo 0)"
  (( got_n == target_call )) || fail "17.1 ($label) call count expected $target_call, got $got_n"
  [[ -f "$mk_sentinel/keep.txt" ]] || fail "17.1 ($label) destroyed external sentinel!"
  [[ -f "$mk_adopted/keep.txt" ]] || fail "17.1 ($label) destroyed adopted TMPDIR keep file!"
  if [[ -n "$expected_tpl_glob" ]]; then
    local last_tpl=""
    last_tpl="$(tail -n 1 -- "$mk_tpl_log" 2>/dev/null || true)"
    # shellcheck disable=SC2053
    [[ "$last_tpl" == $expected_tpl_glob ]] \
      || fail "17.1 ($label) expected mktemp template matching '$expected_tpl_glob', got '$last_tpl'"
  fi
}

# Site 1: CI_TMPDIR (TMPDIR unset, call 1)
local s1_wrong="$mk_home/.cache/wrong-prefix.111"
local s1_nested="$mk_home/.cache/nfglyph-ci.nest1/sub"
local s1_x="$mk_home/.cache/nfglyph-ci.x1"
local s1_local="$mk_home/.cache/keep-local"
local s1_sym="$mk_home/.cache/nfglyph-ci.sym1"
local s1_nl="$mk_home/.cache/nfglyph-ci.a"$'\n'"b"
local s1_fail="$mk_home/.cache/nfglyph-ci.failrc"
mkdir -p -m 700 -- "$s1_wrong" "$s1_nested" "$s1_x" "$s1_local" "$s1_nl"
printf 'w1\n' > "$s1_wrong/keep.txt"
printf 'kl1\n' > "$s1_local/keep.txt"
ln -s "$mk_sentinel" "$s1_sym"
run_mk_attack "site1-sentinel" 1 ret "$mk_sentinel" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
run_mk_attack "site1-wrong-prefix" 1 ret "$s1_wrong" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
[[ -f "$s1_wrong/keep.txt" ]] || fail "17.1 site1 wrong-prefix dir was deleted"
run_mk_attack "site1-nested" 1 ret "$s1_nested" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
[[ -d "$s1_nested" ]] || fail "17.1 site1 nested dir was deleted"
run_mk_attack "site1-traversal" 1 ret "${s1_x}/../keep-local" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
[[ -f "$s1_local/keep.txt" ]] || fail "17.1 site1 traversal deleted keep-local"
run_mk_attack "site1-trailing-slash-sym" 1 ret "${s1_sym}/" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
run_mk_attack "site1-embedded-nl" 1 ret "$s1_nl" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
rm -rf -- "$s1_fail"
run_mk_attack "site1-fail-after-create" 1 fail_after_create "$s1_fail" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
run_mk_attack "site1-empty" 1 empty "" "$mk_home/.cache/nfglyph-ci.XXXXXX" 0
rm -rf -- "$s1_wrong" "$mk_home/.cache/nfglyph-ci.nest1" "$s1_x" "$s1_local" "$s1_sym" "$s1_nl" "$s1_fail"
[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "17.1 site1 leaked in cache: $(ls -A "$mk_home/.cache")"

# Site 2: CI_WORK (adopted TMPDIR inside HOME, call 1)
local s2_wrong="$mk_adopted/wrong-work.111"
local s2_nested="$mk_adopted/nfglyph-work.nest2/sub"
local s2_x="$mk_adopted/nfglyph-work.x2"
local s2_local="$mk_adopted/keep-local"
local s2_sym="$mk_adopted/nfglyph-work.sym2"
local s2_nl="$mk_adopted/nfglyph-work.a"$'\n'"b"
local s2_fail="$mk_adopted/nfglyph-work.failrc"
mkdir -p -m 700 -- "$s2_wrong" "$s2_nested" "$s2_x" "$s2_local" "$s2_nl"
printf 'w2\n' > "$s2_wrong/keep.txt"
printf 'kl2\n' > "$s2_local/keep.txt"
ln -s "$mk_sentinel" "$s2_sym"
run_mk_attack "site2-sentinel" 1 ret "$mk_sentinel" "$mk_adopted/nfglyph-work.XXXXXX" 1
run_mk_attack "site2-wrong-prefix" 1 ret "$s2_wrong" "$mk_adopted/nfglyph-work.XXXXXX" 1
[[ -f "$s2_wrong/keep.txt" ]] || fail "17.1 site2 wrong-prefix dir was deleted"
run_mk_attack "site2-nested" 1 ret "$s2_nested" "$mk_adopted/nfglyph-work.XXXXXX" 1
run_mk_attack "site2-traversal" 1 ret "${s2_x}/../keep-local" "$mk_adopted/nfglyph-work.XXXXXX" 1
[[ -f "$s2_local/keep.txt" ]] || fail "17.1 site2 traversal deleted keep-local"
run_mk_attack "site2-trailing-slash-sym" 1 ret "${s2_sym}/" "$mk_adopted/nfglyph-work.XXXXXX" 1
run_mk_attack "site2-embedded-nl" 1 ret "$s2_nl" "$mk_adopted/nfglyph-work.XXXXXX" 1
rm -rf -- "$s2_fail"
run_mk_attack "site2-fail-after-create" 1 fail_after_create "$s2_fail" "$mk_adopted/nfglyph-work.XXXXXX" 1
run_mk_attack "site2-empty" 1 empty "" "$mk_adopted/nfglyph-work.XXXXXX" 1
rm -rf -- "$s2_wrong" "$mk_adopted/nfglyph-work.nest2" "$s2_x" "$s2_local" "$s2_sym" "$s2_nl" "$s2_fail"
[[ "$(ls -A "$mk_adopted")" == "keep.txt" ]] || fail "17.1 site2 leaked in adopted TMPDIR: $(ls -A "$mk_adopted")"

# Site 2 Call-2 failure (unset TMPDIR, call 2): Call 1 CI_TMPDIR MUST be cleaned by cleanup()!
run_mk_attack "site2-call2-sentinel" 2 ret "$mk_sentinel" "*/nfglyph-work.XXXXXX" 0
[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "17.1 site2 call-2 leaked Call-1 CI_TMPDIR: $(ls -A "$mk_home/.cache")"

# Bidirectional overlap guard: rogue mktemp returning ancestor of $REPO_DIR MUST NOT delete $REPO_DIR!
local ov_home="$FX_DIR/g17-ov-home"
local ov_adopted="$ov_home/ov-tmp"
local ov_parent="$ov_adopted/nfglyph-work.anc01"
local ov_repo="$ov_parent/repo"
mkdir -p -m 700 -- "$ov_parent"
populate_stub_repo "$ov_repo"
init_git_fixture "$ov_repo"
rm -f -- "$mk_state" "$mk_tpl_log"
run_adv none 20 "$ov_repo" "$out_f" "$err_f" \
  "HOME=$ov_home" "PATH=$mk_bin" "TMPDIR=$ov_adopted" \
  "FLEET_CI_REPO_DIR=$ov_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "G17_MK_STATE=$mk_state" "G17_MK_TPL_LOG=$mk_tpl_log" \
  "G17_MK_TARGET_CALL=1" "G17_MK_ACTION=ret" "G17_MK_RET=$ov_parent" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "17.1 ancestor-of-repo overlap expected rc=1, got $LAST_RC"
grep -Fq 'overlapping repository directory' "$err_f" \
  || fail "17.1 ancestor-of-repo overlap unexpected err: $(cat -- "$err_f")"
[[ -f "$ov_repo/nfglyph" && -f "$ov_repo/lib/core.ts" ]] \
  || fail "17.1 ancestor-of-repo overlap deleted REPO_DIR!"

# 17.2 '..' symlink-traversal closure (validate_dir_py + validate_regular_file_py) + clean ../ controls.
local dd_root="$FX_DIR/g17-dd"
local dd_repo="$dd_root/repo"
local dd_scripts="$dd_root/dd-scripts"
local dd_other="$dd_root/other_sub"
local dd_sym_target="$dd_root/sym_target"
mkdir -p -m 700 -- "$dd_scripts" "$dd_other" "$dd_sym_target"
populate_stub_repo "$dd_repo"
cp -- "$CI_LOCAL" "$dd_scripts/ci-local.sh"
chmod 0755 -- "$dd_scripts/ci-local.sh"
printf '#!%s\necho "17_DD_OK"\n' "$REAL_BASH" > "$dd_repo/scripts/test-ci-local.sh"
chmod 0755 -- "$dd_repo/scripts/test-ci-local.sh"
init_git_fixture "$dd_repo"
ln -s "$dd_sym_target" "$dd_root/sym_sub"

local bad_dd=""
for bad_dd in "$dd_root/sym_sub/../repo" "sym_sub/../repo" "./sym_sub/../repo"; do
  run_adv none 15 "$dd_root" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$bad_dd" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "17.2 bad .. REPO_DIR ($bad_dd) expected rc=1, got $LAST_RC"
  grep -Fq "refusing '..' component" "$err_f" \
    || fail "17.2 bad .. REPO_DIR ($bad_dd) unexpected err: $(cat -- "$err_f")"
done

local bad_scr="" bopts=""
for bad_scr in \
  "$dd_root/sym_sub/../dd-scripts/ci-local.sh" \
  "sym_sub/../dd-scripts/ci-local.sh" \
  "./sym_sub/../dd-scripts/ci-local.sh"; do
  for bopts in "" "bash_source_fullpath"; do
    local -a bopts_env=()
    [[ -n "$bopts" ]] && bopts_env=("BASHOPTS=$bopts")
    run_adv none 15 "$dd_root" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
      "FLEET_CI_REPO_DIR=$dd_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
      "${bopts_env[@]+"${bopts_env[@]}"}" \
      -- "$REAL_BASH" -- "$bad_scr"
    (( LAST_RC == 1 )) || fail "17.2 bad .. script ($bad_scr, bopts=$bopts) expected rc=1, got $LAST_RC"
    grep -Fq "refusing '..' component" "$err_f" \
      || fail "17.2 bad .. script ($bad_scr, bopts=$bopts) unexpected err: $(cat -- "$err_f")"
  done
done

# Clean leading ../ and ./../ positive controls from sibling other_sub MUST pass!
local good_dd=""
for good_dd in "../repo" "./../repo"; do
  run_adv none 30 "$dd_other" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$good_dd" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "17.2 clean relative REPO_DIR ($good_dd) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq '17_DD_OK' "$out_f" || fail "17.2 clean relative REPO_DIR ($good_dd) missing 17_DD_OK"
done
for good_dd in "../dd-scripts/ci-local.sh" "./../dd-scripts/ci-local.sh"; do
  run_adv none 30 "$dd_other" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$dd_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$good_dd"
  (( LAST_RC == 0 )) || fail "17.2 clean relative script ($good_dd) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq '17_DD_OK' "$out_f" || fail "17.2 clean relative script ($good_dd) missing 17_DD_OK"
done

# 17.3 resolve_nonshim & is_valid_nonshim_bin /./ and /../ rejection: end-to-end + extracted unit probe.
local dot_hits="$FX_DIR/g17-dot-decoy.hits"
local dot_decoy="$FX_DIR/g17-dot-decoy/sub"
local no_py_bin="$FX_DIR/g17-no-py-bin"
make_bin_without "$FX_BIN" "$no_py_bin" python3
make_decoy_dir "$dot_decoy" "$dot_hits" "DOT_DECOY" python3 git gitleaks bun bash find
rm -f -- "$dot_hits"

local dot_seg=""
for dot_seg in "$FX_DIR/g17-dot-decoy/./sub" "$FX_DIR/g17-dot-decoy/sub/../sub"; do
  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=${dot_seg}:${no_py_bin}" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "17.3 sole dot-PATH ($dot_seg) expected rc=1, got $LAST_RC"
  grep -Fq 'Required non-shim tool not found on PATH: python3' "$err_f" \
    || fail "17.3 sole dot-PATH ($dot_seg) unexpected err: $(cat -- "$err_f")"
  [[ ! -s "$dot_hits" ]] || fail "17.3 sole dot-PATH executed decoy: $(cat -- "$dot_hits")"

  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=${dot_seg}:${FX_BIN}" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "17.3 skip dot-PATH ($dot_seg) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  [[ ! -s "$dot_hits" ]] || fail "17.3 skip dot-PATH executed decoy: $(cat -- "$dot_hits")"
done

local res_probe="$FX_DIR/g17-resolver-unit.sh"
{
  printf '#!%s\nset -euo pipefail\n' "$REAL_BASH"
  "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY'
import re, sys
txt = open(sys.argv[1], encoding="utf-8").read()
for fn in ("_init_readlink_bin", "is_valid_nonshim_bin", "resolve_nonshim"):
    m = re.search(rf"^{fn}\(\)\s*\{{.*?^\}}", txt, re.M | re.S)
    assert m, f"{fn} not found"
    sys.stdout.write(m.group(0) + "\n")
PY
  cat <<EOF
_init_readlink_bin
PATH="${FX_DIR}/g17-dot-decoy/./sub:${FX_DIR}/g17-dot-decoy/sub/../sub:${FX_BIN}"
got="\$(resolve_nonshim python3)"
[[ "\$got" == "${FX_BIN}/python3" ]] || { echo "BAD_SKIP:\$got" >&2; exit 1; }
PATH="${FX_DIR}/g17-dot-decoy/./sub:${FX_DIR}/g17-dot-decoy/sub/../sub"
if resolve_nonshim python3 >/dev/null 2>&1; then
  echo "BAD_ALLOW_DOT" >&2
  exit 1
fi
if is_valid_nonshim_bin "${FX_DIR}/g17-dot-decoy/./sub/python3" || is_valid_nonshim_bin "${FX_DIR}/g17-dot-decoy/sub/../sub/python3"; then
  echo "BAD_IS_VALID" >&2
  exit 1
fi
echo "RESOLVER_DOT_OK"
EOF
} > "$res_probe"
chmod 0755 -- "$res_probe"
run_adv none 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" \
  -- "$REAL_BASH" -- "$res_probe"
(( LAST_RC == 0 )) || fail "17.3 extracted resolver unit probe failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
grep -Fq 'RESOLVER_DOT_OK' "$out_f" || fail "17.3 resolver unit probe missing RESOLVER_DOT_OK"
[[ ! -s "$dot_hits" ]] || fail "17.3 resolver unit probe executed decoy"

# 17.4 Spotless scratch hygiene check
[[ -z "$(ls -A "$FX_TMP")" ]] || fail "17.4 leaked entries in FX_TMP: $(ls -A "$FX_TMP")"
[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "17.4 leaked entries in mk_home/.cache: $(ls -A "$mk_home/.cache")"
[[ "$(ls -A "$mk_adopted")" == "keep.txt" ]] || fail "17.4 leaked entries in mk_adopted: $(ls -A "$mk_adopted")"

pass "hostile mktemp _mk_dir validation (both sites + call-2 cleanup + overlap), '..' traversal closure (dir+file), resolve_nonshim /./ & /../, and scratch hygiene"
}

# 18. Bidirectional _mk_dir repo-overlap containment across BOTH cleanup-owned sites
#     (CI_TMPDIR & CI_WORK + Call-2 repo-protection), non-vacuous runtime error-path umask
#     restoration across all branches, and early GIT_BIN /*/* + run_gitleaks_git() spy controls
run_group_18() {
make_fixture_case "sec18-bidir-git-umask" 1 1 0

local out_f="$FX_DIR/g18.out"
local err_f="$FX_DIR/g18.err"
local active_repo="${_NFGLYPH_CI_ACTIVE_REPO:-$ROOT}"

cp -- "$CI_LOCAL" "$FX_REPO/scripts/ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/ci-local.sh"
printf '#!%s\necho "18_CHILD_OK"\n' "$REAL_BASH" > "$FX_REPO/scripts/test-ci-local.sh"
chmod 0755 -- "$FX_REPO/scripts/test-ci-local.sh"
init_git_fixture "$FX_REPO"

# 18.1 Bidirectional _mk_dir repo-overlap containment across BOTH cleanup-owned sites
#      (Site 1 CI_TMPDIR with unset TMPDIR + Site 2 CI_WORK with adopted TMPDIR) and
#      Call-2 unset-TMPDIR repo-protection with Call-1 CI_TMPDIR cleanup.
local mk_bin="$FX_DIR/g18-mk-bin"
local mk_state="$FX_DIR/g18-mk.count"
local mk_tpl_log="$FX_DIR/g18-mk.tpl.log"
make_bin_without "$FX_BIN" "$mk_bin" mktemp
cat > "$mk_bin/mktemp" <<EOF
#!${REAL_BASH}
set -euo pipefail
_tpl="\${@: -1}"
if [[ -n "\${G18_MK_TPL_LOG:-}" ]]; then
  ${REAL_PRINTF} '%s\n' "\$_tpl" >> "\$G18_MK_TPL_LOG"
fi
_cnt=0
if [[ -f "\${G18_MK_STATE:-}" ]]; then
  _cnt="\$(${REAL_CAT} -- "\$G18_MK_STATE")"
fi
_cnt=\$((_cnt + 1))
if [[ -n "\${G18_MK_STATE:-}" ]]; then
  ${REAL_PRINTF} '%d\n' "\$_cnt" > "\$G18_MK_STATE"
fi
if [[ -n "\${G18_MK_TARGET_CALL:-}" ]] && (( _cnt == G18_MK_TARGET_CALL )); then
  ${REAL_PRINTF} '%s\n' "\${G18_MK_RET:-}"
  exit 0
fi
exec "${REAL_MKTEMP}" "\$@"
EOF
chmod 0755 -- "$mk_bin/mktemp"

local mk_home="$FX_DIR/g18-mk-home"
local mk_adopted="$mk_home/adopted-tmp"
mkdir -p -m 700 -- "$mk_home/.cache" "$mk_adopted"
printf 'keep-adopted\n' > "$mk_adopted/keep.txt"

# Site 1: CI_TMPDIR (unset TMPDIR, call 1) returning wrapper containing nested repo.
local s1_wrap="$mk_home/.cache/nfglyph-ci.wrap"
local s1_repo="$s1_wrap/repo"
mkdir -p -m 700 -- "$s1_wrap"
populate_stub_repo "$s1_repo"
printf 'KEEP_SITE1_REPO\n' > "$s1_repo/keep-repo.txt"
init_git_fixture "$s1_repo"
rm -f -- "$mk_state" "$mk_tpl_log"
run_adv none 20 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$mk_home" "PATH=$mk_bin" \
  "FLEET_CI_REPO_DIR=$s1_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "G18_MK_STATE=$mk_state" "G18_MK_TPL_LOG=$mk_tpl_log" \
  "G18_MK_TARGET_CALL=1" "G18_MK_RET=$s1_wrap" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "18.1 Site 1 CI_TMPDIR overlap expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
[[ "$(cat -- "$mk_state" 2>/dev/null || echo 0)" == "1" ]] \
  || fail "18.1 Site 1 expected mk_count=1, got $(cat -- "$mk_state" 2>/dev/null || echo 0)"
[[ "$(tail -n 1 -- "$mk_tpl_log" 2>/dev/null || true)" == "$mk_home/.cache/nfglyph-ci.XXXXXX" ]] \
  || fail "18.1 Site 1 unexpected mktemp tpl: $(cat -- "$mk_tpl_log")"
grep -Fq 'Refusing TMPDIR overlapping repository directory' "$err_f" \
  || fail "18.1 Site 1 unexpected stderr: $(cat -- "$err_f")"
[[ -f "$s1_repo/keep-repo.txt" ]] || fail "18.1 Site 1 destroyed nested REPO_DIR!"
[[ "$(ls -A "$mk_home/.cache")" == "nfglyph-ci.wrap" ]] \
  || fail "18.1 Site 1 leaked cache entries: $(ls -A "$mk_home/.cache")"
safe_rm_dir "$s1_wrap"
[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "18.1 Site 1 cache not empty after wrapper removal"

# Site 2: CI_WORK (adopted TMPDIR inside HOME, call 1) returning wrapper containing nested repo.
local s2_wrap="$mk_adopted/nfglyph-work.wrap"
local s2_repo="$s2_wrap/repo"
mkdir -p -m 700 -- "$s2_wrap"
populate_stub_repo "$s2_repo"
printf 'KEEP_SITE2_REPO\n' > "$s2_repo/keep-repo.txt"
init_git_fixture "$s2_repo"
rm -f -- "$mk_state" "$mk_tpl_log"
run_adv none 20 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$mk_home" "TMPDIR=$mk_adopted" "PATH=$mk_bin" \
  "FLEET_CI_REPO_DIR=$s2_repo" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "G18_MK_STATE=$mk_state" "G18_MK_TPL_LOG=$mk_tpl_log" \
  "G18_MK_TARGET_CALL=1" "G18_MK_RET=$s2_wrap" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "18.1 Site 2 CI_WORK overlap expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
[[ "$(cat -- "$mk_state" 2>/dev/null || echo 0)" == "1" ]] \
  || fail "18.1 Site 2 expected mk_count=1, got $(cat -- "$mk_state" 2>/dev/null || echo 0)"
[[ "$(tail -n 1 -- "$mk_tpl_log" 2>/dev/null || true)" == "$mk_adopted/nfglyph-work.XXXXXX" ]] \
  || fail "18.1 Site 2 unexpected mktemp tpl: $(cat -- "$mk_tpl_log")"
grep -Fq 'Refusing CI work directory overlapping repository directory' "$err_f" \
  || fail "18.1 Site 2 unexpected stderr: $(cat -- "$err_f")"
[[ -f "$s2_repo/keep-repo.txt" ]] || fail "18.1 Site 2 destroyed nested REPO_DIR!"
[[ -f "$mk_adopted/keep.txt" ]] || fail "18.1 Site 2 destroyed adopted TMPDIR keep file!"
safe_rm_dir "$s2_wrap"
[[ "$(ls -A "$mk_adopted")" == "keep.txt" ]] || fail "18.1 Site 2 leaked in adopted TMPDIR: $(ls -A "$mk_adopted")"

# Call-2 unset-TMPDIR repo-protection check: hostile mktemp returns $FX_REPO on call 2;
# direct-child guard must fail closed without touching $FX_REPO and cleanup() must delete Call-1 CI_TMPDIR.
rm -f -- "$mk_state" "$mk_tpl_log"
run_adv none 20 "$FX_DIR" "$out_f" "$err_f" \
  "HOME=$mk_home" "PATH=$mk_bin" \
  "FLEET_CI_REPO_DIR=$FX_REPO" "_NFGLYPH_CI_ACTIVE_REPO=$active_repo" \
  "G18_MK_STATE=$mk_state" "G18_MK_TPL_LOG=$mk_tpl_log" \
  "G18_MK_TARGET_CALL=2" "G18_MK_RET=$FX_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL"
(( LAST_RC == 1 )) || fail "18.1 Call-2 repo-return expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
[[ "$(cat -- "$mk_state" 2>/dev/null || echo 0)" == "2" ]] \
  || fail "18.1 Call-2 repo-return expected mk_count=2, got $(cat -- "$mk_state" 2>/dev/null || echo 0)"
grep -Fq 'Failed to create private work directory' "$err_f" \
  || fail "18.1 Call-2 repo-return unexpected stderr: $(cat -- "$err_f")"
[[ -f "$FX_REPO/nfglyph" && -f "$FX_REPO/lib/core.ts" ]] || fail "18.1 Call-2 repo-return destroyed FX_REPO!"
[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "18.1 Call-2 repo-return leaked Call-1 CI_TMPDIR: $(ls -A "$mk_home/.cache")"

# 18.2 Non-vacuous runtime error-path umask restoration probe across verbatim extracted Site 1 (CI_TMPDIR)
#      and Site 2 (CI_WORK, all 4 error branches + happy path). Proves umask 077 WAS entered (INSIDE_UMASK=0077)
#      and restored to caller umask 0022 (EXIT_UMASK=0022) on every die/exit branch.
local umask_probe_dir="$FX_DIR/g18-umask"
local umask_probe_sh="$FX_DIR/g18-umask-probe.sh"
local umask_inside_log="$FX_DIR/g18-umask.inside"
local umask_exit_log="$FX_DIR/g18-umask.exit"
local umask_mk_stub="$FX_DIR/g18-umask-mktemp"
mkdir -p -m 700 -- "$umask_probe_dir/cache" "$umask_probe_dir/base"
cat > "$umask_mk_stub" <<EOF
#!${REAL_BASH}
set -euo pipefail
${REAL_PRINTF} 'MK=%s\n' "\$(umask)" >> "\$PROBE_INSIDE_LOG"
case "\${PROBE_MK_MODE:-real}" in
  fail) exit 1 ;;
  ret) ${REAL_PRINTF} '%s\n' "\$PROBE_MK_RET"; exit 0 ;;
  *) exec "${REAL_MKTEMP}" "\$@" ;;
esac
EOF
chmod 0755 -- "$umask_mk_stub"

"$REAL_PYTHON3" -I -B - "$CI_LOCAL" "$umask_probe_sh" "$REAL_BASH" <<'PY'
import sys

ci_local, out_path, real_bash = sys.argv[1:4]
lines = open(ci_local, encoding="utf-8").read().splitlines()

# Site 1: old_umask="$(umask)" ... BASE_TMPDIR="$CI_TMPDIR" (stop before `fi`)
s1_idx = next(i for i, l in enumerate(lines) if '"$cache_canon/nfglyph-ci.XXXXXX"' in l)
s1_start = next(i for i in range(s1_idx, -1, -1) if 'old_umask="$(umask)"' in lines[i])
s1_end = next(i for i in range(s1_idx, len(lines)) if 'BASE_TMPDIR="$CI_TMPDIR"' in lines[i])
site1_code = "\n".join(lines[s1_start : s1_end + 1])

# Site 2: old_umask="$(umask)" ... final `umask "$old_umask"` right before `export TMPDIR=`
s2_idx = next(i for i, l in enumerate(lines) if '"$BASE_TMPDIR/nfglyph-work.XXXXXX"' in l)
s2_start = next(i for i in range(s2_idx, -1, -1) if 'old_umask="$(umask)"' in lines[i])
s2_end = next(i for i in range(s2_idx, len(lines)) if 'export TMPDIR="$CI_WORK/tmp"' in lines[i]) - 1
while s2_end > s2_start and not lines[s2_end].strip():
    s2_end -= 1
assert lines[s2_end].strip() == 'umask "$old_umask"', f"unexpected Site 2 end line: {lines[s2_end]!r}"
site2_code = "\n".join(lines[s2_start : s2_end + 1])

script = f"""#!{real_bash}
set -euo pipefail
umask 0022
_record_exit_umask() {{
  local _rc=$?
  printf 'EXIT=%s\\n' "$(umask)" > "$PROBE_EXIT_LOG"
  return "$_rc"
}}
trap _record_exit_umask EXIT
die() {{
  printf 'ERROR [ci-local]: %s\\n' "$*" >&2 || true
  exit 1
}}
validate_dir_py() {{
  printf 'PY=%s\\n' "$(umask)" >> "$PROBE_INSIDE_LOG"
  case "${{PROBE_PY_MODE:-echo}}" in
    rc7) return 7 ;;
    mismatch) printf '%s' "/nonexistent/mismatch-canon"; return 0 ;;
    *) printf '%s' "$2"; return 0 ;;
  esac
}}
MKTEMP_BIN="$PROBE_MK_STUB"
REPO_DIR="$PROBE_REPO_DIR"
cache_canon="$PROBE_CACHE_CANON"
BASE_TMPDIR="$PROBE_BASE_TMPDIR"
CI_TMPDIR=""
CI_WORK=""
EMPTY_IGNORE=""
case "$1" in
  site1)
{site1_code}
    ;;
  site2)
{site2_code}
    ;;
  *) exit 2 ;;
esac
"""
with open(out_path, "w", encoding="utf-8") as fp:
    fp.write(script)
PY
chmod 0755 -- "$umask_probe_sh"

local u_s1_ov="$umask_probe_dir/cache/nfglyph-ci.ov01"
local u_s1_repo="$u_s1_ov/repo"
local u_s2_ov="$umask_probe_dir/base/nfglyph-work.ov01"
local u_s2_repo="$u_s2_ov/repo"
mkdir -p -m 700 -- "$u_s1_repo" "$u_s2_repo"

run_umask_case() {
  local label="$1" site="$2" mk_mode="$3" mk_ret="$4" py_mode="$5" repo_arg="$6" want_rc="$7" want_err="$8" want_py_umask="$9"
  rm -f -- "$umask_inside_log" "$umask_exit_log"
  run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    "PROBE_INSIDE_LOG=$umask_inside_log" \
    "PROBE_EXIT_LOG=$umask_exit_log" \
    "PROBE_MK_STUB=$umask_mk_stub" \
    "PROBE_MK_MODE=$mk_mode" \
    "PROBE_MK_RET=$mk_ret" \
    "PROBE_PY_MODE=$py_mode" \
    "PROBE_REPO_DIR=$repo_arg" \
    "PROBE_CACHE_CANON=$umask_probe_dir/cache" \
    "PROBE_BASE_TMPDIR=$umask_probe_dir/base" \
    -- "$REAL_BASH" -- "$umask_probe_sh" "$site"
  (( LAST_RC == want_rc )) || fail "18.2 ($label) expected rc=$want_rc, got $LAST_RC err=$(cat -- "$err_f")"
  grep -Fxq 'MK=0077' "$umask_inside_log" \
    || fail "18.2 ($label) vacuous: umask 077 was NOT active during mktemp: $(cat -- "$umask_inside_log" 2>/dev/null || true)"
  if [[ -n "$want_py_umask" ]]; then
    grep -Fxq "PY=$want_py_umask" "$umask_inside_log" \
      || fail "18.2 ($label) expected PY=$want_py_umask in validate_dir_py: $(cat -- "$umask_inside_log" 2>/dev/null || true)"
  fi
  grep -Fxq 'EXIT=0022' "$umask_exit_log" \
    || fail "18.2 ($label) failed to restore caller umask 0022 on exit: $(cat -- "$umask_exit_log" 2>/dev/null || true)"
  if [[ -n "$want_err" ]]; then
    grep -Fq "$want_err" "$err_f" || fail "18.2 ($label) expected stderr '$want_err', got: $(cat -- "$err_f")"
  fi
}

# Site 1 (CI_TMPDIR): umask restored immediately after mktemp (so validate_dir_py already sees 0022)
run_umask_case "site1-mkfail"   site1 fail ""         echo     "$FX_REPO"   1 "Failed to create private temporary directory" ""
run_umask_case "site1-pyrc7"    site1 ret  "$u_s1_ov" rc7      "$FX_REPO"   7 "" "0022"
run_umask_case "site1-overlap"  site1 ret  "$u_s1_ov" echo     "$u_s1_repo" 1 "Refusing TMPDIR overlapping repository directory" "0022"

# Site 2 (CI_WORK): umask 077 stays active across validate_dir_py (PY=0077) and restores 0022 on ALL 4 error branches + happy path
run_umask_case "site2-mkfail"   site2 fail ""         echo     "$FX_REPO"   1 "Failed to create private work directory" ""
run_umask_case "site2-pyrc7"    site2 ret  "$u_s2_ov" rc7      "$FX_REPO"   7 "" "0077"
run_umask_case "site2-mismatch" site2 ret  "$u_s2_ov" mismatch "$FX_REPO"   1 "Failed to validate private work directory" "0077"
run_umask_case "site2-overlap"  site2 ret  "$u_s2_ov" echo     "$u_s2_repo" 1 "Refusing CI work directory overlapping repository directory" "0077"
run_umask_case "site2-happy"    site2 real ""         echo     "$FX_REPO"   0 "" "0077"
local happy_work=""
happy_work="$(find "$umask_probe_dir/base" -maxdepth 1 -mindepth 1 -name 'nfglyph-work.*' ! -name 'nfglyph-work.ov01' | head -n 1)"
[[ -n "$happy_work" && -f "$happy_work/empty.gitleaksignore" ]] || fail "18.2 site2-happy did not create EMPTY_IGNORE"
[[ "$(stat -c '%a' -- "$happy_work/empty.gitleaksignore")" == "600" ]] \
  || fail "18.2 site2-happy EMPTY_IGNORE mode expected 600, got $(stat -c '%a' -- "$happy_work/empty.gitleaksignore")"
[[ "$(stat -c '%a' -- "$happy_work/tmp")" == "700" ]] \
  || fail "18.2 site2-happy CI_WORK/tmp mode expected 700, got $(stat -c '%a' -- "$happy_work/tmp")"
safe_rm_dir "$umask_probe_dir"
rm -f -- "$umask_probe_sh" "$umask_inside_log" "$umask_exit_log" "$umask_mk_stub"

# 18.3 Non-vacuous early GIT_BIN /*/* validation in verbatim extracted detect_git_repo() +
#      defense-in-depth run_gitleaks_git() spy controls.
local spy_git_dir="$FX_DIR/g18-spy-git-bin"
local spy_git_log="$FX_DIR/g18-spy-git.log"
mkdir -p -m 700 -- "$spy_git_dir"
cat > "$spy_git_dir/git" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'SPY_GIT_HIT %s\n' "\$*" >> "${spy_git_log}"
${REAL_PRINTF} '%s\n' "${FX_REPO}"
exit 0
EOF
chmod 0755 -- "$spy_git_dir/git"
cp -- "$spy_git_dir/git" "$FX_REPO/spy-git"
chmod 0755 -- "$FX_REPO/spy-git"

local detect_probe="$FX_DIR/g18-detect-git-probe.sh"
{
  printf '#!%s\nset -euo pipefail\n' "$REAL_BASH"
  "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY'
import re, sys
txt = open(sys.argv[1], encoding="utf-8").read()
for fn in ("die", "validate_dir_py", "detect_git_repo"):
    m = re.search(rf"^{fn}\(\)\s*\{{.*?^\}}", txt, re.M | re.S)
    assert m, f"{fn}() not found"
    sys.stdout.write(m.group(0) + "\n")
PY
  cat <<'EOF'
PYTHON3_BIN="$PROBE_PYTHON_BIN"
REPO_DIR="$PROBE_REPO_DIR"
resolve_nonshim() {
  [[ "${1:-}" == "git" ]] || return 1
  printf '%s' "$PROBE_GIT_RETURN"
}
cd -- "$REPO_DIR"
detect_git_repo
printf 'IN_GIT_REPO=%d GIT_BIN=%s\n' "$IN_GIT_REPO" "$GIT_BIN"
EOF
} > "$detect_probe"
chmod 0755 -- "$detect_probe"

local bad_git=""
for bad_git in "/git" "git" "./spy-git" "" "/"; do
  rm -f -- "$spy_git_log"
  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "PATH=$spy_git_dir:/usr/bin:/bin" \
    "PROBE_PYTHON_BIN=$REAL_PYTHON3" \
    "PROBE_REPO_DIR=$FX_REPO" \
    "PROBE_GIT_RETURN=$bad_git" \
    -- "$REAL_BASH" -- "$detect_probe"
  (( LAST_RC == 1 )) || fail "18.3 detect_git_repo bad GIT_BIN='$bad_git' expected rc=1, got $LAST_RC out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  grep -Fq "Invalid GIT_BIN path: $bad_git" "$err_f" \
    || fail "18.3 detect_git_repo bad GIT_BIN='$bad_git' unexpected stderr: $(cat -- "$err_f")"
  if grep -Fq "Failed to inspect git repository" "$err_f"; then
    fail "18.3 detect_git_repo bad GIT_BIN='$bad_git' reached git rev-parse instead of failing early!"
  fi
  [[ ! -s "$spy_git_log" ]] || fail "18.3 detect_git_repo bad GIT_BIN='$bad_git' executed spy git: $(cat -- "$spy_git_log")"
done
rm -f -- "$FX_REPO/spy-git" "$spy_git_log"

run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
  "PATH=$spy_git_dir:/usr/bin:/bin" \
  "PROBE_PYTHON_BIN=$REAL_PYTHON3" \
  "PROBE_REPO_DIR=$FX_REPO" \
  "PROBE_GIT_RETURN=$REAL_GIT" \
  -- "$REAL_BASH" -- "$detect_probe"
(( LAST_RC == 0 )) || fail "18.3 detect_git_repo positive control GIT_BIN='$REAL_GIT' failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
grep -Fxq "IN_GIT_REPO=1 GIT_BIN=$REAL_GIT" "$out_f" \
  || fail "18.3 detect_git_repo positive control unexpected stdout: $(cat -- "$out_f")"
[[ ! -s "$spy_git_log" ]] || fail "18.3 detect_git_repo positive control unexpectedly executed spy git"

# Defense-in-depth run_gitleaks_git() spy control (rejects bad GIT_BIN before spy gitleaks;
# valid GIT_BIN prepends ${GIT_BIN%/*}: to PATH and unsets GITLEAKS_CONFIG / GITLEAKS_CONFIG_TOML).
local rgg_work="$FX_DIR/g18-rgg-work"
local rgg_spy="$FX_DIR/g18-rgg-spy-gitleaks"
local rgg_log="$FX_DIR/g18-rgg-spy.log"
local rgg_probe="$FX_DIR/g18-rgg-probe.sh"
mkdir -p -m 700 -- "$rgg_work/tmp"
: > "$rgg_work/empty.gitleaksignore"
cat > "$rgg_spy" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'PATH=%s CFG=%s TOML=%s ARGS=%s\n' \
  "\${PATH:-}" "\${GITLEAKS_CONFIG-UNSET}" "\${GITLEAKS_CONFIG_TOML-UNSET}" "\$*" >> "${rgg_log}"
exit 0
EOF
chmod 0755 -- "$rgg_spy"
{
  printf '#!%s\nset -euo pipefail\n' "$REAL_BASH"
  "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY'
import re, sys
txt = open(sys.argv[1], encoding="utf-8").read()
for fn in ("die", "run_gitleaks_git"):
    m = re.search(rf"^{fn}\(\)\s*\{{.*?^\}}", txt, re.M | re.S)
    assert m, f"{fn}() not found"
    sys.stdout.write(m.group(0) + "\n")
PY
  cat <<EOF
ENV_BIN="${FX_BIN}/env"
CI_WORK="${rgg_work}"
EMPTY_IGNORE="${rgg_work}/empty.gitleaksignore"
GITLEAKS_BIN="${rgg_spy}"
GIT_BIN="\$PROBE_GIT_BIN"
run_gitleaks_git --staged
EOF
} > "$rgg_probe"
chmod 0755 -- "$rgg_probe"

for bad_git in "/git" "git" "./spy-git" "" "/"; do
  rm -f -- "$rgg_log"
  run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "PROBE_GIT_BIN=$bad_git" \
    -- "$REAL_BASH" -- "$rgg_probe"
  (( LAST_RC == 1 )) || fail "18.3 run_gitleaks_git bad GIT_BIN='$bad_git' expected rc=1, got $LAST_RC"
  grep -Fq "Invalid GIT_BIN path: $bad_git" "$err_f" \
    || fail "18.3 run_gitleaks_git bad GIT_BIN='$bad_git' unexpected stderr: $(cat -- "$err_f")"
  [[ ! -s "$rgg_log" ]] || fail "18.3 run_gitleaks_git bad GIT_BIN='$bad_git' invoked spy gitleaks!"
done

rm -f -- "$rgg_log"
run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" "PROBE_GIT_BIN=$FX_BIN/git" \
  "GITLEAKS_CONFIG=/bad/gitleaks.toml" "GITLEAKS_CONFIG_TOML=/bad/toml" \
  -- "$REAL_BASH" -- "$rgg_probe"
(( LAST_RC == 0 )) || fail "18.3 run_gitleaks_git valid GIT_BIN failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
[[ -s "$rgg_log" ]] || fail "18.3 run_gitleaks_git valid GIT_BIN did not invoke spy gitleaks"
grep -Fq "PATH=${FX_BIN}:" "$rgg_log" \
  || fail "18.3 run_gitleaks_git did not prepend GIT_BIN dir to PATH: $(cat -- "$rgg_log")"
grep -Fq "CFG=UNSET TOML=UNSET" "$rgg_log" \
  || fail "18.3 run_gitleaks_git did not scrub GITLEAKS_CONFIG*: $(cat -- "$rgg_log")"

[[ -z "$(ls -A "$mk_home/.cache")" ]] || fail "18.3 leaked in mk_home/.cache: $(ls -A "$mk_home/.cache")"
[[ "$(ls -A "$mk_adopted")" == "keep.txt" ]] || fail "18.3 leaked in mk_adopted: $(ls -A "$mk_adopted")"
pass "bidirectional _mk_dir repo-overlap (CI_TMPDIR & CI_WORK + Call-2 repo protection), runtime error-path umask restoration, and early GIT_BIN /*/* + run_gitleaks_git() spy controls"
}

# 19. All-3-block 5-mode warnings.showwarning direct-FD-2 CPython 120 regression matrix
#     (positive controls, epipe, rdonly_fd2, closed_fd2, open_fd2, and explicit file=io.StringIO() passthrough)
run_group_19() {
make_fixture_case "sec19-warn-matrix" 1 1 0

local out_f="$FX_DIR/g19.out"
local err_f="$FX_DIR/g19.err"
local warn_driver="$FX_DIR/sec19-warn-driver.py"
cat > "$warn_driver" <<'PY'
import os
import re
import signal
import subprocess
import sys

py_bin, ci_local = sys.argv[1], sys.argv[2]
active_proc = None


def _kill_active():
    global active_proc
    if active_proc is not None and active_proc.poll() is None:
        try:
            os.killpg(active_proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            active_proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(active_proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                active_proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                pass
        active_proc = None


def _on_sig(signum, _frame):
    _kill_active()
    raise SystemExit(128 + signum)


for _sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(_sig, _on_sig)


def fail(msg):
    sys.stderr.write(f"19 failure: {msg}\n")
    sys.exit(1)


def extract_blocks(path):
    text = open(path, encoding="utf-8").read()
    blocks = []
    for m in re.finditer(r"<<'PY'[^\n]*\n(.*?)\nPY(?=\n|\Z)", text, re.S):
        blocks.append((m.start(), "PY", m.group(1)))
    for m in re.finditer(r"-I -B -c(?:\s*\\\n)?\s+'(.*?)'", text, re.S):
        blocks.append((m.start(), "-c", m.group(1)))
    blocks.sort(key=lambda item: item[0])
    inv_count = len(re.findall(r'"\$PYTHON3_BIN"\s+-I\s+-B\b', text))
    if len(blocks) != 3 or len(blocks) != inv_count:
        fail(f"extracted {len(blocks)} blocks, expected 3, PYTHON3_BIN invocations={inv_count}")
    if any(tag == "-c" for _, tag, _ in blocks):
        fail("unexpected -I -B -c inline Python invocation in scripts/ci-local.sh")
    return [(tag, body) for _, tag, body in blocks]


def run_py(code, mode):
    global active_proc
    r_fd = w_fd = rdonly_fd = -1
    stderr_arg = subprocess.PIPE
    preexec = None
    if mode == "epipe":
        r_fd, w_fd = os.pipe()
        os.close(r_fd)
        r_fd = -1
        stderr_arg = w_fd

        def _pre():
            signal.signal(signal.SIGPIPE, signal.SIG_IGN)

        preexec = _pre
    elif mode == "rdonly_fd2":
        rdonly_fd = os.open("/dev/null", os.O_RDONLY)
        stderr_arg = rdonly_fd
    elif mode == "closed_fd2":
        stderr_arg = None

        def _pre():
            try:
                os.close(2)
            except OSError:
                pass

        preexec = _pre
    elif mode == "open_fd2":
        stderr_arg = subprocess.PIPE
    else:
        fail(f"unknown mode: {mode}")

    try:
        proc = subprocess.Popen(
            [py_bin, "-I", "-B", "-c", code],
            env={"PATH": "/usr/bin:/bin"},
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=stderr_arg,
            close_fds=True,
            start_new_session=True,
            preexec_fn=preexec,
        )
        active_proc = proc
        if w_fd >= 0:
            os.close(w_fd)
            w_fd = -1
        if rdonly_fd >= 0:
            os.close(rdonly_fd)
            rdonly_fd = -1
        try:
            out, err = proc.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            proc.communicate(timeout=5)
            active_proc = None
            return 124, b"", b"TIMEOUT"
        active_proc = None
        rc = 128 - proc.returncode if proc.returncode < 0 else proc.returncode
        return rc, out or b"", err or b""
    finally:
        _kill_active()
        for fd in (r_fd, w_fd, rdonly_fd):
            if fd >= 0:
                try:
                    os.close(fd)
                except OSError:
                    pass


# Positive controls: unhooked warnings.warn() MUST exit 120 under BOTH EPIPE and O_RDONLY FD 2.
pc_code = 'import warnings\nwarnings.simplefilter("always")\nwarnings.warn("unhooked-pc", UserWarning)\n'
for pc_mode in ("epipe", "rdonly_fd2"):
    rc, _, _ = run_py(pc_code, pc_mode)
    if rc != 120:
        fail(f"positive control ({pc_mode}) expected rc=120, got {rc}")

hook_marker = "warnings.showwarning = _showwarning"
blocks = extract_blocks(ci_local)
for idx, (tag, block) in enumerate(blocks, 1):
    pos = block.find(hook_marker)
    if pos < 0:
        fail(f"block #{idx} ({tag}): missing '{hook_marker}'")
    preamble = block[: pos + len(hook_marker)] + "\n"
    if "sys.argv" in preamble:
        fail(f"block #{idx} ({tag}): sys.argv referenced before warnings.showwarning hook")

    warn_payload = (
        preamble
        + 'warnings.simplefilter("always")\n'
        + 'warnings.warn("nfglyph-ci-warn-probe", UserWarning)\n'
    )
    # Mode 1: EPIPE -> rc == 0 (never 120), zero stdout contamination
    rc, out, _ = run_py(warn_payload, "epipe")
    if rc != 0 or out != b"":
        fail(f"block #{idx} ({tag}, epipe) expected rc=0 & empty stdout, got rc={rc} out={out!r}")
    # Mode 2: O_RDONLY FD 2 -> rc == 0 (never 120), zero stdout contamination
    rc, out, _ = run_py(warn_payload, "rdonly_fd2")
    if rc != 0 or out != b"":
        fail(f"block #{idx} ({tag}, rdonly_fd2) expected rc=0 & empty stdout, got rc={rc} out={out!r}")
    # Mode 3: 2>&- (closed FD 2) -> rc == 0 (EBADF caught), zero stdout contamination
    rc, out, _ = run_py(warn_payload, "closed_fd2")
    if rc != 0 or out != b"":
        fail(f"block #{idx} ({tag}, closed_fd2) expected rc=0 & empty stdout, got rc={rc} out={out!r}")
    # Mode 4: open FD 2 -> rc == 0, empty stdout, and warning emitted on stderr
    rc, out, err = run_py(warn_payload, "open_fd2")
    if rc != 0 or out != b"" or b"nfglyph-ci-warn-probe" not in err:
        fail(f"block #{idx} ({tag}, open_fd2) expected rc=0, empty stdout & probe on stderr, got rc={rc} out={out!r} err={err!r}")
    # Mode 5: explicit file=io.StringIO() under BOTH open FD 2 (stderr == b"") and EPIPE (rc == 0)
    explicit_payload = (
        preamble
        + "import io as _io\n"
        + "_buf = _io.StringIO()\n"
        + 'warnings.showwarning("nfglyph-ci-explicit-probe", UserWarning, "probe.py", 1, file=_buf)\n'
        + 'assert "nfglyph-ci-explicit-probe" in _buf.getvalue(), f"missing explicit warning: {_buf.getvalue()!r}"\n'
    )
    rc, out, err = run_py(explicit_payload, "open_fd2")
    if rc != 0 or out != b"" or err != b"":
        fail(f"block #{idx} ({tag}, explicit/open_fd2) expected rc=0 & empty stdout/stderr, got rc={rc} out={out!r} err={err!r}")
    rc, out, _ = run_py(explicit_payload, "epipe")
    if rc != 0 or out != b"":
        fail(f"block #{idx} ({tag}, explicit/epipe) expected rc=0 & empty stdout, got rc={rc} out={out!r}")
PY

run_adv none 45 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" \
  -- "$REAL_PYTHON3" -I -B -- "$warn_driver" "$REAL_PYTHON3" "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "19 all-3-block 5-mode warnings.showwarning matrix failed (rc=$LAST_RC): $(cat -- "$err_f")"
rm -f -- "$warn_driver"
pass "all-3-block 5-mode warnings.showwarning direct-FD-2 CPython 120 matrix (including explicit file= passthrough)"
}

# 20. BaseException/KeyboardInterrupt _safe_close() raw-FD ownership & nested multi-FD finally
#     cascade sweep, depth-3 fail-closed in-repo leaf-symlink check, and ast.parse()/structural audit
run_group_20() {
make_fixture_case "sec20-fd-ast" 1 1 0

local out_f="$FX_DIR/g20.out"
local err_f="$FX_DIR/g20.err"

# 20.1 BaseException/KeyboardInterrupt _safe_close() raw-FD ownership & nested multi-FD finally sweep
local fd_dir="$FX_DIR/fd-ownership"
mkdir -p -m 700 -- "$fd_dir"
local fd_driver="$FX_DIR/sec20-fd-driver.py"
cat > "$fd_driver" <<'PY'
import errno
import io
import os
import re
import shutil
import sys
import warnings

fd_dir, ci_local = sys.argv[1], sys.argv[2]


def fail(msg):
    sys.stderr.write(f"20.1 failure: {msg}\n")
    sys.exit(1)


def open_fds():
    return {int(x) for x in os.listdir("/proc/self/fd") if x.isdigit()}


def extract_heredoc_after(path, fn_marker):
    text = open(path, encoding="utf-8").read()
    idx = text.find(fn_marker)
    if idx < 0:
        fail(f"{path}: marker not found: {fn_marker}")
    m = re.search(r"<<'PY'[^\n]*\n(.*?)\nPY(?=\n|\Z)", text[idx:], re.S)
    if not m:
        fail(f"{path}: heredoc not found after {fn_marker}")
    return m.group(1)


# 1) Positive control: close-before-swap MUST raise EBADF masking KeyboardInterrupt AND leak next_fd.
def _run_pc():
    pc_root = os.path.join(fd_dir, "pc-swap")
    os.makedirs(os.path.join(pc_root, "a", "b"), exist_ok=True)
    real_close = os.close
    before_pc = open_fds()
    pc_ebadf = False
    leaked = set()
    try:
        def _pc_buggy(root):
            flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
            cur_fd = os.open(root, flags)
            try:
                for part in ("a", "b"):
                    next_fd = os.open(part, flags, dir_fd=cur_fd)
                    os.close(cur_fd)
                    cur_fd = next_fd
            finally:
                os.close(cur_fd)

        close_calls = 0

        def _pc_close(fd):
            nonlocal close_calls
            close_calls += 1
            real_close(fd)
            if close_calls == 1:
                raise KeyboardInterrupt("pc-inject")

        os.close = _pc_close
        try:
            _pc_buggy(pc_root)
        except OSError as exc:
            if exc.errno == errno.EBADF:
                pc_ebadf = True
        finally:
            os.close = real_close
    finally:
        after_pc = open_fds()
        leaked = after_pc - before_pc
        for lfd in leaked:
            try:
                real_close(lfd)
            except OSError:
                pass
        shutil.rmtree(pc_root, ignore_errors=True)

    if not pc_ebadf or not leaked:
        fail(f"close-before-swap positive control failed: pc_ebadf={pc_ebadf} leaked={leaked}")


_run_pc()

cfs_src = extract_heredoc_after(ci_local, "copy_for_scan_batch()")
cfs_code = compile(cfs_src, "nfglyph:copy_for_scan_batch", "exec")

t_repo = os.path.join(fd_dir, "repo")
t_scan = os.path.join(fd_dir, "scan")
t_list = os.path.join(fd_dir, "untracked.nul")
t_sym_list = os.path.join(fd_dir, "sym-untracked.nul")
payload_bytes = b"hello-nfglyph-fd-sweep\n"
os.makedirs(os.path.join(t_repo, "a", "b", "c"), exist_ok=True)
with open(os.path.join(t_repo, "a", "b", "c", "file.txt"), "wb") as f:
    f.write(payload_bytes)
with open(t_list, "wb") as f:
    f.write(b"a/b/c/file.txt\0")
# In-repo leaf symlink (target 'file.txt' inside same repo dir) distinguishes nfglyph's
# strict fail-closed O_NOFOLLOW policy (SystemExit(1)) from fleet-ci's benign leaf-symlink skip.
os.symlink("file.txt", os.path.join(t_repo, "a", "b", "c", "sym.txt"))
with open(t_sym_list, "wb") as f:
    f.write(b"a/b/c/sym.txt\0")


def reset_scan():
    shutil.rmtree(t_scan, ignore_errors=True)
    os.makedirs(t_scan, mode=0o700, exist_ok=True)


def run_cfs(list_path=t_list):
    sys.argv[:] = ["copy_for_scan_batch", "nongit", t_repo, t_scan, "", list_path]
    ns = {"__name__": "__main__"}
    exec(cfs_code, ns)
    return ns


orig_open = os.open
orig_close = os.close
orig_fdopen = os.fdopen
orig_warn = warnings.showwarning
orig_argv = list(sys.argv)
orig_stdout = sys.stdout


def _run_sweeps():
    # 2) Clean baseline on 3-deep a/b/c/file.txt (exact 10 os.open + 8 raw os.close, stdout == "1")
    reset_scan()
    b_opens = 0
    b_closes = 0
    before_b = open_fds()
    buf_b = io.StringIO()

    def _count_open(*a, **kw):
        nonlocal b_opens
        b_opens += 1
        return orig_open(*a, **kw)

    def _count_close(fd):
        nonlocal b_closes
        b_closes += 1
        return orig_close(fd)

    ns_b = None
    try:
        os.open = _count_open
        os.close = _count_close
        sys.stdout = buf_b
        ns_b = run_cfs()
    finally:
        os.open = orig_open
        os.close = orig_close
        warnings.showwarning = orig_warn
        sys.argv[:] = orig_argv
        sys.stdout = orig_stdout

    after_b = open_fds()
    staged_file = os.path.join(t_scan, "a", "b", "c", "file.txt")
    if after_b != before_b:
        fail(f"baseline leaked FDs: diff={sorted(after_b - before_b)}")
    if b_opens != 10 or b_closes != 8:
        fail(f"baseline unexpected open/close counts: opens={b_opens} (want 10), closes={b_closes} (want 8)")
    if buf_b.getvalue() != "1":
        fail(f"baseline stdout expected '1', got {buf_b.getvalue()!r}")
    if not os.path.isfile(staged_file) or open(staged_file, "rb").read() != payload_bytes:
        fail("baseline did not stage exact a/b/c/file.txt bytes")

    # 2b) Direct contract test on verbatim _safe_close captured from executed namespace:
    #     - fd < 0 is a no-op (never calls os.close)
    #     - OSError(EIO) is swallowed
    #     - KeyboardInterrupt propagates (never swallowed)
    safe_close_fn = ns_b.get("_safe_close") if isinstance(ns_b, dict) else None
    if not callable(safe_close_fn):
        fail("verbatim _safe_close not found in executed copy_for_scan_batch namespace")
    sc_calls = []

    def _sc_neg(fd):
        sc_calls.append(fd)

    def _sc_eio(fd):
        sc_calls.append(fd)
        raise OSError(errno.EIO, "simulated EIO")

    def _sc_ki(fd):
        sc_calls.append(fd)
        raise KeyboardInterrupt("simulated KI")

    try:
        os.close = _sc_neg
        safe_close_fn(-1)
        if sc_calls:
            fail(f"_safe_close(-1) unexpectedly called os.close: {sc_calls}")

        os.close = _sc_eio
        safe_close_fn(999)
        if sc_calls != [999]:
            fail(f"_safe_close(EIO) unexpected calls: {sc_calls}")

        sc_calls.clear()
        os.close = _sc_ki
        ki_propagated = False
        try:
            safe_close_fn(999)
        except KeyboardInterrupt:
            ki_propagated = True
        if not ki_propagated or sc_calls != [999]:
            fail(f"_safe_close(KI) failed: propagated={ki_propagated} calls={sc_calls}")
    finally:
        os.close = orig_close

    # 3) Exhaustive KeyboardInterrupt sweep over EVERY os.open (1..10) and EVERY raw os.close (1..8)
    for kind, limit in (("open", b_opens), ("close", b_closes)):
        for target_n in range(1, limit + 1):
            reset_scan()
            opens = 0
            closes = 0
            injected = False
            ebadf_count = 0
            caught_ki = False
            before_t = open_fds()

            def _inj_open(*a, **kw):
                nonlocal opens, injected
                opens += 1
                if kind == "open" and opens == target_n:
                    injected = True
                    raise KeyboardInterrupt(f"open:{target_n}")
                return orig_open(*a, **kw)

            def _inj_close(fd):
                nonlocal closes, injected, ebadf_count
                closes += 1
                try:
                    orig_close(fd)
                except OSError as exc:
                    if exc.errno == errno.EBADF:
                        ebadf_count += 1
                    raise
                if kind == "close" and closes == target_n:
                    injected = True
                    raise KeyboardInterrupt(f"close:{target_n}")

            try:
                os.open = _inj_open
                os.close = _inj_close
                sys.stdout = io.StringIO()
                try:
                    run_cfs()
                except KeyboardInterrupt:
                    caught_ki = True
            finally:
                os.open = orig_open
                os.close = orig_close
                warnings.showwarning = orig_warn
                sys.argv[:] = orig_argv
                sys.stdout = orig_stdout

            after_t = open_fds()
            if not injected:
                fail(f"{kind} #{target_n}: injection never fired")
            if not caught_ki:
                fail(f"{kind} #{target_n}: KeyboardInterrupt swallowed or masked")
            if ebadf_count != 0:
                fail(f"{kind} #{target_n}: double-close EBADF observed ({ebadf_count})")
            if after_t != before_t:
                fail(f"{kind} #{target_n}: leaked FDs diff={sorted(after_t - before_t)}")

    # 4) Simultaneous multi-FD nested-finally KeyboardInterrupt cascade sweep:
    #    - fdopen #1 raises KI when ALL 6 raw FDs are live (dst_fd, leaf_fd, dst_cur_fd, cur_fd, scan_root_fd, root_fd)
    #    - fdopen #2 raises KI after src owns leaf_fd (remaining 5 raw FDs close via nested try/finally)
    #    - ki_close_idx == 0 injects KI on EVERY unwind os.close, proving nested try/finally closes all remaining FDs.
    for fdopen_call, want_finally_closes in ((1, 6), (2, 5)):
        for ki_close_idx in range(0, want_finally_closes + 1):
            reset_scan()
            fdopen_n = 0
            fdopen_fired = False
            finally_closes = 0
            ebadf_count = 0
            caught_ki = False
            before_m = open_fds()

            def _inj_fdopen(*a, **kw):
                nonlocal fdopen_n, fdopen_fired
                fdopen_n += 1
                if fdopen_n == fdopen_call:
                    fdopen_fired = True
                    raise KeyboardInterrupt(f"fdopen:{fdopen_call}")
                return orig_fdopen(*a, **kw)

            def _inj_finally_close(fd):
                nonlocal finally_closes, ebadf_count
                try:
                    orig_close(fd)
                except OSError as exc:
                    if exc.errno == errno.EBADF:
                        ebadf_count += 1
                    raise
                if fdopen_fired:
                    finally_closes += 1
                    if ki_close_idx == 0 or finally_closes == ki_close_idx:
                        raise KeyboardInterrupt(f"finally-close:{fdopen_call}:{finally_closes}")

            try:
                os.fdopen = _inj_fdopen
                os.close = _inj_finally_close
                sys.stdout = io.StringIO()
                try:
                    run_cfs()
                except KeyboardInterrupt:
                    caught_ki = True
            finally:
                os.fdopen = orig_fdopen
                os.close = orig_close
                warnings.showwarning = orig_warn
                sys.argv[:] = orig_argv
                sys.stdout = orig_stdout

            after_m = open_fds()
            if not fdopen_fired or not caught_ki:
                fail(f"fdopen #{fdopen_call} (ki_close={ki_close_idx}): fired={fdopen_fired} caught_ki={caught_ki}")
            if finally_closes != want_finally_closes:
                fail(
                    f"fdopen #{fdopen_call} (ki_close={ki_close_idx}): "
                    f"finally_closes={finally_closes}, expected {want_finally_closes}"
                )
            if ebadf_count != 0:
                fail(f"fdopen #{fdopen_call} (ki_close={ki_close_idx}): EBADF count={ebadf_count}")
            if after_m != before_m:
                fail(f"fdopen #{fdopen_call} (ki_close={ki_close_idx}): leaked FDs diff={sorted(after_m - before_m)}")

    # 5) Preserved strict fail-closed leaf-symlink policy at depth 3 (in-repo a/b/c/sym.txt -> file.txt):
    #    must raise SystemExit(1) (never skipped), zero staging, zero EBADF, zero FD leaks.
    reset_scan()
    before_s = open_fds()
    ebadf_s = 0
    exit_code_s = None

    def _track_close_s(fd):
        nonlocal ebadf_s
        try:
            orig_close(fd)
        except OSError as exc:
            if exc.errno == errno.EBADF:
                ebadf_s += 1
            raise

    try:
        os.close = _track_close_s
        sys.stdout = io.StringIO()
        try:
            run_cfs(t_sym_list)
        except SystemExit as exc:
            exit_code_s = exc.code
    finally:
        os.close = orig_close
        warnings.showwarning = orig_warn
        sys.argv[:] = orig_argv
        sys.stdout = orig_stdout

    after_s = open_fds()
    if exit_code_s != 1:
        fail(f"depth-3 in-repo leaf-symlink expected SystemExit(1), got {exit_code_s!r}")
    if os.path.lexists(os.path.join(t_scan, "a", "b", "c", "sym.txt")):
        fail("depth-3 in-repo leaf-symlink unexpectedly staged a/b/c/sym.txt")
    if ebadf_s != 0 or after_s != before_s:
        fail(f"depth-3 in-repo leaf-symlink FD cleanup error: ebadf={ebadf_s} diff={sorted(after_s - before_s)}")


_run_sweeps()
PY

run_adv none 45 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" \
  -- "$REAL_PYTHON3" -I -B -- "$fd_driver" "$fd_dir" "$CI_LOCAL"
(( LAST_RC == 0 )) || fail "20.1 KeyboardInterrupt _safe_close() raw-FD ownership sweep failed (rc=$LAST_RC): $(cat -- "$err_f")"
rm -rf -- "$fd_driver" "$fd_dir"

# 20.2 Comprehensive ast.parse() + compile() + structural invariant audit across ci-local.sh & test-ci-local.sh
local ast_driver="$FX_DIR/sec20-ast-audit.py"
cat > "$ast_driver" <<'PY'
import ast
import re
import sys

ci_local, test_script = sys.argv[1], sys.argv[2]


def die(msg):
    sys.stderr.write(f"20.2 audit failure: {msg}\n")
    sys.exit(1)


text = open(ci_local, encoding="utf-8").read()
lines = text.splitlines()

# 1. Post-startup static builtin unset -v -- CDPATH block includes all _fleet_ci_*, _mk_*, _py_rc, TMP, TEMP.
m_static = re.search(r"^builtin unset -v -- CDPATH(?:[^\n]*\\\n)*[^\n]*$", text, re.M)
if not m_static:
    die("ci-local.sh: missing post-startup static builtin unset -v -- CDPATH block")
for var_name in (
    "TMP", "TEMP",
    "_mk_dir", "_mk_rc", "_mk_canon", "_py_rc",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
):
    if not re.search(rf"\b{re.escape(var_name)}\b", m_static.group(0)):
        die(f"ci-local.sh: post-startup static unset block missing {var_name}")

# 2. Per-site proximity check on EVERY GIT_BIN="$(resolve_nonshim git)" site + run_gitleaks_git().
git_sites = [i for i, l in enumerate(lines) if 'GIT_BIN="$(resolve_nonshim git)"' in l]
if len(git_sites) != 1:
    die(f"ci-local.sh: expected exactly 1 resolve_nonshim git site, found {len(git_sites)}")
for idx_l in git_sites:
    window = "\n".join(lines[idx_l : min(len(lines), idx_l + 3)])
    if '[[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]]' not in window:
        die(f"ci-local.sh:{idx_l + 1}: missing GIT_BIN /*/* guard next to resolve_nonshim git")
m_rg = re.search(r"^run_gitleaks_git\(\)\s*\{.*?^\}", text, re.M | re.S)
if not m_rg or '[[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]]' not in m_rg.group(0):
    die("ci-local.sh: run_gitleaks_git() missing GIT_BIN /*/* guard")

# 3. Exact 2 bidirectional _mk_dir repo-overlap guards + scoped umask restoration audit across Sites 1 & 2.
bidir_matches = re.findall(r'\|\| "\$REPO_DIR" == "\$_mk_dir/"\*', text)
if len(bidir_matches) != 2:
    die(f"ci-local.sh: expected exactly 2 bidirectional _mk_dir repo-overlap guards, found {len(bidir_matches)}")
if len(re.findall(r"builtin unset -v -- _mk_dir _mk_rc _mk_canon _py_rc\b", text)) != 2:
    die("ci-local.sh: expected both mktemp sites to unset _mk_dir _mk_rc _mk_canon _py_rc")

# Site 1 (CI_TMPDIR): umask "$old_umask" restored immediately after mktemp -d before any error branch.
s1_start = text.find('"$cache_canon/nfglyph-ci.XXXXXX"')
s1_end = text.find('CI_TMPDIR="$_mk_dir"', s1_start if s1_start >= 0 else 0)
if s1_start < 0 or s1_end < 0:
    die("ci-local.sh: unable to locate Site 1 CI_TMPDIR mktemp slice")
s1_slice = text[s1_start:s1_end]
s1_lines = s1_slice.splitlines()
if len(s1_lines) < 2 or s1_lines[1].strip() != 'umask "$old_umask"':
    die(f"ci-local.sh: Site 1 must restore umask immediately after mktemp, got: {s1_lines[:3]!r}")
if '|| "$REPO_DIR" == "$_mk_dir/"*' not in s1_slice:
    die("ci-local.sh: Site 1 slice missing bidirectional repo-overlap guard")

# Site 2 (CI_WORK, 4 error branches): every error branch inside umask 077 region immediately precedes die/exit with umask "$old_umask".
s2_start = text.find('"$BASE_TMPDIR/nfglyph-work.XXXXXX"')
s2_end = text.find('CI_WORK="$_mk_dir"', s2_start if s2_start >= 0 else 0)
if s2_start < 0 or s2_end < 0:
    die("ci-local.sh: unable to locate Site 2 CI_WORK mktemp slice")
s2_slice = text[s2_start:s2_end]
s2_lines = s2_slice.splitlines()
err_branches = 0
for idx_s, s_line in enumerate(s2_lines):
    s_strip = s_line.strip()
    if s_strip.startswith(("die ", "exit ")):
        err_branches += 1
        if idx_s == 0 or s2_lines[idx_s - 1].strip() != 'umask "$old_umask"':
            die(f"ci-local.sh: Site 2 (CI_WORK) error branch missing preceding umask restore before: {s_strip}")
if err_branches != 4:
    die(f"ci-local.sh: Site 2 (CI_WORK) expected 4 umask-restoring error branches, found {err_branches}")
if '|| "$REPO_DIR" == "$_mk_dir/"*' not in s2_slice:
    die("ci-local.sh: Site 2 (CI_WORK) slice missing bidirectional repo-overlap guard")

# 4. Zero unguarded >&2 diagnostics across scripts/ci-local.sh.
for lineno, line in enumerate(lines, 1):
    stripped = line.lstrip()
    if stripped.startswith("#") or ">&2" not in line:
        continue
    if re.search(r"\b9>&2\b|\{_fleet_ci_fd2\}>&2|2>&1|2>&-|exec 2>&", line):
        continue
    if not re.search(r"\|\|\s*(builtin\s+)?true\b", line):
        die(f"ci-local.sh:{lineno}: unguarded >&2 diagnostic: {line.strip()}")

# 5. Complete extraction of ALL 3 inline Python blocks: ast.parse(), compile(), AST checks for
#    zero sys.stderr & zero string exit/SystemExit, uniform warnings.showwarning before sys.argv,
#    and _safe_close / swap-before-close / nested-finally / strict fail-closed O_NOFOLLOW audit.
py_matches = []
for m in re.finditer(r"<<'PY'[^\n]*\n(.*?)\nPY(?=\n|\Z)", text, re.S):
    py_matches.append((m.start(), "PY", m.group(1)))
for m in re.finditer(r"-I -B -c(?:\s*\\\n)?\s+'(.*?)'", text, re.S):
    py_matches.append((m.start(), "-c", m.group(1)))
py_matches.sort(key=lambda item: item[0])
inv_count = len(re.findall(r'"\$PYTHON3_BIN"\s+-I\s+-B\b', text))
if len(py_matches) != 3 or len(py_matches) != inv_count:
    die(f"ci-local.sh: inline Python block mismatch (extracted={len(py_matches)}, expected=3, invocations={inv_count})")
if any(tag == "-c" for _, tag, _ in py_matches):
    die("ci-local.sh: unexpected -I -B -c inline Python invocation")

open_blocks = 0
for idx, (_, tag, block) in enumerate(py_matches, 1):
    try:
        tree = ast.parse(block, filename=f"ci-local.sh#py{idx}:{tag}")
        compile(block, f"ci-local.sh#py{idx}:{tag}", "exec")
    except SyntaxError as exc:
        die(f"ci-local.sh inline Python block #{idx} ({tag}) SyntaxError: {exc}")
    if "sys.stderr" in block:
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) references sys.stderr")
    for node in ast.walk(tree):
        if isinstance(node, ast.Attribute) and node.attr == "stderr":
            die(f"ci-local.sh: inline Python block #{idx} ({tag}) accesses .stderr attribute in AST")
        if isinstance(node, ast.Call):
            fn_name = ""
            if isinstance(node.func, ast.Name):
                fn_name = node.func.id
            elif isinstance(node.func, ast.Attribute) and isinstance(node.func.value, ast.Name):
                fn_name = f"{node.func.value.id}.{node.func.attr}"
            if fn_name in ("sys.exit", "SystemExit"):
                if node.args and not (isinstance(node.args[0], ast.Constant) and isinstance(node.args[0].value, int)):
                    die(f"ci-local.sh: inline Python block #{idx} ({tag}) non-int {fn_name}() argument in AST")
    if "os.write(2," not in block:
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) missing direct os.write(2, ...)")
    hook_pos = block.find("warnings.showwarning = _showwarning")
    if hook_pos < 0:
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) missing warnings.showwarning = _showwarning")
    if "sys.argv" in block[:hook_pos]:
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) accesses sys.argv before warnings.showwarning hook")
    if "os.open(" in block:
        open_blocks += 1
        m_sc = re.search(
            r"def _safe_close\(fd\):\n\s+if fd >= 0:\n\s+try:\n\s+os\.close\(fd\)\n\s+except OSError:\n\s+pass",
            block,
        )
        if not m_sc:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) missing OSError-only def _safe_close(fd)")
        if block.count("os.close(") != 1:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) has {block.count('os.close(')} raw os.close( calls (expected 1)")
        if re.search(r"(?:os\.close|_safe_close)\((cur_fd|dst_cur_fd)\)\s*\n\s*\1\s*=\s*next_", block):
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) contains forbidden close-before-swap pattern")
        if "O_NOFOLLOW" not in block or "leaf_fd = os.open(parts[-1], leaf_flags, dir_fd=cur_fd)" not in block:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) missing strict O_NOFOLLOW leaf open")
        if "S_ISLNK(st_leaf.st_mode)" in block or "return False" in block:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) must preserve nfglyph strict fail-closed leaf-symlink policy")
        if 'heavy_nested_dirs = {".git", "node_modules"}' not in block:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) missing heavy_nested_dirs = {{'.git', 'node_modules'}}")

if open_blocks != 1:
    die(f"ci-local.sh: expected exactly 1 os.open() block, found {open_blocks}")

# 6. Self-hardened scripts/test-ci-local.sh header audit (first 200 lines; preserves TMPDIR & _NFGLYPH_CI_ACTIVE_REPO).
test_text = open(test_script, encoding="utf-8").read()
test_head = "\n".join(test_text.splitlines()[:200])
for needle in (
    "POSIXLY_CORRECT=1",
    "unset -f -- unset builtin command compgen read set true : shopt export exec break",
    "/proc/self/fdinfo/2",
    "builtin break",
    "builtin export -n -- IFS",
    'done < <("$_fleet_ci_env_bin" -0)',
    "export PYTHONDONTWRITEBYTECODE=1",
    "printf 'FAIL: missing or symlinked test script: %s\\n' \"$SCRIPT_SOURCE\" >&2 || true",
    "printf 'FAIL: %s\\n' \"$1\" >&2 || true",
):
    if needle not in test_head:
        die(f"test-ci-local.sh: missing self-hardening guard in header: {needle}")
m_test_static = re.search(r"^builtin unset -v -- CDPATH(?:[^\n]*\\\n)*[^\n]*$", test_head, re.M)
if not m_test_static:
    die("test-ci-local.sh: missing post-startup static builtin unset -v -- CDPATH block")
for var_name in (
    "TMP", "TEMP",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
):
    if not re.search(rf"\b{re.escape(var_name)}\b", m_test_static.group(0)):
        die(f"test-ci-local.sh: post-startup static unset block missing {var_name}")
for preserved_var in ("TMPDIR", "_NFGLYPH_CI_ACTIVE_REPO"):
    if re.search(rf"\b{re.escape(preserved_var)}\b", m_test_static.group(0)):
        die(f"test-ci-local.sh: post-startup static unset block must NOT unset {preserved_var}")
for env_diag in (
    "ERROR [test-ci-local]: required env binary not found for residual BASH_FUNC_* check",
    "ERROR [test-ci-local]: refusing residual BASH_FUNC_* environment variable:",
):
    m = re.search(re.escape(env_diag) + r"[^\n]*", test_head)
    if not m or ">&2 || builtin true" not in m.group(0):
        die(f"test-ci-local.sh: unguarded startup diagnostic: {env_diag}")
PY

run_adv none 30 "$FX_DIR" "$out_f" "$err_f" \
  "PATH=/usr/bin:/bin" \
  -- "$REAL_PYTHON3" -I -B -- "$ast_driver" "$CI_LOCAL" "$ROOT/scripts/test-ci-local.sh"
(( LAST_RC == 0 )) || fail "20.2 AST/structural invariant audit failed (rc=$LAST_RC): $(cat -- "$err_f")"
rm -f -- "$ast_driver"

pass "BaseException/KeyboardInterrupt _safe_close() raw-FD ownership & multi-FD finally sweep, depth-3 fail-closed leaf-symlink check, and ast.parse()/structural audit"
}

# Run the 20 disjoint fixture groups with modest bounded concurrency (default 2
# workers to stay OOM-safe on 4-core / 5.7 GiB hosts) and deterministic output.
# Each worker executes directly under `set -euo pipefail`, forwards signals to
# its active child process, and writes a `.ok` sentinel ONLY after full completion.
GROUP_ORDER=(17 16 15 18 20 19 13 12 10 14 11 6 8 5 4 2 7 3 1 9)
GROUP_PRINT_ORDER=(1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20)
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
  rm -f -- "$TEST_ROOT/.out-${BASHPID}.log" "$TEST_ROOT/.out-fn-${BASHPID}.log" "$TEST_ROOT/.out-rel-${BASHPID}.log" "$TEST_ROOT/.no-hijack-${BASHPID}.log" 2>/dev/null || true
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
    if [[ -f "$TEST_ROOT/group_${g}.out" ]]; then
      cat -- "$TEST_ROOT/group_${g}.out" >&2 || true
    fi
    printf 'FAIL: group %s exited %d (ok_sentinel=%s)\n' "$g" "$rc" "$([[ -f "$TEST_ROOT/group_${g}.ok" ]] && echo yes || echo no)" >&2 || true
    failed=1
  fi
done

(( failed == 0 )) || exit 1
find /tmp -maxdepth 1 -name 'nfglyph*' 2>/dev/null | LC_ALL=C sort > "$AFTER_TMP_NF"
NEW_TMP_NF="$(comm -13 "$BEFORE_TMP_NF" "$AFTER_TMP_NF")"
if [[ -n "$NEW_TMP_NF" ]]; then
  printf 'Leaked /tmp/nfglyph* entries:\n%s\n' "$NEW_TMP_NF" >&2 || true
  fail "leaked /tmp/nfglyph* temporary directory detected"
fi
(( PASS_COUNT == 20 )) || fail "expected 20 passing regression groups, got $PASS_COUNT"
printf '\nALL %d NFGLYPH CI-LOCAL REGRESSION GROUPS PASSED\n' "$PASS_COUNT"
