#!/usr/bin/env bash
# Local CI verification suite for Synchro (michaelmonetized/synchro).
# Headless, OOM-safe (5 GB RAM / zram), R2 fail-closed (zero GitHub Actions,
# zero AUR/packaging execution, zero host ~/.config or ~/.local mutations).
#
# Recommended invocation (handles /tmp/fleet-ci-heavy.lock, RAM/swap guard,
# cgroup v2 ceiling, and logging):
#   FLEET_CI_STRICT=1 ~/Projects/fleet-ci/run-ci.sh --no-pull ~/Projects/synchro
#
# Note on cold builds (when build/ does not yet exist): compiling all 605 Ninja
# targets at <=2 parallel jobs on a 5 GB host takes ~38 minutes, exceeding
# run-ci.sh's default 1200s timeout. Pass --build-timeout 3600 (or
# FLEET_CI_BUILD_TIMEOUT=3600) for a first cold build; warm incremental runs
# reuse build/ and complete in under a minute.
#
# Standalone invocation should serialize heavy C++ builds externally (do NOT
# self-lock inside this script, or run-ci.sh would deadlock):
#   flock -o -w 600 /tmp/fleet-ci-heavy.lock nice -n 10 bash scripts/ci-local.sh
# Scrub any inherited exported shell functions (BASH_FUNC_*) and hostile shell
# options BEFORE enabling strict mode or invoking builtins/binaries so callers
# cannot shadow set, unset, builtin, command, compgen, read, true, :, shopt,
# export, exec, break, env, find, bash, sh, git, python3, cmake, ninja, ctest,
# qmake6, qmllint, jq, or gitleaks — even under simultaneous shadowing, TMOUT,
# hostile SHELLOPTS/BASHOPTS, or POSIXLY_CORRECT smuggling.
POSIXLY_CORRECT=1
unset -f -- unset builtin command compgen read set true : shopt export exec break 2>/dev/null || :
set +o posix +o errexit +o nounset +o pipefail +o allexport +o noclobber +o noglob +o keyword +o xtrace +o verbose +o monitor +o errtrace +o functrace +o physical +o histexpand
builtin export -n -- SHELLOPTS BASHOPTS 2>/dev/null || builtin true
builtin unset -v -- POSIXLY_CORRECT TMOUT BASH_COMPAT PS4 GLOBIGNORE FUNCNEST EXECIGNORE _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2 _fleet_ci_fd2_closed _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin
builtin shopt -u inherit_errexit nocasematch nocaseglob nullglob failglob dotglob extglob globstar localvar_inherit localvar_unset lastpipe xpg_echo expand_aliases execfail extdebug cdable_vars assoc_expand_once array_expand_once varredir_close bash_source_fullpath compat31 compat32 compat40 compat41 compat42 compat43 compat44 2>/dev/null || builtin true
# Track whether FD 2 started closed (or Bash 5.3 opened the script file O_RDONLY
# onto a closed FD 2) so BASH_XTRACEFD restore and procsub teardown never leave
# an O_RDONLY script or pipe descriptor attached to FD 2.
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
# Bash 5.3 closes the descriptor named by BASH_XTRACEFD when unset; preserve
# any open standard FDs (0/1/2) via plain `exec` (never `builtin exec`, which
# does not persist {var} redirections) and leave closed FDs closed.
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
    builtin printf 'ERROR [ci-local]: required env binary not found for residual BASH_FUNC_* check\n' >&2 || builtin true
    builtin exit 1
  fi
fi
while IFS= builtin read -r -d '' _fleet_ci_env || [[ -n "$_fleet_ci_env" ]]; do
  if [[ "${_fleet_ci_env%%=*}" == BASH_FUNC_* ]]; then
    builtin printf 'ERROR [ci-local]: refusing residual BASH_FUNC_* environment variable: %s\n' "${_fleet_ci_env%%=*}" >&2 || builtin true
    builtin exit 1
  fi
done < <("$_fleet_ci_env_bin" -0)
builtin wait "$!"
if (( _fleet_ci_fd2_closed == 1 )); then
  exec 2>&-
fi
builtin unset -v -- _fleet_ci_env _fleet_ci_env_bin _fleet_ci_fn _fleet_ci_fd2_closed

# Capture optional job override before sanitizing ambient environment.
# Clear any caller-exported attribute first so RAW_CMAKE_JOBS never leaks to children.
# Note: fleet-ci/run-ci.sh strips CMAKE_BUILD_PARALLEL_LEVEL via env -i; pass
# FLEET_CI_CMAKE_JOBS when invoking through run-ci.sh.
builtin unset -v -- RAW_CMAKE_JOBS
RAW_CMAKE_JOBS="${FLEET_CI_CMAKE_JOBS:-${CMAKE_BUILD_PARALLEL_LEVEL:-}}"

builtin unset -v -- CDPATH BASH_ENV ENV GLOBIGNORE FUNCNEST EXECIGNORE BASH_COMPAT \
  TAR_OPTIONS UNZIP UNZIPOPT GZIP BZIP BZIP2 XZ_OPT XZ_DEFAULTS \
  DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS \
  HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK \
  GNOME_KEYRING_CONTROL MISE_DATA_DIR \
  XDG_CURRENT_DESKTOP XDG_SESSION_TYPE DESKTOP_SESSION \
  LD_LIBRARY_PATH LD_PRELOAD APPDIR APPIMAGE OWD \
  MAKEFLAGS GNUMAKEFLAGS MFLAGS \
  CC CXX CPP CFLAGS CXXFLAGS CPPFLAGS LDFLAGS LD AR NM RANLIB STRIP \
  CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIBRARY_PATH PKG_CONFIG \
  CMAKE_GENERATOR CMAKE_BUILD_TYPE CMAKE_TOOLCHAIN_FILE CMAKE_BUILD_PARALLEL_LEVEL \
  NINJA_STATUS \
  TMP TEMP CI_TMPDIR CI_WORK ISO_RUN_TMP CLEANUP_DONE BASE_TMPDIR EMPTY_IGNORE \
  SCRIPT_SOURCE INVOKED_SCRIPT SCRIPT_FILE INVOKED_FILE SCRIPT_PARENT INVOKED_PARENT \
  SCRIPT_DIR INVOKED_DIR SCRIPT_REPO_PARENT SCRIPT_REPO_DIR CANON_HOME REPO_DIR \
  ISO_HOME ISO_RUN ISO_BIN BLOCKED_CMD_LOG HOST_SNAP_BEFORE HOST_SNAP_AFTER \
  READLINK_BIN PYTHON_BIN ENV_BIN FIND_BIN MKTEMP_BIN DIRNAME_BIN STAT_BIN \
  GIT_BIN GITLEAKS_BIN BASH_BIN SH_BIN CMAKE_BIN NINJA_BIN CXX_BIN CTEST_BIN \
  JQ_BIN DBUS_RUN_SESSION_BIN QMLLINT_BIN QMLLINT_VER \
  AWK_BIN GREP_BIN SORT_BIN DIFF_BIN NPROC_BIN \
  _mk_dir _mk_rc _mk_canon _py_rc \
  _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2 _fleet_ci_fd2_closed \
  _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin

# Dynamically scrub ambient GIT_*, GITLEAKS_*, PYTHON*, QML*, QT_*, SYNCHRO_*,
# DBUS_*, LD_*, CMAKE_*, CTEST_*, CCACHE_*, PKG_CONFIG_*, and NINJA_* overrides
# so builds, tests, and secret scans never inherit host state.
for _ci_var in "${!GIT_@}" "${!GITLEAKS_@}" "${!PYTHON@}" \
  "${!QML_@}" "${!QML2_@}" "${!QT_@}" "${!SYNCHRO_@}" "${!DBUS_@}" \
  "${!LD_@}" "${!CMAKE_@}" "${!CTEST_@}" "${!CCACHE_@}" "${!PKG_CONFIG_@}" "${!NINJA_@}"; do
  builtin unset -v -- "$_ci_var"
done
builtin unset -v -- _ci_var

export PYTHONDONTWRITEBYTECODE=1

usage() {
  cat <<'USAGE'
Usage: scripts/ci-local.sh [options]

Run Synchro's headless, OOM-safe, R2 fail-closed local CI verification suite:
  0. Fail-fast gitleaks override preflight & git repo inspection
  1. Shell, Python (in-memory, zero __pycache__ writes), & handler JSON syntax checks
  2. Bounded incremental CMake/Ninja Release build with serialized linking (pool link=1)
  3. Fail-closed Qt6 qmllint across all QML files (-W 0, zero-noise legacy suppressions)
  4. Hermetic headless ctest suite (isolated HOME/XDG + private dbus-run-session, -j 1)
  5. Hermetic headless synchro CLI smoke checks (zero host HOME/D-Bus/mutation leaks)
  6. Offline R2 CI regression suite (scripts/test-ci-local.sh; never touches build/)
  7. Post-test gitleaks override check + fail-closed O_NOFOLLOW gitleaks secret scan

Options:
  --strict           Enforce strict mode (forbids --skip-gitleaks / FLEET_CI_SKIP_GITLEAKS=1)
  --skip-gitleaks    Skip gitleaks override checks and secret scan (forbidden under
                     --strict / FLEET_CI_STRICT=1 / FLEET_CI_REQUIRE_GITLEAKS=1)
  -h, --help         Show this help and exit

Environment overrides (pass through fleet-ci/run-ci.sh):
  FLEET_CI_REPO_DIR            Override target repository root (non-symlink)
  FLEET_CI_STRICT=1            Equivalent to --strict (0|1)
  FLEET_CI_SKIP_GITLEAKS=1     Equivalent to --skip-gitleaks (0|1; forbidden in strict mode)
  FLEET_CI_REQUIRE_GITLEAKS=1  Forbid skipping gitleaks even outside --strict (0|1)
  FLEET_CI_CMAKE_JOBS          Requested parallel build jobs (clamped to <=2 on <=8 GiB hosts)

Cold build note:
  When build/ is absent, pass --build-timeout 3600 (or FLEET_CI_BUILD_TIMEOUT=3600)
  to fleet-ci/run-ci.sh so the initial 605-target C++20/Qt6 build finishes cleanly.
USAGE
}

die() {
  printf 'ERROR [ci-local]: %s\n' "$*" >&2 || true
  exit 1
}

die_usage() {
  printf 'ERROR [ci-local]: %s\n' "$*" >&2 || true
  exit 2
}

warn() {
  printf 'WARN [ci-local]: %s\n' "$*" >&2 || true
}

parse_bool_env() {
  local name="$1" raw="${2:-}" default_val="$3" out_var="$4"
  case "$raw" in
    "") printf -v "$out_var" '%s' "$default_val" ;;
    0) printf -v "$out_var" '%s' "0" ;;
    1) printf -v "$out_var" '%s' "1" ;;
    *) die "$name must be 0 or 1 (got '$raw')" ;;
  esac
}

byte_len() {
  (LC_ALL=C; printf '%d\n' "${#1}")
}

normalize_safe_home() {
  local out_var="$1" h="${HOME:-}"
  while [[ "$h" == *"//"* ]]; do
    h="${h//\/\//\/}"
  done
  while [[ "$h" != "/" && "$h" == */ ]]; do
    h="${h%/}"
  done
  if [[ -n "$h" \
    && "$h" == /* \
    && "$h" != "/" \
    && "$h" != *:* \
    && "$h" != *$'\n'* \
    && "$h" != *$'\r'* \
    && "${h}/" != *"/./"* \
    && "${h}/" != *"/../"* \
    && ! -L "$h" \
    && -d "$h" ]]; then
    printf -v "$out_var" '%s' "$h"
    return 0
  fi
  return 1
}

bootstrap_path() {
  local new_path="" entry entry_norm rest home_clean=""
  local caller_valid=0
  local -a preferred=()
  local -a deferred_shims=()
  local -a home_deferred_shims=()
  if normalize_safe_home home_clean; then
    preferred=(
      "$home_clean/.local/bin"
      "$home_clean/.bun/bin"
      "$home_clean/.cargo/bin"
      "$home_clean/.local/share/pnpm"
    )
    for entry in \
      "$home_clean/.vite-plus/bin" \
      "$home_clean/.local/share/mise/shims" \
      "$home_clean/.asdf/shims"; do
      if [[ -d "$entry" ]]; then
        home_deferred_shims+=("$entry")
      fi
    done
  fi
  for entry in "${preferred[@]+"${preferred[@]}"}"; do
    if [[ -d "$entry" ]]; then
      case ":${new_path}:" in
        *":$entry:"*) ;;
        *) new_path="${new_path:+$new_path:}$entry" ;;
      esac
    fi
  done
  rest="${PATH:-}"
  if [[ -n "$rest" ]]; then
    rest="${rest}:"
    while [[ -n "$rest" ]]; do
      entry="${rest%%:*}"
      rest="${rest#*:}"
      # Drop empty, relative/CWD, CR/LF, root, or '/.'/'/..' entries so tools
      # never resolve from CWD or tainted PATH segments.
      [[ -n "$entry" && "$entry" == /* && "$entry" != *$'\n'* && "$entry" != *$'\r'* ]] || continue
      entry_norm="$entry"
      while [[ "$entry_norm" == *"//"* ]]; do
        entry_norm="${entry_norm//\/\//\/}"
      done
      while [[ "$entry_norm" != "/" && "$entry_norm" == */ ]]; do
        entry_norm="${entry_norm%/}"
      done
      [[ "$entry_norm" != "/" \
        && "${entry_norm}/" != *"/./"* \
        && "${entry_norm}/" != *"/../"* ]] || continue
      caller_valid=1
      case "$entry_norm" in
        */mise/shims|*/.asdf/shims|*/asdf/shims|*/.vite-plus/bin)
          deferred_shims+=("$entry_norm")
          continue
          ;;
      esac
      case ":${new_path}:" in
        *":$entry_norm:"*) ;;
        *) new_path="${new_path:+$new_path:}$entry_norm" ;;
      esac
    done
  fi
  # Only fall back to /usr/bin:/bin when caller supplied zero valid absolute PATH
  # entries, preserving explicit allowlist PATHs while preventing PATH="" (CWD)
  # or missing core tools (e.g. cat in --help). Append before deferred shims.
  if (( caller_valid == 0 )); then
    for entry in /usr/bin /bin; do
      case ":${new_path}:" in
        *":$entry:"*) ;;
        *) new_path="${new_path:+$new_path:}$entry" ;;
      esac
    done
  fi
  for entry in "${deferred_shims[@]+"${deferred_shims[@]}"}" "${home_deferred_shims[@]+"${home_deferred_shims[@]}"}"; do
    case ":${new_path}:" in
      *":$entry:"*) ;;
      *) new_path="${new_path:+$new_path:}$entry" ;;
    esac
  done
  export PATH="$new_path"
}

# Resolve an executable regular file (or symlink to one) on PATH using pure Bash.
# Rejects relative paths, CR/LF, root, '.'/'..' segments, non-executable files,
# directories, and FIFOs (without opening/hanging on FIFOs), skipping invalid
# leading entries to locate a valid executable later on PATH.
resolve_exec() {
  local name="$1" rest="${PATH:-}" d d_norm cand
  [[ -n "$name" && "$name" != */* && -n "$rest" ]] || return 1
  rest="${rest}:"
  while [[ -n "$rest" ]]; do
    d="${rest%%:*}"
    rest="${rest#*:}"
    [[ -n "$d" && "$d" == /* && "$d" != *$'\n'* && "$d" != *$'\r'* ]] || continue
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
    cand="$d_norm/$name"
    if [[ -f "$cand" && -x "$cand" ]]; then
      printf '%s' "$cand"
      return 0
    fi
  done
  return 1
}

READLINK_BIN=""
_init_readlink_bin() {
  READLINK_BIN=""
  if [[ -f /usr/bin/readlink && -x /usr/bin/readlink ]]; then
    READLINK_BIN="/usr/bin/readlink"
    return 0
  elif [[ -f /bin/readlink && -x /bin/readlink ]]; then
    READLINK_BIN="/bin/readlink"
    return 0
  fi
  local rest="${PATH:-}" d d_norm cand
  [[ -n "$rest" ]] || return 0
  rest="${rest}:"
  while [[ -n "$rest" ]]; do
    d="${rest%%:*}"
    rest="${rest#*:}"
    [[ -n "$d" && "$d" == /* && "$d" != *$'\n'* && "$d" != *$'\r'* ]] || continue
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
    cand="$d_norm/readlink"
    if [[ -f "$cand" && -x "$cand" && ! -L "$cand" ]]; then
      READLINK_BIN="$cand"
      return 0
    fi
  done
  return 0
}

is_valid_nonshim_bin() {
  local p="$1" p_norm="" resolved=""
  [[ -n "$p" && "$p" == /* && "$p" != *$'\n'* && "$p" != *$'\r'* && -f "$p" && -x "$p" ]] || return 1
  p_norm="$p"
  while [[ "$p_norm" == *"//"* ]]; do
    p_norm="${p_norm//\/\//\/}"
  done
  [[ "${p_norm}/" != *"/./"* && "${p_norm}/" != *"/../"* ]] || return 1
  case "$p_norm" in
    */mise/shims/*|*/.asdf/shims/*|*/asdf/shims/*|*/.vite-plus/bin/*) return 1 ;;
  esac
  if [[ -n "$READLINK_BIN" ]]; then
    resolved="$("$READLINK_BIN" -f -- "$p" 2>/dev/null || true)"
    [[ -n "$resolved" && "$resolved" == /* && "$resolved" != *$'\n'* && "$resolved" != *$'\r'* && -f "$resolved" && -x "$resolved" ]] || return 1
    case "$resolved" in
      */mise/shims/*|*/.asdf/shims/*|*/asdf/shims/*|*/.vite-plus/bin/*) return 1 ;;
    esac
    case "${resolved##*/}" in
      mise|asdf|vp) return 1 ;;
    esac
  else
    [[ ! -L "$p" ]] || return 1
  fi
  return 0
}

resolve_nonshim() {
  local name="$1" rest="${PATH:-}" d d_norm cand
  [[ -n "$name" && "$name" != */* && -n "$rest" ]] || return 1
  rest="${rest}:"
  while [[ -n "$rest" ]]; do
    d="${rest%%:*}"
    rest="${rest#*:}"
    [[ -n "$d" && "$d" == /* && "$d" != *$'\n'* && "$d" != *$'\r'* ]] || continue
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
    if is_valid_nonshim_bin "$cand"; then
      printf '%s' "$cand"
      return 0
    fi
  done
  return 1
}

resolve_python3() {
  PYTHON_BIN="$(resolve_nonshim python3)" \
    || die "Required non-shim tool not found on PATH: python3"
}

resolve_gitleaks() {
  resolve_nonshim gitleaks
}

mem_field_kb() {
  local key="$1" k="" v="" _rest=""
  if [[ -r /proc/meminfo ]]; then
    while IFS=$' \t' read -r k v _rest || [[ -n "$k" ]]; do
      if [[ "$k" == "${key}:" && "$v" =~ ^[0-9]+$ ]]; then
        printf '%d\n' "$((10#$v))"
        return 0
      fi
    done < /proc/meminfo
  fi
  printf '0\n'
}

find_qt6_qmllint() {
  local -a candidates=()
  local qmake6_bin="" host_bins=""
  if qmake6_bin="$(resolve_nonshim qmake6)"; then
    host_bins="$("$qmake6_bin" -query QT_HOST_BINS 2>/dev/null || true)"
    while [[ "$host_bins" == *"//"* ]]; do
      host_bins="${host_bins//\/\//\/}"
    done
    while [[ "$host_bins" != "/" && "$host_bins" == */ ]]; do
      host_bins="${host_bins%/}"
    done
    if [[ -n "$host_bins" \
      && "$host_bins" == /* \
      && "$host_bins" != "/" \
      && "$host_bins" != *$'\n'* \
      && "$host_bins" != *$'\r'* \
      && "${host_bins}/" != *"/./"* \
      && "${host_bins}/" != *"/../"* ]]; then
      candidates+=("$host_bins/qmllint")
    fi
  fi
  candidates+=("/usr/lib/qt6/bin/qmllint")
  local path_bin=""
  if path_bin="$(resolve_nonshim qmllint)"; then
    candidates+=("$path_bin")
  fi
  local cand ver_out ver
  for cand in "${candidates[@]}"; do
    is_valid_nonshim_bin "$cand" || continue
    ver_out="$("$cand" --version 2>/dev/null || true)"
    ver="${ver_out%%$'\n'*}"
    ver="${ver%$'\r'}"
    if [[ "$ver" =~ ^qmllint[[:space:]]+6\. ]]; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  return 1
}

# Sanitize PATH (drop relative/CWD/CR/LF entries, defer shims, guard colon/CR/LF/
# dot/'//'/symlink HOME) before invoking any external binary such as cat (in usage).
bootstrap_path

# Parse CLI args before validating ambient env vars so --help always exits 0.
CLI_STRICT=0
CLI_SKIP_GITLEAKS=0
while (( $# > 0 )); do
  case "$1" in
    --strict) CLI_STRICT=1; shift ;;
    --skip-gitleaks) CLI_SKIP_GITLEAKS=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die_usage "Unknown option: $1 (use --help for usage)" ;;
  esac
done

env_strict=0
env_skip_gitleaks=0
env_require_gitleaks=0
parse_bool_env "FLEET_CI_STRICT" "${FLEET_CI_STRICT:-}" 0 env_strict
parse_bool_env "FLEET_CI_SKIP_GITLEAKS" "${FLEET_CI_SKIP_GITLEAKS:-}" 0 env_skip_gitleaks
parse_bool_env "FLEET_CI_REQUIRE_GITLEAKS" "${FLEET_CI_REQUIRE_GITLEAKS:-}" 0 env_require_gitleaks

STRICT=0
SKIP_GITLEAKS=0
REQUIRE_GITLEAKS=0
if (( CLI_STRICT == 1 || env_strict == 1 )); then STRICT=1; fi
if (( CLI_SKIP_GITLEAKS == 1 || env_skip_gitleaks == 1 )); then SKIP_GITLEAKS=1; fi
if (( STRICT == 1 || env_require_gitleaks == 1 )); then REQUIRE_GITLEAKS=1; fi

if (( SKIP_GITLEAKS == 1 && (STRICT == 1 || REQUIRE_GITLEAKS == 1) )); then
  die "Refusing --skip-gitleaks / FLEET_CI_SKIP_GITLEAKS=1 when strict mode (--strict / FLEET_CI_STRICT=1) or FLEET_CI_REQUIRE_GITLEAKS=1 is active"
fi

if [[ -n "$RAW_CMAKE_JOBS" ]]; then
  [[ "$RAW_CMAKE_JOBS" =~ ^[1-9][0-9]*$ ]] \
    || die "FLEET_CI_CMAKE_JOBS / CMAKE_BUILD_PARALLEL_LEVEL must be a positive integer (got '$RAW_CMAKE_JOBS')"
fi

# Unified cleanup traps initialized before creating any temporary directories.
CI_TMPDIR=""
CI_WORK=""
ISO_RUN_TMP=""
CLEANUP_DONE=0
FIND_BIN=""
safe_rm_dir() {
  local d="$1"
  if [[ -n "$d" && "$d" == /* && "$d" != "/" && ! -L "$d" && -d "$d" ]]; then
    "${FIND_BIN:-/usr/bin/find}" "$d" -type d ! -perm -u+rwx -exec chmod u+rwx -- {} + 2>/dev/null || true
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
  safe_rm_dir "${ISO_RUN_TMP:-}"
  safe_rm_dir "${CI_WORK:-}"
  safe_rm_dir "${CI_TMPDIR:-}"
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

PYTHON_BIN=""
ENV_BIN=""
MKTEMP_BIN=""
DIRNAME_BIN=""
STAT_BIN=""
GIT_BIN=""
GITLEAKS_BIN=""
BASH_BIN=""
SH_BIN=""
CMAKE_BIN=""
NINJA_BIN=""
CXX_BIN=""
CTEST_BIN=""
JQ_BIN=""
DBUS_RUN_SESSION_BIN=""
QMLLINT_BIN=""
QMLLINT_VER=""
AWK_BIN=""
GREP_BIN=""
SORT_BIN=""
DIFF_BIN=""
NPROC_BIN=""

_init_readlink_bin
resolve_python3

if [[ -f /usr/bin/env && -x /usr/bin/env ]]; then
  ENV_BIN="/usr/bin/env"
elif [[ -f /bin/env && -x /bin/env ]]; then
  ENV_BIN="/bin/env"
elif ENV_BIN="$(resolve_nonshim env)"; then
  :
else
  die "Required tool not found on PATH: env"
fi

FIND_BIN="$(resolve_nonshim find)" || die "Required tool not found on PATH: find"
MKTEMP_BIN="$(resolve_nonshim mktemp)" || die "Required tool not found on PATH: mktemp"
DIRNAME_BIN="$(resolve_nonshim dirname)" || die "Required tool not found on PATH: dirname"
STAT_BIN="$(resolve_nonshim stat || true)"

# Validate directory paths via Python (trailing-slash, lstat('/sym/.'), '..'
# symlink-traversal, newline, writability, and ancestor-symlink safe).
# mode=tmpdir: absolute, non-'/', no '.'/'..', zero symlink components anywhere, writable existing dir.
# mode=absdir: absolute, non-'/', no '.'/'..', non-symlink existing dir, canonical != '/'.
# mode=dir:    non-empty, non-'/', no '.'/'..' symlink bypass, target non-symlink existing dir, canonical != '/'.
validate_dir_py() {
  local mode="$1" raw="$2" label="$3"
  "$PYTHON_BIN" -I -B - "$mode" "$raw" "$label" <<'PY'
import os
import stat
import sys
import warnings


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


mode, raw, label = sys.argv[1], sys.argv[2], sys.argv[3]
if not raw:
    fail(f"{label} is empty")
if "\n" in raw or "\r" in raw:
    fail(f"refusing newline in {label}")

trimmed = raw.rstrip("/") or "/"
if trimmed == "/":
    fail(f"refusing root directory as {label}")

if mode == "tmpdir":
    if not os.path.isabs(trimmed):
        fail(f"{label} must be an absolute path: {raw}")
    parts = [p for p in trimmed.split("/") if p]
    if "." in parts:
        fail(f"refusing '.' component in {label}: {raw}")
    if ".." in parts:
        fail(f"refusing '..' component in {label}: {raw}")
    cur = ""
    st = None
    for part in parts:
        cur = f"{cur}/{part}"
        try:
            st = os.lstat(cur)
        except OSError as exc:
            fail(f"{label} path inaccessible ({cur}): {exc}")
        if stat.S_ISLNK(st.st_mode):
            fail(f"refusing symlinked {label} or symlink component: {raw} ({cur})")
    if st is None or not stat.S_ISDIR(st.st_mode):
        fail(f"{label} is not a directory: {raw}")
    try:
        canon = os.path.realpath(trimmed, strict=True)
    except OSError as exc:
        fail(f"failed to canonicalize {label}: {raw} ({exc})")
    norm = os.path.normpath(trimmed)
    if "\n" in canon or "\r" in canon:
        fail(f"refusing newline in canonical {label}")
    if canon != norm or canon == "/":
        fail(f"refusing {label} resolving through symlink or root: {raw} -> {canon}")
    if not os.access(canon, os.R_OK | os.W_OK | os.X_OK):
        fail(f"{label} is not readable/writable/searchable: {raw}")
    sys.stdout.write(canon)
elif mode in ("absdir", "dir"):
    parts = [p for p in trimmed.split("/") if p]
    if mode == "absdir":
        if not os.path.isabs(trimmed):
            fail(f"{label} must be an absolute path: {raw}")
        if "." in parts:
            fail(f"refusing '.' component in {label}: {raw}")
        if ".." in parts:
            fail(f"refusing '..' component in {label}: {raw}")
    else:
        if os.path.isabs(trimmed):
            if "." in parts:
                fail(f"refusing '.' component in {label}: {raw}")
            if ".." in parts:
                fail(f"refusing '..' component in {label}: {raw}")
        elif trimmed != ".":
            check_parts = parts[1:] if parts and parts[0] == "." else parts
            if "." in check_parts:
                fail(f"refusing '.' component in {label}: {raw}")
            seen_non_dotdot = False
            for part in check_parts:
                if part == "..":
                    if seen_non_dotdot:
                        fail(f"refusing '..' component in {label}: {raw}")
                else:
                    seen_non_dotdot = True
    try:
        st = os.lstat(trimmed)
    except OSError as exc:
        fail(f"{label} does not exist: {raw} ({exc})")
    if stat.S_ISLNK(st.st_mode):
        fail(f"refusing symlink {label}: {raw}")
    if not stat.S_ISDIR(st.st_mode):
        fail(f"{label} is not a directory: {raw}")
    try:
        canon = os.path.realpath(trimmed, strict=True)
    except OSError as exc:
        fail(f"failed to canonicalize {label}: {raw} ({exc})")
    if "\n" in canon or "\r" in canon or canon == "/":
        fail(f"refusing invalid canonical {label}")
    sys.stdout.write(canon)
else:
    fail(f"unknown validation mode: {mode}")
PY
}

validate_regular_file_py() {
  local raw="$1" label="$2"
  "$PYTHON_BIN" -I -B - "$raw" "$label" <<'PY'
import os
import stat
import sys
import warnings


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


raw, label = sys.argv[1], sys.argv[2]


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


if not raw:
    fail(f"{label} is empty")
if "\n" in raw or "\r" in raw:
    fail(f"refusing newline in {label}")
if raw.endswith("/"):
    fail(f"{label} must be an existing regular non-symlink file: {raw}")

parent = os.path.dirname(raw) or "."
base = os.path.basename(raw)
if base in ("", ".", ".."):
    fail(f"refusing unsafe filename in {label}: {raw}")

p_trimmed = parent.rstrip("/") or "/"
if p_trimmed != "/":
    p_parts = [p for p in p_trimmed.split("/") if p]
    if os.path.isabs(p_trimmed):
        if "." in p_parts:
            fail(f"refusing '.' component in {label} parent directory: {raw}")
        if ".." in p_parts:
            fail(f"refusing '..' component in {label} parent directory: {raw}")
    elif p_trimmed != ".":
        check_parts = p_parts[1:] if p_parts and p_parts[0] == "." else p_parts
        if "." in check_parts:
            fail(f"refusing '.' component in {label} parent directory: {raw}")
        seen_non_dotdot = False
        for part in check_parts:
            if part == "..":
                if seen_non_dotdot:
                    fail(f"refusing '..' component in {label} parent directory: {raw}")
            else:
                seen_non_dotdot = True
    try:
        pst = os.lstat(p_trimmed)
    except OSError as exc:
        fail(f"{label} parent directory inaccessible: {raw} ({exc})")
    if stat.S_ISLNK(pst.st_mode):
        fail(f"refusing symlink parent directory for {label}: {raw}")
    if not stat.S_ISDIR(pst.st_mode):
        fail(f"{label} parent is not a directory: {raw}")

try:
    st = os.lstat(raw)
except OSError as exc:
    fail(f"{label} must be an existing regular non-symlink file: {raw} ({exc})")
if stat.S_ISLNK(st.st_mode) or not stat.S_ISREG(st.st_mode):
    fail(f"{label} must be an existing regular non-symlink file: {raw}")

try:
    canon = os.path.realpath(raw, strict=True)
except OSError as exc:
    fail(f"failed to canonicalize {label}: {raw} ({exc})")
if "\n" in canon or "\r" in canon:
    fail(f"refusing newline in canonical {label}")
sys.stdout.write(canon)
PY
}

_py_rc=0
CANON_HOME="$(validate_dir_py absdir "${HOME:-}" "HOME")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"

SCRIPT_SOURCE="${BASH_SOURCE[0]:-}"
[[ -n "$SCRIPT_SOURCE" \
  && "$SCRIPT_SOURCE" != *$'\n'* \
  && "$SCRIPT_SOURCE" != *$'\r'* \
  && "$SCRIPT_SOURCE" != */ \
  && -f "$SCRIPT_SOURCE" \
  && ! -L "$SCRIPT_SOURCE" ]] || die "Refusing missing or symlinked script path: $SCRIPT_SOURCE"
_py_rc=0
SCRIPT_FILE="$(validate_regular_file_py "$SCRIPT_SOURCE" "script path")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"
SCRIPT_PARENT="$("$DIRNAME_BIN" -- "$SCRIPT_SOURCE")"
_py_rc=0
SCRIPT_DIR="$(validate_dir_py dir "$SCRIPT_PARENT" "script directory")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"

# Bash 5.3's BASHOPTS=bash_source_fullpath pre-dereferences BASH_SOURCE[0]
# before line 1 executes, whereas $0 retains the un-dereferenced invoked path.
INVOKED_SCRIPT="${0:-}"
[[ -n "$INVOKED_SCRIPT" \
  && "$INVOKED_SCRIPT" != *$'\n'* \
  && "$INVOKED_SCRIPT" != *$'\r'* \
  && "$INVOKED_SCRIPT" != */ \
  && -f "$INVOKED_SCRIPT" \
  && ! -L "$INVOKED_SCRIPT" ]] || die "Refusing missing or symlinked invoked script path: $INVOKED_SCRIPT"
_py_rc=0
INVOKED_FILE="$(validate_regular_file_py "$INVOKED_SCRIPT" "invoked script path")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"
INVOKED_PARENT="$("$DIRNAME_BIN" -- "$INVOKED_SCRIPT")"
_py_rc=0
INVOKED_DIR="$(validate_dir_py dir "$INVOKED_PARENT" "invoked script directory")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"
[[ "$INVOKED_DIR" == "$SCRIPT_DIR" && "$INVOKED_FILE" == "$SCRIPT_FILE" ]] \
  || die "Invoked script ($INVOKED_FILE / $INVOKED_DIR) does not match script ($SCRIPT_FILE / $SCRIPT_DIR)"

SCRIPT_REPO_PARENT="$("$DIRNAME_BIN" -- "$SCRIPT_DIR")"
_py_rc=0
SCRIPT_REPO_DIR="$(validate_dir_py dir "$SCRIPT_REPO_PARENT" "script repository directory")" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"

if [[ -n "${FLEET_CI_REPO_DIR:-}" ]]; then
  _py_rc=0
  REPO_DIR="$(validate_dir_py dir "$FLEET_CI_REPO_DIR" "FLEET_CI_REPO_DIR")" || _py_rc=$?
  (( _py_rc == 0 )) || exit "$_py_rc"
else
  REPO_DIR="$SCRIPT_REPO_DIR"
fi

if [[ "${_SYNCHRO_CI_ACTIVE_REPO:-}" == "$REPO_DIR" ]]; then
  die "Refusing nested recursive invocation on $REPO_DIR"
fi
export _SYNCHRO_CI_ACTIVE_REPO="$REPO_DIR"

# Validate caller TMPDIR BEFORE changing directory. Fail closed on invalid,
# symlinked, ancestor-symlinked, relative, '..', '/', unwritable, or in-repo TMPDIR.
# Adopt caller TMPDIR directly (never deleting it on exit) only when disk-backed
# inside canonical $HOME; otherwise upgrade cleanly to a private 0700 dir under $CANON_HOME/.cache.
BASE_TMPDIR=""
use_caller_tmp=0
if [[ -n "${TMPDIR:-}" ]]; then
  _py_rc=0
  tmp_canon="$(validate_dir_py tmpdir "$TMPDIR" "TMPDIR")" || _py_rc=$?
  (( _py_rc == 0 )) || exit "$_py_rc"
  if [[ "$tmp_canon" == "$REPO_DIR" || "$tmp_canon" == "$REPO_DIR/"* ]]; then
    die "Refusing TMPDIR inside repository directory: $tmp_canon (repo: $REPO_DIR)"
  fi
  tmp_fs=""
  if [[ -n "$STAT_BIN" ]]; then
    tmp_fs="$(LC_ALL=C "$STAT_BIN" -f -c '%T' -- "$tmp_canon" 2>/dev/null || true)"
  fi
  if [[ "$tmp_canon" == "$CANON_HOME/"* && -n "$tmp_fs" && "$tmp_fs" != "tmpfs" && "$tmp_fs" != "ramfs" ]]; then
    BASE_TMPDIR="$tmp_canon"
    use_caller_tmp=1
  fi
fi
if (( use_caller_tmp == 0 )); then
  cache_dir="$CANON_HOME/.cache"
  if [[ "$cache_dir" == "$REPO_DIR" || "$cache_dir" == "$REPO_DIR/"* ]]; then
    die "Refusing cache directory inside repository directory: $cache_dir"
  fi
  [[ ! -L "$cache_dir" ]] || die "Refusing symlinked cache directory: $cache_dir"
  if [[ -e "$cache_dir" && ! -d "$cache_dir" ]]; then
    die "Cache path exists and is not a directory: $cache_dir"
  fi
  mkdir -p -- "$cache_dir"
  _py_rc=0
  cache_canon="$(validate_dir_py tmpdir "$cache_dir" "cache directory")" || _py_rc=$?
  (( _py_rc == 0 )) || exit "$_py_rc"
  if [[ "$cache_canon" == "$REPO_DIR" || "$cache_canon" == "$REPO_DIR/"* ]]; then
    die "Refusing cache directory inside repository directory: $cache_canon"
  fi
  old_umask="$(umask)"
  umask 077
  _mk_rc=0
  _mk_dir="$("$MKTEMP_BIN" -d -- "$cache_canon/synchro-ci.XXXXXX")" || _mk_rc=$?
  umask "$old_umask"
  if (( _mk_rc != 0 )) \
    || [[ -z "$_mk_dir" \
    || "$_mk_dir" == *$'\n'* \
    || "$_mk_dir" == *$'\r'* \
    || "$_mk_dir" != "$cache_canon/synchro-ci."?* \
    || "${_mk_dir#"$cache_canon/"}" == */* \
    || "$_mk_dir" == "/" \
    || ! -d "$_mk_dir" \
    || -L "$_mk_dir" ]]; then
    die "Failed to create private temporary directory"
  fi
  _py_rc=0
  _mk_canon="$(validate_dir_py tmpdir "$_mk_dir" "temporary directory")" || _py_rc=$?
  (( _py_rc == 0 )) || exit "$_py_rc"
  [[ "$_mk_canon" == "$_mk_dir" ]] || die "Failed to validate private temporary directory: $_mk_dir"
  if [[ "$_mk_dir" == "$REPO_DIR" || "$_mk_dir" == "$REPO_DIR/"* || "$REPO_DIR" == "$_mk_dir/"* ]]; then
    die "Refusing TMPDIR overlapping repository directory: $_mk_dir (repo: $REPO_DIR)"
  fi
  CI_TMPDIR="$_mk_dir"
  builtin unset -v -- _mk_dir _mk_rc _mk_canon _py_rc
  BASE_TMPDIR="$CI_TMPDIR"
fi
if [[ "$BASE_TMPDIR" == "$REPO_DIR" || "$BASE_TMPDIR" == "$REPO_DIR/"* ]]; then
  die "Refusing TMPDIR inside repository directory: $BASE_TMPDIR (repo: $REPO_DIR)"
fi

old_umask="$(umask)"
umask 077
_mk_rc=0
_mk_dir="$("$MKTEMP_BIN" -d -- "$BASE_TMPDIR/sc.XXXXXX")" || _mk_rc=$?
if (( _mk_rc != 0 )) \
  || [[ -z "$_mk_dir" \
  || "$_mk_dir" == *$'\n'* \
  || "$_mk_dir" == *$'\r'* \
  || "$_mk_dir" != "$BASE_TMPDIR/sc."?* \
  || "${_mk_dir#"$BASE_TMPDIR/"}" == */* \
  || "$_mk_dir" == "/" \
  || ! -d "$_mk_dir" \
  || -L "$_mk_dir" ]]; then
  umask "$old_umask"
  die "Failed to create private CI work directory"
fi
_py_rc=0
_mk_canon="$(validate_dir_py tmpdir "$_mk_dir" "CI work directory")" || _py_rc=$?
if (( _py_rc != 0 )); then
  umask "$old_umask"
  exit "$_py_rc"
fi
if [[ "$_mk_canon" != "$_mk_dir" ]]; then
  umask "$old_umask"
  die "Failed to validate private CI work directory: $_mk_dir"
fi
if [[ "$_mk_dir" == "$REPO_DIR" || "$_mk_dir" == "$REPO_DIR/"* || "$REPO_DIR" == "$_mk_dir/"* ]]; then
  umask "$old_umask"
  die "Refusing CI work directory overlapping repository directory: $_mk_dir (repo: $REPO_DIR)"
fi
CI_WORK="$_mk_dir"
builtin unset -v -- _mk_dir _mk_rc _mk_canon _py_rc
ISO_HOME="$CI_WORK/iso-home"
BLOCKED_CMD_LOG="$CI_WORK/blocked-cmd.log"
mkdir -p -m 700 -- \
  "$CI_WORK/tmp" \
  "$CI_WORK/wt-scan" \
  "$CI_WORK/xdg/cache" \
  "$CI_WORK/xdg/state" \
  "$CI_WORK/xdg/config" \
  "$CI_WORK/xdg/data" \
  "$CI_WORK/xdg/runtime" \
  "$ISO_HOME/.config" \
  "$ISO_HOME/.local/share" \
  "$ISO_HOME/.local/state" \
  "$ISO_HOME/.cache" \
  "$ISO_HOME/synchro-home"

# Keep private D-Bus unix socket dir <=80 bytes (well under Linux's 108-byte
# sockaddr_un.sun_path limit) AND free of ':' (which would otherwise split
# PATH="$ISO_BIN:/usr/bin:/bin" and D-Bus unix:dir=... under colon-HOME).
iso_run_cand="$CI_WORK/r"
if (( $(byte_len "$iso_run_cand") > 80 )) || [[ "$CI_WORK" == *:* ]]; then
  _py_rc=0
  sys_tmp_canon="$(validate_dir_py tmpdir "/tmp" "/tmp")" || _py_rc=$?
  if (( _py_rc != 0 )); then
    umask "$old_umask"
    exit "$_py_rc"
  fi
  if [[ "$sys_tmp_canon" == "$REPO_DIR" || "$sys_tmp_canon" == "$REPO_DIR/"* ]]; then
    umask "$old_umask"
    die "Refusing ISO_RUN inside repository directory: $sys_tmp_canon"
  fi
  _mk_rc=0
  _mk_dir="$("$MKTEMP_BIN" -d -- "$sys_tmp_canon/sc-r.XXXXXX")" || _mk_rc=$?
  if (( _mk_rc != 0 )) \
    || [[ -z "$_mk_dir" \
    || "$_mk_dir" == *$'\n'* \
    || "$_mk_dir" == *$'\r'* \
    || "$_mk_dir" == *:* \
    || "$_mk_dir" != "$sys_tmp_canon/sc-r."?* \
    || "${_mk_dir#"$sys_tmp_canon/"}" == */* \
    || "$_mk_dir" == "/" \
    || ! -d "$_mk_dir" \
    || -L "$_mk_dir" ]]; then
    umask "$old_umask"
    die "Failed to create private D-Bus runtime directory"
  fi
  if (( $(byte_len "$_mk_dir/r") > 80 )); then
    umask "$old_umask"
    die "Refusing overlong D-Bus runtime directory: $_mk_dir"
  fi
  _py_rc=0
  _mk_canon="$(validate_dir_py tmpdir "$_mk_dir" "D-Bus runtime directory")" || _py_rc=$?
  if (( _py_rc != 0 )); then
    umask "$old_umask"
    exit "$_py_rc"
  fi
  if [[ "$_mk_canon" != "$_mk_dir" ]]; then
    umask "$old_umask"
    die "Failed to validate private D-Bus runtime directory: $_mk_dir"
  fi
  if [[ "$_mk_dir" == "$REPO_DIR" || "$_mk_dir" == "$REPO_DIR/"* || "$REPO_DIR" == "$_mk_dir/"* ]]; then
    umask "$old_umask"
    die "Refusing ISO_RUN overlapping repository directory: $_mk_dir (repo: $REPO_DIR)"
  fi
  ISO_RUN_TMP="$_mk_dir"
  builtin unset -v -- _mk_dir _mk_rc _mk_canon _py_rc
  ISO_RUN="$ISO_RUN_TMP/r"
  ISO_BIN="$ISO_RUN_TMP/bin"
  mkdir -p -m 700 -- "$ISO_RUN" "$ISO_BIN"
else
  ISO_RUN="$iso_run_cand"
  ISO_BIN="$ISO_HOME/bin"
  mkdir -p -m 700 -- "$ISO_RUN" "$ISO_BIN"
fi

EMPTY_IGNORE="$CI_WORK/empty.gitleaksignore"
: > "$EMPTY_IGNORE"
: > "$BLOCKED_CMD_LOG"
chmod 600 -- "$EMPTY_IGNORE" "$BLOCKED_CMD_LOG"
umask "$old_umask"

# Failing tripwire stubs ahead of /usr/bin:/bin during isolated tests & CLI smoke checks.
escaped_blocked_log="${BLOCKED_CMD_LOG//\'/\'\\\'\'}"
for blocked in systemctl systemd-run uwsm-app xdg-open gh makepkg yay paru; do
  printf '#!/bin/sh\nprintf '\''%%s %%s\\n'\'' '\''%s'\'' "$*" >> '\''%s'\''\nexit 126\n' \
    "$blocked" "$escaped_blocked_log" > "$ISO_BIN/$blocked"
  chmod 700 -- "$ISO_BIN/$blocked"
done

export TMPDIR="$CI_WORK/tmp"
export TMP="$CI_WORK/tmp"
export TEMP="$CI_WORK/tmp"
export XDG_CACHE_HOME="$CI_WORK/xdg/cache"
export XDG_STATE_HOME="$CI_WORK/xdg/state"
export XDG_CONFIG_HOME="$CI_WORK/xdg/config"
export XDG_DATA_HOME="$CI_WORK/xdg/data"
export XDG_RUNTIME_DIR="$CI_WORK/xdg/runtime"

cd -- "$REPO_DIR"
[[ -f "$REPO_DIR/CMakeLists.txt" && ! -L "$REPO_DIR/CMakeLists.txt" ]] \
  || die "CMakeLists.txt missing or symlink in $REPO_DIR"
[[ -d "$REPO_DIR/scripts" && ! -L "$REPO_DIR/scripts" ]] \
  || die "scripts directory missing or symlink in $REPO_DIR"

stages_run=0
run_stage() {
  local label="$1"
  shift
  local start_s="$SECONDS"
  printf '\n=== [ci-local] %s ===\n' "$label"
  "$@"
  local elapsed=$((SECONDS - start_s))
  stages_run=$((stages_run + 1))
  printf -- '--- [ci-local] %s OK (%ds) ---\n' "$label" "$elapsed"
}

IN_GIT_REPO=0
detect_git_repo() {
  IN_GIT_REPO=0
  GIT_BIN=""
  if [[ -e "$REPO_DIR/.git" || -L "$REPO_DIR/.git" ]]; then
    [[ ! -L "$REPO_DIR/.git" ]] || die "Refusing symlinked .git in repository root: $REPO_DIR/.git"
    [[ -d "$REPO_DIR/.git" || -f "$REPO_DIR/.git" ]] || die "Refusing non-regular/non-directory .git in repository root: $REPO_DIR/.git"
    GIT_BIN="$(resolve_nonshim git)" || die "Repository contains .git but git is not found on PATH"
    [[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]] || die "Invalid GIT_BIN path: $GIT_BIN"
    local git_top canon_top _py_rc=0
    git_top="$("$GIT_BIN" rev-parse --show-toplevel)" || die "Failed to inspect git repository at $REPO_DIR"
    canon_top="$(validate_dir_py dir "$git_top" "git toplevel")" || _py_rc=$?
    (( _py_rc == 0 )) || return "$_py_rc"
    [[ "$canon_top" == "$REPO_DIR" ]] || die "git toplevel ($canon_top) does not match repository root ($REPO_DIR)"
    IN_GIT_REPO=1
  fi
}

# Pinned upstream ryrobes/synchro HEAD commit (contains one historical false positive
# in f7d10e50425dae19af2589d3c0cfd78522379a62:tools/synchro-semantic-index:41 where
# TOKENIZER_SHA256 matched generic-api-key). All fork commits, staged changes, and
# the entire working tree must be 100% clean with zero .gitleaks.toml bypasses.
UPSTREAM_BASE="0c95de59cec112673281f8c3d03bef060e4431b3"

check_no_gitleaks_overrides() {
  local p
  for p in .gitleaks.toml .gitleaksignore; do
    if [[ -e "$p" || -L "$p" ]]; then
      die "Refusing unexpected gitleaks override file in repository root: $p"
    fi
  done

  local nested_file="$CI_WORK/gitleaks-overrides.nul"
  "$FIND_BIN" . \
    \( -type d \( -name '.git' -o -path './build' -o -path './build-*' \) -prune \) \
    -o \( -name '.gitleaks.toml' -o -name '.gitleaksignore' \) -print0 > "$nested_file" \
    || die "find failed while checking gitleaks overrides"
  if [[ -s "$nested_file" ]]; then
    printf 'ERROR [ci-local]: Unexpected gitleaks override file in repository:\n' >&2 || true
    local _ov=""
    while IFS= read -r -d '' _ov || [[ -n "$_ov" ]]; do
      printf '%s\n' "$_ov" >&2 || true
    done < "$nested_file"
    return 1
  fi

  detect_git_repo
  if (( IN_GIT_REPO == 1 )); then
    local tracked_list="$CI_WORK/tracked-files.nul"
    "$GIT_BIN" ls-files -z > "$tracked_list" \
      || die "git ls-files -z failed while checking gitleaks overrides"
    local -a bad_tracked=()
    local rel=""
    while IFS= read -r -d '' rel || [[ -n "$rel" ]]; do
      case "/$rel/" in
        */.gitleaks.toml/*|*/.gitleaksignore/*)
          bad_tracked+=("$rel")
          ;;
      esac
    done < "$tracked_list"
    if (( ${#bad_tracked[@]} > 0 )); then
      printf 'ERROR [ci-local]: Unexpected tracked gitleaks override file in git index:\n' >&2 || true
      local item
      for item in "${bad_tracked[@]}"; do
        printf '  %s\n' "$item" >&2 || true
      done
      return 1
    fi
  fi

  printf 'No gitleaks override files found.\n'
}

# Stage working-tree or non-git files into $CI_WORK/wt-scan using strict dual-dir_fd
# + O_NOFOLLOW + O_NONBLOCK traversal on BOTH source and destination, failing closed
# on ALL symlinks (leaf, broken, ancestor), FIFOs/non-regular files, '..' traversal,
# absolute paths, symlink escapes, and inode swaps.
copy_for_scan_batch() {
  local mode="$1"
  local ls_list="$2"
  local deleted_list="$3"
  local diff_list="$4"
  local untracked_list="$5"
  "$PYTHON_BIN" -I -B - "$mode" "$REPO_DIR" "$CI_WORK/wt-scan" "$ls_list" "$deleted_list" "$diff_list" "$untracked_list" <<'PY'
import os
import shutil
import stat
import sys
import warnings


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


def _safe_close(fd):
    if fd >= 0:
        try:
            os.close(fd)
        except OSError:
            pass


if not (hasattr(os, "O_NOFOLLOW") and hasattr(os, "O_DIRECTORY") and hasattr(os, "O_NONBLOCK")):
    fail("os.O_NOFOLLOW/O_DIRECTORY/O_NONBLOCK are required for safe secret-scan staging")

mode, repo_dir, scan_dir, ls_path, del_path, diff_path, untracked_path = sys.argv[1:8]
repo_prefix = repo_dir + os.sep

heavy_nested_dirs = {".git"}
override_names = {".gitleaks.toml", ".gitleaksignore"}


def read_nul_paths(path):
    if not path:
        return []
    try:
        with open(path, "rb") as f:
            raw = f.read()
    except OSError as exc:
        fail(f"failed to read secret-scan path list ({path}): {exc}")
    out = []
    for item in raw.split(b"\0"):
        if not item:
            continue
        rel = os.fsdecode(item)
        if rel.startswith("./"):
            rel = rel[2:]
        if not rel:
            fail("refusing empty relative path during secret scan")
        out.append(rel)
    return out


def is_heavy_untracked(parts):
    if len(parts) > 1 and (parts[0] == "build" or parts[0].startswith("build-")):
        return True
    return any(p in heavy_nested_dirs for p in parts[:-1])


dir_flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | getattr(os, "O_CLOEXEC", 0)
leaf_flags = os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK | getattr(os, "O_CLOEXEC", 0)
dst_flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | getattr(os, "O_CLOEXEC", 0)


def stage_one(root_fd, scan_root_fd, rel):
    if not rel or rel.startswith("/") or rel == ".":
        fail(f"refusing unsafe relative path during secret scan: {rel}")
    parts = rel.split("/")
    if any(p in ("", ".", "..") for p in parts):
        fail(f"refusing unsafe path component during secret scan: {rel}")
    if any(p in override_names for p in parts):
        fail(f"refusing gitleaks override file during secret scan: {rel}")

    cur_fd = root_fd
    dst_cur_fd = scan_root_fd
    leaf_fd = -1
    dst_fd = -1
    try:
        for comp in parts[:-1]:
            try:
                next_fd = os.open(comp, dir_flags, dir_fd=cur_fd)
            except OSError as exc:
                fail(f"refusing unsafe or symlinked directory component '{comp}' in {rel}: {exc}")
            prev_fd = cur_fd
            cur_fd = next_fd
            if prev_fd != root_fd:
                _safe_close(prev_fd)

        try:
            leaf_fd = os.open(parts[-1], leaf_flags, dir_fd=cur_fd)
        except OSError as exc:
            fail(f"refusing symlink or unreadable file during secret scan: {rel} ({exc})")

        try:
            st_fd = os.fstat(leaf_fd)
        except OSError as exc:
            fail(f"failed to stat opened file during secret scan: {rel} ({exc})")
        if not stat.S_ISREG(st_fd.st_mode):
            fail(f"refusing non-regular file during secret scan: {rel}")

        full = os.path.join(repo_dir, *parts)
        try:
            canon = os.path.realpath(full, strict=True)
            st_canon = os.lstat(canon)
        except OSError as exc:
            fail(f"failed to canonicalize file during secret scan: {rel} ({exc})")
        if canon != os.path.normpath(full) or not canon.startswith(repo_prefix):
            fail(f"refusing file resolving outside repo or via symlink: {rel} -> {canon}")
        if (st_fd.st_dev, st_fd.st_ino) != (st_canon.st_dev, st_canon.st_ino):
            fail(f"refusing file whose inode changed during secret scan: {rel}")

        for comp in parts[:-1]:
            try:
                os.mkdir(comp, 0o700, dir_fd=dst_cur_fd)
            except FileExistsError:
                pass
            except OSError as exc:
                fail(f"failed to create staging directory '{comp}' for {rel}: {exc}")
            try:
                next_dst_fd = os.open(comp, dir_flags, dir_fd=dst_cur_fd)
            except OSError as exc:
                fail(f"failed to open staging directory '{comp}' for {rel}: {exc}")
            prev_dst_fd = dst_cur_fd
            dst_cur_fd = next_dst_fd
            if prev_dst_fd != scan_root_fd:
                _safe_close(prev_dst_fd)

        try:
            dst_fd = os.open(parts[-1], dst_flags, 0o600, dir_fd=dst_cur_fd)
        except OSError as exc:
            fail(f"failed to create staged file for secret scan: {rel} ({exc})")
        try:
            with os.fdopen(leaf_fd, "rb", closefd=True) as src:
                leaf_fd = -1
                with os.fdopen(dst_fd, "wb", closefd=True) as dst:
                    dst_fd = -1
                    shutil.copyfileobj(src, dst, length=1024 * 1024)
        except OSError as exc:
            fail(f"failed to copy file during secret scan: {rel} ({exc})")
        return True
    finally:
        try:
            _safe_close(dst_fd)
        finally:
            try:
                _safe_close(leaf_fd)
            finally:
                try:
                    if dst_cur_fd != scan_root_fd:
                        _safe_close(dst_cur_fd)
                finally:
                    if cur_fd != root_fd:
                        _safe_close(cur_fd)


deleted_set = set(read_nul_paths(del_path))

root_fd = -1
scan_root_fd = -1
try:
    try:
        root_fd = os.open(repo_dir, dir_flags)
    except OSError as exc:
        fail(f"failed to open repository root for secret scan ({repo_dir}): {exc}")
    try:
        scan_root_fd = os.open(scan_dir, dir_flags)
    except OSError as exc:
        fail(f"failed to open staging root for secret scan ({scan_dir}): {exc}")
    seen = set()
    copied = 0

    for rel in read_nul_paths(ls_path):
        if rel in deleted_set or rel in seen:
            continue
        seen.add(rel)
        parts = rel.split("/")
        if ".git" in parts[:-1]:
            continue
        if stage_one(root_fd, scan_root_fd, rel):
            copied += 1

    for rel in read_nul_paths(diff_path):
        if rel in seen:
            continue
        seen.add(rel)
        parts = rel.split("/")
        if ".git" in parts[:-1]:
            continue
        if stage_one(root_fd, scan_root_fd, rel):
            copied += 1

    for rel in read_nul_paths(untracked_path):
        if rel in seen:
            continue
        seen.add(rel)
        parts = rel.split("/")
        if is_heavy_untracked(parts):
            continue
        if stage_one(root_fd, scan_root_fd, rel):
            copied += 1
finally:
    try:
        _safe_close(scan_root_fd)
    finally:
        _safe_close(root_fd)

sys.stdout.write(str(copied))
PY
}

run_gitleaks_git() {
  [[ -n "$GIT_BIN" && "$GIT_BIN" == /*/* ]] || die "Invalid GIT_BIN path: $GIT_BIN"
  local git_dir="${GIT_BIN%/*}"
  "$ENV_BIN" -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML \
    PATH="${git_dir}${PATH:+:$PATH}" \
    TMPDIR="$CI_WORK/tmp" TMP="$CI_WORK/tmp" TEMP="$CI_WORK/tmp" \
    "$GITLEAKS_BIN" git --no-banner --no-color --redact --ignore-gitleaks-allow \
    --gitleaks-ignore-path "$EMPTY_IGNORE" "$@"
}

run_gitleaks_dir() {
  "$ENV_BIN" -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML \
    TMPDIR="$CI_WORK/tmp" TMP="$CI_WORK/tmp" TEMP="$CI_WORK/tmp" \
    "$GITLEAKS_BIN" dir --max-archive-depth 2 --no-banner --no-color --redact \
    --ignore-gitleaks-allow --gitleaks-ignore-path "$EMPTY_IGNORE" "$@"
}

run_gitleaks_scan() {
  detect_git_repo
  safe_rm_dir "$CI_WORK/wt-scan"
  mkdir -p -m 700 -- "$CI_WORK/wt-scan"

  local scans_run=0
  local copied=0
  if (( IN_GIT_REPO == 1 )); then
    "$GIT_BIN" rev-parse --verify HEAD >/dev/null 2>&1 || die "Fail-closed: HEAD commit missing in $REPO_DIR"
    "$GIT_BIN" cat-file -e "${UPSTREAM_BASE}^{commit}" 2>/dev/null \
      || die "Fail-closed: upstream base commit $UPSTREAM_BASE missing (shallow clone not supported for fail-closed history scan)"
    "$GIT_BIN" merge-base --is-ancestor "$UPSTREAM_BASE" HEAD \
      || die "Fail-closed: upstream base commit $UPSTREAM_BASE is not an ancestor of HEAD"

    local fork_rev
    fork_rev="$("$GIT_BIN" rev-list -n 1 --full-history --all "^$UPSTREAM_BASE")" \
      || die "git rev-list failed while checking fork commit history"
    if [[ -n "$fork_rev" ]]; then
      printf 'Scanning all fork git history (excluding pinned upstream base %s)...\n' "${UPSTREAM_BASE:0:8}"
      run_gitleaks_git --log-opts="--full-history -m --all ^$UPSTREAM_BASE"
      scans_run=$((scans_run + 1))
    fi

    local staged_rc=0
    "$GIT_BIN" diff --cached --quiet -- || staged_rc=$?
    if (( staged_rc == 1 )); then
      printf 'Scanning staged changes with gitleaks...\n'
      run_gitleaks_git --staged
      scans_run=$((scans_run + 1))
    elif (( staged_rc > 1 )); then
      die "git diff --cached --quiet failed with exit code $staged_rc"
    fi

    local wt_ls="$CI_WORK/wt-ls.nul"
    local wt_del="$CI_WORK/wt-del.nul"
    local wt_diff="$CI_WORK/wt-diff.nul"
    local wt_untracked="$CI_WORK/wt-untracked.nul"
    "$GIT_BIN" ls-files -z > "$wt_ls" \
      || die "git ls-files -z failed while enumerating tracked files"
    "$GIT_BIN" ls-files -z --deleted > "$wt_del" \
      || die "git ls-files -z --deleted failed while enumerating deleted files"
    "$GIT_BIN" diff --no-renames -z --name-only --diff-filter=d > "$wt_diff" \
      || die "git diff failed while enumerating working-tree files"
    "$GIT_BIN" ls-files -z --others --exclude-standard > "$wt_untracked" \
      || die "git ls-files -z --others failed while enumerating untracked files"
    "$FIND_BIN" . \
      \( -type d \( -name '.git' -o -path './build' -o -path './build-*' \) -prune \) \
      -o \( ! -type d ! -type f ! -type l \) -print0 >> "$wt_untracked" \
      || die "find failed while enumerating special working-tree files"

    local _py_rc=0
    copied="$(copy_for_scan_batch git "$wt_ls" "$wt_del" "$wt_diff" "$wt_untracked")" || _py_rc=$?
    (( _py_rc == 0 )) || return "$_py_rc"
    [[ "$copied" =~ ^[0-9]+$ ]] || die "Invalid copied file count from copy_for_scan_batch: '$copied'"
    if (( copied > 0 )); then
      printf 'Scanning %d tracked/working-tree file(s) with gitleaks dir...\n' "$copied"
      run_gitleaks_dir -- "$CI_WORK/wt-scan"
      scans_run=$((scans_run + 1))
    fi

    (( scans_run > 0 )) || die "No commits, staged changes, or working-tree files were scanned by gitleaks in $REPO_DIR"
  else
    local nongit_files="$CI_WORK/nongit-files.nul"
    "$FIND_BIN" . \
      \( -type d \( -name '.git' -o -path './build' -o -path './build-*' \) -prune \) \
      -o \( ! -type d \) -print0 > "$nongit_files" \
      || die "find failed while enumerating non-git files"

    local _py_rc=0
    copied="$(copy_for_scan_batch nongit "" "" "" "$nongit_files")" || _py_rc=$?
    (( _py_rc == 0 )) || return "$_py_rc"
    [[ "$copied" =~ ^[0-9]+$ ]] || die "Invalid copied file count from copy_for_scan_batch: '$copied'"
    (( copied > 0 )) || die "No files found to scan in non-git directory $REPO_DIR"
    printf 'Scanning %d non-git file(s) with gitleaks dir...\n' "$copied"
    run_gitleaks_dir -- "$CI_WORK/wt-scan"
  fi
}

# Stage 0: Fail-fast gitleaks preflight BEFORE heavy CMake/Qt/CTest stages.
if (( SKIP_GITLEAKS == 0 )); then
  run_stage "gitleaks override preflight" check_no_gitleaks_overrides
  GITLEAKS_BIN="$(resolve_gitleaks)" \
    || die "gitleaks is required on PATH (pass --skip-gitleaks or FLEET_CI_SKIP_GITLEAKS=1 outside strict mode to bypass)"
  detect_git_repo
else
  warn "Skipping gitleaks secret scan (--skip-gitleaks / FLEET_CI_SKIP_GITLEAKS=1)"
fi

# Fail-fast required build/runtime tools (git and gitleaks handled fail-closed above;
# rejects non-executable files, directories, FIFOs, and mise/asdf/vp shims).
BASH_BIN="$(resolve_nonshim bash)" || die "Required tool not found on PATH: bash"
SH_BIN="$(resolve_nonshim sh)" || die "Required tool not found on PATH: sh"
CMAKE_BIN="$(resolve_nonshim cmake)" || die "Required tool not found on PATH: cmake"
NINJA_BIN="$(resolve_nonshim ninja)" || die "Required tool not found on PATH: ninja"
CXX_BIN="$(resolve_nonshim c++)" || die "Required tool not found on PATH: c++"
CTEST_BIN="$(resolve_nonshim ctest)" || die "Required tool not found on PATH: ctest"
JQ_BIN="$(resolve_nonshim jq)" || die "Required tool not found on PATH: jq"
DBUS_RUN_SESSION_BIN="$(resolve_nonshim dbus-run-session)" || die "Required tool not found on PATH: dbus-run-session"
AWK_BIN="$(resolve_nonshim awk)" || die "Required tool not found on PATH: awk"
GREP_BIN="$(resolve_nonshim grep)" || die "Required tool not found on PATH: grep"
SORT_BIN="$(resolve_nonshim sort)" || die "Required tool not found on PATH: sort"
DIFF_BIN="$(resolve_nonshim diff)" || die "Required tool not found on PATH: diff"
NPROC_BIN="$(resolve_nonshim nproc || true)"

QMLLINT_BIN="$(find_qt6_qmllint || true)"
is_valid_nonshim_bin "$QMLLINT_BIN" \
  || die "Qt6 qmllint (version 6.x) not found (refusing Qt5 qmllint 1.0)"
qmllint_ver_out="$("$QMLLINT_BIN" --version 2>/dev/null || true)"
QMLLINT_VER="${qmllint_ver_out%%$'\n'*}"
QMLLINT_VER="${QMLLINT_VER%$'\r'}"
unset -v -- qmllint_ver_out

# Compute OOM-safe C++ build parallelism (hard-capped <=2 on <=8 GiB hosts,
# dropping to 1 under low MemAvailable or SwapFree because zram uses physical RAM).
MEM_TOTAL_KB="$(mem_field_kb MemTotal)"
MEM_AVAIL_MB="$(( $(mem_field_kb MemAvailable) / 1024 ))"
SWAP_FREE_MB="$(( $(mem_field_kb SwapFree) / 1024 ))"
CPU_COUNT=1
if [[ -n "$NPROC_BIN" ]]; then
  CPU_COUNT="$("$NPROC_BIN" 2>/dev/null || echo 1)"
fi
if [[ ! "$CPU_COUNT" =~ ^[1-9][0-9]*$ ]] || (( ${#CPU_COUNT} > 4 )); then
  CPU_COUNT=1
fi

MAX_JOBS="$CPU_COUNT"
if (( MEM_TOTAL_KB == 0 || MEM_TOTAL_KB <= 8388608 )); then
  (( MAX_JOBS > 2 )) && MAX_JOBS=2
fi
if (( MEM_AVAIL_MB < 2560 || SWAP_FREE_MB < 1536 )); then
  MAX_JOBS=1
fi

BUILD_JOBS="$MAX_JOBS"
if [[ -n "$RAW_CMAKE_JOBS" ]]; then
  if (( ${#RAW_CMAKE_JOBS} > 4 || RAW_CMAKE_JOBS > MAX_JOBS )); then
    printf '[ci-local] clamping requested build jobs %s -> %d (MemAvail=%dMB SwapFree=%dMB MemTotal=%dMB)\n' \
      "$RAW_CMAKE_JOBS" "$MAX_JOBS" "$MEM_AVAIL_MB" "$SWAP_FREE_MB" "$((MEM_TOTAL_KB / 1024))"
    BUILD_JOBS="$MAX_JOBS"
  else
    BUILD_JOBS="$RAW_CMAKE_JOBS"
  fi
fi
export CMAKE_BUILD_PARALLEL_LEVEL="$BUILD_JOBS"

printf '[ci-local] repo=%s jobs=%d (max=%d) mem_avail=%dMB swap_free=%dMB qmllint="%s" strict=%d gitleaks=%d tmpdir=%s\n' \
  "$REPO_DIR" "$BUILD_JOBS" "$MAX_JOBS" "$MEM_AVAIL_MB" "$SWAP_FREE_MB" "$QMLLINT_VER" \
  "$STRICT" "$((1 - SKIP_GITLEAKS))" "$TMPDIR"

# Stage 1: Shell, in-memory Python, and handler JSON syntax checks (zero repo writes)
check_syntax() {
  local s
  local -a bash_scripts=(
    scripts/ci-local.sh
    scripts/test-ci-local.sh
    packaging/aur/smoke-installed-tree.sh
    packaging/omarchy/install.sh
    packaging/omarchy/menu/install.sh
    packaging/omarchy/omarchy-launch-synchro
    packaging/omarchy/omarchy-launch-synchro-cwd
  )
  for s in "${bash_scripts[@]}"; do
    [[ -f "$s" && ! -L "$s" ]] || die "Missing or symlinked Bash script: $s"
    printf 'bash -n -- %s\n' "$s"
    "$BASH_BIN" -n -- "$s"
  done

  [[ -f tools/gitcp && ! -L tools/gitcp ]] || die "Missing or symlinked POSIX shell script: tools/gitcp"
  [[ -x tools/gitcp ]] || die "Expected executable script: tools/gitcp"
  printf 'sh -n -- tools/gitcp\n'
  "$SH_BIN" -n -- tools/gitcp

  local -a py_files=(
    tools/synchro-semantic-index
    tests/semantic_index_test.py
    experiments/semantic/benchmark_enrichment.py
    experiments/semantic/benchmark_images.py
    experiments/semantic/benchmark_text.py
  )
  for s in "${py_files[@]}"; do
    [[ -f "$s" && ! -L "$s" ]] || die "Missing or symlinked Python file: $s"
  done
  printf 'In-memory Python syntax check (%d files, zero __pycache__ writes)...\n' "${#py_files[@]}"
  local _py_rc=0
  "$PYTHON_BIN" -I -B - "${py_files[@]}" <<'PYCHECK' || _py_rc=$?
import os
import pathlib
import sys
import warnings


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


for rel in sys.argv[1:]:
    p = pathlib.Path(rel)
    try:
        if p.is_symlink() or not p.is_file():
            fail(f"invalid or symlinked Python file: {rel}")
        src = p.read_bytes()
        compile(src, rel, "exec")
    except (OSError, SyntaxError, ValueError) as exc:
        fail(f"Python syntax check failed for {rel}: {exc}")
    print(f"py-ok: {rel}")
PYCHECK
  (( _py_rc == 0 )) || return "$_py_rc"

  printf 'Validating handler manifest.json files...\n'
  _py_rc=0
  "$PYTHON_BIN" -I -B - <<'JSONCHECK' || _py_rc=$?
import json
import os
import pathlib
import sys
import warnings


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


try:
    manifests = sorted(pathlib.Path("handlers").glob("*/manifest.json"))
except OSError as exc:
    fail(f"failed to enumerate handler manifests: {exc}")
if len(manifests) < 28:
    fail(f"Expected >= 28 handler manifests, found {len(manifests)}")
for p in manifests:
    try:
        if p.is_symlink() or not p.is_file():
            fail(f"Invalid or symlinked manifest: {p}")
        data = json.loads(p.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        fail(f"Malformed or unreadable handler manifest ({p}): {exc}")
    if not isinstance(data, dict) or not data.get("id"):
        fail(f"Malformed handler manifest: {p}")
print(f"json-ok: {len(manifests)} handler manifests")
JSONCHECK
  (( _py_rc == 0 )) || return "$_py_rc"
}
run_stage "syntax & manifest checks" check_syntax

# Stage 2: Bounded incremental CMake/Ninja build (serializes link pool=1 for 5 GB RAM safety)
build_synchro() {
  local build_dir="$REPO_DIR/build"
  local cache_file="$build_dir/CMakeCache.txt"
  local ninja_file="$build_dir/build.ninja"
  local rules_file="$build_dir/CMakeFiles/rules.ninja"
  local ctest_file="$build_dir/CTestTestfile.cmake"

  local ninja_dir="${NINJA_BIN%/*}"
  local cxx_dir="${CXX_BIN%/*}"
  local cmake_path="$ninja_dir"
  if [[ "$cxx_dir" != "$ninja_dir" ]]; then
    cmake_path="${cmake_path}:${cxx_dir}"
  fi
  if [[ -n "${PATH:-}" ]]; then
    cmake_path="${cmake_path}:${PATH}"
  fi

  [[ ! -L "$build_dir" ]] || die "Refusing symlinked build directory: $build_dir"
  [[ ! -L "$cache_file" ]] || die "Refusing symlinked CMakeCache.txt: $cache_file"
  [[ ! -L "$ninja_file" ]] || die "Refusing symlinked build.ninja: $ninja_file"
  [[ ! -L "$rules_file" ]] || die "Refusing symlinked CMakeFiles/rules.ninja: $rules_file"
  [[ ! -L "$ctest_file" ]] || die "Refusing symlinked CTestTestfile.cmake: $ctest_file"

  has_serialized_link_pool() {
    [[ -f "$rules_file" && ! -L "$rules_file" ]] || return 1
    "$AWK_BIN" '
      /^pool link$/ { in_link = 1; next }
      in_link && /^[[:space:]]+depth[[:space:]]*=[[:space:]]*1$/ { found = 1; exit }
      in_link && /^[^[:space:]]/ { in_link = 0 }
      END { exit (found ? 0 : 1) }
    ' "$rules_file" || return 1
    "$GREP_BIN" -Eq '^[[:space:]]+pool[[:space:]]*=[[:space:]]*link$' "$ninja_file"
  }

  if [[ -f "$cache_file" ]]; then
    local cached_src cached_type cached_gen cached_test cached_pool_link cached_pools
    cached_src="$("$AWK_BIN" -F= '/^CMAKE_HOME_DIRECTORY:INTERNAL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_type="$("$AWK_BIN" -F= '/^CMAKE_BUILD_TYPE:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_gen="$("$AWK_BIN" -F= '/^CMAKE_GENERATOR:INTERNAL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_test="$("$AWK_BIN" -F= '/^BUILD_TESTING:BOOL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_pool_link="$("$AWK_BIN" -F= '/^CMAKE_JOB_POOL_LINK:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_pools="$("$AWK_BIN" -F= '/^CMAKE_JOB_POOLS:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"

    [[ -n "$cached_src" && -d "$cached_src" ]] \
      || die "Invalid CMAKE_HOME_DIRECTORY in $cache_file: '$cached_src'"
    local canon_cached_src _py_rc=0
    canon_cached_src="$(validate_dir_py dir "$cached_src" "CMAKE_HOME_DIRECTORY")" || _py_rc=$?
    (( _py_rc == 0 )) || return "$_py_rc"
    [[ "$canon_cached_src" == "$REPO_DIR" ]] \
      || die "Stale CMake build directory points to '$canon_cached_src' instead of '$REPO_DIR' (remove build/ manually to reconfigure)"
    [[ "$cached_type" == "Release" ]] \
      || die "Expected CMAKE_BUILD_TYPE=Release in $cache_file (got '${cached_type:-unset}')"
    [[ "$cached_gen" == "Ninja" ]] \
      || die "Expected CMAKE_GENERATOR=Ninja in $cache_file (got '${cached_gen:-unset}')"
    [[ "$cached_test" == "ON" ]] \
      || die "Expected BUILD_TESTING=ON in $cache_file (got '${cached_test:-unset}')"
    [[ -f "$ninja_file" ]] || die "CMakeCache.txt specifies Ninja but $ninja_file is missing"

    if [[ "$cached_pool_link" != "link" || "$cached_pools" != "link=1" ]] \
       || ! has_serialized_link_pool; then
      printf 'Reconfiguring warm Ninja build to enforce serialized link pool (link=1)...\n'
      PATH="$cmake_path" "$CMAKE_BIN" -S "$REPO_DIR" -B "$build_dir" \
        -DCMAKE_JOB_POOL_LINK:STRING=link \
        -DCMAKE_JOB_POOLS:STRING=link=1
    else
      printf 'Reusing warm Ninja Release build in %s (BUILD_TESTING=ON, pool link=1)\n' "$build_dir"
    fi
  else
    printf 'Configuring cold Ninja Release build in %s (note: cold 605-target build may need --build-timeout 3600 on 5 GB hosts)\n' "$build_dir"
    PATH="$cmake_path" "$CMAKE_BIN" -S "$REPO_DIR" -B "$build_dir" -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_TESTING=ON \
      -DCMAKE_JOB_POOL_LINK:STRING=link \
      -DCMAKE_JOB_POOLS:STRING=link=1
  fi

  [[ -f "$ninja_file" && ! -L "$ninja_file" ]] || die "Missing build.ninja after configure: $ninja_file"
  has_serialized_link_pool || die "Ninja rules missing serialized 'pool link' (depth = 1)"
  [[ -f "$ctest_file" && ! -L "$ctest_file" ]] || die "Missing CTestTestfile.cmake after configure: $ctest_file"
  "$GREP_BIN" -q 'semantic_index_status' "$ctest_file" || die "CTestTestfile.cmake missing semantic_index_status"
  "$GREP_BIN" -q 'semantic_index_ranking' "$ctest_file" || die "CTestTestfile.cmake missing semantic_index_ranking"

  printf 'Building all targets (jobs=%d, link pool=1)...\n' "$BUILD_JOBS"
  PATH="$cmake_path" CMAKE_BUILD_PARALLEL_LEVEL="$BUILD_JOBS" "$CMAKE_BIN" --build "$build_dir" -j "$BUILD_JOBS"

  [[ -x "$build_dir/synchro" && ! -L "$build_dir/synchro" ]] \
    || die "Expected built binary missing or symlink: $build_dir/synchro"
}
run_stage "bounded CMake/Ninja build (jobs=$BUILD_JOBS, link=1)" build_synchro

# Stage 3: Fail-closed Qt6 qmllint across all QML files
run_qmllint() {
  local qml_list="$CI_WORK/qml-files.nul"
  "$FIND_BIN" src handlers packaging -type f -name '*.qml' -print0 \
    | LC_ALL=C "$SORT_BIN" -z > "$qml_list"
  local -a qml_files=()
  local f
  while IFS= read -r -d '' f; do
    f="${f#./}"
    [[ -f "$f" && ! -L "$f" ]] || die "Refusing missing or symlinked QML file: $f"
    qml_files+=("$f")
  done < "$qml_list"

  (( ${#qml_files[@]} >= 62 )) \
    || die "Expected >= 62 QML files, found ${#qml_files[@]}"

  printf 'Linting %d QML files with %s (-W 0, fail-closed)...\n' "${#qml_files[@]}" "$QMLLINT_VER"
  "$QMLLINT_BIN" \
    -W 0 \
    --ignore-settings \
    --syntax error \
    --syntax.duplicate-ids error \
    --unqualified disable \
    --block-scope-var-declaration disable \
    --missing-property disable \
    --unresolved-type disable \
    --import disable \
    --unused-imports disable \
    --id-shadows-member disable \
    --Quick.property-changes-parsed disable \
    --incompatible-type disable \
    -I "$REPO_DIR/build/qml" \
    -- "${qml_files[@]}"
}
run_stage "Qt6 qmllint" run_qmllint

# Host non-mutation snapshot helper (guards Michael's real ~/.config, ~/.local, portals, skills)
snapshot_host_state() {
  "$PYTHON_BIN" -I -B - "$CANON_HOME" <<'PYSNAP'
import os
import sys
import warnings
from pathlib import Path


def err_write(msg):
    try:
        view = memoryview(msg.encode("utf-8", "replace"))
        while view:
            n = os.write(2, view)
            if n <= 0:
                break
            view = view[n:]
    except OSError:
        pass


_orig_showwarning = warnings.showwarning


def _showwarning(message, category, filename, lineno, file=None, line=None):
    if file is None:
        err_write(warnings.formatwarning(message, category, filename, lineno, line))
    else:
        _orig_showwarning(message, category, filename, lineno, file=file, line=line)


warnings.showwarning = _showwarning


def fail(msg):
    err_write(f"ERROR [ci-local]: {msg}\n")
    sys.exit(1)


home = Path(sys.argv[1])
targets = [
    home / ".config/synchro",
    home / ".local/share/synchro",
    home / ".synchro",
    home / ".config/xdg-desktop-portal",
    home / ".local/share/xdg-desktop-portal/portals",
    home / ".local/share/dbus-1/services",
    home / ".config/systemd/user",
    home / ".agents/skills/synchro",
    home / ".claude/skills/synchro",
    home / ".codex/skills/synchro",
    home / ".pi/agent/skills/synchro",
]
for t in targets:
    try:
        if not t.exists() and not t.is_symlink():
            print(f"ABSENT|{t}")
            continue
        st = os.lstat(t)
        print(f"NODE|{t}|{st.st_mode}|{st.st_mtime_ns}|{st.st_size}")
        if t.is_dir() and not t.is_symlink():
            for child in sorted(t.iterdir()):
                if t.name == "user" and not child.name.startswith("synchro"):
                    continue
                cst = os.lstat(child)
                print(f"CHILD|{child}|{cst.st_mode}|{cst.st_mtime_ns}|{cst.st_size}")
    except OSError as exc:
        fail(f"failed to snapshot host state ({t}): {exc}")
PYSNAP
}

HOST_SNAP_BEFORE="$CI_WORK/host-before.snap"
HOST_SNAP_AFTER="$CI_WORK/host-after.snap"
_py_rc=0
snapshot_host_state > "$HOST_SNAP_BEFORE" || _py_rc=$?
(( _py_rc == 0 )) || exit "$_py_rc"

# Stage 4: Hermetic headless ctest suite (private D-Bus session, isolated HOME, -j 1)
run_ctest_isolated() {
  local dbus_conf="$CI_WORK/dbus-session.conf"
  printf '%s\n' \
    '<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"' \
    ' "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">' \
    '<busconfig>' \
    '  <type>session</type>' \
    "  <listen>unix:dir=$ISO_RUN</listen>" \
    '  <auth>EXTERNAL</auth>' \
    '  <policy context="default">' \
    '    <allow send_destination="*" eavesdrop="true"/>' \
    '    <allow eavesdrop="true"/>' \
    '    <allow own="*"/>' \
    '  </policy>' \
    '</busconfig>' > "$dbus_conf"

  "$ENV_BIN" -i \
    HOME="$ISO_HOME" \
    USER="${USER:-ci}" \
    LANG="${LANG:-C.UTF-8}" \
    PATH="$ISO_BIN:/usr/bin:/bin" \
    TMPDIR="$CI_WORK/tmp" \
    XDG_CONFIG_HOME="$ISO_HOME/.config" \
    XDG_DATA_HOME="$ISO_HOME/.local/share" \
    XDG_STATE_HOME="$ISO_HOME/.local/state" \
    XDG_CACHE_HOME="$ISO_HOME/.cache" \
    XDG_RUNTIME_DIR="$ISO_RUN" \
    SYNCHRO_HOME="$ISO_HOME/synchro-home" \
    SYNCHRO_DISABLE_INDEX_SERVICE=1 \
    SYNCHRO_DISABLE_SHADOW_REFRESH=1 \
    QT_QPA_PLATFORM=offscreen \
    QT_QUICK_BACKEND=software \
    QT_NO_XDG_DESKTOP_PORTAL=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    GIT_CONFIG_GLOBAL=/dev/null \
    GIT_CONFIG_NOSYSTEM=1 \
    GIT_ALLOW_PROTOCOL=file \
    "$DBUS_RUN_SESSION_BIN" --config-file "$dbus_conf" -- \
    "$CTEST_BIN" --test-dir "$REPO_DIR/build" --output-on-failure --no-tests=error -j 1
}
run_stage "hermetic headless ctest suite (-j 1)" run_ctest_isolated

# Stage 5: Hermetic headless synchro CLI smoke tests (no D-Bus socket -> direct-fallback)
run_cli_smoke() {
  local synchro_bin="$REPO_DIR/build/synchro"
  local smoke_run="$CI_WORK/smoke-run"
  mkdir -p -m 700 -- "$smoke_run"

  run_iso() {
    "$ENV_BIN" -i \
      HOME="$ISO_HOME" \
      USER="${USER:-ci}" \
      LANG="${LANG:-C.UTF-8}" \
      PATH="$ISO_BIN:/usr/bin:/bin" \
      TMPDIR="$CI_WORK/tmp" \
      XDG_CONFIG_HOME="$ISO_HOME/.config" \
      XDG_DATA_HOME="$ISO_HOME/.local/share" \
      XDG_STATE_HOME="$ISO_HOME/.local/state" \
      XDG_CACHE_HOME="$ISO_HOME/.cache" \
      XDG_RUNTIME_DIR="$smoke_run" \
      SYNCHRO_HOME="$ISO_HOME/synchro-home" \
      SYNCHRO_DISABLE_INDEX_SERVICE=1 \
      SYNCHRO_DISABLE_SHADOW_REFRESH=1 \
      QT_QPA_PLATFORM=offscreen \
      QT_QUICK_BACKEND=software \
      QT_NO_XDG_DESKTOP_PORTAL=1 \
      PYTHONDONTWRITEBYTECODE=1 \
      GIT_CONFIG_GLOBAL=/dev/null \
      GIT_CONFIG_NOSYSTEM=1 \
      GIT_ALLOW_PROTOCOL=file \
      "$synchro_bin" "$@"
  }

  assert_no_real_home_leak() {
    local label="$1" payload="$2"
    local stripped="${payload//"$ISO_HOME"/<ISO_HOME>}"
    stripped="${stripped//"$REPO_DIR"/<REPO_DIR>}"
    if printf '%s\n' "$stripped" | "$GREP_BIN" -qF -- "$CANON_HOME"; then
      die "$label leaked host CANON_HOME path: $stripped"
    fi
  }

  # 1. --version
  local ver_out
  ver_out="$(run_iso --version)"
  printf 'synchro --version -> %s\n' "$ver_out"
  [[ "$ver_out" =~ ^synchro[[:space:]][0-9]+\.[0-9]+ ]] \
    || die "Unexpected synchro --version output: $ver_out"

  # 2. handler validate across all first-party handlers
  local handler_list="$CI_WORK/handler-dirs.nul"
  "$FIND_BIN" handlers -mindepth 1 -maxdepth 1 -type d -name 'synchro.*' -print0 \
    | LC_ALL=C "$SORT_BIN" -z > "$handler_list"
  local -a handler_dirs=()
  local d
  while IFS= read -r -d '' d; do
    d="${d#./}"
    [[ -d "$d" && ! -L "$d" ]] || die "Invalid handler directory: $d"
    handler_dirs+=("$d")
  done < "$handler_list"
  (( ${#handler_dirs[@]} >= 28 )) || die "Expected >= 28 first-party handlers, found ${#handler_dirs[@]}"
  for d in "${handler_dirs[@]}"; do
    run_iso handler validate "$REPO_DIR/$d" >/dev/null \
      || die "synchro handler validate failed for $d"
  done
  printf 'synchro handler validate -> %d first-party handlers OK.\n' "${#handler_dirs[@]}"

  # 3. handler list --json
  local handlers_json
  handlers_json="$(run_iso handler list --json)"
  printf '%s\n' "$handlers_json" | "$JQ_BIN" -e --arg repo "$REPO_DIR" --argjson n "${#handler_dirs[@]}" '
    type == "array"
    and length == $n
    and all(.[]; .firstParty == true and (.sourceDir | startswith($repo + "/handlers/")))
  ' >/dev/null || die "synchro handler list --json failed validation"
  assert_no_real_home_leak "handler list --json" "$handlers_json"
  printf 'synchro handler list --json -> %d first-party handlers verified.\n' "${#handler_dirs[@]}"

  # 4. search describe --compact (must stay direct-fallback with zero host D-Bus contact)
  local desc_json
  desc_json="$(run_iso search describe --compact)"
  printf '%s\n' "$desc_json" | "$JQ_BIN" -e '
    .ok == true and .apiVersion == 1 and .transport == "direct-fallback"
  ' >/dev/null || die "synchro search describe --compact failed validation: $desc_json"
  assert_no_real_home_leak "search describe --compact" "$desc_json"
  printf 'synchro search describe --compact -> apiVersion=1 transport=direct-fallback OK.\n'

  # 5. Read-only status subcommands
  local search_status_json sem_status_json idx_status_json shadow_status_json
  search_status_json="$(run_iso search status --cwd "$ISO_HOME" --compact)"
  printf '%s\n' "$search_status_json" | "$JQ_BIN" -e '.ok == true' >/dev/null \
    || die "synchro search status failed: $search_status_json"
  assert_no_real_home_leak "search status" "$search_status_json"

  sem_status_json="$(run_iso semantic status --compact)"
  printf '%s\n' "$sem_status_json" | "$JQ_BIN" -e --arg sh "$ISO_HOME/synchro-home" '
    .model == "Qdrant/clip-ViT-B-32-vision"
    and (.databasePath | startswith($sh + "/"))
    and (.dependencies | type == "object")
  ' >/dev/null || die "synchro semantic status failed: $sem_status_json"
  assert_no_real_home_leak "semantic status" "$sem_status_json"

  idx_status_json="$(run_iso index status --quick --compact)"
  printf '%s\n' "$idx_status_json" | "$JQ_BIN" -e 'type == "object"' >/dev/null \
    || die "synchro index status failed: $idx_status_json"
  assert_no_real_home_leak "index status" "$idx_status_json"

  shadow_status_json="$(run_iso catalog shadow status --compact)"
  printf '%s\n' "$shadow_status_json" | "$JQ_BIN" -e 'type == "object"' >/dev/null \
    || die "synchro catalog shadow status failed: $shadow_status_json"
  assert_no_real_home_leak "catalog shadow status" "$shadow_status_json"
  printf 'synchro status subcommands (search/semantic/index/shadow) OK.\n'

  # 6. agent context --compact
  local ctx_json
  ctx_json="$(run_iso agent context --cwd "$ISO_HOME" --compact)"
  printf '%s\n' "$ctx_json" | "$JQ_BIN" -e --arg iso "$ISO_HOME" '
    .ok == true and .cwd == $iso and .capabilities.omaflow.available == false
  ' >/dev/null || die "synchro agent context --compact failed validation: $ctx_json"
  assert_no_real_home_leak "agent context" "$ctx_json"
  printf 'synchro agent context --compact -> isolated cwd, zero omaflow/host leak OK.\n'

  # 7. agent doctor --json (exits 1 in isolated HOME without defaultAgent/skills; validate JSON contract)
  local doctor_json doctor_rc=0
  doctor_json="$(run_iso agent doctor --json)" || doctor_rc=$?
  (( doctor_rc == 0 || doctor_rc == 1 )) \
    || die "synchro agent doctor --json unexpected exit code: $doctor_rc"
  printf '%s\n' "$doctor_json" | "$JQ_BIN" -e --argjson rc "$doctor_rc" '
    .catalogCli.available == true
    and .omaflow.available == false
    and (.ok == ($rc == 0))
  ' >/dev/null || die "synchro agent doctor --json failed validation (rc=$doctor_rc): $doctor_json"
  assert_no_real_home_leak "agent doctor" "$doctor_json"
  printf 'synchro agent doctor --json -> contract verified (rc=%d, zero host leak).\n' "$doctor_rc"

  # 8. Verify zero tripwire executions and zero host config/data/portal mutations
  if [[ -s "$BLOCKED_CMD_LOG" ]]; then
    printf 'Blocked host command(s) invoked during isolated CI:\n' >&2 || true
    local _bline=""
    while IFS= read -r _bline || [[ -n "$_bline" ]]; do
      printf '%s\n' "$_bline" >&2 || true
    done < "$BLOCKED_CMD_LOG"
    die "Fail-closed: isolated tests/smoke checks attempted to invoke blocked host commands"
  fi

  local _py_rc=0
  snapshot_host_state > "$HOST_SNAP_AFTER" || _py_rc=$?
  (( _py_rc == 0 )) || return "$_py_rc"
  if ! "$DIFF_BIN" -u "$HOST_SNAP_BEFORE" "$HOST_SNAP_AFTER"; then
    die "Fail-closed: host ~/.config, ~/.local, portal, or skill paths mutated during CI"
  fi
  printf 'Zero blocked-command invocations and zero host ~/.config/~/.local mutations verified.\n'
}
run_stage "hermetic headless CLI smoke & non-mutation checks" run_cli_smoke

# Stage 6: Offline R2 CI regression suite (never touches or invalidates build/)
run_ci_local_tests() {
  [[ -f scripts/test-ci-local.sh && ! -L scripts/test-ci-local.sh ]] \
    || die "scripts/test-ci-local.sh missing or symlink"
  TMPDIR="$CI_WORK/tmp" TMP="$CI_WORK/tmp" TEMP="$CI_WORK/tmp" \
    "$BASH_BIN" -- scripts/test-ci-local.sh
}
[[ -f scripts/test-ci-local.sh && ! -L scripts/test-ci-local.sh ]] \
  || die "scripts/test-ci-local.sh missing or symlink"
if (( SKIP_GITLEAKS == 1 )) && ! resolve_gitleaks >/dev/null; then
  warn "Skipping scripts/test-ci-local.sh (--skip-gitleaks active and gitleaks is not on PATH)"
else
  run_stage "scripts/test-ci-local.sh" run_ci_local_tests
fi

# Stage 7: Post-test fail-closed gitleaks override check + secret scan
if (( SKIP_GITLEAKS == 0 )); then
  run_stage "gitleaks override check" check_no_gitleaks_overrides
  run_stage "gitleaks secret scan" run_gitleaks_scan
fi

printf '\n[ci-local] ALL STAGES PASSED (%d stages)\n' "$stages_run"
