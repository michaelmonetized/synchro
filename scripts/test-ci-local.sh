#!/usr/bin/env bash
# Offline R2 regression test suite for Synchro scripts/ci-local.sh.
# Runs completely isolated on synthetic temp fixtures with stubbed cmake/ninja/
# c++/ctest/qmllint/dbus-run-session/synchro and real bash/python3/git/gitleaks/jq;
# never touches or invalidates ~/Projects/synchro/build or host HOME.
set -euo pipefail

unset CDPATH BASH_ENV ENV
for _t_var in "${!FLEET_CI_@}" "${!SYNCHRO_@}" "${!QML_@}" "${!QML2_@}" "${!QT_@}" "${!DBUS_@}" \
  "${!GIT_@}" "${!GITLEAKS_@}" "${!PYTHON@}"; do
  unset "$_t_var"
done
unset _t_var
export PYTHONDONTWRITEBYTECODE=1

SCRIPT_SOURCE="${BASH_SOURCE[0]}"
[[ -f "$SCRIPT_SOURCE" && ! -L "$SCRIPT_SOURCE" ]] || {
  printf 'FAIL: missing or symlinked test script: %s\n' "$SCRIPT_SOURCE" >&2
  exit 1
}
ROOT="$(CDPATH='' cd -- "$(dirname -- "$SCRIPT_SOURCE")/.." && pwd -P)"
CI_LOCAL="$ROOT/scripts/ci-local.sh"
UPSTREAM_BASE="0c95de59cec112673281f8c3d03bef060e4431b3"

PASS_COUNT=0
TEST_ROOT=""
CLEANUP_DONE=0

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

resolve_bin() {
  local name="$1"
  local found=""
  if found="$(command -v "$name" 2>/dev/null)"; then
    readlink -f -- "$found"
    return 0
  fi
  if [[ -n "${HOME:-}" && -x "$HOME/.local/bin/$name" ]]; then
    readlink -f -- "$HOME/.local/bin/$name"
    return 0
  fi
  fail "required host binary not found on PATH: $name"
}

REAL_BASH="$(resolve_bin bash)"
REAL_CAT="$(resolve_bin cat)"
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
find /tmp -maxdepth 1 -type d -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$BEFORE_SC_TMP"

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

find /tmp -maxdepth 1 -type d -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$AFTER_SC_TMP"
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
        "shopt", "export", "exec", "printf", "exit", "wait", "env", "readlink", "dirname",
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
  HIJACK_shopt HIJACK_exec HIJACK_gitleaks HIJACK_git HIJACK_python3 \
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
for expected_fn in set read true : export exec -f -- -e -v a:b 'a*b'; do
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
find /tmp -maxdepth 1 -type d -name 'sc-r.*' 2>/dev/null | LC_ALL=C sort > "$AFTER_SC_TMP"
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

printf '\nALL %d SYNCHRO CI-LOCAL REGRESSION GROUPS PASSED\n' "$PASS_COUNT"
