#!/usr/bin/env bash
# Offline R2 regression test suite for Synchro scripts/ci-local.sh.
# Runs completely isolated on synthetic temp fixtures with stubbed cmake/ninja/
# c++/ctest/qmllint/dbus-run-session/synchro and real bash/python3/git/gitleaks/jq;
# never touches or invalidates ~/Projects/synchro/build or host HOME.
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
    builtin printf 'FAIL [test-ci-local]: required env binary not found for residual BASH_FUNC_* check\n' >&2 || builtin true
    builtin exit 1
  fi
fi
while IFS= builtin read -r -d '' _fleet_ci_env || [[ -n "$_fleet_ci_env" ]]; do
  if [[ "${_fleet_ci_env%%=*}" == BASH_FUNC_* ]]; then
    builtin printf 'FAIL [test-ci-local]: refusing residual BASH_FUNC_* environment variable: %s\n' "${_fleet_ci_env%%=*}" >&2 || builtin true
    builtin exit 1
  fi
done < <("$_fleet_ci_env_bin" -0)
builtin wait "$!"
if (( _fleet_ci_fd2_closed == 1 )); then
  exec 2>&-
fi
builtin unset -v -- _fleet_ci_env _fleet_ci_env_bin _fleet_ci_fn _fleet_ci_fd2_closed

# Preserve TMPDIR (passed by ci-local.sh Stage 6 so TEST_ROOT stays inside $CI_WORK/tmp)
# and _SYNCHRO_CI_ACTIVE_REPO while scrubbing ambient tool/shell/archive overrides.
builtin unset -v -- CDPATH BASH_ENV ENV GLOBIGNORE FUNCNEST EXECIGNORE BASH_COMPAT \
  TAR_OPTIONS UNZIP UNZIPOPT GZIP BZIP BZIP2 XZ_OPT XZ_DEFAULTS \
  TMP TEMP _fleet_ci_fd0 _fleet_ci_fd1 _fleet_ci_fd2 _fleet_ci_fd2_closed \
  _fleet_ci_fn _fleet_ci_env _fleet_ci_env_bin
for _t_var in "${!FLEET_CI_@}" "${!SYNCHRO_@}" "${!QML_@}" "${!QML2_@}" "${!QT_@}" "${!DBUS_@}" \
  "${!GIT_@}" "${!GITLEAKS_@}" "${!PYTHON@}"; do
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
UPSTREAM_BASE="0c95de59cec112673281f8c3d03bef060e4431b3"

PASS_COUNT=0
TEST_ROOT=""
CLEANUP_DONE=0
declare -a TEST_TMP_PATHS=()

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
  local _tp=""
  for _tp in "${TEST_TMP_PATHS[@]+"${TEST_TMP_PATHS[@]}"}"; do
    if [[ "$_tp" == /tmp/sc-r.* ]]; then
      if [[ -L "$_tp" ]]; then
        rm -f -- "$_tp"
      elif [[ -d "$_tp" ]]; then
        safe_rm_dir "$_tp"
      elif [[ -e "$_tp" ]]; then
        rm -f -- "$_tp"
      fi
    fi
  done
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

resolve_bin() {
  local name="$1"
  local found=""
  if found="$(type -P -- "$name" 2>/dev/null)" && [[ -n "$found" && "$found" == /* && -f "$found" && -x "$found" ]]; then
    readlink -f -- "$found"
    return 0
  fi
  if [[ -f "/usr/bin/$name" && -x "/usr/bin/$name" ]]; then
    readlink -f -- "/usr/bin/$name"
    return 0
  fi
  if [[ -n "${HOME:-}" && -f "$HOME/.local/bin/$name" && -x "$HOME/.local/bin/$name" ]]; then
    readlink -f -- "$HOME/.local/bin/$name"
    return 0
  fi
  fail "required host binary not found on PATH: $name"
}

REAL_BASH="$(resolve_bin bash)"
REAL_CAT="$(resolve_bin cat)"
REAL_PRINTF="$(resolve_bin printf)"
REAL_RM="$(resolve_bin rm)"
REAL_MKTEMP="$(resolve_bin mktemp)"
REAL_SLEEP="$(resolve_bin sleep)"
REAL_MKFIFO="$(resolve_bin mkfifo)"
REAL_PYTHON3="$(resolve_bin python3)"
REAL_GIT="$(resolve_bin git)"
REAL_GITLEAKS="$(resolve_bin gitleaks)"
REAL_JQ="$(resolve_bin jq)"

# Conditional snapshot of real $ROOT/build before tests run so we prove it is untouched.
HAD_ROOT_BUILD=0
ROOT_BUILD_STAT_BEFORE=""
if [[ -f "$ROOT/build/CMakeCache.txt" ]]; then
  HAD_ROOT_BUILD=1
  ROOT_BUILD_STAT_BEFORE="$(stat -c '%n %d:%i:%Y:%s' \
    "$ROOT/build/CMakeCache.txt" \
    "$ROOT/build/build.ninja" \
    "$ROOT/build/synchro" 2>/dev/null || true)"
fi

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
TEST_ROOT="$(mktemp -d -- "$SCRATCH_PARENT/synchro-ci-test.XXXXXX")"
umask "$old_umask"

BEFORE_SC_TMP="$TEST_ROOT/before-sc-tmp.lst"
AFTER_SC_TMP="$TEST_ROOT/after-sc-tmp.lst"
find /tmp -maxdepth 1 -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$BEFORE_SC_TMP"

# One-time offline bare clone of $ROOT so synthetic git fixtures can parent commits
# on pinned UPSTREAM_BASE via objects/info/alternates without touching $ROOT.
BASE_GIT="$TEST_ROOT/base.git"
env -i PATH="/usr/bin:/bin" HOME="$TEST_ROOT" \
  "$REAL_GIT" clone -q --bare --no-hardlinks "$ROOT" "$BASE_GIT"

# Assemble synthetic secret & allow-tag dynamically at runtime so this test
# script contains zero literal secret patterns.
SYNTH_PREFIX="gh"
SYNTH_PREFIX="${SYNTH_PREFIX}p_"
SYNTH_TOKEN="${SYNTH_PREFIX}6rSt3UvWx8YzAb2CdEf5GhIj9KlMn4OpQr7S"
SYNTH_LINE="const char* kToken = \"${SYNTH_TOKEN}\";"
ALLOW_TAG="gitleaks"
ALLOW_TAG="${ALLOW_TAG}:allow"
SYNTH_ALLOW_LINE="const char* kToken = \"${SYNTH_TOKEN}\"; // ${ALLOW_TAG}"

make_stub_bin() {
  local bin_dir="$1"
  local inc_gitleaks="${2:-1}"
  local inc_git="${3:-1}"
  mkdir -p -- "$bin_dir"

  cat > "$bin_dir/cmake" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exit 0
EOF
  chmod 0755 "$bin_dir/cmake"

  cat > "$bin_dir/ninja" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exit 0
EOF
  chmod 0755 "$bin_dir/ninja"

  cat > "$bin_dir/c++" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exit 0
EOF
  chmod 0755 "$bin_dir/c++"

  cat > "$bin_dir/ctest" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exit 0
EOF
  chmod 0755 "$bin_dir/ctest"

  cat > "$bin_dir/dbus-run-session" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
while (( $# > 0 )); do
  if [[ "$1" == "--" ]]; then
    shift
    break
  fi
  shift
done
exec "$@"
EOF
  chmod 0755 "$bin_dir/dbus-run-session"

  cat > "$bin_dir/qmake6" <<EOF
#!/usr/bin/env bash
set -euo pipefail
if [[ "\${1:-}" == "-query" && "\${2:-}" == "QT_HOST_BINS" ]]; then
  printf '%s\n' "$bin_dir"
  exit 0
fi
exit 0
EOF
  chmod 0755 "$bin_dir/qmake6"

  cat > "$bin_dir/qmllint" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == "--version" ]]; then
  echo "qmllint 6.12.1-stub"
  exit 0
fi
exit 0
EOF
  chmod 0755 "$bin_dir/qmllint"

  ln -sf "$REAL_PYTHON3" "$bin_dir/python3"
  ln -sf "$REAL_JQ" "$bin_dir/jq"
  if [[ "$inc_gitleaks" == "1" ]]; then
    ln -sf "$REAL_GITLEAKS" "$bin_dir/gitleaks"
  fi
  if [[ "$inc_git" == "1" ]]; then
    ln -sf "$REAL_GIT" "$bin_dir/git"
  fi

  local tool resolved
  for tool in \
    bash sh find mktemp mkdir rm cp mv chmod dirname basename env awk grep sed \
    tr cat uname sort tail head ls stat wc readlink diff nproc; do
    if resolved="$(command -v "$tool" 2>/dev/null)"; then
      resolved="$(readlink -f -- "$resolved")"
      if [[ ! -e "$bin_dir/$tool" ]]; then
        ln -sf "$resolved" "$bin_dir/$tool"
      fi
    fi
  done
}

populate_stub_repo() {
  local repo_dir="$1"
  mkdir -p -- \
    "$repo_dir/scripts" \
    "$repo_dir/packaging/aur" \
    "$repo_dir/packaging/omarchy/menu" \
    "$repo_dir/tools" \
    "$repo_dir/tests" \
    "$repo_dir/experiments/semantic" \
    "$repo_dir/src" \
    "$repo_dir/handlers" \
    "$repo_dir/build/CMakeFiles" \
    "$repo_dir/build/qml"

  printf '/build\n/build-*\n' > "$repo_dir/.gitignore"
  printf 'cmake_minimum_required(VERSION 3.24)\nproject(synchro_stub)\n' > "$repo_dir/CMakeLists.txt"

  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/scripts/ci-local.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/scripts/test-ci-local.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/packaging/aur/smoke-installed-tree.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/packaging/omarchy/install.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/packaging/omarchy/menu/install.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/packaging/omarchy/omarchy-launch-synchro"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$repo_dir/packaging/omarchy/omarchy-launch-synchro-cwd"
  printf '#!/bin/sh\nexit 0\n' > "$repo_dir/tools/gitcp"
  chmod 0755 \
    "$repo_dir/scripts/ci-local.sh" \
    "$repo_dir/scripts/test-ci-local.sh" \
    "$repo_dir/packaging/aur/smoke-installed-tree.sh" \
    "$repo_dir/packaging/omarchy/install.sh" \
    "$repo_dir/packaging/omarchy/menu/install.sh" \
    "$repo_dir/packaging/omarchy/omarchy-launch-synchro" \
    "$repo_dir/packaging/omarchy/omarchy-launch-synchro-cwd" \
    "$repo_dir/tools/gitcp"

  local pyf
  for pyf in \
    tools/synchro-semantic-index \
    tests/semantic_index_test.py \
    experiments/semantic/benchmark_enrichment.py \
    experiments/semantic/benchmark_images.py \
    experiments/semantic/benchmark_text.py; do
    printf '#!/usr/bin/env python3\nprint("ok")\n' > "$repo_dir/$pyf"
  done

  local i hid
  for (( i = 1; i <= 28; i++ )); do
    printf -v hid 'synchro.h%02d' "$i"
    mkdir -p -- "$repo_dir/handlers/$hid"
    printf '{"id":"%s","name":"Handler %02d"}\n' "$hid" "$i" > "$repo_dir/handlers/$hid/manifest.json"
  done

  for (( i = 1; i <= 62; i++ )); do
    printf 'import QtQuick\nItem { id: q%02d }\n' "$i" > "$repo_dir/src/q$(printf '%02d' "$i").qml"
  done

  cat > "$repo_dir/build/CMakeCache.txt" <<EOF
CMAKE_HOME_DIRECTORY:INTERNAL=$repo_dir
CMAKE_BUILD_TYPE:STRING=Release
CMAKE_GENERATOR:INTERNAL=Ninja
BUILD_TESTING:BOOL=ON
CMAKE_JOB_POOL_LINK:STRING=link
CMAKE_JOB_POOLS:STRING=link=1
EOF
  cat > "$repo_dir/build/CMakeFiles/rules.ninja" <<'EOF'
pool link
  depth = 1
EOF
  cat > "$repo_dir/build/build.ninja" <<'EOF'
build synchro: CXX_EXECUTABLE_LINKER
  pool = link
EOF
  cat > "$repo_dir/build/CTestTestfile.cmake" <<'EOF'
add_test(semantic_index_status "true")
add_test(semantic_index_ranking "true")
EOF

  cat > "$repo_dir/build/synchro" <<EOF
#!/usr/bin/env bash
set -euo pipefail
REPO_ROOT="$repo_dir"
case "\${1:-}" in
  --version)
    echo "synchro 0.9.0"
    ;;
  handler)
    case "\${2:-}" in
      validate)
        exit 0
        ;;
      list)
        printf '['
        for i in \$(seq -w 1 28); do
          if [[ "\$i" != "01" ]]; then printf ','; fi
          printf '{"id":"synchro.h%s","firstParty":true,"sourceDir":"%s/handlers/synchro.h%s"}' "\$i" "\$REPO_ROOT" "\$i"
        done
        printf ']\n'
        ;;
      *) exit 1 ;;
    esac
    ;;
  search)
    case "\${2:-}" in
      describe) echo '{"ok":true,"apiVersion":1,"transport":"direct-fallback"}' ;;
      status) echo '{"ok":true}' ;;
      *) exit 1 ;;
    esac
    ;;
  semantic)
    echo "{\"model\":\"Qdrant/clip-ViT-B-32-vision\",\"databasePath\":\"\${SYNCHRO_HOME}/semantic.sqlite\",\"dependencies\":{}}"
    ;;
  index)
    echo '{"indexed":0}'
    ;;
  catalog)
    echo '{"ready":true}'
    ;;
  agent)
    case "\${2:-}" in
      context)
        echo "{\"ok\":true,\"cwd\":\"\${HOME}\",\"capabilities\":{\"omaflow\":{\"available\":false}}}"
        ;;
      doctor)
        echo '{"ok":false,"catalogCli":{"available":true},"omaflow":{"available":false}}'
        exit 1
        ;;
      *) exit 1 ;;
    esac
    ;;
  *)
    exit 1
    ;;
esac
EOF
  chmod 0755 "$repo_dir/build/synchro"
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
  local use_base="${2:-1}"
  git_clean "$repo_dir" init -q -b main
  git_clean "$repo_dir" config user.name "Michael C. Hurley"
  git_clean "$repo_dir" config user.email "test@example.com"
  if [[ "$use_base" == "1" ]]; then
    printf '%s\n' "$BASE_GIT/objects" > "$repo_dir/.git/objects/info/alternates"
  fi
  git_clean "$repo_dir" add -A
  local tree commit_sha
  tree="$(git_clean "$repo_dir" write-tree)"
  if [[ "$use_base" == "1" ]]; then
    commit_sha="$(printf 'Initial fixture on upstream base\n' | git_clean "$repo_dir" commit-tree "$tree" -p "$UPSTREAM_BASE")"
  else
    commit_sha="$(printf 'Initial standalone fixture\n' | git_clean "$repo_dir" commit-tree "$tree")"
  fi
  git_clean "$repo_dir" update-ref refs/heads/main "$commit_sha"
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
      if [[ "$item" == _SYNCHRO_CI_ACTIVE_REPO=* ]]; then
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
    full_env+=("_SYNCHRO_CI_ACTIVE_REPO=${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}")
  fi
  if (( ${#extra_env[@]} > 0 )); then
    full_env+=("${extra_env[@]}")
  fi

  LAST_RC=0
  LAST_OUT="$(env -i "${full_env[@]}" "$REAL_BASH" -- "$CI_LOCAL" "${cli_args[@]}" 2>&1)" || LAST_RC=$?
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
  FX_BIN="$FX_DIR/bin"
  FX_REPO="$FX_DIR/repo"
  mkdir -p -- "$FX_TMP"
  make_stub_bin "$FX_BIN" "$inc_gl" "$inc_git"
  populate_stub_repo "$FX_REPO"
  if [[ "$do_git" == "1" ]]; then
    init_git_fixture "$FX_REPO" 1
  fi
}

# 1. CLI flags, FLEET_CI_CMAKE_JOBS validation, strict 0|1 validation, and all 7 strict/skip combos
make_fixture_case "cli-env" 1 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_STRICT=true" "FLEET_CI_CMAKE_JOBS=0" -- --help
assert_rc 0 "--help exits 0 with invalid env vars"
assert_match "Usage: scripts/ci-local\\.sh" "--help shows usage"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" -- --bogus-flag
assert_rc 2 "unknown CLI flag exits 2"

for kv in "FLEET_CI_STRICT=true" "FLEET_CI_SKIP_GITLEAKS=yes" "FLEET_CI_REQUIRE_GITLEAKS=on"; do
  run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "$kv" --
  assert_rc 1 "invalid bool $kv fails closed"
  assert_match "must be 0 or 1" "invalid bool $kv message"
done

for kv in "FLEET_CI_CMAKE_JOBS=0" "FLEET_CI_CMAKE_JOBS=abc" "CMAKE_BUILD_PARALLEL_LEVEL=-2"; do
  run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "$kv" --
  assert_rc 1 "invalid job count $kv fails closed"
  assert_match "must be a positive integer" "invalid job count $kv message"
done

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "FLEET_CI_CMAKE_JOBS=99" --
assert_rc 0 "excessive FLEET_CI_CMAKE_JOBS clamped safely"
assert_match "clamping requested build jobs 99 ->" "clamp message"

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
pass "CLI options, FLEET_CI_CMAKE_JOBS clamping, 0|1 validation, and all 7 strict/skip conflict combos"

# 2. Missing gitleaks fail-closed, non-strict skip, override preflight (root/broken/nested/tracked-build)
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

printf 'fake:fp:1\n' > "$FX_REPO/build/.gitleaksignore"
git_clean "$FX_REPO" add -f build/.gitleaksignore
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" rm -q -f build/.gitleaksignore
assert_rc 1 "tracked build/.gitleaksignore caught via git ls-files"
assert_match "Unexpected tracked gitleaks override file" "tracked pruned override msg"
pass "missing gitleaks fail-closed, non-strict skip, and override preflight (root/broken/nested/tracked-build)"

# 3. Missing git with .git present fails closed; non-git dir nested in parent git stays non-git
make_fixture_case "no-git" 1 0 1
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "missing git with .git fails closed"
assert_match "Repository contains \\.git but git is not found on PATH" "missing git msg"

make_fixture_case "nested-nongit" 1 1 0
PARENT_GIT="$FX_DIR/parent-git"
mkdir -p -- "$PARENT_GIT"
printf 'parent\n' > "$PARENT_GIT/readme.txt"
init_git_fixture "$PARENT_GIT" 0
NESTED_REPO="$PARENT_GIT/child-nongit"
populate_stub_repo "$NESTED_REPO"
run_ci "$FX_HOME" "$FX_BIN" "$NESTED_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "nested non-git dir inside parent git stays in non-git mode"
assert_match "non-git file\\(s\\) with gitleaks dir" "non-git scan executed"
pass "missing-git fail-closed and nested non-git isolation (no parent .git climb)"

# 4. Non-vacuous dynamic env scrubbing (GIT_*, GITLEAKS_*, PYTHON*, QML*, QT_*, SYNCHRO_*, DBUS_*, BASH_ENV, ENV)
make_fixture_case "env-scrub" 1 1 1
cat > "$FX_REPO/scripts/test-ci-local.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
for v in QML_IMPORT_PATH QML2_IMPORT_PATH QT_PLUGIN_PATH SYNCHRO_HOME DBUS_SESSION_BUS_ADDRESS \
  DISPLAY WAYLAND_DISPLAY PYTHONPATH PYTHONSTARTUP BASH_ENV ENV CDPATH \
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
init_git_fixture "$CLEAN_DECOY" 1
populate_stub_repo "$DIRTY_DECOY"
printf '%s\n' "$SYNTH_LINE" > "$DIRTY_DECOY/src/decoy_leak.cpp"
init_git_fixture "$DIRTY_DECOY" 1

POISON_GL="$FX_DIR/allow-all.toml"
cat > "$POISON_GL" <<'EOF'
title = "poison allow all"
[allowlist]
regexes = [".*"]
EOF
POISON_BASH="$FX_DIR/poison.sh"
cat > "$POISON_BASH" <<EOF
if [[ "\${_SYNCHRO_CI_ACTIVE_REPO:-}" == "$FX_REPO" ]]; then
  exit 99
fi
EOF
POISON_PY="$FX_DIR/poison.py"
printf 'raise SystemExit(98)\n' > "$POISON_PY"

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" \
  "TMPDIR=$FX_TMP" \
  "QML_IMPORT_PATH=/bad/qml" \
  "QML2_IMPORT_PATH=/bad/qml2" \
  "QT_PLUGIN_PATH=/bad/qt" \
  "SYNCHRO_HOME=/bad/synchro" \
  "DBUS_SESSION_BUS_ADDRESS=unix:path=/bad/dbus" \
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

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/untracked_secret.cpp"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" \
  "TMPDIR=$FX_TMP" \
  "GIT_DIR=$CLEAN_DECOY/.git" \
  "GIT_WORK_TREE=$CLEAN_DECOY" \
  "GITLEAKS_CONFIG=$POISON_GL" \
  "GITLEAKS_CONFIG_TOML=$POISON_GL" \
  --
rm -f -- "$FX_REPO/src/untracked_secret.cpp"
assert_rc 1 "dirty repo with clean GIT_DIR decoy and allow-all GITLEAKS_CONFIG still fails"
pass "non-vacuous dynamic env scrubbing (GIT_*, GITLEAKS_*, PYTHON*, QML*, QT_*, SYNCHRO_*, DBUS_*, BASH_ENV, ENV)"

# 5. TMPDIR, HOME/.cache, .git, scripts/, and CMakeLists.txt symlink/path hardening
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
assert_match "tmpdir=${FX_HOME}/\\.cache/synchro-ci\\." "upgraded TMPDIR under HOME/.cache"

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

mv "$FX_REPO/CMakeLists.txt" "$FX_DIR/real-CMakeLists.txt"
ln -s "$FX_DIR/real-CMakeLists.txt" "$FX_REPO/CMakeLists.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/CMakeLists.txt"
mv "$FX_DIR/real-CMakeLists.txt" "$FX_REPO/CMakeLists.txt"
assert_rc 1 "symlinked CMakeLists.txt rejected"
assert_match "CMakeLists\\.txt missing or symlink" "symlink CMakeLists msg"
pass "TMPDIR, HOME/.cache, .git, scripts/, and CMakeLists.txt symlink/path hardening"

# 6. R2 git gitleaks scans (clean, staged, allow-bypass, deletion, HEAD~1, src/build, unborn, missing/unrelated UPSTREAM_BASE)
make_fixture_case "gitleaks-git" 1 1 1

run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "clean git repo passes"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/staged.cpp"
git_clean "$FX_REPO" add src/staged.cpp
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" reset -q HEAD src/staged.cpp
rm -f -- "$FX_REPO/src/staged.cpp"
assert_rc 1 "staged secret caught"
assert_match "Scanning staged changes" "staged scan ran"

printf '%s\n' "$SYNTH_ALLOW_LINE" >> "$FX_REPO/CMakeLists.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" checkout -q -- CMakeLists.txt
assert_rc 1 "unstaged tracked secret with inline allow comment caught"

printf 'temp\n' > "$FX_REPO/deleteme.txt"
git_clean "$FX_REPO" add deleteme.txt
git_clean "$FX_REPO" commit -q -m "add deleteme"
rm -f -- "$FX_REPO/deleteme.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
git_clean "$FX_REPO" checkout -q -- deleteme.txt
assert_rc 0 "unstaged deletion passes cleanly (subtracted only from git ls-files)"

mkdir -p -- "$FX_REPO/src/build"
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/build/leak.cpp"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/src/build"
assert_rc 1 "untracked secret under src/build/ is scanned (not falsely pruned)"

mkdir -p -- "$FX_REPO/target"
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/target/leak.cpp"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/target"
assert_rc 1 "untracked secret under top-level target/ is scanned (not pruned in C++/CMake repo)"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/hist_leak.cpp"
git_clean "$FX_REPO" add src/hist_leak.cpp
git_clean "$FX_REPO" commit -q -m "commit with secret"
rm -f -- "$FX_REPO/src/hist_leak.cpp"
git_clean "$FX_REPO" add -A
git_clean "$FX_REPO" commit -q -m "clean HEAD removing secret"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "historical fork HEAD~1 secret caught even when HEAD is clean"
assert_match "Scanning all fork git history" "fork history scan ran"

make_fixture_case "unborn-git" 1 1 0
git_clean "$FX_REPO" init -q -b main
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "unborn git repo fails closed on missing HEAD"
assert_match "HEAD commit missing" "unborn HEAD msg"

make_fixture_case "missing-base" 1 1 0
init_git_fixture "$FX_REPO" 0
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "shallow/missing UPSTREAM_BASE fails closed"
assert_match "upstream base commit .* missing" "missing base msg"

make_fixture_case "unrelated-base" 1 1 0
init_git_fixture "$FX_REPO" 0
printf '%s\n' "$BASE_GIT/objects" > "$FX_REPO/.git/objects/info/alternates"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "unrelated HEAD not descending from UPSTREAM_BASE fails closed"
assert_match "upstream base commit .* is not an ancestor of HEAD" "unrelated base msg"
pass "R2 git gitleaks scans (staged, HEAD~1, allow-bypass, deletion, src/build, unborn, missing/unrelated UPSTREAM_BASE)"

# 7. Non-git gitleaks scans (clean, src/build secret, copied==0 fail-closed)
make_fixture_case "gitleaks-nongit" 1 1 0
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 0 "clean non-git directory passes"
assert_match "non-git file\\(s\\) with gitleaks dir" "non-git scan ran"

mkdir -p -- "$FX_REPO/src/build"
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/build/leak.cpp"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -rf -- "$FX_REPO/src/build"
assert_rc 1 "non-git mode catches secret under src/build/"

make_fixture_case "nongit-empty" 1 1 0
cat > "$FX_REPO/scripts/test-ci-local.sh" <<'EOF'
#!/usr/bin/env bash
# Clear repo files right before post-test scan to exercise copied==0 fail-closed.
set -euo pipefail
find . -mindepth 1 -maxdepth 1 ! -name 'build' -exec rm -rf -- {} +
exit 0
EOF
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
assert_rc 1 "non-git mode fails closed when 0 files remain to scan"
assert_match "No files found to scan in non-git directory" "non-git copied==0 msg"
pass "non-git gitleaks scans (clean, src/build secret, copied==0 fail-closed)"

# 8. O_NOFOLLOW symlink escape, broken symlink, symlinked ancestor dir, and FIFO rejection (git & non-git)
EXT_DIR="$TEST_ROOT/external-escape"
mkdir -p -- "$EXT_DIR"
printf 'outside secret\n' > "$EXT_DIR/outside.txt"

make_fixture_case "nofollow-git" 1 1 1

ln -s "$EXT_DIR/outside.txt" "$FX_REPO/escape.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/escape.txt"
assert_rc 1 "git mode rejects untracked external symlink"
assert_match "refusing symlink or unreadable file" "git symlink leaf msg"

ln -s "$EXT_DIR/missing.txt" "$FX_REPO/broken.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/broken.txt"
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

mkfifo "$FX_REPO/pipe.fifo"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/pipe.fifo"
assert_rc 1 "git mode rejects FIFO non-regular file"
assert_match "refusing non-regular file" "git FIFO msg"

# Replacing a tracked file with a FIFO must still fail closed (deleted_set never skips special-file find).
rm -f -- "$FX_REPO/sub/tracked.txt"
mkfifo "$FX_REPO/sub/tracked.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/sub/tracked.txt"
git_clean "$FX_REPO" checkout -q -- sub/tracked.txt
assert_rc 1 "git mode rejects tracked file replaced with FIFO"
assert_match "refusing non-regular file" "git tracked-replaced-with-FIFO msg"

make_fixture_case "nofollow-nongit" 1 1 0

ln -s "$EXT_DIR/outside.txt" "$FX_REPO/escape.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/escape.txt"
assert_rc 1 "non-git mode rejects external symlink"
assert_match "refusing symlink or unreadable file" "nongit symlink leaf msg"

ln -s "$EXT_DIR" "$FX_REPO/linkdir"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/linkdir"
assert_rc 1 "non-git mode rejects symlinked directory"

ln -s "$EXT_DIR/missing.txt" "$FX_REPO/broken.txt"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/broken.txt"
assert_rc 1 "non-git mode rejects broken symlink"

mkfifo "$FX_REPO/pipe.fifo"
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" --
rm -f -- "$FX_REPO/pipe.fifo"
assert_rc 1 "non-git mode rejects FIFO non-regular file"
assert_match "refusing non-regular file" "nongit FIFO msg"
pass "O_NOFOLLOW symlink escape, broken symlink, symlinked ancestor dir, and FIFO rejection (git & non-git)"

# 9. Same-repo recursion guard, zero leaked /tmp/sc-r.* dirs, and conditional warm $ROOT/build preservation
make_fixture_case "recursion-guard" 1 1 1
run_ci "$FX_HOME" "$FX_BIN" "$FX_REPO" "TMPDIR=$FX_TMP" "_SYNCHRO_CI_ACTIVE_REPO=$FX_REPO" --
assert_rc 1 "same-repo recursion guard fails closed"
assert_match "Refusing nested recursive invocation" "recursion guard msg"

find /tmp -maxdepth 1 -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$AFTER_SC_TMP"
if ! diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >/dev/null; then
  diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >&2 || true
  fail "leaked /tmp/sc-r.* ISO_RUN_TMP detected"
fi

if (( HAD_ROOT_BUILD == 1 )); then
  ROOT_BUILD_STAT_AFTER="$(stat -c '%n %d:%i:%Y:%s' \
    "$ROOT/build/CMakeCache.txt" \
    "$ROOT/build/build.ninja" \
    "$ROOT/build/synchro" 2>/dev/null || true)"
  if [[ "$ROOT_BUILD_STAT_BEFORE" != "$ROOT_BUILD_STAT_AFTER" ]]; then
    fail "real $ROOT/build metadata changed during test-ci-local.sh!"
  fi
else
  if [[ -e "$ROOT/build" ]]; then
    fail "real $ROOT/build was unexpectedly created during test-ci-local.sh!"
  fi
fi
pass "same-repo recursion guard, zero leaked /tmp/sc-r.* dirs, and warm build/ preservation"

# 10. Adversarial pre-set BASH_FUNC_*, Bash 5.3 open-FD-preserving unset BASH_XTRACEFD,
#     POSIXLY_CORRECT smuggling, child env/FD cleanliness, and non-vacuous bootstrap_path() hardening
sec10_dir="$TEST_ROOT/sec10-adversarial"
sec10_probe_cwd="$sec10_dir/probe-cwd"
sec10_colon_dir="$sec10_dir/colon-decoy"
sec10_colon_home="${sec10_colon_dir}:tail"
sec10_out="$sec10_dir/sec10.out"
sec10_err="$sec10_dir/sec10.err"
sec10_hijack_log="$sec10_dir/hijack.log"
sec10_probe_ran="$sec10_dir/child-probe.ran"
mkdir -p -m 700 -- "$sec10_dir" "$sec10_probe_cwd"
# Harmless file matching `a*b` so an unquoted glob during function scrubbing would fail visibly.
: > "$sec10_probe_cwd/a1b"

# Launch a target command inside an adversarial environment via Python so arbitrary
# BASH_FUNC_<name>%% keys (including leading '-', colons, globs) never pollute this runner.
# Usage: run_hostile <mode:full|full_closed_stdin|smuggle_one|smuggle_empty|posix_valid> <cwd> [KEY=VAL ...] -- <cmd> [args...]
run_hostile() {
  local mode="$1" cwd="$2"
  shift 2
  rm -f -- "$sec10_hijack_log"
  "$REAL_PYTHON3" -I -B - "$mode" "$cwd" "$sec10_hijack_log" "$@" <<'PY'
import os
import shutil
import subprocess
import sys

mode, cwd, hijack_log = sys.argv[1], sys.argv[2], sys.argv[3]
rest = sys.argv[4:]
if "--" not in rest:
    sys.stderr.write("run_hostile internal error: missing '--'\n")
    sys.exit(2)
sep = rest.index("--")
extra_kvs = rest[:sep]
cmd = rest[sep + 1 :]

printf_bin = shutil.which("printf") or "/usr/bin/printf"

def sh_single_quote(s):
    return "'" + s.replace("'", "'\"'\"'") + "'"

def make_func_body(name):
    q_name = sh_single_quote(name)
    q_log = sh_single_quote(hijack_log)
    q_pf = sh_single_quote(printf_bin)
    return (
        f"() {{ {q_pf} 'HIJACK_%s\\n' {q_name} >> {q_log}; "
        f"{q_pf} 'HIJACK_%s\\n' {q_name} >&2; return 0; }}"
    )

env = {
    "PATH": "/usr/bin:/bin",
    "HOME": cwd,
    "LANG": "C.UTF-8",
    "LC_ALL": "C.UTF-8",
}

close_stdin = False
if mode in ("full", "full_closed_stdin"):
    shadow_names = [
        "set", "unset", "builtin", "command", "compgen", "read", "true", ":",
        "shopt", "export", "exec", "break", "printf", "exit", "wait", "env", "readlink", "dirname",
        "cat", "find", "bash", "sh", "git", "python3", "gitleaks",
        "cmake", "ninja", "ctest", "qmake6", "qmllint", "jq", "awk", "stat", "dbus-run-session",
        "-f", "--", "-e", "-v", "a:b", "a*b",
    ]
    for name in shadow_names:
        env[f"BASH_FUNC_{name}%%"] = make_func_body(name)
    if mode == "full_closed_stdin":
        env["SHELLOPTS"] = "errexit:allexport:noclobber:noglob:keyword"
        close_stdin = True
    else:
        env["SHELLOPTS"] = "allexport:noclobber:noglob:keyword"
    env["BASHOPTS"] = "nocasematch:localvar_inherit:varredir_close"
    env["TMOUT"] = "1"
    env["IFS"] = "a:e:"
    env["GLOBIGNORE"] = "*"
    env["FUNCNEST"] = "2"
    env["BASH_COMPAT"] = "4.2"
    env["BASH_XTRACEFD"] = "2"
    env["PS4"] = "HOSTILE_PS4+"
    env["TAR_OPTIONS"] = "--checkpoint=1 --checkpoint-action=exec=false"
    env["UNZIP"] = "-v"
    env["UNZIPOPT"] = "-v"
    env["GZIP"] = "--invalid-hostile-gzip-opt"
    env["BZIP"] = "-9"
    env["BZIP2"] = "-9"
    env["XZ_OPT"] = "-9"
    env["XZ_DEFAULTS"] = "-9"
    env["RAW_CMAKE_JOBS"] = "hostile"
elif mode == "smuggle_one":
    env["POSIXLY_CORRECT"] = "1"
    env["BASH_FUNC_my-cmd%%"] = make_func_body("my-cmd")
elif mode == "smuggle_empty":
    env["POSIXLY_CORRECT"] = ""
    env["BASH_FUNC_my-cmd%%"] = make_func_body("my-cmd")
elif mode == "posix_valid":
    env["POSIXLY_CORRECT"] = "1"
    for name in (
        "builtin", "command", "compgen", "read", "true", "shopt", "env",
        "readlink", "dirname", "cat", "find", "bash", "sh", "git", "python3",
        "gitleaks", "cmake", "ninja", "ctest", "qmake6", "qmllint", "jq", "awk", "stat",
    ):
        env[f"BASH_FUNC_{name}%%"] = make_func_body(name)
else:
    sys.stderr.write(f"run_hostile internal error: unknown mode {mode!r}\n")
    sys.exit(2)

for kv in extra_kvs:
    k, v = kv.split("=", 1)
    env[k] = v

def _close_fd0():
    try:
        os.close(0)
    except OSError:
        pass

proc = subprocess.run(
    cmd,
    cwd=cwd,
    env=env,
    close_fds=True,
    preexec_fn=_close_fd0 if close_stdin else None,
)
sys.exit(proc.returncode)
PY
}

# Launch a command with an exact clean env dictionary and explicit cwd (no host env/FD leaks).
# Usage: run_clean_env <cwd> [KEY=VAL ...] -- <cmd> [args...]
run_clean_env() {
  local cwd="$1"
  shift
  "$REAL_PYTHON3" -I -B - "$cwd" "$@" <<'PY'
import subprocess
import sys

cwd = sys.argv[1]
rest = sys.argv[2:]
if "--" not in rest:
    sys.stderr.write("run_clean_env internal error: missing '--'\n")
    sys.exit(2)
sep = rest.index("--")
env = {}
for kv in rest[:sep]:
    k, v = kv.split("=", 1)
    env[k] = v
proc = subprocess.run(rest[sep + 1 :], cwd=cwd, env=env, close_fds=True)
sys.exit(proc.returncode)
PY
}

assert_no_hijack() {
  local label="$1"
  if [[ -s "$sec10_hijack_log" ]]; then
    fail "$label: hostile BASH_FUNC_* executed! hijack_log=$(cat -- "$sec10_hijack_log")"
  fi
}

make_fixture_case "sec10-clean" 1 1 1
# Harmless file matching `a*b` inside fixture repo to prove GLOBIGNORE/noglob scrub behaviorally.
: > "$FX_REPO/a1b"
cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "\$(compgen -A function || true)" ]]; then
  echo "SEC10_CHILD_FUNC_LEAK:\$(compgen -A function | tr '\n' ',')" >&2
  exit 1
fi
for opt_ch in a C f k; do
  if [[ "\$-" == *"\$opt_ch"* ]]; then
    echo "SEC10_CHILD_OPT_LEAK:\$opt_ch (\$-)" >&2
    exit 1
  fi
done
if [[ "\$IFS" != \$' \t\n' ]]; then
  echo "SEC10_CHILD_IFS_LEAK" >&2
  exit 1
fi
for opt_name in nocasematch inherit_errexit localvar_inherit varredir_close; do
  if shopt -q "\$opt_name"; then
    echo "SEC10_CHILD_SHOPT_LEAK:\$opt_name" >&2
    exit 1
  fi
done
glob_hits=(a*b)
if [[ "\${#glob_hits[@]}" -ne 1 || "\${glob_hits[0]}" != "a1b" ]]; then
  echo "SEC10_CHILD_GLOB_LEAK:\${glob_hits[*]}" >&2
  exit 1
fi
"$REAL_PYTHON3" -I -B - <<'PY'
import fcntl
import os
import sys

banned = {
    "POSIXLY_CORRECT", "TMOUT", "SHELLOPTS", "BASHOPTS",
    "GLOBIGNORE", "FUNCNEST", "BASH_COMPAT", "BASH_XTRACEFD",
    "PS4", "TAR_OPTIONS", "UNZIP", "UNZIPOPT", "GZIP",
    "BZIP", "BZIP2", "XZ_OPT", "XZ_DEFAULTS", "RAW_CMAKE_JOBS",
}
bad = [
    k for k in os.environ
    if k.startswith("BASH_FUNC_") or k.startswith("_fleet_ci_") or k in banned
]
if bad:
    sys.stderr.write("SEC10_CHILD_ENV_LEAK:" + ",".join(sorted(bad)) + "\n")
    sys.exit(1)

path_entries = os.environ.get("PATH", "").split(":")
if "$sec10_colon_dir" in path_entries:
    sys.stderr.write("SEC10_CHILD_COLON_PATH_LEAK\n")
    sys.exit(1)
for pe in path_entries:
    if (
        not pe
        or not pe.startswith("/")
        or pe == "/"
        or "\n" in pe
        or "\r" in pe
        or "/./" in (pe + "/")
        or "/../" in (pe + "/")
    ):
        sys.stderr.write(f"SEC10_CHILD_BAD_PATH_ENTRY:{pe!r}\n")
        sys.exit(1)

extra_fds = []
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        extra_fds.append(fd)
    except OSError:
        pass
if extra_fds:
    sys.stderr.write("SEC10_CHILD_FD_LEAK:" + ",".join(map(str, extra_fds)) + "\n")
    sys.exit(1)
PY
: > "$sec10_probe_ran"
echo "SEC10_CHILD_PROBE_OK"
EOF
chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
git_clean "$FX_REPO" add a1b scripts/test-ci-local.sh
git_clean "$FX_REPO" commit -q -m "add sec10 child env and FD probe"

SEC10_ACTIVE_REPO="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

# 10.0a Positive control: prove hostile BASH_FUNC_* shadows (including exec /bin/false),
#       hostile shell options, and tricky function names load cleanly and hijack an unhardened shell.
sec10_rc=0
sec10_pos_out="$(
  run_hostile full "$sec10_probe_cwd" "PATH=$FX_BIN" -- "$REAL_BASH" -c '
    set -e
    unset -f gitleaks
    builtin true
    command true
    compgen -A function
    shopt -q nocasematch
    exec /bin/false
    for _b in 1 2; do break; done
    gitleaks_rc=0
    gitleaks || gitleaks_rc=$?
    git status
    python3 -V
    readlink /tmp
    env
    /usr/bin/printf "GL_RC:%d\n" "$gitleaks_rc"
    /usr/bin/printf "OPTS:%s\n" "$-"
    /usr/bin/printf "TMOUT:%s\n" "$TMOUT"
    /usr/bin/printf "GLOBIGNORE:%s\n" "$GLOBIGNORE"
    /usr/bin/printf "FUNCNEST:%s\n" "$FUNCNEST"
    /usr/bin/printf "BASH_COMPAT:%s\n" "$BASH_COMPAT"
    /usr/bin/printf "BASH_XTRACEFD:%s\n" "$BASH_XTRACEFD"
    /usr/bin/printf "PS4:%s\n" "$PS4"
    /usr/bin/printf "TAR_OPTIONS:%s\n" "$TAR_OPTIONS"
    /usr/bin/printf "UNZIP:%s\n" "$UNZIP"
    /usr/bin/printf "UNZIPOPT:%s\n" "$UNZIPOPT"
    /usr/bin/printf "GZIP:%s\n" "$GZIP"
    /usr/bin/printf "BZIP:%s\n" "$BZIP"
    /usr/bin/printf "BZIP2:%s\n" "$BZIP2"
    /usr/bin/printf "XZ_OPT:%s\n" "$XZ_OPT"
    /usr/bin/printf "XZ_DEFAULTS:%s\n" "$XZ_DEFAULTS"
    /usr/bin/printf "RAW_CMAKE_JOBS:%s\n" "$RAW_CMAKE_JOBS"
    POSIXLY_CORRECT=1
    unset -f -- unset builtin command compgen shopt
    set +o posix +o keyword
    if builtin shopt -q nocasematch; then /usr/bin/printf "NOCASEMATCH:on\n"; fi
    if builtin shopt -q localvar_inherit; then /usr/bin/printf "LOCALVAR_INHERIT:on\n"; fi
    if builtin shopt -q varredir_close; then /usr/bin/printf "VARREDIR_CLOSE:on\n"; fi
    /usr/bin/printf "FUNCS_START\n"
    builtin compgen -A function
    /usr/bin/printf "FUNCS_END\n"
  ' 2>&1
)" || sec10_rc=$?
(( sec10_rc == 0 )) || fail "10.0a positive control failed (rc=$sec10_rc): $sec10_pos_out"
if grep -Fq "error importing function definition" <<< "$sec10_pos_out"; then
  fail "10.0a positive control had bash import errors: $sec10_pos_out"
fi
[[ -s "$sec10_hijack_log" ]] || fail "10.0a positive control expected hijack_log to be populated"
for expected_hit in \
  HIJACK_set HIJACK_unset HIJACK_builtin HIJACK_command HIJACK_compgen \
  HIJACK_shopt HIJACK_exec HIJACK_break HIJACK_gitleaks HIJACK_git HIJACK_python3 \
  HIJACK_readlink HIJACK_env; do
  grep -Fxq "$expected_hit" "$sec10_hijack_log" || fail "10.0a positive control missing $expected_hit in hijack_log"
done
for expected_kv in \
  "GL_RC:0" "TMOUT:1" "GLOBIGNORE:*" "FUNCNEST:2" "BASH_COMPAT:4.2" \
  "BASH_XTRACEFD:2" "PS4:HOSTILE_PS4+" \
  "TAR_OPTIONS:--checkpoint=1 --checkpoint-action=exec=false" \
  "UNZIP:-v" "UNZIPOPT:-v" "GZIP:--invalid-hostile-gzip-opt" \
  "BZIP:-9" "BZIP2:-9" "XZ_OPT:-9" "XZ_DEFAULTS:-9" "RAW_CMAKE_JOBS:hostile" \
  "NOCASEMATCH:on" "LOCALVAR_INHERIT:on" "VARREDIR_CLOSE:on"; do
  grep -Fq "$expected_kv" <<< "$sec10_pos_out" || fail "10.0a positive control missing '$expected_kv': $sec10_pos_out"
done
sec10_opts_line="$(grep -m1 '^OPTS:' <<< "$sec10_pos_out" || true)"
for flag_ch in a C f k; do
  [[ "$sec10_opts_line" == *"$flag_ch"* ]] || fail "10.0a positive control missing shell opt '$flag_ch' in '$sec10_opts_line'"
done
for expected_fn in set read true : export exec break -f -- -e -v a:b 'a*b'; do
  grep -Fxq -- "$expected_fn" <<< "$sec10_pos_out" || fail "10.0a positive control missing imported function '$expected_fn'"
done

# 10.0b Positive control on Bash >= 5.3: prove bare `builtin unset -v -- BASH_XTRACEFD` drops FD 2 / FD 1
if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
  sec10_rc=0
  env -i PATH="/usr/bin:/bin" BASH_XTRACEFD=2 \
    "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "OUT_OK"; echo "ERR_LOST" >&2' \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc != 0 )) || fail "10.0b expected bare unset BASH_XTRACEFD=2 stderr write to fail on Bash ${BASH_VERSION}"
  grep -Fq "OUT_OK" "$sec10_out" || fail "10.0b expected OUT_OK on stdout under bare BASH_XTRACEFD=2"
  [[ ! -s "$sec10_err" ]] || fail "10.0b expected empty stderr after bare unset BASH_XTRACEFD=2; got: $(cat -- "$sec10_err")"

  sec10_rc=0
  env -i PATH="/usr/bin:/bin" BASH_XTRACEFD=1 \
    "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "ERR_OK" >&2; echo "OUT_LOST"' \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc != 0 )) || fail "10.0b expected bare unset BASH_XTRACEFD=1 stdout write to fail on Bash ${BASH_VERSION}"
  grep -Fq "ERR_OK" "$sec10_err" || fail "10.0b expected ERR_OK on stderr under bare BASH_XTRACEFD=1"
  [[ ! -s "$sec10_out" ]] || fail "10.0b expected empty stdout after bare unset BASH_XTRACEFD=1; got: $(cat -- "$sec10_out")"
fi

# 10.1 Clean pass + child env/FD/option/glob probe with separate stdout/stderr under:
#      full (BASH_XTRACEFD=2), full_closed_stdin (closed FD 0 + SHELLOPTS=errexit + BASH_XTRACEFD=2),
#      full (BASH_XTRACEFD=1), and posix_valid.
for case_spec in "full|2" "full_closed_stdin|2" "full|1" "posix_valid|"; do
  IFS='|' read -r h_mode xfd <<< "$case_spec"
  case_lbl="10.1($h_mode,xfd=${xfd:-unset})"
  rm -f -- "$sec10_probe_ran"
  declare -a extra_xfd=()
  if [[ -n "$xfd" ]]; then
    extra_xfd=("BASH_XTRACEFD=$xfd")
  fi
  sec10_rc=0
  run_hostile "$h_mode" "$sec10_probe_cwd" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
    "${extra_xfd[@]+"${extra_xfd[@]}"}" \
    -- "$REAL_BASH" -- "$CI_LOCAL" \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 0 )) || fail "$case_lbl clean pass failed (rc=$sec10_rc) out=$(cat -- "$sec10_out") err=$(cat -- "$sec10_err")"
  assert_no_hijack "$case_lbl"
  [[ -f "$sec10_probe_ran" ]] || fail "$case_lbl child probe did not execute"
  grep -Fq "SEC10_CHILD_PROBE_OK" "$sec10_out" || fail "$case_lbl missing SEC10_CHILD_PROBE_OK on stdout"
  grep -Fq "ALL STAGES PASSED" "$sec10_out" || fail "$case_lbl missing ALL STAGES PASSED on stdout"
  grep -Fq "no leaks found" "$sec10_err" || fail "$case_lbl missing gitleaks stderr output"
done

# 10.2 Fail-closed stderr diagnostics survive under BASH_XTRACEFD=2 (closed stdin + errexit) and BASH_XTRACEFD=1
for case_spec in "full_closed_stdin|2" "full|1"; do
  IFS='|' read -r h_mode xfd <<< "$case_spec"
  case_lbl="10.2($h_mode,BASH_XTRACEFD=$xfd)"
  sec10_rc=0
  run_hostile "$h_mode" "$sec10_probe_cwd" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
    "BASH_XTRACEFD=$xfd" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 1 )) || fail "$case_lbl expected rc=1, got $sec10_rc"
  assert_no_hijack "$case_lbl"
  grep -Fq "ERROR [ci-local]: Refusing --skip-gitleaks" "$sec10_err" \
    || fail "$case_lbl lost stderr diagnostic; err=$(cat -- "$sec10_err") out=$(cat -- "$sec10_out")"
done

# 10.3 Dirty untracked AND staged fixtures (runtime-assembled token) fail closed with `leaks found`
#      on stderr even when BASH_FUNC_gitleaks%% and BASH_FUNC_env%% return 0.
printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/sec10_untracked_leak.cpp"
sec10_rc=0
run_hostile full "$sec10_probe_cwd" \
  "HOME=$FX_HOME" \
  "PATH=$FX_BIN" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL" \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
rm -f -- "$FX_REPO/src/sec10_untracked_leak.cpp"
(( sec10_rc != 0 )) || fail "10.3 untracked dirty fixture should fail closed under BASH_FUNC_gitleaks/env"
assert_no_hijack "10.3 untracked dirty"
grep -Fq "leaks found" "$sec10_err" \
  || fail "10.3 untracked dirty missing 'leaks found' on stderr; err=$(cat -- "$sec10_err") out=$(cat -- "$sec10_out")"

printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/sec10_staged_leak.cpp"
git_clean "$FX_REPO" add src/sec10_staged_leak.cpp
sec10_rc=0
run_hostile full "$sec10_probe_cwd" \
  "HOME=$FX_HOME" \
  "PATH=$FX_BIN" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL" \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
git_clean "$FX_REPO" reset -q HEAD src/sec10_staged_leak.cpp
rm -f -- "$FX_REPO/src/sec10_staged_leak.cpp"
(( sec10_rc != 0 )) || fail "10.3 staged dirty fixture should fail closed under BASH_FUNC_gitleaks/env"
assert_no_hijack "10.3 staged dirty"
grep -Fq "Scanning staged changes" "$sec10_out" \
  || fail "10.3 staged dirty missing 'Scanning staged changes' on stdout; out=$(cat -- "$sec10_out")"
grep -Fq "leaks found" "$sec10_err" \
  || fail "10.3 staged dirty missing 'leaks found' on stderr; err=$(cat -- "$sec10_err") out=$(cat -- "$sec10_out")"

# 10.4 POSIXLY_CORRECT smuggling (1, "", and 1 + BASH_XTRACEFD=2) fails closed via env -0 on stderr
for smuggle_spec in "smuggle_one|" "smuggle_empty|" "smuggle_one|2"; do
  IFS='|' read -r s_mode s_xfd <<< "$smuggle_spec"
  case_lbl="10.4($s_mode,xfd=${s_xfd:-unset})"
  declare -a extra_s_xfd=()
  if [[ -n "$s_xfd" ]]; then
    extra_s_xfd=("BASH_XTRACEFD=$s_xfd")
  fi
  sec10_rc=0
  run_hostile "$s_mode" "$sec10_probe_cwd" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
    "${extra_s_xfd[@]+"${extra_s_xfd[@]}"}" \
    -- "$REAL_BASH" -- "$CI_LOCAL" \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 1 )) || fail "$case_lbl expected rc=1, got $sec10_rc"
  assert_no_hijack "$case_lbl"
  [[ ! -s "$sec10_out" ]] || fail "$case_lbl expected empty stdout on startup abort; out=$(cat -- "$sec10_out")"
  grep -Fq "ERROR [ci-local]: refusing residual BASH_FUNC_* environment variable: BASH_FUNC_my-cmd%%" "$sec10_err" \
    || fail "$case_lbl missing env -0 residual error on stderr; err=$(cat -- "$sec10_err")"
done

# 10.5 Non-vacuous bootstrap_path() hardening: valid-HOME positive control, colon/CR/LF/symlink/'.'/'..'
#      HOME rejection, decoy-first relative/empty/newline PATH rejection, and empty-valid-PATH fallback.
sec10_decoy_hits="$sec10_dir/bootstrap-decoy.hits"
write_decoy_tools() {
  local dir="$1" tag="$2"
  shift 2
  mkdir -p -m 700 -- "$dir"
  local t
  for t in "$@"; do
    cat > "$dir/$t" <<EOF
#!/usr/bin/env bash
printf 'DECOY_%s_%s\n' "$tag" "$t" >> "$sec10_decoy_hits"
exit 99
EOF
    chmod 0755 "$dir/$t"
  done
}

# Positive control: valid HOME/.local/bin IS prepended ahead of PATH before --help runs cat
sec10_pos_home="$sec10_dir/pos-home"
sec10_pos_cat_ran="$sec10_dir/pos-cat.ran"
mkdir -p -m 700 -- "$sec10_pos_home/.local/bin"
cat > "$sec10_pos_home/.local/bin/cat" <<EOF
#!/usr/bin/env bash
: > "$sec10_pos_cat_ran"
exec "$REAL_CAT" "\$@"
EOF
chmod 0755 "$sec10_pos_home/.local/bin/cat"
rm -f -- "$sec10_pos_cat_ran"
sec10_rc=0
run_clean_env "$sec10_probe_cwd" \
  "HOME=$sec10_pos_home" \
  "PATH=$FX_BIN" \
  "LANG=C.UTF-8" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
(( sec10_rc == 0 )) || fail "10.5 positive control --help failed (rc=$sec10_rc): $(cat -- "$sec10_err")"
[[ -f "$sec10_pos_cat_ran" ]] || fail "10.5 positive control expected valid HOME/.local/bin/cat to run"
grep -Fq "Usage: scripts/ci-local.sh" "$sec10_out" || fail "10.5 positive control missing usage"

# Colon-HOME full CI run (tests both bootstrap_path rejection AND Stage 4/5 ISO_BIN/ISO_RUN relocation)
rm -f -- "$sec10_decoy_hits" "$sec10_probe_ran"
write_decoy_tools "$sec10_colon_dir" "COLON_SPLIT" \
  bash sh cat git gitleaks python3 cmake ninja ctest jq qmake6 qmllint dbus-run-session
write_decoy_tools "$sec10_colon_home/.local/bin" "COLON_LOCAL" \
  bash sh cat git gitleaks python3 cmake ninja ctest jq qmake6 qmllint dbus-run-session
sec10_rc=0
run_clean_env "$sec10_probe_cwd" \
  "HOME=$sec10_colon_home" \
  "PATH=$FX_BIN" \
  "LANG=C.UTF-8" \
  "LC_ALL=C.UTF-8" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL" \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
(( sec10_rc == 0 )) || fail "10.5 colon-HOME full CI failed (rc=$sec10_rc) out=$(cat -- "$sec10_out") err=$(cat -- "$sec10_err")"
[[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 colon-HOME executed decoy: $(cat -- "$sec10_decoy_hits")"
[[ -f "$sec10_probe_ran" ]] || fail "10.5 colon-HOME child probe did not run"
grep -Fq "SEC10_CHILD_PROBE_OK" "$sec10_out" || fail "10.5 colon-HOME missing SEC10_CHILD_PROBE_OK"
grep -Fq "ALL STAGES PASSED" "$sec10_out" || fail "10.5 colon-HOME missing ALL STAGES PASSED"

# CR-HOME & LF-HOME (--help succeeds with 0 decoy hits; full CI fails closed on newline in HOME with 0 decoy hits)
sec10_cr_dir="$sec10_dir/cr-decoy"
sec10_cr_home="${sec10_cr_dir}"$'\r'"tail"
sec10_lf_dir="$sec10_dir/lf-decoy"
sec10_lf_home="${sec10_lf_dir}"$'\n'"tail"
write_decoy_tools "$sec10_cr_dir" "CR_SPLIT" cat python3 git gitleaks
write_decoy_tools "$sec10_cr_home/.local/bin" "CR_LOCAL" cat python3 git gitleaks
write_decoy_tools "$sec10_lf_dir" "LF_SPLIT" cat python3 git gitleaks
write_decoy_tools "$sec10_lf_home/.local/bin" "LF_LOCAL" cat python3 git gitleaks

for bad_home_spec in "CR|$sec10_cr_home" "LF|$sec10_lf_home"; do
  bh_tag="${bad_home_spec%%|*}"
  bh_val="${bad_home_spec#*|}"
  sec10_rc=0
  run_clean_env "$sec10_probe_cwd" \
    "HOME=$bh_val" \
    "PATH=$FX_BIN" \
    "LANG=C.UTF-8" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 0 )) || fail "10.5 ${bh_tag}-HOME --help failed (rc=$sec10_rc): $(cat -- "$sec10_err")"
  [[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 ${bh_tag}-HOME --help executed decoy: $(cat -- "$sec10_decoy_hits")"
  grep -Fq "Usage: scripts/ci-local.sh" "$sec10_out" || fail "10.5 ${bh_tag}-HOME --help missing usage"

  sec10_rc=0
  run_clean_env "$sec10_probe_cwd" \
    "HOME=$bh_val" \
    "PATH=$FX_BIN" \
    "LANG=C.UTF-8" \
    "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
    -- "$REAL_BASH" -- "$CI_LOCAL" \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 1 )) || fail "10.5 ${bh_tag}-HOME full CI expected rc=1, got $sec10_rc"
  [[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 ${bh_tag}-HOME full CI executed decoy: $(cat -- "$sec10_decoy_hits")"
  grep -Fq "refusing newline in HOME" "$sec10_err" \
    || fail "10.5 ${bh_tag}-HOME full CI unexpected stderr: $(cat -- "$sec10_err")"
done

# Symlink, '/.', '/./', and '/..' HOME rejection (with real on-disk .local/bin/cat decoys)
sec10_edge_home="$sec10_dir/edge-home"
write_decoy_tools "$sec10_edge_home/real/.local/bin" "EDGE_REAL" cat python3 git gitleaks
write_decoy_tools "$sec10_edge_home/real/sub/.local/bin" "EDGE_SUB" cat python3 git gitleaks
ln -s "$sec10_edge_home/real" "$sec10_edge_home/sym-home"

for edge_h in \
  "$sec10_edge_home/sym-home" \
  "$sec10_edge_home/real/." \
  "$sec10_edge_home/real/./sub" \
  "$sec10_edge_home/real/sub/.." \
  "$sec10_edge_home/real/sub/../sub"; do
  sec10_rc=0
  run_clean_env "$sec10_probe_cwd" \
    "HOME=$edge_h" \
    "PATH=$FX_BIN" \
    "LANG=C.UTF-8" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 0 )) || fail "10.5 edge HOME ($edge_h) --help failed (rc=$sec10_rc): $(cat -- "$sec10_err")"
  [[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 edge HOME ($edge_h) executed decoy: $(cat -- "$sec10_decoy_hits")"
  grep -Fq "Usage: scripts/ci-local.sh" "$sec10_out" || fail "10.5 edge HOME ($edge_h) missing usage"
done

# Symlink HOME full CI run fails closed with 0 decoy hits
sec10_rc=0
run_clean_env "$sec10_probe_cwd" \
  "HOME=$sec10_edge_home/sym-home" \
  "PATH=$FX_BIN" \
  "LANG=C.UTF-8" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL" \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
(( sec10_rc == 1 )) || fail "10.5 symlink HOME full CI expected rc=1, got $sec10_rc"
[[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 symlink HOME full CI executed decoy: $(cat -- "$sec10_decoy_hits")"
grep -Fq "refusing symlink HOME" "$sec10_err" \
  || fail "10.5 symlink HOME full CI unexpected stderr: $(cat -- "$sec10_err")"

# Decoy-first relative / empty / newline / CR / '/.' / '/..' PATH rejection (--help + full CI)
sec10_path_cwd="$sec10_dir/path-cwd"
sec10_nl_path_dir="$sec10_dir/nl-path-decoy"
sec10_cr_path_dir="$sec10_dir/cr-path-decoy"
write_decoy_tools "$sec10_path_cwd" "CWD" cat python3 git gitleaks cmake jq
write_decoy_tools "$sec10_path_cwd/rel-bin" "REL" cat python3 git gitleaks cmake jq
write_decoy_tools "$sec10_nl_path_dir" "NL_PATH_SPLIT" cat python3 git gitleaks cmake jq
write_decoy_tools "${sec10_nl_path_dir}"$'\n'"tail" "NL_PATH_RAW" cat python3 git gitleaks cmake jq
write_decoy_tools "$sec10_cr_path_dir" "CR_PATH_SPLIT" cat python3 git gitleaks cmake jq
write_decoy_tools "${sec10_cr_path_dir}"$'\r'"tail" "CR_PATH_RAW" cat python3 git gitleaks cmake jq

sec10_bad_path=":.:rel-bin:${sec10_nl_path_dir}"$'\n'"tail:${sec10_cr_path_dir}"$'\r'"tail:${sec10_edge_home}/real/.:${sec10_edge_home}/real/sub/..:${FX_BIN}:"
sec10_rc=0
run_clean_env "$sec10_path_cwd" \
  "HOME=$FX_HOME" \
  "PATH=$sec10_bad_path" \
  "LANG=C.UTF-8" \
  -- "$REAL_BASH" -- "$CI_LOCAL" --help \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
(( sec10_rc == 0 )) || fail "10.5 hostile PATH --help failed (rc=$sec10_rc): $(cat -- "$sec10_err")"
[[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 hostile PATH --help executed decoy: $(cat -- "$sec10_decoy_hits")"
grep -Fq "Usage: scripts/ci-local.sh" "$sec10_out" || fail "10.5 hostile PATH --help missing usage"

rm -f -- "$sec10_probe_ran"
sec10_rc=0
run_clean_env "$sec10_path_cwd" \
  "HOME=$FX_HOME" \
  "PATH=$sec10_bad_path" \
  "LANG=C.UTF-8" \
  "LC_ALL=C.UTF-8" \
  "TMPDIR=$FX_TMP" \
  "FLEET_CI_REPO_DIR=$FX_REPO" \
  "_SYNCHRO_CI_ACTIVE_REPO=$SEC10_ACTIVE_REPO" \
  -- "$REAL_BASH" -- "$CI_LOCAL" \
  > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
(( sec10_rc == 0 )) || fail "10.5 hostile PATH full CI failed (rc=$sec10_rc) out=$(cat -- "$sec10_out") err=$(cat -- "$sec10_err")"
[[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 hostile PATH full CI executed decoy: $(cat -- "$sec10_decoy_hits")"
[[ -f "$sec10_probe_ran" ]] || fail "10.5 hostile PATH child probe did not run"

# Empty-valid-PATH /usr/bin:/bin fallback: both nonexistent HOME AND valid HOME with empty .local/bin
sec10_empty_local_home="$sec10_dir/empty-local-home"
mkdir -p -m 700 -- "$sec10_empty_local_home/.local/bin"

for fb_case in \
  "nonexistent|$sec10_dir/does-not-exist-home|.:rel-bin" \
  "valid-home-rel|$sec10_empty_local_home|.:rel-bin" \
  "valid-home-empty|$sec10_empty_local_home|"; do
  IFS='|' read -r fb_tag fb_home fb_path <<< "$fb_case"
  sec10_rc=0
  run_clean_env "$sec10_path_cwd" \
    "HOME=$fb_home" \
    "PATH=$fb_path" \
    "LANG=C.UTF-8" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help \
    > "$sec10_out" 2> "$sec10_err" || sec10_rc=$?
  (( sec10_rc == 0 )) || fail "10.5 fallback ($fb_tag) --help failed (rc=$sec10_rc): $(cat -- "$sec10_err")"
  [[ ! -s "$sec10_decoy_hits" ]] || fail "10.5 fallback ($fb_tag) executed decoy: $(cat -- "$sec10_decoy_hits")"
  grep -Fq "Usage: scripts/ci-local.sh" "$sec10_out" || fail "10.5 fallback ($fb_tag) missing usage"
done

# Post-Group-10 scratch, /tmp/sc-r.*, and warm $ROOT/build hygiene verification
[[ -z "$(ls -A "$FX_TMP")" ]] || fail "Group 10 left leaked scratch entries in FX_TMP: $(ls -A "$FX_TMP")"
for cache_check in "$FX_HOME/.cache" "$sec10_colon_home/.cache"; do
  if [[ -d "$cache_check" && -n "$(ls -A "$cache_check")" ]]; then
    fail "Group 10 left leaked scratch entries in $cache_check: $(ls -A "$cache_check")"
  fi
done
find /tmp -maxdepth 1 -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$AFTER_SC_TMP"
if ! diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >/dev/null; then
  diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >&2 || true
  fail "Group 10 leaked /tmp/sc-r.* ISO_RUN_TMP"
fi
if (( HAD_ROOT_BUILD == 1 )); then
  ROOT_BUILD_STAT_AFTER="$(stat -c '%n %d:%i:%Y:%s' \
    "$ROOT/build/CMakeCache.txt" \
    "$ROOT/build/build.ninja" \
    "$ROOT/build/synchro" 2>/dev/null || true)"
  if [[ "$ROOT_BUILD_STAT_BEFORE" != "$ROOT_BUILD_STAT_AFTER" ]]; then
    fail "real $ROOT/build metadata changed during Group 10!"
  fi
else
  if [[ -e "$ROOT/build" ]]; then
    fail "real $ROOT/build was unexpectedly created during Group 10!"
  fi
fi
pass "pre-set BASH_FUNC_*, Bash 5.3 FD-preserving unset BASH_XTRACEFD, POSIXLY_CORRECT smuggling, child env/FD probes, and bootstrap_path() hardening"

# Timeout-guarded adversarial runners (setsid + killpg(SIGKILL) on timeout so FIFOs never hang).
run_adv() {
  local close_fds="$1" timeout_s="$2" cwd="$3" out_f="$4" err_f="$5"
  shift 5
  LAST_RC=0
  "$REAL_PYTHON3" -I -B - "$close_fds" "$timeout_s" "$cwd" "$out_f" "$err_f" "$@" <<'PY' || LAST_RC=$?
import os
import signal
import subprocess
import sys

close_spec, timeout_s, cwd, out_f, err_f = (
    sys.argv[1], float(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5],
)
rest = sys.argv[6:]
if "--" not in rest:
    sys.stderr.write("run_adv internal error: missing '--'\n")
    sys.exit(2)
sep = rest.index("--")
env = {}
for kv in rest[:sep]:
    k, v = kv.split("=", 1)
    env[k] = v
cmd = rest[sep + 1 :]

fds_to_close = []
if close_spec != "none":
    for tok in close_spec.split(","):
        if tok:
            fds_to_close.append(int(tok))


def _preexec():
    os.setsid()
    for fd in fds_to_close:
        try:
            os.close(fd)
        except OSError:
            pass


with open(out_f, "wb") as fout, open(err_f, "wb") as ferr:
    proc = subprocess.Popen(
        cmd,
        cwd=cwd,
        env=env,
        stdin=None if 0 in fds_to_close else subprocess.DEVNULL,
        stdout=fout,
        stderr=ferr,
        close_fds=True,
        preexec_fn=_preexec,
    )
    try:
        rc = proc.wait(timeout=timeout_s)
        sys.exit(128 - rc if rc < 0 else rc)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            pass
        ferr.write(f"\nRUN_ADV_TIMEOUT_AFTER_{timeout_s}S\n".encode("ascii"))
        sys.exit(124)
PY
}

run_hostile_adv() {
  local mode="$1" close_fds="$2" timeout_s="$3" cwd="$4" hijack_log="$5" out_f="$6" err_f="$7"
  shift 7
  rm -f -- "$hijack_log"
  LAST_RC=0
  "$REAL_PYTHON3" -I -B - \
    "$mode" "$close_fds" "$timeout_s" "$cwd" "$hijack_log" "$out_f" "$err_f" "$REAL_PRINTF" "$@" <<'PY' || LAST_RC=$?
import os
import signal
import subprocess
import sys

mode, close_spec, timeout_s, cwd, hijack_log, out_f, err_f, printf_bin = (
    sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4],
    sys.argv[5], sys.argv[6], sys.argv[7], sys.argv[8],
)
rest = sys.argv[9:]
if "--" not in rest:
    sys.stderr.write("run_hostile_adv internal error: missing '--'\n")
    sys.exit(2)
sep = rest.index("--")
extra_kvs = rest[:sep]
cmd = rest[sep + 1 :]


def sh_single_quote(s):
    return "'" + s.replace("'", "'\"'\"'") + "'"


def make_func_body(name):
    q_name = sh_single_quote(name)
    q_log = sh_single_quote(hijack_log)
    q_pf = sh_single_quote(printf_bin)
    return (
        f"() {{ {q_pf} 'HIJACK_%s\\n' {q_name} >> {q_log}; "
        f"{q_pf} 'HIJACK_%s\\n' {q_name} >&2; return 0; }}"
    )


env = {
    "LANG": "C.UTF-8",
    "LC_ALL": "C.UTF-8",
}

fds_to_close = []
if close_spec != "none":
    for tok in close_spec.split(","):
        if tok:
            fds_to_close.append(int(tok))

if mode in ("full", "full_closed_stdin"):
    shadow_names = [
        "set", "unset", "builtin", "command", "compgen", "read", "true", ":",
        "shopt", "export", "exec", "break", "printf", "exit", "wait", "env", "readlink",
        "dirname", "basename", "cd", "umask", "mkdir", "rm", "chmod", "sh",
        "bash", "git", "python3", "gitleaks", "cmake", "ninja", "c++", "ctest",
        "qmake6", "qmllint", "jq", "dbus-run-session", "find", "mktemp", "stat",
        "awk", "cat", "grep", "sort", "diff", "nproc",
        "-f", "--", "-e", "-v", "a:b", "a*b",
    ]
    for name in shadow_names:
        env[f"BASH_FUNC_{name}%%"] = make_func_body(name)
    if mode == "full_closed_stdin":
        env["SHELLOPTS"] = "errexit:allexport:noclobber:noglob:keyword"
        if 0 not in fds_to_close:
            fds_to_close.append(0)
    else:
        env["SHELLOPTS"] = "allexport:noclobber:noglob:keyword"
    env["BASHOPTS"] = "nocasematch:localvar_inherit:varredir_close:bash_source_fullpath"
    env["TMOUT"] = "1"
    env["IFS"] = "a:e:"
    env["GLOBIGNORE"] = "*"
    env["FUNCNEST"] = "2"
    env["EXECIGNORE"] = "*"
    env["BASH_COMPAT"] = "4.2"
    env["BASH_XTRACEFD"] = "2"
    env["PS4"] = "HOSTILE_PS4+"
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
    env["BASH_FUNC_my-cmd%%"] = make_func_body("my-cmd")
elif mode == "smuggle_empty":
    env["POSIXLY_CORRECT"] = ""
    env["BASH_FUNC_my-cmd%%"] = make_func_body("my-cmd")
else:
    sys.stderr.write(f"run_hostile_adv internal error: unknown mode {mode!r}\n")
    sys.exit(2)

for kv in extra_kvs:
    k, v = kv.split("=", 1)
    env[k] = v


def _preexec():
    os.setsid()
    for fd in fds_to_close:
        try:
            os.close(fd)
        except OSError:
            pass


with open(out_f, "wb") as fout, open(err_f, "wb") as ferr:
    proc = subprocess.Popen(
        cmd,
        cwd=cwd,
        env=env,
        stdin=None if 0 in fds_to_close else subprocess.DEVNULL,
        stdout=fout,
        stderr=ferr,
        close_fds=True,
        preexec_fn=_preexec,
    )
    try:
        rc = proc.wait(timeout=timeout_s)
        sys.exit(128 - rc if rc < 0 else rc)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            pass
        ferr.write(f"\nRUN_HOSTILE_ADV_TIMEOUT_AFTER_{timeout_s}S\n".encode("ascii"))
        sys.exit(124)
PY
}

# Broken-pipe stderr (EPIPE) helper with SIGPIPE=SIG_IGN, setsid + killpg(SIGKILL) timeout,
# and negative-rc -> 128-rc mapping so Bash >&2 || true stays alive while raw CPython
# sys.stderr.write exits 120.
run_adv_epipe() {
  local timeout_s="$1" cwd="$2" out_f="$3"
  shift 3
  LAST_RC=0
  "$REAL_PYTHON3" -I -B - "$timeout_s" "$cwd" "$out_f" "$@" <<'PY' || LAST_RC=$?
import os
import signal
import subprocess
import sys

timeout_s, cwd, out_f = float(sys.argv[1]), sys.argv[2], sys.argv[3]
rest = sys.argv[4:]
if "--" not in rest:
    sys.stderr.write("run_adv_epipe internal error: missing '--'\n")
    sys.exit(2)
sep = rest.index("--")
env = {}
for kv in rest[:sep]:
    k, v = kv.split("=", 1)
    env[k] = v
cmd = rest[sep + 1 :]


def _preexec():
    os.setsid()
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
            preexec_fn=_preexec,
        )
        os.close(w_fd)
        w_fd = -1
        try:
            rc = proc.wait(timeout=timeout_s)
            sys.exit(128 - rc if rc < 0 else rc)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                pass
            sys.exit(124)
finally:
    if w_fd >= 0:
        os.close(w_fd)
PY
}

make_decoy_dir() {
  local dir="$1" hits_file="$2" tag="$3"
  shift 3
  mkdir -p -m 700 -- "$dir"
  local t
  for t in "$@"; do
    cat > "$dir/$t" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} '%s:%s\n' "${tag}" "${t}" >> "${hits_file}"
exit 98
EOF
    chmod 0755 "$dir/$t"
  done
}

make_bin_without() {
  local src="$1" dst="$2" drop="$3"
  mkdir -p -m 700 -- "$dst"
  cp -a -- "$src"/. "$dst/"
  rm -f -- "$dst/$drop"
}

assert_synchro_scratch_clean() {
  local label="$1" tmp_dir="${2:-}" home_dir="${3:-}"
  if [[ -n "$tmp_dir" ]]; then
    [[ -d "$tmp_dir" && -z "$(ls -A -- "$tmp_dir")" ]] \
      || fail "$label: leaked scratch in tmp_dir=$tmp_dir: $(ls -A -- "$tmp_dir" 2>&1)"
  fi
  if [[ -n "$home_dir" && -d "$home_dir/.cache" ]]; then
    [[ -z "$(ls -A -- "$home_dir/.cache")" ]] \
      || fail "$label: leaked entries in $home_dir/.cache: $(ls -A -- "$home_dir/.cache" 2>&1)"
  fi
}

assert_sc_tmp_and_build_clean() {
  local label="$1"
  find /tmp -maxdepth 1 -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$AFTER_SC_TMP"
  if ! diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >/dev/null; then
    diff -u "$BEFORE_SC_TMP" "$AFTER_SC_TMP" >&2 || true
    fail "$label: leaked /tmp/sc-r.* ISO_RUN_TMP"
  fi
  if (( HAD_ROOT_BUILD == 1 )); then
    ROOT_BUILD_STAT_AFTER="$(stat -c '%n %d:%i:%Y:%s' \
      "$ROOT/build/CMakeCache.txt" \
      "$ROOT/build/build.ninja" \
      "$ROOT/build/synchro" 2>/dev/null || true)"
    if [[ "$ROOT_BUILD_STAT_BEFORE" != "$ROOT_BUILD_STAT_AFTER" ]]; then
      fail "$label: real $ROOT/build metadata changed!"
    fi
  else
    if [[ -e "$ROOT/build" ]]; then
      fail "$label: real $ROOT/build was unexpectedly created!"
    fi
  fi
}

# 11. Structural invariants, pre-FD-save varredir_close & bash_source_fullpath hardening,
#     EXECIGNORE scrub, and destructive 2>&- / 1>&- paired with BASH_XTRACEFD=1|2
group_11() {
  make_fixture_case "sec11-fd-shopt" 1 1 1

  local out_f="$FX_DIR/g11.out"
  local err_f="$FX_DIR/g11.err"
  local hlog="$FX_DIR/g11.hijack"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 11.0 Structural invariant check on scripts/ci-local.sh (fleet-ci 29c78c9 parity)
  "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY' || fail "11.0 structural invariant check failed"
import re
import sys

path = sys.argv[1]
txt = open(path, encoding="utf-8").read()

m_unset = re.search(r"^unset -f -- ([^\n]+)$", txt, re.M)
if not m_unset:
    sys.stderr.write("11.0 missing pre-set unset -f line\n")
    sys.exit(1)
unset_tokens = m_unset.group(1).split()
for tok in (":", "exec", "break", "unset", "builtin", "shopt", "set", "export", "compgen", "read", "true", "command"):
    if tok not in unset_tokens:
        sys.stderr.write(f"11.0 unset -f missing {tok!r}\n")
        sys.exit(1)

m_set = re.search(r"^set \+o posix [^\n]+$", txt, re.M)
if not m_set:
    sys.stderr.write("11.0 missing pre-set set +o posix line\n")
    sys.exit(1)
for flag in ("+o errexit", "+o nounset", "+o pipefail"):
    if flag not in m_set.group(0):
        sys.stderr.write(f"11.0 pre-set set line missing {flag}\n")
        sys.exit(1)

m_pre_unset_v = re.search(r"^builtin unset -v -- POSIXLY_CORRECT[^\n]+$", txt, re.M)
if not m_pre_unset_v:
    sys.stderr.write("11.0 missing pre-set builtin unset -v -- POSIXLY_CORRECT line\n")
    sys.exit(1)
pre_unset_vars = m_pre_unset_v.group(0).split()
for var in (
    "GLOBIGNORE", "FUNCNEST", "EXECIGNORE",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
):
    if var not in pre_unset_vars:
        sys.stderr.write(f"11.0 pre-set unset -v missing {var}\n")
        sys.exit(1)

shopt_idx = txt.find("builtin shopt -u ")
fd2_idx = txt.find("_fleet_ci_fd2_closed=0")
xtrace_idx = txt.find('if [[ -n "${BASH_XTRACEFD+x}" ]]')
if shopt_idx < 0 or fd2_idx < 0 or xtrace_idx < 0 or not (shopt_idx < fd2_idx < xtrace_idx):
    sys.stderr.write("11.0 shopt -u -> _fleet_ci_fd2_closed -> BASH_XTRACEFD ordering broken\n")
    sys.exit(1)
shopt_line = txt[shopt_idx : txt.find("\n", shopt_idx)]
for opt in (
    "cdable_vars", "assoc_expand_once", "array_expand_once",
    "varredir_close", "bash_source_fullpath",
    "compat31", "compat32", "compat40", "compat41", "compat42", "compat43", "compat44",
):
    if opt not in shopt_line:
        sys.stderr.write(f"11.0 pre-FD-save shopt -u missing {opt}\n")
        sys.exit(1)

fdinfo_slice = txt[fd2_idx:xtrace_idx]
if "/proc/self/fdinfo/2" not in fdinfo_slice or "builtin break" not in fdinfo_slice:
    sys.stderr.write("11.0 missing /proc/self/fdinfo/2 O_RDONLY check with builtin break\n")
    sys.exit(1)
if re.search(r"(?<!builtin )(?<![A-Za-z0-9_])break\b", fdinfo_slice):
    sys.stderr.write("11.0 found bare break inside /proc/self/fdinfo/2 block\n")
    sys.exit(1)
xtrace_slice = txt[xtrace_idx : txt.find("\nfi\n", xtrace_idx)]
if "(( _fleet_ci_fd2_closed == 0 ))" not in xtrace_slice:
    sys.stderr.write("11.0 BASH_XTRACEFD FD-2 save must be gated on (( _fleet_ci_fd2_closed == 0 ))\n")
    sys.exit(1)

compgen_idx = txt.find("builtin compgen -A function")
exp_ifs_idx = txt.find("builtin export -n -- IFS 2>/dev/null || builtin true")
reset_ifs_idx = txt.find("IFS=$' \\t\\n'")
env_read_idx = txt.find("while IFS= builtin read -r -d '' _fleet_ci_env || [[ -n \"$_fleet_ci_env\" ]]; do")
env_done_idx = txt.find('done < <("$_fleet_ci_env_bin" -0)')
if min(compgen_idx, exp_ifs_idx, reset_ifs_idx, env_read_idx, env_done_idx) < 0:
    sys.stderr.write("11.0 missing compgen, export -n IFS, IFS reset, or hardened env -0 loop\n")
    sys.exit(1)
if not (compgen_idx < exp_ifs_idx < reset_ifs_idx < env_read_idx):
    sys.stderr.write("11.0 export -n IFS must precede IFS reset after compgen\n")
    sys.exit(1)
if 'builtin wait "$!"' not in txt[compgen_idx : compgen_idx + 250]:
    sys.stderr.write("11.0 missing builtin wait after compgen -A function\n")
    sys.exit(1)
env_wait_line = txt[env_done_idx : env_done_idx + 120].splitlines()
if len(env_wait_line) < 2 or env_wait_line[1].strip() != 'builtin wait "$!"':
    sys.stderr.write(f"11.0 env -0 wait must be fail-closed `builtin wait \"$!\"`, got: {env_wait_line[:3]!r}\n")
    sys.exit(1)
for snippet in ('[[ -f /usr/bin/env && -x /usr/bin/env ]]', '[[ -f /bin/env && -x /bin/env ]]', 'builtin type -P -- env'):
    if snippet not in txt[:env_done_idx]:
        sys.stderr.write(f"11.0 missing hardened env check snippet: {snippet}\n")
        sys.exit(1)

# Zero post-startup process substitutions
post_startup = txt[env_done_idx + 40 :]
if re.search(r"[<>]\s*[<>]\(", post_startup):
    sys.stderr.write("11.0 unexpected post-startup process substitution\n")
    sys.exit(1)

# Post-startup internal-var scrub includes _mk_* and _py_rc
m_post_unset = re.search(r"builtin unset -v -- CDPATH.*?\n\n", txt, re.S)
if not m_post_unset:
    sys.stderr.write("11.0 missing post-startup CDPATH unset block\n")
    sys.exit(1)
for var in (
    "_mk_dir", "_mk_rc", "_mk_canon", "_py_rc",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    "SCRIPT_FILE", "INVOKED_FILE", "CANON_HOME", "REPO_DIR",
):
    if var not in m_post_unset.group(0).split():
        sys.stderr.write(f"11.0 post-startup unset -v missing {var}\n")
        sys.exit(1)

# Direct-child _mk_dir validation at all 3 mktemp -d sites (never direct assignment)
mk_calls = re.findall(r'^[^\n#]*"\$MKTEMP_BIN" -d[^\n]*$', txt, re.M)
if len(mk_calls) != 3:
    sys.stderr.write(f"11.0 expected exactly 3 mktemp -d calls, found {len(mk_calls)}\n")
    sys.exit(1)
for line in mk_calls:
    if not line.lstrip().startswith('_mk_dir="'):
        sys.stderr.write(f"11.0 mktemp -d must assign to _mk_dir first: {line}\n")
        sys.exit(1)
direct_child_checks = re.findall(r'"\$\{_mk_dir#"\$[^"]*/"\}" == \*/\*', txt)
if len(direct_child_checks) != 3:
    sys.stderr.write(f"11.0 expected 3 direct-child _mk_dir checks, found {len(direct_child_checks)}\n")
    sys.exit(1)

# Pure-Bash git ls-files -z in check_no_gitleaks_overrides (no Python subprocess)
m_ov = re.search(r"^check_no_gitleaks_overrides\(\) \{.*?^\}", txt, re.M | re.S)
if not m_ov:
    sys.stderr.write("11.0 missing check_no_gitleaks_overrides()\n")
    sys.exit(1)
if "PYTHON_BIN" in m_ov.group(0) or "subprocess" in m_ov.group(0):
    sys.stderr.write("11.0 check_no_gitleaks_overrides must use pure-Bash git ls-files -z\n")
    sys.exit(1)
if 'tracked-files.nul' not in m_ov.group(0):
    sys.stderr.write("11.0 check_no_gitleaks_overrides missing tracked-files.nul\n")
    sys.exit(1)

# Copied integer regex guards (both git and non-git branches)
copied_guards = re.findall(r'\[\[ "\$copied" =~ \^\[0-9\]\+\$ \]\]', txt)
if len(copied_guards) != 2:
    sys.stderr.write(f"11.0 expected 2 copied integer regex guards, found {len(copied_guards)}\n")
    sys.exit(1)

# Zero raw sys.stderr / file=sys.stderr / string SystemExit in inline Python; all 6 blocks use os.write(2,
py_blocks = re.findall(r"<<'([A-Z]+)'[^\n]*\n(.*?)\n\1\b", txt, re.S)
py_code_blocks = [(tag, body) for tag, body in py_blocks if tag != "USAGE"]
if len(py_code_blocks) != 6:
    sys.stderr.write(f"11.0 expected 6 inline Python blocks, found {len(py_code_blocks)}: {[t for t, _ in py_code_blocks]}\n")
    sys.exit(1)
for tag, body in py_code_blocks:
    if "os.write(2," not in body:
        sys.stderr.write(f"11.0 Python block {tag} missing direct os.write(2, ...)\n")
        sys.exit(1)
    if "sys.stderr" in body or re.search(r"SystemExit\s*\(\s*f?['\"]", body):
        sys.stderr.write(f"11.0 Python block {tag} still uses sys.stderr or string SystemExit\n")
        sys.exit(1)

# Every diagnostic >&2 write guarded with || true / || builtin true
for lineno, line in enumerate(txt.splitlines(), 1):
    s = line.strip()
    if not s or s.startswith("#") or ">&2" not in s:
        continue
    if "9>&2" in s or "{_fleet_ci_fd2}>&2" in s or 'exec 2>&"$_fleet_ci_fd2"' in s:
        continue
    if "|| true" not in s and "|| builtin true" not in s:
        sys.stderr.write(f"11.0 unguarded >&2 diagnostic at line {lineno}: {s}\n")
        sys.exit(1)

cl_idx = txt.find("cleanup() {")
os_idx = txt.find("on_signal() {")
if cl_idx < 0 or os_idx < 0:
    sys.stderr.write("11.0 missing cleanup() or on_signal()\n")
    sys.exit(1)
cl_body = txt[cl_idx : cl_idx + 350]
rc_idx = cl_body.find("local rc=$?")
t_idx = cl_body.find("trap '' INT TERM HUP")
se_idx = cl_body.find("set +e")
d_idx = cl_body.find("CLEANUP_DONE=1")
if min(rc_idx, t_idx, se_idx, d_idx) < 0 or not (rc_idx < t_idx < d_idx and se_idx < d_idx):
    sys.stderr.write("11.0 cleanup() must run local rc=$?, trap '' INT TERM HUP, set +e strictly before CLEANUP_DONE=1\n")
    sys.exit(1)
os_body = txt[os_idx : os_idx + 200]
if "trap '' INT TERM HUP" not in os_body or "trap - INT TERM HUP" in os_body:
    sys.stderr.write("11.0 on_signal() must use trap '' INT TERM HUP (never trap -)\n")
    sys.exit(1)
PY

  # Child probe confirming hostile shopts are OFF, EXECIGNORE is unset, and zero extra FDs leak
  cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
for opt_name in cdable_vars assoc_expand_once array_expand_once varredir_close bash_source_fullpath; do
  if shopt -q "\$opt_name"; then
    echo "G11_SHOPT_LEAK:\$opt_name" >&2
    exit 1
  fi
done
if [[ -n "\${EXECIGNORE+x}" ]]; then
  echo "G11_EXECIGNORE_LEAK:\$EXECIGNORE" >&2
  exit 1
fi
"${REAL_PYTHON3}" -I -B -c '
import fcntl, sys
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.stderr.write(f"G11_FD_LEAK:{fd}\n")
        sys.exit(1)
    except OSError:
        pass
'
echo "SYNCHRO_G11_CHILD_OK"
EOF
  chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
  git_clean "$FX_REPO" add -- scripts/test-ci-local.sh
  git_clean "$FX_REPO" commit -q -m "Add Group 11 child probe"

  # 11.1 Positive controls: inherited EXECIGNORE=* hides env when active; Bash >= 5.3 varredir_close & BASH_XTRACEFD
  run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "EXECIGNORE=*" \
    -- "$REAL_BASH" -c '[[ "${EXECIGNORE:-}" == "*" ]] || exit 0; EXECIGNORE="$EXECIGNORE"; type -P env'
  (( LAST_RC != 0 )) || fail "11.1 positive control expected inherited EXECIGNORE=* to hide env in unhardened Bash"

  if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
    run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
      "PATH=/usr/bin:/bin" \
      "BASHOPTS=varredir_close:bash_source_fullpath" \
      -- "$REAL_BASH" -c 'shopt -q varredir_close && echo "VR_ON"; shopt -q bash_source_fullpath && echo "BSF_ON"'
    (( LAST_RC == 0 )) || fail "11.1 positive control shopt probe failed (rc=$LAST_RC)"
    grep -Fq "VR_ON" "$out_f" || fail "11.1 expected varredir_close ON in unhardened Bash 5.3"
    grep -Fq "BSF_ON" "$out_f" || fail "11.1 expected bash_source_fullpath ON in unhardened Bash 5.3"

    run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" \
      "PATH=/usr/bin:/bin" "BASH_XTRACEFD=1" \
      -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "LOST_STDOUT"'
    (( LAST_RC != 0 )) || fail "11.1 expected bare unset BASH_XTRACEFD=1 with 2>&- to fail on Bash ${BASH_VERSION}"
    [[ ! -s "$out_f" ]] || fail "11.1 expected empty stdout after bare unset BASH_XTRACEFD=1 with 2>&-"

    run_adv 1 10 "$FX_DIR" "$out_f" "$err_f" \
      "PATH=/usr/bin:/bin" "BASH_XTRACEFD=2" \
      -- "$REAL_BASH" -c 'builtin unset -v -- BASH_XTRACEFD; echo "LOST_STDERR" >&2'
    (( LAST_RC != 0 )) || fail "11.1 expected bare unset BASH_XTRACEFD=2 with 1>&- to fail on Bash ${BASH_VERSION}"
    [[ ! -s "$err_f" ]] || fail "11.1 expected empty stderr after bare unset BASH_XTRACEFD=2 with 1>&-"
  fi

  # 11.2 Full clean pass under varredir_close + bash_source_fullpath + EXECIGNORE=* + hostile shadows + BASH_XTRACEFD=2|1
  local case_spec="" h_mode="" xfd=""
  for case_spec in "full_closed_stdin|2" "full|1"; do
    IFS='|' read -r h_mode xfd <<< "$case_spec"
    run_hostile_adv "$h_mode" none 30 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 0 )) || fail "11.2($h_mode,xfd=$xfd) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
    [[ ! -s "$hlog" ]] || fail "11.2($h_mode,xfd=$xfd) hijack executed: $(cat -- "$hlog")"
    grep -Fq "SYNCHRO_G11_CHILD_OK" "$out_f" || fail "11.2($h_mode,xfd=$xfd) missing SYNCHRO_G11_CHILD_OK"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "11.2($h_mode,xfd=$xfd) missing ALL STAGES PASSED"
    grep -Fq "no leaks found" "$err_f" || fail "11.2($h_mode,xfd=$xfd) missing gitleaks stderr"
  done

  # 11.3 Closed stderr (2>&-) + BASH_XTRACEFD=1|2 + varredir_close + bash_source_fullpath + errexit
  #      Verify FD 2 is truly closed (EBADF via F_GETFD and failed /proc/self/fd/2 readlink,
  #      neither Bash 5.3 O_RDONLY script FD nor leaked procsub pipe:) and zero FDs 3..1023 leak.
  local cat_probe_bin="$FX_DIR/cat-fd2-bin"
  local py_probe_bin="$FX_DIR/py-fd2-bin"
  mkdir -p -m 700 -- "$cat_probe_bin" "$py_probe_bin"

  cat > "$cat_probe_bin/cat" <<EOF
#!${REAL_PYTHON3}
import errno
import fcntl
import os
import sys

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
  chmod 0755 "$cat_probe_bin/cat"

  cat > "$py_probe_bin/python3" <<EOF
#!${REAL_PYTHON3}
import errno
import fcntl
import os
import sys

try:
    os.write(2, b"x")
    sys.exit(92)
except OSError as exc:
    if exc.errno != errno.EBADF:
        sys.exit(95)
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(93)
    except OSError:
        pass
with open("${FX_DIR}/py-fd2.ran", "wb"):
    pass
os.execv("${REAL_PYTHON3}", ["${REAL_PYTHON3}"] + sys.argv[1:])
EOF
  chmod 0755 "$py_probe_bin/python3"

  cat > "$py_probe_bin/cmake" <<EOF
#!${REAL_PYTHON3}
import errno
import fcntl
import os
import sys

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
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(93)
    except OSError:
        pass
with open("${FX_DIR}/cmake-fd2.ran", "wb"):
    pass
sys.exit(0)
EOF
  chmod 0755 "$py_probe_bin/cmake"

  for xfd in 1 2; do
    rm -f -- "$FX_DIR/cat-fd2.ran"
    run_adv 2 15 "$FX_DIR" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$cat_probe_bin:$FX_BIN" \
      "LANG=C.UTF-8" \
      "SHELLOPTS=errexit:allexport:noclobber:noglob" \
      "BASHOPTS=varredir_close:bash_source_fullpath" \
      "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --help
    (( LAST_RC == 0 )) || fail "11.3 --help (2>&-, xfd=$xfd) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
    [[ -f "$FX_DIR/cat-fd2.ran" ]] || fail "11.3 --help (2>&-, xfd=$xfd) cat FD-2 probe did not run"
    grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "11.3 --help (2>&-, xfd=$xfd) missing Usage on stdout"

    rm -f -- "$FX_DIR/py-fd2.ran" "$FX_DIR/cmake-fd2.ran"
    run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$py_probe_bin:$FX_BIN" \
      "TMPDIR=$FX_TMP" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      "SHELLOPTS=errexit:allexport:noclobber:noglob" \
      "BASHOPTS=varredir_close:bash_source_fullpath" \
      "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 0 )) || fail "11.3 full run (2>&-, xfd=$xfd) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
    [[ -f "$FX_DIR/py-fd2.ran" ]] || fail "11.3 full run (2>&-, xfd=$xfd) python3 FD-2 probe did not run"
    [[ -f "$FX_DIR/cmake-fd2.ran" ]] || fail "11.3 full run (2>&-, xfd=$xfd) direct cmake true-EBADF probe did not run"
    grep -Fq "SYNCHRO_G11_CHILD_OK" "$out_f" || fail "11.3 full run (2>&-, xfd=$xfd) missing SYNCHRO_G11_CHILD_OK on stdout"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "11.3 full run (2>&-, xfd=$xfd) missing ALL STAGES PASSED on stdout"
  done

  # 11.4 Closed stdout (1>&-) + BASH_XTRACEFD=2|1 + varredir_close + bash_source_fullpath + errexit
  for xfd in 2 1; do
    run_adv 1 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$FX_BIN" \
      "TMPDIR=$FX_TMP" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      "SHELLOPTS=errexit:allexport:noclobber:noglob" \
      "BASHOPTS=varredir_close:bash_source_fullpath" \
      "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
    (( LAST_RC == 1 )) || fail "11.4 --strict --skip-gitleaks (1>&-, xfd=$xfd) expected rc=1, got $LAST_RC"
    grep -Fq "ERROR [ci-local]: Refusing --skip-gitleaks" "$err_f" \
      || fail "11.4 --strict --skip-gitleaks (1>&-, xfd=$xfd) lost stderr diagnostic: $(cat -- "$err_f")"
    if grep -Eiq 'bad file descriptor|ambiguous redirect' "$err_f"; then
      fail "11.4 --strict --skip-gitleaks (1>&-, xfd=$xfd) emitted FD noise: $(cat -- "$err_f")"
    fi
    if [[ "$xfd" == "2" ]] && grep -Eiq 'invalid.*file descriptor' "$err_f"; then
      fail "11.4 --strict --skip-gitleaks (1>&-, xfd=2) emitted invalid FD noise: $(cat -- "$err_f")"
    fi

    run_adv 1 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$FX_BIN" \
      "TMPDIR=$FX_TMP" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      "SHELLOPTS=errexit:allexport:noclobber:noglob" \
      "BASHOPTS=varredir_close:bash_source_fullpath" \
      "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
    (( LAST_RC == 2 )) || fail "11.4 --bogus-flag (1>&-, xfd=$xfd) expected rc=2, got $LAST_RC"
    grep -Fq "ERROR [ci-local]: Unknown option: --bogus-flag" "$err_f" \
      || fail "11.4 --bogus-flag (1>&-, xfd=$xfd) lost stderr diagnostic: $(cat -- "$err_f")"
    if grep -Eiq 'bad file descriptor|ambiguous redirect' "$err_f"; then
      fail "11.4 --bogus-flag (1>&-, xfd=$xfd) emitted FD noise: $(cat -- "$err_f")"
    fi
    if [[ "$xfd" == "2" ]] && grep -Eiq 'invalid.*file descriptor' "$err_f"; then
      fail "11.4 --bogus-flag (1>&-, xfd=2) emitted invalid FD noise: $(cat -- "$err_f")"
    fi
  done

  assert_synchro_scratch_clean "Group 11" "$FX_TMP" "$FX_HOME"
  pass "structural invariants, pre-FD-save varredir_close & bash_source_fullpath, EXECIGNORE scrub, and 2>&- / 1>&- + BASH_XTRACEFD=1|2"
}
group_11

# 12. '//'-collapse caller & home_deferred_shims ordering, hostile/unset/trailing-slash HOME +
#     colon-HOME ISO_RUN/ISO_BIN relocation probe + lstat('/sym/.') + bash_source_fullpath $0 guard + PATH fallback
group_12() {
  make_fixture_case "sec12-path-home" 1 1 1

  local out_f="$FX_DIR/g12.out"
  local err_f="$FX_DIR/g12.err"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # Child probe verifying deferred shims appear strictly AFTER FX_BIN in PATH
  cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
if [[ -n "\${SYNCHRO_G12_ASSERT_DEFERRED:-}" ]]; then
  "${REAL_PYTHON3}" -I -B - "${FX_BIN}" "\$SYNCHRO_G12_ASSERT_DEFERRED" <<'PY'
import os, sys

fx_bin, expected_raw = sys.argv[1], sys.argv[2]
parts = [p for p in os.environ.get("PATH", "").split(":") if p]
if fx_bin not in parts:
    sys.stderr.write(f"G12_MISSING_FX_BIN:{fx_bin} in {parts}\n")
    sys.exit(1)
fx_idx = parts.index(fx_bin)
for shim in expected_raw.split(":"):
    if not shim:
        continue
    if shim not in parts:
        sys.stderr.write(f"G12_MISSING_DEFERRED_SHIM:{shim} in {parts}\n")
        sys.exit(1)
    if parts.index(shim) <= fx_idx:
        sys.stderr.write(f"G12_SHIM_NOT_DEFERRED:{shim} idx={parts.index(shim)} <= fx_bin idx={fx_idx}\n")
        sys.exit(1)
PY
fi
echo "SYNCHRO_G12_CHILD_OK"
EOF
  chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
  git_clean "$FX_REPO" add -- scripts/test-ci-local.sh
  git_clean "$FX_REPO" commit -q -m "Add Group 12 PATH deferral probe"

  local shim_hits="$FX_DIR/shim.hits"
  local fake_mise="$FX_DIR/fake/mise/shims"
  local fake_dotasdf="$FX_DIR/fake/.asdf/shims"
  local fake_asdf="$FX_DIR/fake/asdf/shims"
  local fake_vp="$FX_DIR/fake/.vite-plus/bin"
  make_decoy_dir "$fake_mise" "$shim_hits" "CALLER_MISE" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  make_decoy_dir "$fake_dotasdf" "$shim_hits" "CALLER_DOTASDF" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  make_decoy_dir "$fake_asdf" "$shim_hits" "CALLER_ASDF" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  make_decoy_dir "$fake_vp" "$shim_hits" "CALLER_VP" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find

  # 12.1 Caller PATH duplicate-slash shims placed BEFORE FX_BIN
  rm -f -- "$shim_hits"
  local caller_shim_prefix="$FX_DIR/fake/mise//shims///:$FX_DIR/fake/.asdf//shims///:$FX_DIR/fake/asdf//shims:$FX_DIR/fake/.vite-plus//bin//"
  local caller_shim_expect="$fake_mise:$fake_dotasdf:$fake_asdf:$fake_vp"
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" \
    "PATH=${caller_shim_prefix}:${FX_BIN}" \
    "TMPDIR=$FX_TMP" \
    "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    "SYNCHRO_G12_ASSERT_DEFERRED=$caller_shim_expect" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "12.1 caller mise//shims deferral failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ ! -s "$shim_hits" ]] || fail "12.1 caller shim decoy executed: $(cat -- "$shim_hits")"
  grep -Fq "SYNCHRO_G12_CHILD_OK" "$out_f" || fail "12.1 missing child probe"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "12.1 missing ALL STAGES PASSED"

  # 12.2 home_deferred_shims: valid HOME with decoys in .vite-plus/bin, .local/share/mise/shims, .asdf/shims
  local shim_home="$FX_DIR/shim-home"
  mkdir -p -m 700 -- "$shim_home/tmp"
  make_decoy_dir "$shim_home/.vite-plus/bin" "$shim_hits" "HOME_VP" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  make_decoy_dir "$shim_home/.local/share/mise/shims" "$shim_hits" "HOME_MISE" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  make_decoy_dir "$shim_home/.asdf/shims" "$shim_hits" "HOME_ASDF" python3 git gitleaks cmake ninja ctest jq qmake6 qmllint find
  local home_shim_expect="$shim_home/.vite-plus/bin:$shim_home/.local/share/mise/shims:$shim_home/.asdf/shims"
  rm -f -- "$shim_hits"
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$shim_home" \
    "PATH=$FX_BIN" \
    "TMPDIR=$shim_home/tmp" \
    "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    "SYNCHRO_G12_ASSERT_DEFERRED=$home_shim_expect" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "12.2 home_deferred_shims failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ ! -s "$shim_hits" ]] || fail "12.2 home_deferred_shims decoy executed: $(cat -- "$shim_hits")"
  grep -Fq "SYNCHRO_G12_CHILD_OK" "$out_f" || fail "12.2 missing child probe"
  assert_synchro_scratch_clean "12.2 shim_home" "$shim_home/tmp" "$shim_home"

  # 12.3 Shim-only PATH fails closed at resolve_python3
  local no_py_bin="$FX_DIR/no-py-bin"
  make_bin_without "$FX_BIN" "$no_py_bin" python3
  local shim_only_path=""
  for shim_only_path in "$FX_DIR/fake/mise//shims" "$FX_DIR/fake/mise//shims:$no_py_bin"; do
    rm -f -- "$shim_hits"
    run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$shim_only_path" \
      "TMPDIR=$FX_TMP" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "12.3 shim-only ($shim_only_path) expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
    [[ ! -s "$shim_hits" ]] || fail "12.3 shim-only hit decoy: $(cat -- "$shim_hits")"
    grep -Fq "Required non-shim tool not found on PATH: python3" "$err_f" \
      || fail "12.3 shim-only unexpected stderr: $(cat -- "$err_f")"
  done

  # 12.4 Hostile/unset/trailing-slash HOME + colon-HOME Stage 4/5 ISO_RUN/ISO_BIN relocation probe
  #      + lstat('/sym/.') closure + bash_source_fullpath $0 guard + relative ./scripts/ci-local.sh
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
  make_decoy_dir "$bad_home_dir/.local/bin" "$home_hits" "BAD_HOME" python3 git gitleaks cmake ctest jq cat
  make_decoy_dir "$bad_colon_dir" "$home_hits" "BAD_COLON_DIRECT" python3 git gitleaks cmake ctest jq cat
  make_decoy_dir "$bad_colon_home/.local/bin" "$home_hits" "BAD_COLON_LOCAL" python3 git gitleaks cmake ctest jq cat
  rm -f -- "$home_hits"

  # Unset HOME --help exits 0
  run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=$FX_BIN" "LANG=C.UTF-8" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "12.4 unset HOME --help failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "12.4 unset HOME --help missing Usage"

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
      "HOME=$bad_home" "PATH=$FX_BIN" "LANG=C.UTF-8" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --help
    (( LAST_RC == 0 )) || fail "12.4 hostile HOME --help failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "12.4 hostile HOME --help missing Usage"
    [[ ! -s "$home_hits" ]] || fail "12.4 hostile HOME --help executed decoy: $(cat -- "$home_hits")"
  done

  # Valid trailing-slash HOME/ and HOME/// with TMPDIR UNSET pass cleanly
  local valid_home="$FX_DIR/valid-slash-home"
  mkdir -p -m 700 -- "$valid_home"
  local vhome_arg=""
  for vhome_arg in "${valid_home}/" "${valid_home}///"; do
    run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$vhome_arg" \
      "PATH=$FX_BIN" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 0 )) || fail "12.4 trailing-slash HOME ($vhome_arg) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    grep -Fq "tmpdir=${valid_home}/.cache/synchro-ci." "$out_f" \
      || fail "12.4 trailing-slash HOME ($vhome_arg) unexpected tmpdir banner: $(cat -- "$out_f")"
    assert_synchro_scratch_clean "12.4 $vhome_arg" "" "$valid_home"
  done

  # Non-vacuous colon-HOME Stage 4/5 ISO_RUN/ISO_BIN relocation probe (asserts /tmp/sc-r.* used & cleaned)
  local colon_probe_bin="$FX_DIR/colon-dbus-bin"
  local colon_probe_ran="$FX_DIR/colon-dbus.ran"
  make_bin_without "$FX_BIN" "$colon_probe_bin" dbus-run-session
  cat > "$colon_probe_bin/dbus-run-session" <<EOF
#!${REAL_BASH}
set -euo pipefail
if [[ "\${XDG_RUNTIME_DIR:-}" != /tmp/sc-r.*/r || "\${XDG_RUNTIME_DIR:-}" == *:* ]]; then
  echo "G12_BAD_COLON_ISO_RUN:\${XDG_RUNTIME_DIR:-<unset>}" >&2
  exit 1
fi
if [[ ! "\${PATH:-}" =~ ^/tmp/sc-r\.[^/:]+/bin:/usr/bin:/bin$ ]]; then
  echo "G12_BAD_COLON_ISO_BIN_PATH:\${PATH:-<unset>}" >&2
  exit 1
fi
: > "${colon_probe_ran}"
while (( \$# > 0 )); do
  if [[ "\$1" == "--" ]]; then
    shift
    break
  fi
  shift
done
exec "\$@"
EOF
  chmod 0755 "$colon_probe_bin/dbus-run-session"
  rm -f -- "$colon_probe_ran"

  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$bad_colon_home" \
    "PATH=$colon_probe_bin" \
    "TMPDIR=$bad_colon_home/tmp" \
    "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "12.4 real colon-HOME failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ -f "$colon_probe_ran" ]] || fail "12.4 colon-HOME dbus-run-session relocation probe did not run"
  [[ ! -s "$home_hits" ]] || fail "12.4 real colon-HOME executed decoy: $(cat -- "$home_hits")"
  assert_synchro_scratch_clean "12.4 real colon-HOME" "$bad_colon_home/tmp" "$bad_colon_home"
  assert_sc_tmp_and_build_clean "12.4 real colon-HOME"

  # Invalid HOME variants on non-help runs ALL fail closed (including unset HOME & lstat('/sym/.'))
  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 1 )) || fail "12.4 unset HOME full run expected rc=1, got $LAST_RC"
  grep -Fq "HOME is empty" "$err_f" || fail "12.4 unset HOME unexpected stderr: $(cat -- "$err_f")"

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
    "${bad_home_dir}"$'\r'"|$FX_DIR" \
    "${bad_home_dir}"$'\n'"|$FX_DIR"; do
    bad_home="${h_spec%%|*}"
    run_cwd="${h_spec#*|}"
    run_adv none 15 "$run_cwd" "$out_f" "$err_f" \
      "HOME=$bad_home" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "12.4 invalid HOME ($bad_home) expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
    [[ ! -s "$home_hits" ]] || fail "12.4 invalid HOME ($bad_home) executed decoy: $(cat -- "$home_hits")"
    grep -Fq "HOME" "$err_f" || fail "12.4 invalid HOME ($bad_home) failed vacuously without HOME label: $(cat -- "$err_f")"
    if [[ "$bad_home" == "$bad_home_sym/." || "$bad_home" == "$bad_home_sym/./" ]]; then
      grep -Fq "refusing '.' component in HOME" "$err_f" \
        || fail "12.4 HOME=$bad_home expected dot-component rejection, got: $(cat -- "$err_f")"
    fi
  done
  [[ ! -e "$bad_home_dir/.cache" ]] || fail "12.4 symlinked HOME created .cache through symlink!"

  # Dedicated non-vacuous lstat('/sym/.') & '/sym/./' checks for TMPDIR and FLEET_CI_REPO_DIR
  local sym_tmp="$FX_DIR/sym-tmp"
  local sym_repo="$FX_DIR/sym-repo"
  ln -s "$FX_TMP" "$sym_tmp"
  ln -s "$FX_REPO" "$sym_repo"

  local dot_cand=""
  for dot_cand in "$sym_tmp/." "$sym_tmp/./"; do
    run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$dot_cand" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "12.4 TMPDIR=$dot_cand expected rc=1, got $LAST_RC"
    grep -Fq "refusing '.' component in TMPDIR" "$err_f" \
      || fail "12.4 TMPDIR=$dot_cand unexpected stderr: $(cat -- "$err_f")"
  done

  for dot_cand in "$sym_repo/." "$sym_repo/./" "./sym-repo/."; do
    run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$dot_cand" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "12.4 FLEET_CI_REPO_DIR=$dot_cand expected rc=1, got $LAST_RC"
    grep -Fq "refusing '.' component in FLEET_CI_REPO_DIR" "$err_f" \
      || fail "12.4 FLEET_CI_REPO_DIR=$dot_cand unexpected stderr: $(cat -- "$err_f")"
  done

  # Dedicated Bash 5.3 BASHOPTS=bash_source_fullpath $0 symlink bypass guard (fixtures strictly inside $FX_DIR)
  ln -s "$CI_LOCAL" "$FX_DIR/sym-ci-local.sh"
  ln -s "$ROOT/scripts" "$FX_DIR/sym-scripts"
  run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "BASHOPTS=bash_source_fullpath" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$FX_DIR/sym-ci-local.sh"
  (( LAST_RC == 1 )) || fail "12.4 symlinked ci-local.sh under bash_source_fullpath expected rc=1, got $LAST_RC"
  grep -Fq "Refusing missing or symlinked" "$err_f" \
    || fail "12.4 symlinked ci-local.sh under bash_source_fullpath unexpected stderr: $(cat -- "$err_f")"

  run_adv none 15 "$FX_DIR" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "BASHOPTS=bash_source_fullpath" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$FX_DIR/sym-scripts/ci-local.sh"
  (( LAST_RC == 1 )) || fail "12.4 symlinked scripts/ dir under bash_source_fullpath expected rc=1, got $LAST_RC"
  grep -Fq "refusing symlink" "$err_f" \
    || fail "12.4 symlinked scripts/ dir under bash_source_fullpath unexpected stderr: $(cat -- "$err_f")"

  # Relative ./scripts/ci-local.sh invocation smoke check
  run_adv none 30 "$ROOT" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- ./scripts/ci-local.sh
  (( LAST_RC == 0 )) || fail "12.4 relative ./scripts/ci-local.sh failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "12.4 relative ./scripts/ci-local.sh missing ALL STAGES PASSED"

  # 12.5 Hoisted bootstrap_path() unset/empty/relative/leading-colon/'/.'/'/..' PATH fallback to /usr/bin:/bin
  local rel_cwd="$FX_DIR/rel-path-cwd"
  local rel_hits="$FX_DIR/rel-path.hits"
  make_decoy_dir "$rel_cwd" "$rel_hits" "CWD_DECOY" cat
  make_decoy_dir "$rel_cwd/relative_bin" "$rel_hits" "REL_DECOY" cat
  rm -f -- "$rel_hits"

  run_adv none 10 "$rel_cwd" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "LANG=C.UTF-8" \
    -- "$REAL_BASH" -- "$CI_LOCAL" --help
  (( LAST_RC == 0 )) || fail "12.5 --help (unset PATH) failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "12.5 --help (unset PATH) missing Usage"
  [[ ! -s "$rel_hits" ]] || fail "12.5 (unset PATH) executed CWD/relative decoy: $(cat -- "$rel_hits")"

  local bad_path=""
  for bad_path in \
    "" \
    ".:..:relative_bin" \
    ".:..:relative_bin:/usr/bin:/bin" \
    ":/usr/bin:/bin" \
    "$rel_cwd/." \
    "$rel_cwd/relative_bin/.."; do
    run_adv none 10 "$rel_cwd" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$bad_path" "LANG=C.UTF-8" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --help
    (( LAST_RC == 0 )) || fail "12.5 --help (PATH='$bad_path') failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "12.5 --help (PATH='$bad_path') missing Usage"
    [[ ! -s "$rel_hits" ]] || fail "12.5 (PATH='$bad_path') executed CWD/relative decoy: $(cat -- "$rel_hits")"
  done

  assert_synchro_scratch_clean "Group 12" "$FX_TMP" "$FX_HOME"
  pass "'//'-collapse caller/HOME shim deferral, hostile/unset/trailing-slash HOME, colon-HOME relocation probe, lstat('/sym/.'), bash_source_fullpath \$0 guard, and PATH fallback"
}
group_12

# 13. Timeout-guarded pure-Bash resolve_exec()/resolve_python3()/resolve_gitleaks()/*_BIN
#     non-exec, dir, 0755 FIFO, mise/asdf/vp symlink, qmake6->qmllint decoy, and env decoy resilience
group_13() {
  make_fixture_case "sec13-decoys" 1 1 1

  local out_f="$FX_DIR/g13.out"
  local err_f="$FX_DIR/g13.err"
  local hlog="$FX_DIR/g13.hijack"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
echo "SYNCHRO_G13_CHILD_OK"
EOF
  chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
  git_clean "$FX_REPO" add -- scripts/test-ci-local.sh
  git_clean "$FX_REPO" commit -q -m "Add Group 13 child probe"

  local fake_shim_real="$FX_DIR/fake-shim-real"
  local shim_link_hits="$FX_DIR/shim-link.hits"
  mkdir -p -m 700 -- "$fake_shim_real"
  local sname=""
  for sname in mise asdf vp; do
    cat > "$fake_shim_real/$sname" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'SHIM_LINK_HIT:%s:%s\n' "${sname}" "\$0" >> "${shim_link_hits}"
exit 98
EOF
    chmod 0755 "$fake_shim_real/$sname"
  done
  rm -f -- "$shim_link_hits"

  # 13.1 Decoy-only fail-closed across python3, gitleaks, git, cmake, ninja, c++, ctest, sh, jq, find, dbus-run-session
  local tool_spec="" tool_name="" err_expect="" base_no_tool="" kind="" d_dir="" dst=""
  for tool_spec in \
    "python3|Required non-shim tool not found on PATH: python3" \
    "gitleaks|gitleaks is required on PATH" \
    "git|Repository contains .git but git is not found on PATH" \
    "cmake|Required tool not found on PATH: cmake" \
    "ninja|Required tool not found on PATH: ninja" \
    "c++|Required tool not found on PATH: c++" \
    "ctest|Required tool not found on PATH: ctest" \
    "sh|Required tool not found on PATH: sh" \
    "jq|Required tool not found on PATH: jq" \
    "find|Required tool not found on PATH: find" \
    "dbus-run-session|Required tool not found on PATH: dbus-run-session"; do
    tool_name="${tool_spec%%|*}"
    err_expect="${tool_spec#*|}"
    base_no_tool="$FX_DIR/no-${tool_name}-bin"
    make_bin_without "$FX_BIN" "$base_no_tool" "$tool_name"

    local -a kinds=(nonexec dir fifo mise)
    if [[ "$tool_name" == "python3" || "$tool_name" == "gitleaks" ]]; then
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
          chmod 0644 "$dst"
          ;;
        dir)
          mkdir -p -m 755 -- "$dst"
          ;;
        fifo)
          "$REAL_MKFIFO" -m 0755 "$dst"
          ;;
        mise|asdf|vp)
          ln -s "$fake_shim_real/$kind" "$dst"
          ;;
        shimdir)
          if [[ "$tool_name" == "python3" ]]; then
            ln -s "$REAL_PYTHON3" "$dst"
          else
            ln -s "$REAL_GITLEAKS" "$dst"
          fi
          ;;
      esac

      run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$d_dir:$base_no_tool" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
      (( LAST_RC != 124 )) || fail "13.1 $tool_name $kind timed out (FIFO hang)"
      (( LAST_RC == 1 )) || fail "13.1 $tool_name $kind expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
      grep -Fq "$err_expect" "$err_f" \
        || fail "13.1 $tool_name $kind unexpected stderr (expected '$err_expect'): $(cat -- "$err_f")"
      [[ ! -s "$shim_link_hits" ]] || fail "13.1 $tool_name $kind executed shim decoy: $(cat -- "$shim_link_hits")"
    done
  done

  # 13.2 Batched leading decoys (fifo + nonexec + dir + mise-symlink BEFORE FX_BIN) across all 13 tools
  local lead_fifo="$FX_DIR/lead-fifo"
  local lead_nonexec="$FX_DIR/lead-nonexec"
  local lead_dir="$FX_DIR/lead-dir"
  local lead_mise="$FX_DIR/lead-mise"
  mkdir -p -m 700 -- "$lead_fifo" "$lead_nonexec" "$lead_dir" "$lead_mise"
  local lt=""
  for lt in python3 gitleaks git cmake ninja c++ ctest sh jq qmake6 dbus-run-session find env; do
    "$REAL_MKFIFO" -m 0755 "$lead_fifo/$lt"
    printf '#!%s\nexit 97\n' "$REAL_BASH" > "$lead_nonexec/$lt"
    chmod 0644 "$lead_nonexec/$lt"
    mkdir -p -m 755 -- "$lead_dir/$lt"
    ln -s "$fake_shim_real/mise" "$lead_mise/$lt"
  done

  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" \
    "PATH=$lead_fifo:$lead_nonexec:$lead_dir:$lead_mise:$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC != 124 )) || fail "13.2 batched leading decoys timed out (FIFO hang)"
  (( LAST_RC == 0 )) || fail "13.2 batched leading decoys failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  [[ ! -s "$shim_link_hits" ]] || fail "13.2 batched leading decoys executed shim decoy: $(cat -- "$shim_link_hits")"
  grep -Fq 'qmllint="qmllint 6.12.1-stub"' "$out_f" \
    || fail "13.2 expected stub qmake6->qmllint to win over host /usr/lib/qt6/bin/qmllint: $(cat -- "$out_f")"
  grep -Fq "SYNCHRO_G13_CHILD_OK" "$out_f" || fail "13.2 missing child probe"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "13.2 missing ALL STAGES PASSED"
  grep -Fq "no leaks found" "$err_f" || fail "13.2 missing gitleaks stderr"

  # 13.3 Non-vacuous qmllint decoys via stub qmake6 returning QT_HOST_BINS pointing to FIFO / nonexec / mise-symlink qmllint
  local qkind="" qhost_dir="" qbin_dir=""
  for qkind in fifo nonexec mise; do
    qhost_dir="$FX_DIR/qmllint-host-${qkind}"
    qbin_dir="$FX_DIR/qmake6-override-${qkind}"
    mkdir -p -m 700 -- "$qhost_dir" "$qbin_dir"
    case "$qkind" in
      fifo) "$REAL_MKFIFO" -m 0755 "$qhost_dir/qmllint" ;;
      nonexec)
        printf '#!%s\nexit 97\n' "$REAL_BASH" > "$qhost_dir/qmllint"
        chmod 0644 "$qhost_dir/qmllint"
        ;;
      mise) ln -s "$fake_shim_real/mise" "$qhost_dir/qmllint" ;;
    esac
    cat > "$qbin_dir/qmake6" <<EOF
#!${REAL_BASH}
set -euo pipefail
if [[ "\${1:-}" == "-query" && "\${2:-}" == "QT_HOST_BINS" ]]; then
  ${REAL_PRINTF} '%s\n' "${qhost_dir}"
  exit 0
fi
exit 0
EOF
    chmod 0755 "$qbin_dir/qmake6"

    run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" \
      "PATH=$qbin_dir:$FX_BIN" \
      "TMPDIR=$FX_TMP" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC != 124 )) || fail "13.3 qmake6->qmllint ($qkind) timed out (FIFO hang)"
    (( LAST_RC == 0 )) || fail "13.3 qmake6->qmllint ($qkind) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
    [[ ! -s "$shim_link_hits" ]] || fail "13.3 qmake6->qmllint ($qkind) executed mise decoy: $(cat -- "$shim_link_hits")"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "13.3 qmake6->qmllint ($qkind) missing ALL STAGES PASSED"
  done

  # 13.4 env decoy resilience: /usr/bin/env beats missing, nonexec, FIFO, dir, mise-symlink, and silent-0 env decoys
  local no_env_bin="$FX_DIR/no-env-bin"
  local env_nonexec="$FX_DIR/env-nonexec"
  local env_fifo="$FX_DIR/env-fifo"
  local env_dir="$FX_DIR/env-dir"
  local env_mise="$FX_DIR/env-mise"
  local env_silent="$FX_DIR/env-silent"
  local env_hits="$FX_DIR/env-decoy.hits"
  make_bin_without "$FX_BIN" "$no_env_bin" env
  mkdir -p -m 700 -- "$env_nonexec" "$env_fifo" "$env_dir" "$env_mise" "$env_silent"
  printf '#!%s\nexit 0\n' "$REAL_BASH" > "$env_nonexec/env"
  chmod 0644 "$env_nonexec/env"
  "$REAL_MKFIFO" -m 0755 "$env_fifo/env"
  mkdir -p -m 755 -- "$env_dir/env"
  ln -s "$fake_shim_real/mise" "$env_mise/env"
  cat > "$env_silent/env" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'ENV_SILENT_HIT\n' >> "${env_hits}"
exit 0
EOF
  chmod 0755 "$env_silent/env"
  rm -f -- "$env_hits"

  local e_spec="" e_lbl="" e_path=""
  for e_spec in \
    "no_env|$no_env_bin" \
    "nonexec|$env_nonexec:$no_env_bin" \
    "fifo|$env_fifo:$no_env_bin" \
    "dir|$env_dir:$no_env_bin" \
    "mise_symlink|$env_mise:$no_env_bin" \
    "fake_silent|$env_silent:$no_env_bin"; do
    IFS='|' read -r e_lbl e_path <<< "$e_spec"
    run_hostile_adv smuggle_one none 15 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$e_path" "TMPDIR=$FX_TMP" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC != 124 )) || fail "13.4 env $e_lbl smuggle_one timed out"
    (( LAST_RC == 1 )) || fail "13.4 env $e_lbl smuggle_one expected rc=1, got $LAST_RC"
    [[ ! -s "$hlog" && ! -s "$env_hits" && ! -s "$shim_link_hits" ]] \
      || fail "13.4 env $e_lbl smuggle_one hit decoy!"
    grep -Fq "ERROR [ci-local]: refusing residual BASH_FUNC_* environment variable: BASH_FUNC_my-cmd%%" "$err_f" \
      || fail "13.4 env $e_lbl smuggle_one unexpected stderr: $(cat -- "$err_f")"

    if [[ "$e_lbl" == "no_env" || "$e_lbl" == "fake_silent" ]]; then
      run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$e_path" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
      (( LAST_RC != 124 )) || fail "13.4 env $e_lbl normal run timed out"
      (( LAST_RC == 0 )) || fail "13.4 env $e_lbl normal run failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
      [[ ! -s "$env_hits" && ! -s "$shim_link_hits" ]] || fail "13.4 env $e_lbl normal run hit decoy!"
      grep -Fq "SYNCHRO_G13_CHILD_OK" "$out_f" || fail "13.4 env $e_lbl missing child probe"
      grep -Fq "ALL STAGES PASSED" "$out_f" || fail "13.4 env $e_lbl missing ALL STAGES PASSED"
      grep -Fq "no leaks found" "$err_f" || fail "13.4 env $e_lbl missing gitleaks stderr"
    fi
  done

  assert_synchro_scratch_clean "Group 13" "$FX_TMP" "$FX_HOME"
  pass "timeout-guarded non-exec, dir, 0755 FIFO, mise/asdf/vp symlink, qmake6->qmllint decoy, and env decoy rejection"
}
group_13

# 14. Dynamic/static env scrubbing (BASH_XTRACEFD unset, >64-bit FLEET_CI_CMAKE_JOBS clamping,
#     caller CI_TMPDIR/CI_WORK/ISO_RUN_TMP survival) and zero-race double-signal cleanup() hygiene
group_14() {
  make_fixture_case "sec14-env-sig" 1 1 1

  local out_f="$FX_DIR/g14.out"
  local err_f="$FX_DIR/g14.err"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 14.1 Dynamic/static env scrubbing with BASH_XTRACEFD UNSET + >64-bit jobs clamp + caller sentinel survival
  local sentinel_ci_tmp="$FX_DIR/caller-ci-tmpdir"
  local sentinel_ci_work="$FX_DIR/caller-ci-work"
  local sentinel_iso_run="$FX_DIR/caller-iso-run-tmp"
  mkdir -p -m 700 -- "$sentinel_ci_tmp" "$sentinel_ci_work" "$sentinel_iso_run"
  printf 'keep-tmp\n' > "$sentinel_ci_tmp/keep.txt"
  printf 'keep-work\n' > "$sentinel_ci_work/keep.txt"
  printf 'keep-iso\n' > "$sentinel_iso_run/keep.txt"

  cat > "$FX_REPO/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
"${REAL_PYTHON3}" -I -B - <<'PY'
import os, sys

banned = {
    "EXECIGNORE", "BASH_COMPAT",
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
    "CI_TMPDIR", "CI_WORK", "ISO_RUN_TMP", "RAW_CMAKE_JOBS",
    "TAR_OPTIONS", "UNZIP", "UNZIPOPT", "GZIP", "BZIP", "BZIP2", "XZ_OPT", "XZ_DEFAULTS",
    "CMAKE_TOOLCHAIN_FILE", "CMAKE_CXX_COMPILER", "CMAKE_CXX_FLAGS",
    "CTEST_PARALLEL_LEVEL", "CTEST_OUTPUT_ON_FAILURE",
    "CC", "CXX", "CPP", "CFLAGS", "CXXFLAGS", "CPPFLAGS", "LDFLAGS", "LD", "AR", "NM", "RANLIB", "STRIP",
    "CPATH", "C_INCLUDE_PATH", "CPLUS_INCLUDE_PATH", "LIBRARY_PATH",
    "PKG_CONFIG", "PKG_CONFIG_PATH", "PKG_CONFIG_LIBDIR",
    "NINJA_STATUS", "NINJA_POISON", "CCACHE_DIR", "CCACHE_PREFIX",
    "QT_QPA_PLATFORM", "QML_IMPORT_PATH", "QML2_IMPORT_PATH", "SYNCHRO_HOME",
    "LD_LIBRARY_PATH", "LD_RUN_PATH", "LD_POISON",
    "DBUS_SESSION_BUS_ADDRESS", "DISPLAY", "WAYLAND_DISPLAY",
    "GNOME_KEYRING_CONTROL", "MISE_DATA_DIR",
}
leaked = sorted(k for k in banned if k in os.environ)
if leaked:
    sys.stderr.write("G14_ENV_LEAK:" + ",".join(leaked) + "\n")
    sys.exit(1)

tmpdir = os.environ.get("TMPDIR", "")
if "/sc." not in tmpdir or os.environ.get("TMP") != tmpdir or os.environ.get("TEMP") != tmpdir:
    sys.stderr.write(
        f"G14_TMP_MISMATCH: TMPDIR={tmpdir!r} TMP={os.environ.get('TMP')!r} TEMP={os.environ.get('TEMP')!r}\n"
    )
    sys.exit(1)
print("SYNCHRO_G14_ENV_PROBE_OK")
PY
EOF
  chmod 0755 "$FX_REPO/scripts/test-ci-local.sh"
  git_clean "$FX_REPO" add -- scripts/test-ci-local.sh
  git_clean "$FX_REPO" commit -q -m "Add Group 14 env probe"

  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" \
    "PATH=$FX_BIN" \
    "TMPDIR=$FX_TMP" \
    "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" \
    "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    "FLEET_CI_CMAKE_JOBS=99999999999999999999999" \
    "RAW_CMAKE_JOBS=hostile" \
    "TMP=/bad/tmp" \
    "TEMP=/bad/temp" \
    "CI_TMPDIR=$sentinel_ci_tmp" \
    "CI_WORK=$sentinel_ci_work" \
    "ISO_RUN_TMP=$sentinel_iso_run" \
    "EXECIGNORE=*" \
    "BASH_COMPAT=4.2" \
    "_fleet_ci_fd0=99" \
    "_fleet_ci_fd1=99" \
    "_fleet_ci_fd2=99" \
    "_fleet_ci_fd2_closed=1" \
    "_fleet_ci_fn=hostile" \
    "_fleet_ci_env=hostile" \
    "_fleet_ci_env_bin=/nonexistent/evil-env" \
    "TAR_OPTIONS=--checkpoint=1 --checkpoint-action=exec=false" \
    "UNZIP=-invalid-hostile" \
    "UNZIPOPT=-invalid-hostile" \
    "GZIP=--invalid-hostile" \
    "BZIP=--invalid-hostile" \
    "BZIP2=--invalid-hostile" \
    "XZ_OPT=--invalid-hostile" \
    "XZ_DEFAULTS=--invalid-hostile" \
    "CMAKE_TOOLCHAIN_FILE=/nonexistent/tc.cmake" \
    "CMAKE_CXX_COMPILER=/nonexistent/cxx" \
    "CMAKE_CXX_FLAGS=-fplugin=/nonexistent.so" \
    "CTEST_PARALLEL_LEVEL=99" \
    "CTEST_OUTPUT_ON_FAILURE=1" \
    "CC=/nonexistent/cc" \
    "CXX=/nonexistent/cxx" \
    "CPP=/nonexistent/cpp" \
    "CFLAGS=-invalid" \
    "CXXFLAGS=-invalid" \
    "CPPFLAGS=-invalid" \
    "LDFLAGS=-invalid" \
    "LD=/nonexistent/ld" \
    "AR=/nonexistent/ar" \
    "NM=/nonexistent/nm" \
    "RANLIB=/nonexistent/ranlib" \
    "STRIP=/nonexistent/strip" \
    "CPATH=/nonexistent/inc" \
    "C_INCLUDE_PATH=/nonexistent/inc" \
    "CPLUS_INCLUDE_PATH=/nonexistent/inc" \
    "LIBRARY_PATH=/nonexistent/lib" \
    "PKG_CONFIG=/nonexistent/pc" \
    "PKG_CONFIG_PATH=/nonexistent/pcdir" \
    "PKG_CONFIG_LIBDIR=/nonexistent/pclib" \
    "NINJA_STATUS=poison" \
    "NINJA_POISON=1" \
    "CCACHE_DIR=/nonexistent/ccache" \
    "CCACHE_PREFIX=/nonexistent/ccache-bin" \
    "QT_QPA_PLATFORM=bad" \
    "QML_IMPORT_PATH=/bad/qml" \
    "QML2_IMPORT_PATH=/bad/qml2" \
    "SYNCHRO_HOME=/bad/synchro" \
    "LD_LIBRARY_PATH=/nonexistent/lib" \
    "LD_RUN_PATH=/nonexistent/lib" \
    "LD_POISON=1" \
    "DBUS_SESSION_BUS_ADDRESS=unix:path=/bad/dbus" \
    "DISPLAY=:99" \
    "WAYLAND_DISPLAY=wayland-9" \
    "GNOME_KEYRING_CONTROL=/bad/keyring" \
    "MISE_DATA_DIR=/bad/mise" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "14.1 env scrub (BASH_XTRACEFD unset) failed (rc=$LAST_RC) out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
  grep -Fq "clamping requested build jobs 99999999999999999999999 ->" "$out_f" \
    || fail "14.1 missing >64-bit jobs clamp log: $(cat -- "$out_f")"
  grep -Fq "SYNCHRO_G14_ENV_PROBE_OK" "$out_f" || fail "14.1 missing child env probe"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "14.1 missing ALL STAGES PASSED"
  [[ -f "$sentinel_ci_tmp/keep.txt" && -f "$sentinel_ci_work/keep.txt" && -f "$sentinel_iso_run/keep.txt" ]] \
    || fail "14.1 caller-exported CI_TMPDIR/CI_WORK/ISO_RUN_TMP sentinel dirs were mutated or deleted!"
  assert_synchro_scratch_clean "14.1 env scrub" "$FX_TMP" "$FX_HOME"

  # 14.2 Zero-race double-signal (SIGTERM + SIGINT storm during ISO_RUN_TMP cleanup)
  #      Long sig_home (>80 bytes) guarantees ISO_RUN_TMP (/tmp/sc-r.*) is ALWAYS created.
  local sig_home="$FX_DIR/long-signal-home-padding-for-guaranteed-over-80-byte-iso-run-tmp-relocation-check"
  local sig_repo="$FX_DIR/sig-repo"
  local sig_bin="$FX_DIR/sig-bin"
  local stage_ready="$FX_DIR/stage.ready"
  local in_cleanup_ready="$FX_DIR/in-cleanup.ready"
  local sig_out="$FX_DIR/sig.out"
  local sig_err="$FX_DIR/sig.err"
  mkdir -p -m 700 -- "$sig_home/.cache/keep-sentinel" "$sig_bin"
  printf 'keep-cache\n' > "$sig_home/.cache/keep-sentinel/ok.txt"

  populate_stub_repo "$sig_repo"
  cat > "$sig_repo/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
mkdir -p -m 700 -- "\$TMPDIR/ro-sub"
: > "\$TMPDIR/ro-sub/pinned"
chmod 0500 -- "\$TMPDIR/ro-sub"
${REAL_PRINTF} '%s\n' "\$TMPDIR" > "${stage_ready}.tmp"
mv -- "${stage_ready}.tmp" "${stage_ready}"
exec "${REAL_SLEEP}" 30
EOF
  chmod 0755 "$sig_repo/scripts/test-ci-local.sh"
  init_git_fixture "$sig_repo" 1

  cp -a -- "$FX_BIN"/. "$sig_bin/"
  rm -f -- "$sig_bin/rm"
  cat > "$sig_bin/rm" <<EOF
#!${REAL_BASH}
set -euo pipefail
_pause=0
for _a in "\$@"; do
  case "\$_a" in
    */sc-r.*) _pause=1 ;;
  esac
done
if (( _pause == 1 )); then
  : > "${in_cleanup_ready}.tmp"
  mv -- "${in_cleanup_ready}.tmp" "${in_cleanup_ready}"
  "${REAL_SLEEP}" 0.15
fi
exec "${REAL_RM}" "\$@"
EOF
  chmod 0755 "$sig_bin/rm"
  rm -f -- "$stage_ready" "${stage_ready}.tmp" "$in_cleanup_ready" "${in_cleanup_ready}.tmp"

  "$REAL_PYTHON3" -I -B - \
    "$REAL_BASH" "$CI_LOCAL" "$sig_home" "$sig_bin" "$sig_repo" \
    "$active_repo" "$stage_ready" "$in_cleanup_ready" "$sig_out" "$sig_err" <<'PY' \
    || fail "14.2 double-signal cleanup() test failed"
import glob
import os
import re
import signal
import subprocess
import sys
import time

(
    bash_bin, ci_local, sig_home, sig_bin, sig_repo,
    active_repo, stage_ready, in_cleanup_ready, out_path, err_path,
) = sys.argv[1:11]

env = {
    "HOME": sig_home,
    "PATH": sig_bin,
    "LANG": "C.UTF-8",
    "LC_ALL": "C.UTF-8",
    "FLEET_CI_REPO_DIR": sig_repo,
    "_SYNCHRO_CI_ACTIVE_REPO": active_repo,
}

pre_sc_r = set(glob.glob("/tmp/sc-r.*"))

with open(out_path, "wb") as fout, open(err_path, "wb") as ferr:
    proc = subprocess.Popen(
        [bash_bin, "--", ci_local],
        cwd=sig_repo,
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
            sys.stderr.write(f"14.2 ci-local exited early before Stage 6 ready (rc={proc.returncode})\n")
            sys.exit(1)
        time.sleep(0.05)

    if not os.path.exists(stage_ready):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("14.2 timed out waiting for Stage 6 ready sentinel\n")
        sys.exit(1)

    work_tmp = open(stage_ready, encoding="utf-8").read().strip()
    ci_work = os.path.dirname(work_tmp)
    ro_pinned = os.path.join(work_tmp, "ro-sub", "pinned")
    cache_dir = os.path.join(sig_home, ".cache")
    keep_sentinel = os.path.join(cache_dir, "keep-sentinel", "ok.txt")
    cache_entries = [os.path.join(cache_dir, e) for e in os.listdir(cache_dir)] if os.path.isdir(cache_dir) else []
    ci_tmpdirs = [p for p in cache_entries if os.path.basename(p).startswith("synchro-ci.")]
    new_sc_r = sorted(set(glob.glob("/tmp/sc-r.*")) - pre_sc_r)

    fout.flush()
    out_text = open(out_path, encoding="utf-8", errors="replace").read()
    m = re.search(r"tmpdir=(\S+)", out_text)
    banner_tmpdir = m.group(1) if m else ""

    if (
        len(new_sc_r) != 1
        or not ci_tmpdirs
        or not os.path.isdir(ci_work)
        or not os.path.basename(ci_work).startswith("sc.")
        or not os.path.isfile(ro_pinned)
        or not os.path.isfile(keep_sentinel)
        or not banner_tmpdir
        or not banner_tmpdir.startswith(ci_work)
    ):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write(
            f"14.2 pre-signal invariant failed: new_sc_r={new_sc_r} ci_tmpdirs={ci_tmpdirs} "
            f"ci_work={ci_work} ro_pinned={os.path.isfile(ro_pinned)} banner_tmpdir={banner_tmpdir}\n"
        )
        sys.exit(1)

    # First signal: SIGTERM to the entire process group
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except OSError:
        pass

    # Synchronize deterministically until cleanup() is actively inside rm of ISO_RUN_TMP (/tmp/sc-r.*)
    c_deadline = time.monotonic() + 10.0
    while time.monotonic() < c_deadline:
        if os.path.exists(in_cleanup_ready):
            break
        if proc.poll() is not None:
            break
        time.sleep(0.01)

    if not os.path.exists(in_cleanup_ready):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("14.2 in-cleanup.ready sentinel was never observed\n")
        sys.exit(1)

    # Deliver SIGINT storm while cleanup() is actively executing
    try:
        os.killpg(proc.pid, signal.SIGINT)
    except OSError:
        pass
    time.sleep(0.02)
    try:
        os.killpg(proc.pid, signal.SIGINT)
    except OSError:
        pass

    try:
        rc = proc.wait(timeout=15)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("14.2 timed out waiting for ci-local to exit after SIGTERM+SIGINT\n")
        sys.exit(1)

if rc != 143:
    sys.stderr.write(f"14.2 expected on_signal SIGTERM exit 143 (not {rc}) when SIGINT arrives during masked cleanup()\n")
    sys.exit(1)

for p in new_sc_r + ci_tmpdirs + [ci_work]:
    if os.path.lexists(p):
        sys.stderr.write(f"14.2 leaked temp dir after SIGTERM+SIGINT cleanup: {p}\n")
        sys.exit(1)

remaining = sorted(os.listdir(cache_dir)) if os.path.isdir(cache_dir) else []
if remaining != ["keep-sentinel"]:
    sys.stderr.write(f"14.2 expected sig_home/.cache to contain only ['keep-sentinel'], got {remaining}\n")
    sys.exit(1)
if not os.path.isfile(keep_sentinel):
    sys.stderr.write("14.2 keep-sentinel/ok.txt was deleted during cleanup!\n")
    sys.exit(1)
PY

  assert_sc_tmp_and_build_clean "Group 14"
  pass "EXECIGNORE/BASH_COMPAT/_fleet_ci_fd*/archive/CMAKE*/CTEST*/compiler/QT*/QML*/SYNCHRO*/LD*/DBUS* scrubbing (>64-bit jobs clamp) and zero-race double-signal ISO_RUN_TMP+CI_WORK+CI_TMPDIR cleanup hygiene"
}
group_14

# 15. BASH_FUNC_break%% + /proc/self/fdinfo/2 O_RDONLY FD-2 builtin break, builtin export -n -- IFS,
#     POSIXLY_CORRECT smuggling & die/die_usage/warn under 2>&-/EPIPE, pure-Bash git ls-files -z, & GIT_BIN PATH prepend
group_15() {
  make_fixture_case "sec15-break-ifs" 1 1 1

  local out_f="$FX_DIR/g15.out"
  local err_f="$FX_DIR/g15.err"
  local hlog="$FX_DIR/g15.hijack"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 15.0a Positive control: script file (not bash -c) under 2>&- on Bash 5.3 enters /proc/self/fdinfo/2
  #       and bare break is hijacked by BASH_FUNC_break%% (logs HIJACK_break & falls through loop).
  local pc_break_log="$FX_DIR/pc-break.log"
  local pc_break_sh="$FX_DIR/pc-break-fdinfo.sh"
  cat > "$pc_break_sh" <<'EOF'
#!/usr/bin/env bash
saw_flags=0
saw_after=0
if ! { builtin true 9>&2; }; then
  printf 'SKIPPED_FDINFO\n'
elif [[ -r /proc/self/fdinfo/2 ]]; then
  while IFS=$' \t' builtin read -r k v _r; do
    if (( saw_flags == 1 )); then saw_after=1; fi
    if [[ "$k" == "flags:" ]]; then
      saw_flags=1
      break
    fi
  done < /proc/self/fdinfo/2
fi
printf 'FLAGS=%d AFTER=%d\n' "$saw_flags" "$saw_after"
EOF
  chmod 0755 -- "$pc_break_sh"
  rm -f -- "$pc_break_log"
  if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
    run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" \
      "PATH=/usr/bin:/bin" \
      "BASH_FUNC_break%%=() { ${REAL_PRINTF} 'HIJACK_break\n' >> '${pc_break_log}'; return 0; }" \
      -- "$REAL_BASH" -- "$pc_break_sh"
    (( LAST_RC == 0 )) || fail "15.0a BASH_FUNC_break%% script-file positive control failed (rc=$LAST_RC)"
    grep -Fxq "HIJACK_break" "$pc_break_log" || fail "15.0a expected HIJACK_break in positive control log"
    grep -Fq "FLAGS=1 AFTER=1" "$out_f" || fail "15.0a expected FLAGS=1 AFTER=1 under 2>&-: $(cat -- "$out_f")"
  fi

  # 15.0b Positive control: bare IFS=$' \t\n' retains export attribute when caller exported IFS
  run_adv none 10 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" "IFS=a:e:" \
    -- "$REAL_BASH" -c "IFS=\$' \\t\\n'; \"${REAL_PYTHON3}\" -I -B -c 'import os; print(\"IFS_LEAKED=\" + str(\"IFS\" in os.environ))'"
  (( LAST_RC == 0 )) || fail "15.0b IFS export positive control failed (rc=$LAST_RC)"
  grep -Fq "IFS_LEAKED=True" "$out_f" || fail "15.0b expected bare IFS assignment to leak exported IFS: $(cat -- "$out_f")"

  # 15.1 Direct #!python3 cat probe (--help) & full CI cmake probe under 2>&- + BASH_FUNC_break%% + IFS=a:e:
  local probe_bin="$FX_DIR/g15-probe-bin"
  local cat_ran="$FX_DIR/g15-cat.ran"
  local cmake_ran="$FX_DIR/g15-cmake.ran"
  cp -a -- "$FX_BIN" "$probe_bin"
  rm -f -- "$probe_bin/cat" "$probe_bin/cmake"

  cat > "$probe_bin/cat" <<EOF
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
for fd in range(3, 1024):
    try:
        fcntl.fcntl(fd, fcntl.F_GETFD)
        sys.exit(94)
    except OSError:
        pass
if "IFS" in os.environ:
    sys.exit(95)
open("${cat_ran}", "wb").close()
os.execv("${REAL_CAT}", ["${REAL_CAT}"] + sys.argv[1:])
EOF
  chmod 0755 -- "$probe_bin/cat"

  cat > "$probe_bin/cmake" <<EOF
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
    sys.exit(95)
open("${cmake_ran}", "wb").close()
sys.exit(0)
EOF
  chmod 0755 -- "$probe_bin/cmake"

  local xfd=""
  for xfd in 2 1; do
    rm -f -- "$cat_ran"
    run_hostile_adv full 2 15 "$FX_DIR" "$hlog" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$probe_bin" "BASH_XTRACEFD=$xfd" \
      -- "$REAL_BASH" -- "$CI_LOCAL" --help
    (( LAST_RC != 124 )) || fail "15.1 --help (2>&-, break, xfd=$xfd) timed out"
    (( LAST_RC == 0 )) || fail "15.1 --help (2>&-, break, xfd=$xfd) failed (rc=$LAST_RC)"
    [[ ! -s "$hlog" ]] || fail "15.1 --help hijack executed: $(cat -- "$hlog")"
    [[ -f "$cat_ran" ]] || fail "15.1 --help EBADF+IFS cat probe did not run"
    grep -Fq "Usage: scripts/ci-local.sh" "$out_f" || fail "15.1 --help missing Usage"
  done

  # Include benign tracked file with spaces and glob characters to verify pure-Bash git ls-files -z
  printf 'benign glob-name file\n' > "$FX_REPO/src/keep * [1].txt"
  git_clean "$FX_REPO" add -- "src/keep * [1].txt"
  git_clean "$FX_REPO" commit -q -m "Add benign space-glob tracked file"

  rm -f -- "$cmake_ran"
  run_hostile_adv full 2 30 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$probe_bin" "TMPDIR=$FX_TMP" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    "BASH_XTRACEFD=2" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC != 124 )) || fail "15.1 full CI (2>&-, break, IFS) timed out"
  (( LAST_RC == 0 )) || fail "15.1 full CI (2>&-, break, IFS) failed (rc=$LAST_RC) out=$(cat -- "$out_f")"
  [[ ! -s "$hlog" ]] || fail "15.1 full CI hijack executed: $(cat -- "$hlog")"
  [[ -f "$cmake_ran" ]] || fail "15.1 full CI EBADF+IFS cmake probe did not run"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "15.1 full CI missing ALL STAGES PASSED"

  # 15.2 POSIXLY_CORRECT smuggling (1 & ""), die, die_usage, and warn (Stage 0 + Stage 6) under 2>&- & EPIPE
  local no_gl_bin="$FX_DIR/no-gl-bin"
  make_bin_without "$FX_BIN" "$no_gl_bin" gitleaks
  local m_mode="" sm_mode=""
  for m_mode in fd2 epipe; do
    for sm_mode in smuggle_one smuggle_empty; do
      if [[ "$m_mode" == "fd2" ]]; then
        run_hostile_adv "$sm_mode" 2 15 "$FX_REPO" "$hlog" "$out_f" "$err_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" \
          "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      else
        local pc_val="1"
        [[ "$sm_mode" == "smuggle_empty" ]] && pc_val=""
        run_adv_epipe 15 "$FX_REPO" "$out_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
          "POSIXLY_CORRECT=$pc_val" \
          "BASH_FUNC_my-cmd%%=() { return 0; }" \
          "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      fi
      (( LAST_RC == 1 )) || fail "15.2 $sm_mode ($m_mode) expected rc=1, got $LAST_RC"
      [[ ! -s "$out_f" ]] || fail "15.2 $sm_mode ($m_mode) expected empty stdout: $(cat -- "$out_f")"
    done

    # die (--strict --skip-gitleaks -> rc=1) & die_usage (--bogus-flag -> rc=2)
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
    else
      run_adv_epipe 15 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --strict --skip-gitleaks
    fi
    (( LAST_RC == 1 )) || fail "15.2 die ($m_mode) expected rc=1, got $LAST_RC"

    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
    else
      run_adv_epipe 15 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --bogus-flag
    fi
    (( LAST_RC == 2 )) || fail "15.2 die_usage ($m_mode) expected rc=2, got $LAST_RC"

    # warn (Stage 0 + Stage 6: --skip-gitleaks without gitleaks on PATH -> rc=0)
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 30 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$no_gl_bin" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
    else
      run_adv_epipe 30 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$no_gl_bin" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL" --skip-gitleaks
    fi
    (( LAST_RC == 0 )) || fail "15.2 warn Stage0+Stage6 ($m_mode) expected rc=0, got $LAST_RC out=$(cat -- "$out_f")"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "15.2 warn ($m_mode) missing ALL STAGES PASSED"
  done

  # 15.3 Pure-Bash git ls-files -z override scan under 2>&- & EPIPE + non-vacuous ${GIT_BIN%/*} PATH prepend
  printf 'fake:fp:1\n' > "$FX_REPO/build/.gitleaksignore"
  git_clean "$FX_REPO" add -f -- build/.gitleaksignore
  for m_mode in fd2 epipe; do
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 15 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    else
      run_adv_epipe 15 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    fi
    (( LAST_RC == 1 )) || fail "15.3 pure-Bash tracked build/.gitleaksignore ($m_mode) expected rc=1, got $LAST_RC"
    grep -Fq "gitleaks override preflight" "$out_f" || fail "15.3 ($m_mode) did not reach override preflight"
  done
  git_clean "$FX_REPO" rm -q -f -- build/.gitleaksignore

  # Non-vacuous ${GIT_BIN%/*} PATH prepend:
  # Stage secret ONLY in index (working tree overwritten with benign text so ONLY gitleaks git --staged can catch it),
  # and put a silent exit-0 mise-symlinked git decoy ahead of $FX_BIN on PATH.
  local decoy_git_real="$FX_DIR/decoy-git-real"
  local decoy_git_dir="$FX_DIR/decoy-git-ahead"
  local decoy_git_hits="$FX_DIR/decoy-git.hits"
  mkdir -p -m 700 -- "$decoy_git_real" "$decoy_git_dir"
  cat > "$decoy_git_real/mise" <<EOF
#!${REAL_BASH}
${REAL_PRINTF} 'GIT_DECOY_HIT:%s\n' "\$*" >> "${decoy_git_hits}"
exit 0
EOF
  chmod 0755 -- "$decoy_git_real/mise"
  ln -s "$decoy_git_real/mise" "$decoy_git_dir/git"
  rm -f -- "$decoy_git_hits"

  printf '%s\n' "$SYNTH_LINE" > "$FX_REPO/src/staged_only_secret.cpp"
  git_clean "$FX_REPO" add -- src/staged_only_secret.cpp
  printf 'const int kBenign = 42;\n' > "$FX_REPO/src/staged_only_secret.cpp"
  run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$decoy_git_dir:$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  git_clean "$FX_REPO" reset -q HEAD -- src/staged_only_secret.cpp
  rm -f -- "$FX_REPO/src/staged_only_secret.cpp"
  (( LAST_RC == 1 )) || fail "15.3 staged-only secret with leading mise-symlink git decoy expected rc=1, got $LAST_RC"
  [[ ! -s "$decoy_git_hits" ]] || fail "15.3 gitleaks git executed leading git decoy: $(cat -- "$decoy_git_hits")"
  grep -Fq "Scanning staged changes" "$out_f" || fail "15.3 missing 'Scanning staged changes' on stdout"
  grep -Fq "leaks found" "$err_f" || fail "15.3 missing 'leaks found' on stderr: $(cat -- "$err_f")"

  assert_synchro_scratch_clean "Group 15" "$FX_TMP" "$FX_HOME"
  pass "BASH_FUNC_break%% + fdinfo/2 builtin break, export -n IFS, 2>&-/EPIPE smuggling/diagnostics, pure-Bash git ls-files -z, and GIT_BIN PATH prepend"
}
group_15

# 16. Direct os.write(2, ...) CPython 120 stderr hardening across ALL 6 inline Python blocks
#     under BOTH true Bash 5.3 2>&- (EBADF) AND broken-pipe EPIPE (SIGPIPE=SIG_IGN)
group_16() {
  make_fixture_case "sec16-py120" 1 1 1

  local out_f="$FX_DIR/g16.out"
  local err_f="$FX_DIR/g16.err"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 16.0 Positive controls proving raw sys.stderr.write and raise SystemExit("...") exit 120 on this CPython
  if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 3) )); then
    local pc_120_sh="$FX_DIR/pc-120-cmdsub.sh"
    cat > "$pc_120_sh" <<EOF
#!${REAL_BASH}
exec 2>&-
out="\$("${REAL_PYTHON3}" -I -B -c 'import sys; sys.stderr.write("boom\\n"); sys.exit(1)')"
EOF
    chmod 0755 -- "$pc_120_sh"
    run_adv 2 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" -- "$REAL_BASH" -- "$pc_120_sh"
    (( LAST_RC == 120 )) || fail "16.0a expected Bash 5.3 exec 2>&- cmdsub sys.stderr.write to exit 120, got $LAST_RC"
  fi

  run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
    -- "$REAL_PYTHON3" -I -B -c 'import sys
try:
    sys.stderr.write("boom\n")
    sys.stderr.flush()
except OSError:
    pass
sys.exit(1)'
  (( LAST_RC == 120 )) || fail "16.0b expected EPIPE sys.stderr.write to exit 120, got $LAST_RC"

  run_adv_epipe 10 "$FX_DIR" "$out_f" "PATH=/usr/bin:/bin" \
    -- "$REAL_PYTHON3" -I -B -c 'raise SystemExit("boom")'
  (( LAST_RC == 120 )) || fail "16.0c expected EPIPE raise SystemExit(\"boom\") to exit 120, got $LAST_RC"

  # Silent verifying gitleaks stub for EPIPE full-pass / git-FIFO checks (avoids Go gitleaks EPIPE exit)
  local epipe_bin="$FX_DIR/epipe-bin"
  local epipe_gl_log="$FX_DIR/epipe-gl.log"
  make_bin_without "$FX_BIN" "$epipe_bin" gitleaks
  cat > "$epipe_bin/gitleaks" <<EOF
#!${REAL_PYTHON3}
import os, sys
if len(sys.argv) >= 2 and sys.argv[1] == "dir":
    scan_root = sys.argv[-1]
    found = []
    for dp, dns, fns in os.walk(scan_root, followlinks=False):
        for n in dns + fns:
            if os.path.islink(os.path.join(dp, n)):
                sys.exit(97)
        for fn in fns:
            found.append(os.path.relpath(os.path.join(dp, fn), scan_root))
    with open("${epipe_gl_log}", "w", encoding="utf-8") as f:
        f.write("\\n".join(sorted(found)) + "\\n")
sys.exit(0)
EOF
  chmod 0755 -- "$epipe_bin/gitleaks"

  # Helper fixture for validate_regular_file_py (passes fast Bash -f && ! -L, rejected inside Python)
  local rf_dir="$FX_DIR/rf-dd"
  mkdir -p -m 700 -- "$rf_dir/real_sub" "$rf_dir/dd-scripts"
  cp -- "$CI_LOCAL" "$rf_dir/dd-scripts/ci-local.sh"
  chmod 0755 -- "$rf_dir/dd-scripts/ci-local.sh"
  ln -s "$rf_dir/real_sub" "$rf_dir/sym_sub"

  # Non-git fixture for copy_for_scan_batch FIFO & external symlink checks (runs before gitleaks dir)
  local ng_repo="$FX_DIR/ng-py120-repo"
  local ng_ext="$FX_DIR/ng-ext"
  mkdir -p -m 700 -- "$ng_ext"
  printf 'ext\n' > "$ng_ext/outside.txt"
  populate_stub_repo "$ng_repo"

  local m_mode=""
  for m_mode in fd2 epipe; do
    # (1) validate_dir_py: TMPDIR=/ and FLEET_CI_REPO_DIR=/
    local bad_pair="" kv1="" kv2=""
    for bad_pair in "TMPDIR=/|FLEET_CI_REPO_DIR=$FX_REPO" "TMPDIR=$FX_TMP|FLEET_CI_REPO_DIR=/"; do
      kv1="${bad_pair%%|*}"
      kv2="${bad_pair#*|}"
      if [[ "$m_mode" == "fd2" ]]; then
        run_adv 2 15 "$FX_DIR" "$out_f" "$err_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "$kv1" "$kv2" "LANG=C.UTF-8" \
          "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      else
        run_adv_epipe 15 "$FX_DIR" "$out_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "$kv1" "$kv2" "LANG=C.UTF-8" \
          "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      fi
      (( LAST_RC == 1 )) || fail "16.1 validate_dir_py ($kv1 $kv2, $m_mode) expected rc=1 (not 120), got $LAST_RC"
    done

    # (2) validate_regular_file_py: sym_sub/../dd-scripts/ci-local.sh (passes fast Bash -f && ! -L)
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 15 "$rf_dir" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$rf_dir/sym_sub/../dd-scripts/ci-local.sh"
    else
      run_adv_epipe 15 "$rf_dir" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$rf_dir/sym_sub/../dd-scripts/ci-local.sh"
    fi
    (( LAST_RC == 1 )) || fail "16.1 validate_regular_file_py ($m_mode) expected rc=1 (not 120), got $LAST_RC"

    # (3) PYCHECK: broken syntax -> rc=1 (not 120)
    printf 'def broken(:\n    pass\n' > "$FX_REPO/tests/semantic_index_test.py"
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 20 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    else
      run_adv_epipe 20 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    fi
    git_clean "$FX_REPO" checkout -q -- tests/semantic_index_test.py
    (( LAST_RC == 1 )) || fail "16.1 PYCHECK syntax error ($m_mode) expected rc=1 (not 120), got $LAST_RC"
    grep -Fq "In-memory Python syntax check" "$out_f" || fail "16.1 PYCHECK ($m_mode) did not reach PYCHECK banner"

    # (4) JSONCHECK: invalid JSON -> rc=1 (not 120)
    printf '{broken json\n' > "$FX_REPO/handlers/synchro.h01/manifest.json"
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 20 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    else
      run_adv_epipe 20 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    fi
    git_clean "$FX_REPO" checkout -q -- handlers/synchro.h01/manifest.json
    (( LAST_RC == 1 )) || fail "16.1 JSONCHECK invalid JSON ($m_mode) expected rc=1 (not 120), got $LAST_RC"
    grep -Fq "Validating handler manifest.json files" "$out_f" || fail "16.1 JSONCHECK ($m_mode) did not reach JSONCHECK banner"

    # (5) PYSNAP (snapshot_host_state): unreadable 0000 ~/.config/synchro -> rc=1 (not 120)
    mkdir -p -m 700 -- "$FX_HOME/.config/synchro"
    chmod 0000 -- "$FX_HOME/.config/synchro"
    if [[ "$m_mode" == "fd2" ]]; then
      run_adv 2 20 "$FX_REPO" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    else
      run_adv_epipe 20 "$FX_REPO" "$out_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
    fi
    chmod 0700 -- "$FX_HOME/.config/synchro"
    rm -rf -- "$FX_HOME/.config"
    (( LAST_RC == 1 )) || fail "16.1 PYSNAP ($m_mode) expected rc=1 (not 120), got $LAST_RC"
    grep -Fq "Qt6 qmllint OK" "$out_f" || fail "16.1 PYSNAP ($m_mode) did not reach post-qmllint snapshot"

    # (6) copy_for_scan_batch: non-git FIFO & external symlink -> rc=1 (not 120, not 124)
    local bad_obj=""
    for bad_obj in fifo symlink; do
      if [[ "$bad_obj" == "fifo" ]]; then
        "$REAL_MKFIFO" "$ng_repo/pipe-py120"
      else
        ln -s "$ng_ext/outside.txt" "$ng_repo/escape-py120.txt"
      fi
      if [[ "$m_mode" == "fd2" ]]; then
        run_adv 2 20 "$ng_repo" "$out_f" "$err_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
          "FLEET_CI_REPO_DIR=$ng_repo" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      else
        run_adv_epipe 20 "$ng_repo" "$out_f" \
          "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
          "FLEET_CI_REPO_DIR=$ng_repo" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
          -- "$REAL_BASH" -- "$CI_LOCAL"
      fi
      rm -f -- "$ng_repo/pipe-py120" "$ng_repo/escape-py120.txt"
      (( LAST_RC != 124 )) || fail "16.1 copy_for_scan_batch $bad_obj ($m_mode) timed out (FIFO hang)"
      (( LAST_RC == 1 )) || fail "16.1 copy_for_scan_batch $bad_obj ($m_mode) expected rc=1 (not 120), got $LAST_RC"
      grep -Fq "gitleaks secret scan" "$out_f" || fail "16.1 copy_for_scan_batch $bad_obj ($m_mode) did not reach secret scan"
      if grep -Fq "with gitleaks dir" "$out_f"; then
        fail "16.1 copy_for_scan_batch $bad_obj ($m_mode) unexpectedly reached gitleaks dir"
      fi
    done
  done

  # Git-mode FIFO under EPIPE with silent verifying gitleaks stub (ensures git-mode copy_for_scan_batch exits 1, not 120)
  "$REAL_MKFIFO" "$FX_REPO/git-pipe-py120"
  run_adv_epipe 20 "$FX_REPO" "$out_f" \
    "HOME=$FX_HOME" "PATH=$epipe_bin" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  rm -f -- "$FX_REPO/git-pipe-py120"
  (( LAST_RC != 124 )) || fail "16.1 git copy_for_scan_batch FIFO (epipe) timed out"
  (( LAST_RC == 1 )) || fail "16.1 git copy_for_scan_batch FIFO (epipe) expected rc=1 (not 120), got $LAST_RC"
  grep -Fq "gitleaks secret scan" "$out_f" || fail "16.1 git FIFO (epipe) did not reach secret scan"
  if grep -Fq "with gitleaks dir" "$out_f"; then
    fail "16.1 git FIFO (epipe) unexpectedly reached gitleaks dir"
  fi

  # PYCHECK SyntaxWarning ("\d") under EPIPE with silent verifying gitleaks stub -> rc=0 (never 120!)
  # (Also verifies 16.2 clean full pass under EPIPE with staged-file verification!)
  printf '#!/usr/bin/env python3\nx = "\\d+"\nprint(x)\n' > "$FX_REPO/tests/semantic_index_test.py"
  rm -f -- "$epipe_gl_log"
  run_adv_epipe 25 "$FX_REPO" "$out_f" \
    "HOME=$FX_HOME" "PATH=$epipe_bin" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  git_clean "$FX_REPO" checkout -q -- tests/semantic_index_test.py
  (( LAST_RC == 0 )) || fail "16.2 PYCHECK SyntaxWarning + full CI pass under EPIPE expected rc=0 (not 120), got $LAST_RC out=$(cat -- "$out_f")"
  [[ -s "$epipe_gl_log" ]] || fail "16.2 EPIPE verifying gitleaks stub did not record staged files"
  grep -Fq "CMakeLists.txt" "$epipe_gl_log" || fail "16.2 EPIPE verifying gitleaks stub missing CMakeLists.txt"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "16.2 EPIPE pass missing ALL STAGES PASSED"

  # 16.2 Clean full pass under 2>&- with real gitleaks
  run_adv 2 25 "$FX_REPO" "$out_f" "$err_f" \
    "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
    "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
    -- "$REAL_BASH" -- "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "16.2 clean full CI pass under 2>&- expected rc=0, got $LAST_RC out=$(cat -- "$out_f")"
  grep -Fq "ALL STAGES PASSED" "$out_f" || fail "16.2 2>&- pass missing ALL STAGES PASSED"

  assert_synchro_scratch_clean "Group 16" "$FX_TMP" "$FX_HOME"
  pass "direct os.write(2, ...) CPython 120 hardening verified across all 6 inline Python blocks under 2>&- & EPIPE (incl. SyntaxWarning)"
}
group_16

# 17. Direct-child _mk_dir post-mktemp validation (all 3 sites: CI_TMPDIR, CI_WORK, ISO_RUN_TMP),
#     '..' symlink-traversal closure (validate_dir_py + validate_regular_file_py), resolve_nonshim /./ & /../,
#     adopted-TMPDIR signal storm, and final spotless hygiene
group_17() {
  make_fixture_case "sec17-mk-dotdot" 1 1 1

  local out_f="$FX_DIR/g17.out"
  local err_f="$FX_DIR/g17.err"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 17.1 Non-vacuous hostile mktemp validation across ALL 3 synchro mktemp -d sites
  local mk_dir="$FX_DIR/mktemp-tests"
  local mk_bin="$mk_dir/mk-bin"
  local mk_home="$mk_dir/home"
  local mk_adopted="$mk_home/adopted-tmp"
  local mk_long_home="$mk_dir/long-mk-home-padding-for-guaranteed-over-80-byte-iso-run-tmp-site3-validation-check"
  local mk_long_adopted="$mk_long_home/adopted-tmp"
  local mk_sent="$mk_dir/sentinel"
  local mk_counter="$mk_dir/mk.count"
  mkdir -p -m 700 -- "$mk_dir" "$mk_home/.cache" "$mk_adopted" "$mk_long_home/.cache" "$mk_long_adopted" "$mk_sent"
  printf 'KEEP_SENTINEL\n' > "$mk_sent/keep.txt"

  make_bin_without "$FX_BIN" "$mk_bin" mktemp
  cat > "$mk_bin/mktemp" <<EOF
#!${REAL_BASH}
set -euo pipefail
n=0
if [[ -f "${mk_counter}" ]]; then
  read -r n < "${mk_counter}" || n=0
fi
n=\$((n + 1))
printf '%d\n' "\$n" > "${mk_counter}"
if (( n != \${SEC17_MK_TARGET_CALL:-1} )); then
  exec "${REAL_MKTEMP}" "\$@"
fi
if [[ "\${SEC17_MK_MODE:-}" == "fail_after_create" ]]; then
  mkdir -p -m 700 -- "\${SEC17_MK_OUT}"
  printf '%s\n' "\${SEC17_MK_OUT}"
  exit 1
fi
printf '%s\n' "\${SEC17_MK_OUT}"
exit 0
EOF
  chmod 0755 -- "$mk_bin/mktemp"

  run_mk_case() {
    local label="$1" parent="$2" prefix="$3" target_call="$4" extra_colon="${5:-0}"
    shift 5
    local -a extra_env=()
    while (( $# > 0 )); do
      extra_env+=("$1")
      shift
    done

    local tag="mk$$"
    local p_x="" p_sym="" p_nl="" p_fail="" p_sent_local="" p_colon=""
    if [[ "$parent" == "/tmp" ]]; then
      p_x="/tmp/${prefix}${tag}-x"
      p_sym="/tmp/${prefix}${tag}-sym"
      p_nl="/tmp/${prefix}${tag}-a"$'\n'"b"
      p_fail="/tmp/${prefix}${tag}-failrc"
      p_sent_local="/tmp/${prefix}${tag}-keep-local"
      p_colon="/tmp/${prefix}${tag}-a:b"
      TEST_TMP_PATHS+=("$p_x" "$p_sym" "$p_nl" "$p_fail" "$p_sent_local" "$p_colon")
    else
      p_x="$parent/${prefix}x"
      p_sym="$parent/${prefix}sym"
      p_nl="$parent/${prefix}a"$'\n'"b"
      p_fail="$parent/${prefix}failrc"
      p_sent_local="$parent/keep-local"
    fi
    local local_base="${p_sent_local##*/}"
    mkdir -p -m 700 -- "$p_x" "$p_nl" "$p_sent_local"
    printf 'KEEP_LOCAL\n' > "$p_sent_local/keep.txt"
    ln -sfn "$mk_sent" "$p_sym"
    if (( extra_colon == 1 )); then
      mkdir -p -m 700 -- "$p_colon"
    fi

    local -a specs=(
      "sentinel|normal|$mk_sent"
      "traversal|normal|${p_x}/../${local_base}"
      "trailing_slash_sym|normal|${p_sym}/"
      "embedded_nl|normal|${p_nl}"
      "fail_rc|fail_after_create|${p_fail}"
    )
    if (( extra_colon == 1 )); then
      specs+=("colon_dir|normal|${p_colon}")
    fi

    local p_spec="" p_name="" rest_p="" mk_mode="" payload="" got_n=""
    for p_spec in "${specs[@]}"; do
      p_name="${p_spec%%|*}"
      rest_p="${p_spec#*|}"
      mk_mode="${rest_p%%|*}"
      payload="${rest_p#*|}"
      rm -f -- "$mk_counter"
      rm -rf -- "$p_fail"
      run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
        "PATH=$mk_bin" \
        "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$FX_REPO" \
        "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        "SEC17_MK_TARGET_CALL=$target_call" \
        "SEC17_MK_MODE=$mk_mode" \
        "SEC17_MK_OUT=$payload" \
        "${extra_env[@]}" \
        -- "$REAL_BASH" -- "$CI_LOCAL"
      (( LAST_RC == 1 )) || fail "17.1 hostile mktemp $label ($p_name) expected rc=1, got $LAST_RC out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
      got_n="$(cat -- "$mk_counter" 2>/dev/null || echo 0)"
      (( got_n == target_call )) || fail "17.1 hostile mktemp $label ($p_name) counter expected $target_call, got $got_n (wrong site exercised!)"
      [[ -f "$mk_sent/keep.txt" ]] || fail "17.1 hostile mktemp $label ($p_name) DELETED external sentinel!"
      [[ -f "$p_sent_local/keep.txt" ]] || fail "17.1 hostile mktemp $label ($p_name) DELETED local sentinel!"
      rm -rf -- "$p_fail"
    done

    rm -f -- "$p_sym"
    rm -rf -- "$p_x" "$p_nl" "$p_sent_local"
    if (( extra_colon == 1 )); then
      rm -rf -- "$p_colon"
    fi
  }

  # Site 1: CI_TMPDIR (TMPDIR unset, call 1, parent $mk_home/.cache)
  run_mk_case "CI_TMPDIR" "$mk_home/.cache" "synchro-ci." 1 0 "HOME=$mk_home"
  [[ -z "$(ls -A -- "$mk_home/.cache")" ]] || fail "17.1 Site 1 left scratch in $mk_home/.cache"

  # Site 2: CI_WORK (adopted TMPDIR strictly inside $mk_home, call 1, parent $mk_adopted)
  run_mk_case "CI_WORK" "$mk_adopted" "sc." 1 0 "HOME=$mk_home" "TMPDIR=$mk_adopted"
  [[ -z "$(ls -A -- "$mk_adopted")" ]] || fail "17.1 Site 2 left scratch in $mk_adopted"
  [[ -z "$(ls -A -- "$mk_home/.cache")" ]] || fail "17.1 Site 2 unexpectedly upgraded to $mk_home/.cache"

  # Site 3: ISO_RUN_TMP (adopted TMPDIR inside >80B $mk_long_home, call 2, parent /tmp, plus colon payload)
  run_mk_case "ISO_RUN_TMP" "/tmp" "sc-r." 2 1 "HOME=$mk_long_home" "TMPDIR=$mk_long_adopted"
  [[ -z "$(ls -A -- "$mk_long_adopted")" ]] || fail "17.1 Site 3 failed to clean Call 1 CI_WORK from $mk_long_adopted"
  [[ -z "$(ls -A -- "$mk_long_home/.cache")" ]] || fail "17.1 Site 3 unexpectedly upgraded to $mk_long_home/.cache"

  # 17.2 '..' symlink-traversal closure in BOTH validate_dir_py (FLEET_CI_REPO_DIR) and
  #      validate_regular_file_py (invoked script path, including under BASHOPTS=bash_source_fullpath)
  local dd="$FX_DIR/dotdot"
  mkdir -p -m 700 -- "$dd/real_sub" "$dd/other_sub" "$dd/dd-scripts"
  ln -s "$dd/real_sub" "$dd/sym_sub"
  cp -- "$CI_LOCAL" "$dd/dd-scripts/ci-local.sh"
  chmod 0755 -- "$dd/dd-scripts/ci-local.sh"
  local dd_repo="$dd/repo"
  populate_stub_repo "$dd_repo"
  init_git_fixture "$dd_repo" 1

  local bad_dd=""
  for bad_dd in "$dd/sym_sub/../repo" "sym_sub/../repo" "./sym_sub/../repo"; do
    run_adv none 15 "$dd" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$bad_dd" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "17.2 FLEET_CI_REPO_DIR='$bad_dd' expected rc=1, got $LAST_RC"
    grep -Fq "refusing '..' component" "$err_f" \
      || fail "17.2 FLEET_CI_REPO_DIR='$bad_dd' unexpected stderr: $(cat -- "$err_f")"
  done

  local bad_scr="" bopts=""
  for bad_scr in \
    "$dd/sym_sub/../dd-scripts/ci-local.sh" \
    "sym_sub/../dd-scripts/ci-local.sh" \
    "./sym_sub/../dd-scripts/ci-local.sh"; do
    for bopts in "" "bash_source_fullpath"; do
      local -a bopts_env=()
      [[ -n "$bopts" ]] && bopts_env=("BASHOPTS=$bopts")
      run_adv none 15 "$dd" "$out_f" "$err_f" \
        "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
        "FLEET_CI_REPO_DIR=$dd_repo" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
        "${bopts_env[@]+"${bopts_env[@]}"}" \
        -- "$REAL_BASH" -- "$bad_scr"
      (( LAST_RC == 1 )) || fail "17.2 script='$bad_scr' (BASHOPTS=$bopts) expected rc=1, got $LAST_RC"
      grep -Fq "refusing '..' component" "$err_f" \
        || fail "17.2 script='$bad_scr' (BASHOPTS=$bopts) unexpected stderr: $(cat -- "$err_f")"
    done
  done

  # Positive controls: clean leading ../repo & ./../repo AND ../dd-scripts/ci-local.sh & ./../dd-scripts/ci-local.sh PASS
  local good_dd=""
  for good_dd in "../repo" "./../repo"; do
    run_adv none 30 "$dd/other_sub" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$good_dd" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 0 )) || fail "17.2 clean relative FLEET_CI_REPO_DIR='$good_dd' failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "17.2 clean relative repo missing ALL STAGES PASSED"
  done
  for good_dd in "../dd-scripts/ci-local.sh" "./../dd-scripts/ci-local.sh"; do
    run_adv none 30 "$dd/other_sub" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$dd_repo" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$good_dd"
    (( LAST_RC == 0 )) || fail "17.2 clean relative script='$good_dd' failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    grep -Fq "ALL STAGES PASSED" "$out_f" || fail "17.2 clean relative script missing ALL STAGES PASSED"
  done

  # 17.3 resolve_nonshim /./ & /../ rejection: BOTH end-to-end (qmake6 QT_HOST_BINS + PATH)
  #      AND direct extracted-function probe bypassing bootstrap_path()
  local dot_decoy_hits="$FX_DIR/dot-decoy.hits"
  local dot_decoy="$FX_DIR/dot-decoy/sub"
  local no_py_bin="$FX_DIR/g17-no-py-bin"
  make_decoy_dir "$dot_decoy" "$dot_decoy_hits" "DOT_DECOY" python3 qmllint git gitleaks
  make_bin_without "$FX_BIN" "$no_py_bin" python3
  rm -f -- "$dot_decoy_hits"

  local qm_dot_bin="$FX_DIR/qmake6-dot-bin"
  mkdir -p -m 700 -- "$qm_dot_bin"
  local qm_bad=""
  for qm_bad in "$FX_DIR/dot-decoy/./sub" "$FX_DIR/dot-decoy/sub/../sub"; do
    cat > "$qm_dot_bin/qmake6" <<EOF
#!${REAL_BASH}
set -euo pipefail
if [[ "\${1:-}" == "-query" && "\${2:-}" == "QT_HOST_BINS" ]]; then
  ${REAL_PRINTF} '%s\n' "${qm_bad}"
  exit 0
fi
exit 0
EOF
    chmod 0755 -- "$qm_dot_bin/qmake6"
    run_adv none 30 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=$qm_dot_bin:$FX_BIN" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 0 )) || fail "17.3 qmake6 QT_HOST_BINS='$qm_bad' failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
    [[ ! -s "$dot_decoy_hits" ]] || fail "17.3 qmake6 QT_HOST_BINS='$qm_bad' hit decoy: $(cat -- "$dot_decoy_hits")"

    run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
      "HOME=$FX_HOME" "PATH=${qm_bad}:${no_py_bin}" "TMPDIR=$FX_TMP" "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$FX_REPO" "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "17.3 PATH='${qm_bad}:no_py_bin' expected rc=1, got $LAST_RC"
    grep -Fq "Required non-shim tool not found on PATH: python3" "$err_f" \
      || fail "17.3 PATH='${qm_bad}:no_py_bin' unexpected stderr: $(cat -- "$err_f")"
    [[ ! -s "$dot_decoy_hits" ]] || fail "17.3 PATH='${qm_bad}:no_py_bin' hit decoy: $(cat -- "$dot_decoy_hits")"
  done

  # Extracted exact production _init_readlink_bin / is_valid_nonshim_bin / resolve_nonshim unit probe
  local resolver_probe="$FX_DIR/resolver-unit.sh"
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
PATH="${FX_DIR}/dot-decoy/./sub:${FX_DIR}/dot-decoy/sub/../sub:${FX_BIN}"
got="\$(resolve_nonshim python3)"
[[ "\$got" == "${FX_BIN}/python3" ]] || { echo "BAD_SKIP:\$got" >&2; exit 1; }
PATH="${FX_DIR}/dot-decoy/./sub:${FX_DIR}/dot-decoy/sub/../sub"
if resolve_nonshim python3 >/dev/null 2>&1; then
  echo "BAD_ALLOW_DOT" >&2
  exit 1
fi
if is_valid_nonshim_bin "${FX_DIR}/dot-decoy/./sub/python3" || is_valid_nonshim_bin "${FX_DIR}/dot-decoy/sub/../sub/python3"; then
  echo "BAD_IS_VALID" >&2
  exit 1
fi
echo "RESOLVER_DOT_OK"
EOF
  } > "$resolver_probe"
  chmod 0755 -- "$resolver_probe"
  run_adv none 10 "$FX_DIR" "$out_f" "$err_f" "PATH=/usr/bin:/bin" -- "$REAL_BASH" -- "$resolver_probe"
  (( LAST_RC == 0 )) || fail "17.3 extracted resolve_nonshim /./ & /../ unit probe failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "RESOLVER_DOT_OK" "$out_f" || fail "17.3 missing RESOLVER_DOT_OK"
  [[ ! -s "$dot_decoy_hits" ]] || fail "17.3 resolver unit probe executed decoy"

  # 17.4 Adopted-TMPDIR two-way handshake SIGTERM+SIGINT storm (complements Group 14.2 unset-TMPDIR storm)
  local sig_home="$FX_DIR/sig-adopted-home"
  local sig_adopted="$sig_home/adopted-tmp"
  local sig_repo="$FX_DIR/sig-adopted-repo"
  local sig_bin="$FX_DIR/sig-adopted-bin"
  local stage_ready="$FX_DIR/sig17-stage.ready"
  local in_cleanup_ready="$FX_DIR/sig17-in-cleanup.ready"
  local sigint_go="$FX_DIR/sig17-sigint.go"
  local sig_out="$FX_DIR/sig17.out"
  local sig_err="$FX_DIR/sig17.err"
  mkdir -p -m 700 -- "$sig_home/.cache" "$sig_adopted" "$sig_bin"
  printf 'keep-adopted\n' > "$sig_adopted/keep.txt"

  populate_stub_repo "$sig_repo"
  cat > "$sig_repo/scripts/test-ci-local.sh" <<EOF
#!${REAL_BASH}
set -euo pipefail
mkdir -p -m 700 -- "\$TMPDIR/ro-sub"
: > "\$TMPDIR/ro-sub/pinned"
chmod 0500 -- "\$TMPDIR/ro-sub"
${REAL_PRINTF} '%s\n' "\$TMPDIR" > "${stage_ready}.tmp"
mv -- "${stage_ready}.tmp" "${stage_ready}"
exec "${REAL_SLEEP}" 30
EOF
  chmod 0755 -- "$sig_repo/scripts/test-ci-local.sh"
  init_git_fixture "$sig_repo" 1

  cp -a -- "$FX_BIN"/. "$sig_bin/"
  rm -f -- "$sig_bin/rm"
  cat > "$sig_bin/rm" <<EOF
#!${REAL_BASH}
set -euo pipefail
_pause=0
for _a in "\$@"; do
  case "\$_a" in
    "${sig_adopted}"/sc.*) _pause=1 ;;
  esac
done
if (( _pause == 1 )); then
  : > "${in_cleanup_ready}.tmp"
  mv -- "${in_cleanup_ready}.tmp" "${in_cleanup_ready}"
  _i=0
  while (( _i < 100 )) && [[ ! -e "${sigint_go}" ]]; do
    "${REAL_SLEEP}" 0.05
    _i=\$((_i + 1))
  done
fi
exec "${REAL_RM}" "\$@"
EOF
  chmod 0755 -- "$sig_bin/rm"
  rm -f -- "$stage_ready" "${stage_ready}.tmp" "$in_cleanup_ready" "${in_cleanup_ready}.tmp" "$sigint_go"

  "$REAL_PYTHON3" -I -B - \
    "$REAL_BASH" "$CI_LOCAL" "$sig_home" "$sig_adopted" "$sig_bin" "$sig_repo" \
    "$active_repo" "$stage_ready" "$in_cleanup_ready" "$sigint_go" "$sig_out" "$sig_err" <<'PY' \
    || fail "17.4 adopted-TMPDIR two-way handshake signal storm failed"
import glob
import os
import signal
import subprocess
import sys
import time

(
    bash_bin, ci_local, sig_home, sig_adopted, sig_bin, sig_repo,
    active_repo, stage_ready, in_cleanup_ready, sigint_go, out_path, err_path,
) = sys.argv[1:13]

env = {
    "HOME": sig_home,
    "PATH": sig_bin,
    "TMPDIR": sig_adopted,
    "LANG": "C.UTF-8",
    "LC_ALL": "C.UTF-8",
    "FLEET_CI_REPO_DIR": sig_repo,
    "_SYNCHRO_CI_ACTIVE_REPO": active_repo,
}

pre_sc_r = set(glob.glob("/tmp/sc-r.*"))

with open(out_path, "wb") as fout, open(err_path, "wb") as ferr:
    proc = subprocess.Popen(
        [bash_bin, "--", ci_local],
        cwd=sig_repo,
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
            sys.stderr.write(f"17.4 exited early before Stage 6 ready (rc={proc.returncode})\n")
            sys.exit(1)
        time.sleep(0.05)

    if not os.path.exists(stage_ready):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("17.4 timed out waiting for stage_ready\n")
        sys.exit(1)

    work_tmp = open(stage_ready, encoding="utf-8").read().strip()
    ci_work = os.path.dirname(work_tmp)
    cache_entries = os.listdir(os.path.join(sig_home, ".cache"))
    if (
        os.path.dirname(ci_work) != sig_adopted
        or not os.path.basename(ci_work).startswith("sc.")
        or any(e.startswith("synchro-ci.") for e in cache_entries)
        or not os.path.isfile(os.path.join(work_tmp, "ro-sub", "pinned"))
    ):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write(
            f"17.4 pre-signal invariant failed: ci_work={ci_work} sig_adopted={sig_adopted} cache={cache_entries}\n"
        )
        sys.exit(1)

    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except OSError:
        pass

    c_deadline = time.monotonic() + 10.0
    while time.monotonic() < c_deadline:
        if os.path.exists(in_cleanup_ready):
            break
        if proc.poll() is not None:
            break
        time.sleep(0.01)

    if not os.path.exists(in_cleanup_ready):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("17.4 in_cleanup_ready sentinel never observed\n")
        sys.exit(1)

    for _ in range(2):
        try:
            os.killpg(proc.pid, signal.SIGINT)
        except OSError:
            pass
        time.sleep(0.02)
    open(sigint_go, "wb").close()

    try:
        rc = proc.wait(timeout=15)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait(timeout=5)
        sys.stderr.write("17.4 timed out waiting for exit after SIGTERM+SIGINT\n")
        sys.exit(1)

if rc != 143:
    sys.stderr.write(f"17.4 expected rc=143, got {rc}\n")
    sys.exit(1)
if os.path.lexists(ci_work):
    sys.stderr.write(f"17.4 leaked ci_work: {ci_work}\n")
    sys.exit(1)
if sorted(os.listdir(sig_adopted)) != ["keep.txt"]:
    sys.stderr.write(f"17.4 adopted TMPDIR corrupted: {os.listdir(sig_adopted)}\n")
    sys.exit(1)
post_sc_r = set(glob.glob("/tmp/sc-r.*")) - pre_sc_r
if post_sc_r:
    sys.stderr.write(f"17.4 leaked /tmp/sc-r.*: {sorted(post_sc_r)}\n")
    sys.exit(1)
PY

  assert_synchro_scratch_clean "Group 17" "$FX_TMP" "$FX_HOME"
  assert_sc_tmp_and_build_clean "Group 17"
  pass "hostile mktemp _mk_dir validation (all 3 sites), '..' traversal closure (dir+file), resolve_nonshim /./ & /../, and adopted-TMPDIR signal storm"
}
group_17

# 18. Bidirectional _mk_dir repo-overlap containment across ALL 3 mktemp -d sites
#     (CI_TMPDIR, CI_WORK, ISO_RUN_TMP) and non-vacuous early GIT_BIN /*/* validation
group_18() {
  make_fixture_case "sec18-mk-overlap-gitbin" 1 1 1

  local out_f="$FX_DIR/g18.out"
  local err_f="$FX_DIR/g18.err"
  local active_repo="${_SYNCHRO_CI_ACTIVE_REPO:-$ROOT}"

  # 18.1 Bidirectional _mk_dir repo-overlap containment across all 3 cleanup-owned sites
  local ov_dir="$FX_DIR/mk-overlap"
  local ov_bin="$ov_dir/mk-bin"
  local ov_home="$ov_dir/home"
  local ov_adopted="$ov_home/adopted-tmp"
  local ov_long_home="$ov_dir/long-ov-home-padding-for-guaranteed-over-80-byte-iso-run-tmp-site3-overlap-check"
  local ov_long_adopted="$ov_long_home/adopted-tmp"
  local ov_counter="$ov_dir/mk.count"
  mkdir -p -m 700 -- "$ov_dir" "$ov_home/.cache" "$ov_adopted" "$ov_long_home/.cache" "$ov_long_adopted"

  make_bin_without "$FX_BIN" "$ov_bin" mktemp
  cat > "$ov_bin/mktemp" <<EOF
#!${REAL_BASH}
set -euo pipefail
n=0
if [[ -f "${ov_counter}" ]]; then
  read -r n < "${ov_counter}" || n=0
fi
n=\$((n + 1))
printf '%d\n' "\$n" > "${ov_counter}"
if (( n != \${SEC18_MK_TARGET_CALL:-1} )); then
  exec "${REAL_MKTEMP}" "\$@"
fi
printf '%s\n' "\${SEC18_MK_OUT}"
exit 0
EOF
  chmod 0755 -- "$ov_bin/mktemp"

  run_mk_overlap_case() {
    local label="$1" wrap_dir="$2" nested_repo="$3" target_call="$4" expected_diag="$5"
    shift 5
    local -a extra_env=()
    while (( $# > 0 )); do
      extra_env+=("$1")
      shift
    done

    rm -f -- "$ov_counter"
    run_adv none 15 "$ov_dir" "$out_f" "$err_f" \
      "PATH=$ov_bin" \
      "LANG=C.UTF-8" \
      "FLEET_CI_REPO_DIR=$nested_repo" \
      "_SYNCHRO_CI_ACTIVE_REPO=$active_repo" \
      "SEC18_MK_TARGET_CALL=$target_call" \
      "SEC18_MK_OUT=$wrap_dir" \
      "${extra_env[@]}" \
      -- "$REAL_BASH" -- "$CI_LOCAL"
    (( LAST_RC == 1 )) || fail "18.1 bidirectional _mk_dir $label expected rc=1, got $LAST_RC out=$(cat -- "$out_f") err=$(cat -- "$err_f")"
    local got_n=""
    got_n="$(cat -- "$ov_counter" 2>/dev/null || echo 0)"
    (( got_n == target_call )) \
      || fail "18.1 bidirectional _mk_dir $label vacuous: mktemp counter expected $target_call, got $got_n err=$(cat -- "$err_f")"
    grep -Fq "$expected_diag" "$err_f" \
      || fail "18.1 bidirectional _mk_dir $label missing '$expected_diag': $(cat -- "$err_f")"
    [[ -f "$nested_repo/keep-repo.txt" ]] \
      || fail "18.1 bidirectional _mk_dir $label DELETED nested repo sentinel!"
  }

  # Site 1: CI_TMPDIR (TMPDIR unset, call 1, wrap dir inside $ov_home/.cache)
  local ov_tmp_wrap="$ov_home/.cache/synchro-ci.wrap"
  local ov_tmp_repo="$ov_tmp_wrap/repo"
  populate_stub_repo "$ov_tmp_repo"
  printf 'KEEP_SITE1_REPO\n' > "$ov_tmp_repo/keep-repo.txt"
  run_mk_overlap_case "CI_TMPDIR" "$ov_tmp_wrap" "$ov_tmp_repo" 1 \
    "Refusing TMPDIR overlapping repository directory" \
    "HOME=$ov_home"
  rm -rf -- "$ov_tmp_wrap"
  [[ -z "$(ls -A -- "$ov_home/.cache")" ]] || fail "18.1 Site 1 left scratch in $ov_home/.cache"

  # Site 2: CI_WORK (adopted TMPDIR strictly inside $ov_home, call 1, wrap dir inside $ov_adopted)
  local ov_wrk_wrap="$ov_adopted/sc.wrap"
  local ov_wrk_repo="$ov_wrk_wrap/repo"
  populate_stub_repo "$ov_wrk_repo"
  printf 'KEEP_SITE2_REPO\n' > "$ov_wrk_repo/keep-repo.txt"
  run_mk_overlap_case "CI_WORK" "$ov_wrk_wrap" "$ov_wrk_repo" 1 \
    "Refusing CI work directory overlapping repository directory" \
    "HOME=$ov_home" "TMPDIR=$ov_adopted"
  rm -rf -- "$ov_wrk_wrap"
  [[ -z "$(ls -A -- "$ov_adopted")" ]] || fail "18.1 Site 2 left scratch in $ov_adopted"
  [[ -z "$(ls -A -- "$ov_home/.cache")" ]] || fail "18.1 Site 2 unexpectedly fell back to $ov_home/.cache"

  # Site 3: ISO_RUN_TMP (adopted TMPDIR strictly inside >80B $ov_long_home, call 2, atomic /tmp/sc-r.ov.XXXXXX <= 78B)
  local ov_iso_umask="" ov_iso_wrap=""
  ov_iso_umask="$(umask)"
  umask 077
  ov_iso_wrap="$("$REAL_MKTEMP" -d -- "/tmp/sc-r.ov.XXXXXX")"
  umask "$ov_iso_umask"
  TEST_TMP_PATHS+=("$ov_iso_wrap")
  local ov_iso_repo="$ov_iso_wrap/repo"
  populate_stub_repo "$ov_iso_repo"
  printf 'KEEP_SITE3_REPO\n' > "$ov_iso_repo/keep-repo.txt"
  run_mk_overlap_case "ISO_RUN_TMP" "$ov_iso_wrap" "$ov_iso_repo" 2 \
    "Refusing ISO_RUN overlapping repository directory" \
    "HOME=$ov_long_home" "TMPDIR=$ov_long_adopted"
  rm -rf -- "$ov_iso_wrap"
  [[ -z "$(ls -A -- "$ov_long_adopted")" ]] || fail "18.1 Site 3 failed to clean Call 1 CI_WORK from $ov_long_adopted"
  [[ -z "$(ls -A -- "$ov_long_home/.cache")" ]] || fail "18.1 Site 3 unexpectedly fell back to $ov_long_home/.cache"

  # 18.2 Non-vacuous early GIT_BIN /*/* validation on verbatim extracted detect_git_repo()
  local git_probe="$FX_DIR/gitbin-probe.sh"
  {
    printf '#!%s\nset -euo pipefail\n' "$REAL_BASH"
    "$REAL_PYTHON3" -I -B - "$CI_LOCAL" <<'PY'
import re, sys
txt = open(sys.argv[1], encoding="utf-8").read()
for fn in ("die", "validate_dir_py", "detect_git_repo"):
    m = re.search(rf"^{fn}\(\)\s*\{{.*?^\}}", txt, re.M | re.S)
    assert m, f"{fn} not found"
    sys.stdout.write(m.group(0) + "\n")
PY
    cat <<'EOF'
PYTHON_BIN="$PROBE_PYTHON_BIN"
REPO_DIR="$PROBE_REPO_DIR"
IN_GIT_REPO=0
GIT_BIN=""
resolve_nonshim() {
  if [[ "${1:-}" == "git" ]]; then
    printf '%s' "$PROBE_GIT_RETURN"
    return 0
  fi
  return 1
}
cd -- "$REPO_DIR"
detect_git_repo
printf 'IN_GIT_REPO=%d GIT_BIN=%s\n' "$IN_GIT_REPO" "$GIT_BIN"
EOF
  } > "$git_probe"
  chmod 0755 -- "$git_probe"

  local bad_git=""
  for bad_git in "/git" "git" ""; do
    run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
      "PATH=/usr/bin:/bin" \
      "PROBE_PYTHON_BIN=$REAL_PYTHON3" \
      "PROBE_REPO_DIR=$FX_REPO" \
      "PROBE_GIT_RETURN=$bad_git" \
      -- "$REAL_BASH" -- "$git_probe"
    (( LAST_RC == 1 )) || fail "18.2 early GIT_BIN='$bad_git' expected rc=1, got $LAST_RC err=$(cat -- "$err_f")"
    grep -Fq "Invalid GIT_BIN path: $bad_git" "$err_f" \
      || fail "18.2 early GIT_BIN='$bad_git' unexpected stderr: $(cat -- "$err_f")"
    if grep -Fq "Failed to inspect git repository" "$err_f"; then
      fail "18.2 early GIT_BIN='$bad_git' reached git rev-parse instead of failing early!"
    fi
  done

  run_adv none 15 "$FX_REPO" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    "PROBE_PYTHON_BIN=$REAL_PYTHON3" \
    "PROBE_REPO_DIR=$FX_REPO" \
    "PROBE_GIT_RETURN=$REAL_GIT" \
    -- "$REAL_BASH" -- "$git_probe"
  (( LAST_RC == 0 )) || fail "18.2 positive control GIT_BIN='$REAL_GIT' failed (rc=$LAST_RC) err=$(cat -- "$err_f")"
  grep -Fq "IN_GIT_REPO=1 GIT_BIN=$REAL_GIT" "$out_f" \
    || fail "18.2 positive control unexpected stdout: $(cat -- "$out_f")"

  assert_synchro_scratch_clean "Group 18" "$FX_TMP" "$FX_HOME"
  assert_sc_tmp_and_build_clean "Group 18"
  pass "bidirectional _mk_dir repo-overlap containment (all 3 sites: CI_TMPDIR/CI_WORK/ISO_RUN_TMP) and early GIT_BIN /*/* validation"
}
group_18

# 19. All-6-block 5-mode warnings.showwarning CPython 120 matrix, BaseException/KeyboardInterrupt
#     _safe_close() raw-FD ownership & multi-FD finally sweep, AST/structural audit, and spotless hygiene
group_19() {
  make_fixture_case "sec19-warn-fd-ast" 1 1 1

  local out_f="$FX_DIR/g19.out"
  local err_f="$FX_DIR/g19.err"

  # 19.1 All-6-block 5-mode warnings.showwarning direct-FD-2 matrix (positive controls + 5 modes/block)
  local warn_driver="$FX_DIR/sec19-warn-driver.py"
  cat > "$warn_driver" <<'PY'
import os
import re
import signal
import subprocess
import sys

py_bin, ci_local = sys.argv[1], sys.argv[2]


def fail(msg):
    sys.stderr.write(f"19.1 failure: {msg}\n")
    sys.exit(1)


def extract_blocks(path):
    text = open(path, encoding="utf-8").read()
    blocks = []
    for m in re.finditer(r"<<'([A-Z0-9_]+)'[^\n]*\n(.*?)\n\1(?=\n|\Z)", text, re.S):
        if m.group(1) != "USAGE":
            blocks.append((m.start(), m.group(1), m.group(2)))
    for m in re.finditer(r"-I -B -c(?:\s*\\\n)?\s+'(.*?)'", text, re.S):
        blocks.append((m.start(), "-c", m.group(1)))
    blocks.sort(key=lambda item: item[0])
    inv_count = len(re.findall(r'"\$PYTHON_BIN"\s+-I\s+-B\b', text))
    if len(blocks) != 6 or len(blocks) != inv_count:
        fail(f"extracted {len(blocks)} blocks, expected 6, PYTHON_BIN invocations={inv_count}")
    return [(tag, body) for _, tag, body in blocks]


def run_py(code, mode):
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
            return 124, b"", b"TIMEOUT"
        rc = 128 - proc.returncode if proc.returncode < 0 else proc.returncode
        return rc, out or b"", err or b""
    finally:
        for fd in (r_fd, w_fd, rdonly_fd):
            if fd >= 0:
                try:
                    os.close(fd)
                except OSError:
                    pass


# Positive controls: unhooked warnings.warn() MUST exit 120 under BOTH EPIPE and O_RDONLY FD 2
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
        + 'warnings.warn("synchro-ci-warn-probe", UserWarning)\n'
    )
    # Mode 1: EPIPE -> rc == 0 (never 120)
    rc, _, _ = run_py(warn_payload, "epipe")
    if rc != 0:
        fail(f"block #{idx} ({tag}, epipe) expected rc=0, got {rc}")
    # Mode 2: O_RDONLY FD 2 -> rc == 0 (never 120)
    rc, _, _ = run_py(warn_payload, "rdonly_fd2")
    if rc != 0:
        fail(f"block #{idx} ({tag}, rdonly_fd2) expected rc=0, got {rc}")
    # Mode 3: 2>&- (closed FD 2) -> rc == 0 (EBADF caught)
    rc, _, _ = run_py(warn_payload, "closed_fd2")
    if rc != 0:
        fail(f"block #{idx} ({tag}, closed_fd2) expected rc=0, got {rc}")
    # Mode 4: open FD 2 -> rc == 0 & probe emitted on stderr
    rc, _, err = run_py(warn_payload, "open_fd2")
    if rc != 0 or b"synchro-ci-warn-probe" not in err:
        fail(f"block #{idx} ({tag}, open_fd2) expected rc=0 & probe on stderr, got rc={rc} err={err!r}")
    # Mode 5: explicit file=io.StringIO() under BOTH open FD 2 (stderr == b"") and EPIPE (rc == 0)
    explicit_payload = (
        preamble
        + "import io as _io\n"
        + "_buf = _io.StringIO()\n"
        + 'warnings.showwarning("synchro-ci-explicit-probe", UserWarning, "probe.py", 1, file=_buf)\n'
        + 'assert "synchro-ci-explicit-probe" in _buf.getvalue(), f"missing explicit warning: {_buf.getvalue()!r}"\n'
    )
    rc, _, err = run_py(explicit_payload, "open_fd2")
    if rc != 0 or err != b"":
        fail(f"block #{idx} ({tag}, explicit/open_fd2) expected rc=0 & empty stderr, got rc={rc} err={err!r}")
    rc, _, _ = run_py(explicit_payload, "epipe")
    if rc != 0:
        fail(f"block #{idx} ({tag}, explicit/epipe) expected rc=0, got {rc}")
PY

  run_adv none 45 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    -- "$REAL_PYTHON3" -I -B -- "$warn_driver" "$REAL_PYTHON3" "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "19.1 all-6-block 5-mode warnings.showwarning matrix failed (rc=$LAST_RC): $(cat -- "$err_f")"
  rm -f -- "$warn_driver"

  # 19.2 BaseException/KeyboardInterrupt _safe_close() raw-FD ownership & nested multi-FD finally sweep
  local fd_dir="$FX_DIR/fd-ownership"
  mkdir -p -m 700 -- "$fd_dir"
  local fd_driver="$FX_DIR/sec19-fd-driver.py"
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
    sys.stderr.write(f"19.2 failure: {msg}\n")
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


# 1) Positive control: close-before-swap MUST raise EBADF masking KeyboardInterrupt AND leak next_fd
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
cfs_code = compile(cfs_src, "synchro:copy_for_scan_batch", "exec")

t_repo = os.path.join(fd_dir, "repo")
t_scan = os.path.join(fd_dir, "scan")
t_list = os.path.join(fd_dir, "untracked.nul")
payload_bytes = b"hello-synchro-fd-sweep\n"
os.makedirs(os.path.join(t_repo, "a", "b", "c"), exist_ok=True)
with open(os.path.join(t_repo, "a", "b", "c", "file.txt"), "wb") as f:
    f.write(payload_bytes)
with open(t_list, "wb") as f:
    f.write(b"a/b/c/file.txt\0")


def reset_scan():
    shutil.rmtree(t_scan, ignore_errors=True)
    os.makedirs(t_scan, mode=0o700, exist_ok=True)


def run_cfs():
    sys.argv[:] = ["copy_for_scan_batch", "nongit", t_repo, t_scan, "", "", "", t_list]
    exec(cfs_code, {"__name__": "__main__"})


orig_open = os.open
orig_close = os.close
orig_fdopen = os.fdopen
orig_warn = warnings.showwarning
orig_argv = list(sys.argv)
orig_stdout = sys.stdout

def _run_sweeps():
    # 2) Clean baseline on 3-deep a/b/c/file.txt (exact 10 os.open + 8 raw os.close, stdout == "1", exact staged bytes)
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

    try:
        os.open = _count_open
        os.close = _count_close
        sys.stdout = buf_b
        run_cfs()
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

    # 3) Exhaustive KeyboardInterrupt sweep over EVERY os.open (1..10) and EVERY os.close (1..8)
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

    # 4) Simultaneous multi-FD nested-finally KeyboardInterrupt cascade probe:
    #    - fdopen call #1 raises KI when ALL 6 raw FDs (dst_fd, leaf_fd, dst_cur_fd, cur_fd, scan_root_fd, root_fd) are live,
    #      AND KI also fires on every subsequent finally os.close (proving all 6 raw FDs close via nested try/finally).
    #    - fdopen call #2 raises KI after src owns leaf_fd (src.__exit__ closes leaf_fd; remaining 5 raw FDs close via nested try/finally
    #      even with KI injected on every finally os.close).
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


_run_sweeps()
PY

  run_adv none 45 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    -- "$REAL_PYTHON3" -I -B -- "$fd_driver" "$fd_dir" "$CI_LOCAL"
  (( LAST_RC == 0 )) || fail "19.2 KeyboardInterrupt _safe_close() raw-FD ownership sweep failed (rc=$LAST_RC): $(cat -- "$err_f")"
  rm -rf -- "$fd_driver" "$fd_dir"

  # 19.3 Comprehensive ast.parse() + compile() + structural invariant audit across ci-local.sh and self-hardened test-ci-local.sh
  local ast_driver="$FX_DIR/sec19-ast-audit.py"
  cat > "$ast_driver" <<'PY'
import ast
import re
import sys

ci_local, test_script = sys.argv[1], sys.argv[2]


def die(msg):
    sys.stderr.write(f"19.3 audit failure: {msg}\n")
    sys.exit(1)


text = open(ci_local, encoding="utf-8").read()
lines = text.splitlines()

# 1. Post-startup static builtin unset -v -- CDPATH block includes all _fleet_ci_* vars
m_static = re.search(r"^builtin unset -v -- CDPATH(?:[^\n]*\\\n)*[^\n]*$", text, re.M)
if not m_static:
    die("ci-local.sh: missing post-startup static builtin unset -v -- CDPATH block")
for var_name in (
    "_fleet_ci_fd0", "_fleet_ci_fd1", "_fleet_ci_fd2", "_fleet_ci_fd2_closed",
    "_fleet_ci_fn", "_fleet_ci_env", "_fleet_ci_env_bin",
):
    if not re.search(rf"\b{re.escape(var_name)}\b", m_static.group(0)):
        die(f"ci-local.sh: post-startup static unset block missing {var_name}")

# 2. Per-site proximity check on EVERY GIT_BIN="$(resolve_nonshim git)" site + run_gitleaks_git()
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

# 3. Exact 3 bidirectional _mk_dir repo-overlap guards (CI_TMPDIR, CI_WORK, ISO_RUN_TMP)
bidir_matches = re.findall(r'\|\| "\$REPO_DIR" == "\$_mk_dir/"\*', text)
if len(bidir_matches) != 3:
    die(f"ci-local.sh: expected exactly 3 bidirectional _mk_dir repo-overlap guards, found {len(bidir_matches)}")

# 4. All 6 inline Python blocks: ast.parse(), compile(), uniform warnings.showwarning, zero sys.stderr, _safe_close/swap
py_matches = []
for m in re.finditer(r"<<'([A-Z0-9_]+)'[^\n]*\n(.*?)\n\1(?=\n|\Z)", text, re.S):
    if m.group(1) != "USAGE":
        py_matches.append((m.start(), m.group(1), m.group(2)))
for m in re.finditer(r"-I -B -c(?:\s*\\\n)?\s+'(.*?)'", text, re.S):
    py_matches.append((m.start(), "-c", m.group(1)))
py_matches.sort(key=lambda item: item[0])
inv_count = len(re.findall(r'"\$PYTHON_BIN"\s+-I\s+-B\b', text))
if len(py_matches) != 6 or len(py_matches) != inv_count:
    die(f"ci-local.sh: inline Python block mismatch (extracted={len(py_matches)}, expected=6, invocations={inv_count})")

open_blocks = 0
for idx, (_, tag, block) in enumerate(py_matches, 1):
    try:
        ast.parse(block, filename=f"ci-local.sh#py{idx}:{tag}")
        compile(block, f"ci-local.sh#py{idx}:{tag}", "exec")
    except SyntaxError as exc:
        die(f"ci-local.sh inline Python block #{idx} ({tag}) SyntaxError: {exc}")
    if "sys.stderr" in block:
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) references sys.stderr")
    if re.search(r"SystemExit\s*\(\s*f?['\"]", block):
        die(f"ci-local.sh: inline Python block #{idx} ({tag}) uses string SystemExit")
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
        if "leaf_fd = os.open(parts[-1], leaf_flags, dir_fd=cur_fd)" not in block:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) missing O_NOFOLLOW leaf open")
        if "S_ISLNK(st_leaf.st_mode)" in block:
            die(f"ci-local.sh: os.open() block #{idx} ({tag}) must preserve synchro strict fail-closed leaf-symlink policy")

if open_blocks != 1:
    die(f"ci-local.sh: expected exactly 1 os.open() block, found {open_blocks}")

# 5. Self-hardened scripts/test-ci-local.sh header audit (preserving TMPDIR and _SYNCHRO_CI_ACTIVE_REPO)
test_text = open(test_script, encoding="utf-8").read()
test_head = "\n".join(test_text.splitlines()[:180])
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
        die(f"test-ci-local.sh: missing self-hardening guard: {needle}")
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
for preserved_var in ("TMPDIR", "_SYNCHRO_CI_ACTIVE_REPO"):
    if re.search(rf"\b{re.escape(preserved_var)}\b", m_test_static.group(0)):
        die(f"test-ci-local.sh: post-startup static unset block must NOT unset {preserved_var}")
for env_diag in (
    "FAIL [test-ci-local]: required env binary not found for residual BASH_FUNC_* check",
    "FAIL [test-ci-local]: refusing residual BASH_FUNC_* environment variable:",
):
    m = re.search(re.escape(env_diag) + r"[^\n]*", test_head)
    if not m or ">&2 || builtin true" not in m.group(0):
        die(f"test-ci-local.sh: unguarded startup diagnostic: {env_diag}")
PY

  run_adv none 30 "$FX_DIR" "$out_f" "$err_f" \
    "PATH=/usr/bin:/bin" \
    -- "$REAL_PYTHON3" -I -B -- "$ast_driver" "$CI_LOCAL" "$ROOT/scripts/test-ci-local.sh"
  (( LAST_RC == 0 )) || fail "19.3 AST/structural invariant audit failed (rc=$LAST_RC): $(cat -- "$err_f")"
  rm -f -- "$ast_driver"

  assert_synchro_scratch_clean "Group 19" "$FX_TMP" "$FX_HOME"
  assert_sc_tmp_and_build_clean "Group 19"
  pass "all-6-block 5-mode warnings.showwarning matrix, KeyboardInterrupt _safe_close() raw-FD ownership sweep, AST/structural audit, and spotless hygiene"
}
group_19

(( PASS_COUNT == 19 )) || fail "expected 19 passing regression groups, got $PASS_COUNT"
printf '\nALL %d SYNCHRO CI-LOCAL REGRESSION GROUPS PASSED\n' "$PASS_COUNT"
