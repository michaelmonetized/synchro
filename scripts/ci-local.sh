#!/usr/bin/env bash
# Local CI verification suite for Synchro (michaelmonetized/synchro).
# Headless, OOM-safe (5 GB RAM / zram), fail-closed (zero GitHub Actions,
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
set -euo pipefail

# Capture optional job override before sanitizing ambient environment.
# Note: fleet-ci/run-ci.sh strips CMAKE_BUILD_PARALLEL_LEVEL via env -i; pass
# FLEET_CI_CMAKE_JOBS when invoking through run-ci.sh.
RAW_CMAKE_JOBS="${FLEET_CI_CMAKE_JOBS:-${CMAKE_BUILD_PARALLEL_LEVEL:-}}"

unset CDPATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR \
  GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_PREFIX \
  GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT \
  DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK \
  XDG_CURRENT_DESKTOP XDG_SESSION_TYPE DESKTOP_SESSION \
  LD_LIBRARY_PATH LD_PRELOAD APPDIR APPIMAGE OWD \
  MAKEFLAGS GNUMAKEFLAGS MFLAGS \
  PYTHONHOME PYTHONPATH PYTHONSTARTUP PYTHONUSERBASE \
  CMAKE_GENERATOR CMAKE_BUILD_TYPE CMAKE_TOOLCHAIN_FILE \
  CFLAGS CXXFLAGS LDFLAGS NINJA_STATUS

while IFS= read -r env_var; do
  case "$env_var" in
    QML_*|QML2_*|QT_*|SYNCHRO_*|DBUS_*|GITLEAKS_*) unset "$env_var" ;;
  esac
done < <(compgen -e)

usage() {
  cat <<'USAGE'
Usage: scripts/ci-local.sh [options]

Run Synchro's headless, OOM-safe, fail-closed local CI verification suite:
  1. Shell, Python (in-memory, zero __pycache__ writes), & handler JSON syntax checks
  2. Bounded incremental CMake/Ninja Release build with serialized linking (pool link=1)
  3. Fail-closed Qt6 qmllint across all QML files (-W 0, zero-noise legacy suppressions)
  4. Hermetic headless ctest suite (isolated HOME/XDG + private dbus-run-session, -j 1)
  5. Hermetic headless synchro CLI smoke checks (zero host HOME/D-Bus/mutation leaks)
  6. Fail-closed gitleaks override check + secret scan (fork history, staged, working tree)

Options:
  --strict        Enforce strict mode (default behavior; kept for fleet uniformity)
  -h, --help      Show this help and exit

Environment overrides (pass through fleet-ci/run-ci.sh):
  FLEET_CI_REPO_DIR       Override target repository root (non-symlink)
  FLEET_CI_STRICT=1       Equivalent to --strict
  FLEET_CI_CMAKE_JOBS     Requested parallel build jobs (clamped to <=2 on <=8 GiB hosts)

Cold build note:
  When build/ is absent, pass --build-timeout 3600 (or FLEET_CI_BUILD_TIMEOUT=3600)
  to fleet-ci/run-ci.sh so the initial 605-target C++20/Qt6 build finishes cleanly.
USAGE
}

die() {
  printf 'ERROR [ci-local]: %s\n' "$*" >&2
  exit 1
}

die_usage() {
  printf 'ERROR [ci-local]: %s\n' "$*" >&2
  exit 2
}

bootstrap_path() {
  local new_path="" entry
  local -a preferred=(
    "$HOME/.local/bin"
    "$HOME/.vite-plus/bin"
    "$HOME/.bun/bin"
    "$HOME/.cargo/bin"
    "$HOME/.local/share/pnpm"
    "$HOME/.local/share/mise/shims"
  )
  for entry in "${preferred[@]}"; do
    if [[ -d "$entry" ]]; then
      case ":${new_path}:" in
        *":$entry:"*) ;;
        *) new_path="${new_path:+$new_path:}$entry" ;;
      esac
    fi
  done
  local -a old_entries=()
  IFS=':' read -r -a old_entries <<< "${PATH:-}"
  for entry in "${old_entries[@]}"; do
    [[ -n "$entry" ]] || continue
    case ":${new_path}:" in
      *":$entry:"*) ;;
      *) new_path="${new_path:+$new_path:}$entry" ;;
    esac
  done
  export PATH="$new_path"
}

mem_field_kb() {
  local key="$1"
  if [[ -r /proc/meminfo ]]; then
    awk -v k="${key}:" '$1 == k { printf "%d\n", $2; found=1; exit } END { if (!found) print 0 }' /proc/meminfo
  else
    printf '0\n'
  fi
}

find_qt6_qmllint() {
  local -a candidates=()
  if command -v qmake6 >/dev/null 2>&1; then
    local host_bins
    host_bins="$(qmake6 -query QT_HOST_BINS 2>/dev/null || true)"
    if [[ -n "$host_bins" ]]; then
      candidates+=("$host_bins/qmllint")
    fi
  fi
  candidates+=("/usr/lib/qt6/bin/qmllint")
  local path_bin
  path_bin="$(command -v qmllint 2>/dev/null || true)"
  if [[ -n "$path_bin" ]]; then
    candidates+=("$path_bin")
  fi
  local cand ver
  for cand in "${candidates[@]}"; do
    [[ -x "$cand" ]] || continue
    ver="$("$cand" --version 2>/dev/null | head -n 1 || true)"
    if [[ "$ver" =~ ^qmllint[[:space:]]+6\. ]]; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  return 1
}

STRICT=0
if [[ "${FLEET_CI_STRICT:-0}" == "1" ]]; then
  STRICT=1
fi

while (( $# > 0 )); do
  case "$1" in
    --strict) STRICT=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die_usage "Unknown option: $1 (use --help for usage)" ;;
  esac
done

bootstrap_path

SCRIPT_SOURCE="${BASH_SOURCE[0]}"
[[ -f "$SCRIPT_SOURCE" && ! -L "$SCRIPT_SOURCE" ]] || die "Refusing missing or symlinked script path: $SCRIPT_SOURCE"
SCRIPT_PARENT="$(dirname -- "$SCRIPT_SOURCE")"
[[ -d "$SCRIPT_PARENT" && ! -L "$SCRIPT_PARENT" ]] || die "Refusing symlinked script directory: $SCRIPT_PARENT"
SCRIPT_DIR="$(CDPATH= cd -- "$SCRIPT_PARENT" && pwd -P)"

if [[ -n "${FLEET_CI_REPO_DIR:-}" ]]; then
  [[ -d "$FLEET_CI_REPO_DIR" && ! -L "$FLEET_CI_REPO_DIR" ]] \
    || die "FLEET_CI_REPO_DIR must be an existing non-symlink directory: $FLEET_CI_REPO_DIR"
  REPO_DIR="$(realpath -e -- "$FLEET_CI_REPO_DIR")"
else
  REPO_DIR="$(realpath -e -- "$SCRIPT_DIR/..")"
fi

cd -- "$REPO_DIR"
[[ -f "$REPO_DIR/CMakeLists.txt" && ! -L "$REPO_DIR/CMakeLists.txt" ]] \
  || die "CMakeLists.txt missing or symlink in $REPO_DIR"

# Fail-fast required tools
for tool in bash sh cmake ninja c++ ctest python3 git jq dbus-run-session gitleaks; do
  command -v "$tool" >/dev/null 2>&1 || die "Required tool not found on PATH: $tool"
done

QMLLINT_BIN="$(find_qt6_qmllint || true)"
[[ -n "$QMLLINT_BIN" && -x "$QMLLINT_BIN" ]] \
  || die "Qt6 qmllint (version 6.x) not found (refusing Qt5 qmllint 1.0)"
QMLLINT_VER="$("$QMLLINT_BIN" --version 2>/dev/null | head -n 1 || true)"

# Disk-backed private CI_WORK inside canonical $HOME; NEVER delete caller's TMPDIR
# (fleet-ci/run-ci.sh stores output.fifo and watchdog.triggered in caller TMPDIR).
[[ -n "${HOME:-}" && -d "$HOME" ]] || die "HOME must be an existing directory"
REAL_HOME="$(realpath -e -- "$HOME")"

BASE_TMP=""
if [[ -n "${TMPDIR:-}" && -d "$TMPDIR" && ! -L "$TMPDIR" && -w "$TMPDIR" ]]; then
  canon_tmp="$(realpath -e -- "$TMPDIR")"
  fs_type="$(stat -f -c '%T' -- "$canon_tmp" 2>/dev/null || echo unknown)"
  if [[ "$canon_tmp" == "$REAL_HOME/"* && "$fs_type" != "tmpfs" ]]; then
    BASE_TMP="$canon_tmp"
  fi
fi
if [[ -z "$BASE_TMP" ]]; then
  [[ ! -L "$REAL_HOME/.cache" ]] || die "Refusing symlink cache directory: $REAL_HOME/.cache"
  mkdir -p -- "$REAL_HOME/.cache"
  [[ -d "$REAL_HOME/.cache" && ! -L "$REAL_HOME/.cache" && -w "$REAL_HOME/.cache" ]] \
    || die "Cache directory is not a writable non-symlink directory: $REAL_HOME/.cache"
  BASE_TMP="$REAL_HOME/.cache"
fi

CI_WORK=""
CLEANUP_DONE=0
cleanup() {
  local rc=$?
  if (( CLEANUP_DONE == 1 )); then
    return "$rc"
  fi
  CLEANUP_DONE=1
  set +e
  if [[ -n "${CI_WORK:-}" && -d "$CI_WORK" ]]; then
    rm -rf -- "$CI_WORK"
  fi
  return "$rc"
}
on_signal() {
  local sig_rc="$1"
  trap - INT TERM HUP
  cleanup
  exit "$sig_rc"
}
trap cleanup EXIT
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
trap 'on_signal 129' HUP

old_umask="$(umask)"
umask 077
CI_WORK="$(mktemp -d "$BASE_TMP/synchro-ci.XXXXXX")"
# Keep $CI_WORK/r short so private D-Bus unix socket path stays well under Linux's 108-byte sun_path limit.
ISO_HOME="$CI_WORK/iso-home"
ISO_BIN="$ISO_HOME/bin"
ISO_RUN="$CI_WORK/r"
BLOCKED_CMD_LOG="$CI_WORK/blocked-cmd.log"
mkdir -p -m 700 -- \
  "$CI_WORK/tmp" \
  "$CI_WORK/wt-scan" \
  "$ISO_RUN" \
  "$ISO_HOME/.config" \
  "$ISO_HOME/.local/share" \
  "$ISO_HOME/.local/state" \
  "$ISO_HOME/.cache" \
  "$ISO_HOME/synchro-home" \
  "$ISO_BIN"
EMPTY_IGNORE="$CI_WORK/empty.gitleaksignore"
: > "$EMPTY_IGNORE"
: > "$BLOCKED_CMD_LOG"
umask "$old_umask"

# Failing tripwire stubs ahead of /usr/bin:/bin during isolated tests & CLI smoke checks.
for blocked in systemctl systemd-run uwsm-app xdg-open gh makepkg yay paru; do
  cat > "$ISO_BIN/$blocked" <<EOF
#!/bin/sh
printf '%s %s\n' '$blocked' "\$*" >> '$BLOCKED_CMD_LOG'
exit 126
EOF
  chmod 700 -- "$ISO_BIN/$blocked"
done

export TMPDIR="$CI_WORK/tmp"
export TMP="$CI_WORK/tmp"
export TEMP="$CI_WORK/tmp"
export PYTHONDONTWRITEBYTECODE=1

# Compute OOM-safe C++ build parallelism (hard-capped <=2 on <=8 GiB hosts,
# dropping to 1 under low MemAvailable or SwapFree because zram uses physical RAM).
MEM_TOTAL_KB="$(mem_field_kb MemTotal)"
MEM_AVAIL_MB="$(( $(mem_field_kb MemAvailable) / 1024 ))"
SWAP_FREE_MB="$(( $(mem_field_kb SwapFree) / 1024 ))"
CPU_COUNT="$(nproc 2>/dev/null || echo 1)"
[[ "$CPU_COUNT" =~ ^[1-9][0-9]*$ ]] || CPU_COUNT=1

MAX_JOBS="$CPU_COUNT"
if (( MEM_TOTAL_KB == 0 || MEM_TOTAL_KB <= 8388608 )); then
  (( MAX_JOBS > 2 )) && MAX_JOBS=2
fi
if (( MEM_AVAIL_MB < 2560 || SWAP_FREE_MB < 1536 )); then
  MAX_JOBS=1
fi

BUILD_JOBS="$MAX_JOBS"
if [[ -n "$RAW_CMAKE_JOBS" ]]; then
  [[ "$RAW_CMAKE_JOBS" =~ ^[1-9][0-9]*$ ]] \
    || die "FLEET_CI_CMAKE_JOBS / CMAKE_BUILD_PARALLEL_LEVEL must be a positive integer (got '$RAW_CMAKE_JOBS')"
  if (( RAW_CMAKE_JOBS > MAX_JOBS )); then
    printf '[ci-local] clamping requested build jobs %d -> %d (MemAvail=%dMB SwapFree=%dMB MemTotal=%dMB)\n' \
      "$RAW_CMAKE_JOBS" "$MAX_JOBS" "$MEM_AVAIL_MB" "$SWAP_FREE_MB" "$((MEM_TOTAL_KB / 1024))"
    BUILD_JOBS="$MAX_JOBS"
  else
    BUILD_JOBS="$RAW_CMAKE_JOBS"
  fi
fi
export CMAKE_BUILD_PARALLEL_LEVEL="$BUILD_JOBS"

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

printf '[ci-local] repo=%s jobs=%d (max=%d) mem_avail=%dMB swap_free=%dMB qmllint="%s" strict=%d tmpdir=%s\n' \
  "$REPO_DIR" "$BUILD_JOBS" "$MAX_JOBS" "$MEM_AVAIL_MB" "$SWAP_FREE_MB" "$QMLLINT_VER" "$STRICT" "$TMPDIR"

# Stage 1: Shell, in-memory Python, and handler JSON syntax checks (zero repo writes)
check_syntax() {
  local s
  local -a bash_scripts=(
    scripts/ci-local.sh
    packaging/aur/smoke-installed-tree.sh
    packaging/omarchy/install.sh
    packaging/omarchy/menu/install.sh
    packaging/omarchy/omarchy-launch-synchro
    packaging/omarchy/omarchy-launch-synchro-cwd
  )
  for s in "${bash_scripts[@]}"; do
    [[ -f "$s" && ! -L "$s" ]] || die "Missing or symlinked Bash script: $s"
    printf 'bash -n -- %s\n' "$s"
    bash -n -- "$s"
  done

  [[ -f tools/gitcp && ! -L tools/gitcp ]] || die "Missing or symlinked POSIX shell script: tools/gitcp"
  [[ -x tools/gitcp ]] || die "Expected executable script: tools/gitcp"
  printf 'sh -n -- tools/gitcp\n'
  sh -n -- tools/gitcp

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
  python3 -B - "${py_files[@]}" <<'PYCHECK'
import pathlib
import sys

for rel in sys.argv[1:]:
    p = pathlib.Path(rel)
    compile(p.read_bytes(), rel, "exec")
    print(f"py-ok: {rel}")
PYCHECK

  printf 'Validating handler manifest.json files...\n'
  python3 -B - <<'JSONCHECK'
import json
import pathlib

manifests = sorted(pathlib.Path("handlers").glob("*/manifest.json"))
if len(manifests) < 28:
    raise SystemExit(f"Expected >= 28 handler manifests, found {len(manifests)}")
for p in manifests:
    if p.is_symlink() or not p.is_file():
        raise SystemExit(f"Invalid or symlinked manifest: {p}")
    data = json.loads(p.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or not data.get("id"):
        raise SystemExit(f"Malformed handler manifest: {p}")
print(f"json-ok: {len(manifests)} handler manifests")
JSONCHECK
}
run_stage "syntax & manifest checks" check_syntax

# Stage 2: Bounded incremental CMake/Ninja build (serializes link pool=1 for 5 GB RAM safety)
build_synchro() {
  local build_dir="$REPO_DIR/build"
  local cache_file="$build_dir/CMakeCache.txt"
  local ninja_file="$build_dir/build.ninja"
  local rules_file="$build_dir/CMakeFiles/rules.ninja"
  local ctest_file="$build_dir/CTestTestfile.cmake"

  [[ ! -L "$build_dir" ]] || die "Refusing symlinked build directory: $build_dir"
  [[ ! -L "$cache_file" ]] || die "Refusing symlinked CMakeCache.txt: $cache_file"
  [[ ! -L "$ninja_file" ]] || die "Refusing symlinked build.ninja: $ninja_file"
  [[ ! -L "$rules_file" ]] || die "Refusing symlinked CMakeFiles/rules.ninja: $rules_file"
  [[ ! -L "$ctest_file" ]] || die "Refusing symlinked CTestTestfile.cmake: $ctest_file"

  has_serialized_link_pool() {
    [[ -f "$rules_file" && ! -L "$rules_file" ]] || return 1
    awk '
      /^pool link$/ { in_link = 1; next }
      in_link && /^[[:space:]]+depth[[:space:]]*=[[:space:]]*1$/ { found = 1; exit }
      in_link && /^[^[:space:]]/ { in_link = 0 }
      END { exit (found ? 0 : 1) }
    ' "$rules_file" || return 1
    grep -Eq '^[[:space:]]+pool[[:space:]]*=[[:space:]]*link$' "$ninja_file"
  }

  if [[ -f "$cache_file" ]]; then
    local cached_src cached_type cached_gen cached_test cached_pool_link cached_pools
    cached_src="$(awk -F= '/^CMAKE_HOME_DIRECTORY:INTERNAL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_type="$(awk -F= '/^CMAKE_BUILD_TYPE:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_gen="$(awk -F= '/^CMAKE_GENERATOR:INTERNAL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_test="$(awk -F= '/^BUILD_TESTING:BOOL=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_pool_link="$(awk -F= '/^CMAKE_JOB_POOL_LINK:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"
    cached_pools="$(awk -F= '/^CMAKE_JOB_POOLS:STRING=/ { print substr($0, index($0, "=") + 1); exit }' "$cache_file")"

    [[ -n "$cached_src" && -d "$cached_src" ]] \
      || die "Invalid CMAKE_HOME_DIRECTORY in $cache_file: '$cached_src'"
    local canon_cached_src
    canon_cached_src="$(realpath -e -- "$cached_src")"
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
      cmake -S "$REPO_DIR" -B "$build_dir" \
        -DCMAKE_JOB_POOL_LINK:STRING=link \
        -DCMAKE_JOB_POOLS:STRING=link=1
    else
      printf 'Reusing warm Ninja Release build in %s (BUILD_TESTING=ON, pool link=1)\n' "$build_dir"
    fi
  else
    printf 'Configuring cold Ninja Release build in %s (note: cold 605-target build may need --build-timeout 3600 on 5 GB hosts)\n' "$build_dir"
    cmake -S "$REPO_DIR" -B "$build_dir" -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_TESTING=ON \
      -DCMAKE_JOB_POOL_LINK:STRING=link \
      -DCMAKE_JOB_POOLS:STRING=link=1
  fi

  [[ -f "$ninja_file" && ! -L "$ninja_file" ]] || die "Missing build.ninja after configure: $ninja_file"
  has_serialized_link_pool || die "Ninja rules missing serialized 'pool link' (depth = 1)"
  [[ -f "$ctest_file" && ! -L "$ctest_file" ]] || die "Missing CTestTestfile.cmake after configure: $ctest_file"
  grep -q 'semantic_index_status' "$ctest_file" || die "CTestTestfile.cmake missing semantic_index_status"
  grep -q 'semantic_index_ranking' "$ctest_file" || die "CTestTestfile.cmake missing semantic_index_ranking"

  printf 'Building all targets (jobs=%d, link pool=1)...\n' "$BUILD_JOBS"
  CMAKE_BUILD_PARALLEL_LEVEL="$BUILD_JOBS" cmake --build "$build_dir" -j "$BUILD_JOBS"

  [[ -x "$build_dir/synchro" && ! -L "$build_dir/synchro" ]] \
    || die "Expected built binary missing or symlink: $build_dir/synchro"
}
run_stage "bounded CMake/Ninja build (jobs=$BUILD_JOBS, link=1)" build_synchro

# Stage 3: Fail-closed Qt6 qmllint across all QML files
run_qmllint() {
  local -a qml_files=()
  local f
  while IFS= read -r -d '' f; do
    f="${f#./}"
    [[ -f "$f" && ! -L "$f" ]] || die "Refusing missing or symlinked QML file: $f"
    qml_files+=("$f")
  done < <(find src handlers packaging -type f -name '*.qml' -print0 | LC_ALL=C sort -z)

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
  python3 -B - "$REAL_HOME" <<'PYSNAP'
import os
import sys
from pathlib import Path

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
PYSNAP
}

HOST_SNAP_BEFORE="$CI_WORK/host-before.snap"
HOST_SNAP_AFTER="$CI_WORK/host-after.snap"
snapshot_host_state > "$HOST_SNAP_BEFORE"

# Stage 4: Hermetic headless ctest suite (private D-Bus session, isolated HOME, -j 1)
run_ctest_isolated() {
  local dbus_conf="$CI_WORK/dbus-session.conf"
  cat > "$dbus_conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:dir=$ISO_RUN</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF

  env -i \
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
    dbus-run-session --config-file "$dbus_conf" -- \
    ctest --test-dir "$REPO_DIR/build" --output-on-failure --no-tests=error -j 1
}
run_stage "hermetic headless ctest suite (-j 1)" run_ctest_isolated

# Stage 5: Hermetic headless synchro CLI smoke tests (no D-Bus socket -> direct-fallback)
run_cli_smoke() {
  local synchro_bin="$REPO_DIR/build/synchro"
  local smoke_run="$CI_WORK/smoke-run"
  mkdir -p -m 700 -- "$smoke_run"

  run_iso() {
    env -i \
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
    if printf '%s\n' "$stripped" | grep -qF "$REAL_HOME"; then
      die "$label leaked host REAL_HOME path: $stripped"
    fi
  }

  # 1. --version
  local ver_out
  ver_out="$(run_iso --version)"
  printf 'synchro --version -> %s\n' "$ver_out"
  [[ "$ver_out" =~ ^synchro[[:space:]][0-9]+\.[0-9]+ ]] \
    || die "Unexpected synchro --version output: $ver_out"

  # 2. handler validate across all first-party handlers
  local -a handler_dirs=()
  local d
  while IFS= read -r -d '' d; do
    d="${d#./}"
    [[ -d "$d" && ! -L "$d" ]] || die "Invalid handler directory: $d"
    handler_dirs+=("$d")
  done < <(find handlers -mindepth 1 -maxdepth 1 -type d -name 'synchro.*' -print0 | LC_ALL=C sort -z)
  (( ${#handler_dirs[@]} >= 28 )) || die "Expected >= 28 first-party handlers, found ${#handler_dirs[@]}"
  for d in "${handler_dirs[@]}"; do
    run_iso handler validate "$REPO_DIR/$d" >/dev/null \
      || die "synchro handler validate failed for $d"
  done
  printf 'synchro handler validate -> %d first-party handlers OK.\n' "${#handler_dirs[@]}"

  # 3. handler list --json
  local handlers_json
  handlers_json="$(run_iso handler list --json)"
  printf '%s\n' "$handlers_json" | jq -e --arg repo "$REPO_DIR" --argjson n "${#handler_dirs[@]}" '
    type == "array"
    and length == $n
    and all(.[]; .firstParty == true and (.sourceDir | startswith($repo + "/handlers/")))
  ' >/dev/null || die "synchro handler list --json failed validation"
  assert_no_real_home_leak "handler list --json" "$handlers_json"
  printf 'synchro handler list --json -> %d first-party handlers verified.\n' "${#handler_dirs[@]}"

  # 4. search describe --compact (must stay direct-fallback with zero host D-Bus contact)
  local desc_json
  desc_json="$(run_iso search describe --compact)"
  printf '%s\n' "$desc_json" | jq -e '
    .ok == true and .apiVersion == 1 and .transport == "direct-fallback"
  ' >/dev/null || die "synchro search describe --compact failed validation: $desc_json"
  assert_no_real_home_leak "search describe --compact" "$desc_json"
  printf 'synchro search describe --compact -> apiVersion=1 transport=direct-fallback OK.\n'

  # 5. Read-only status subcommands
  local search_status_json sem_status_json idx_status_json shadow_status_json
  search_status_json="$(run_iso search status --cwd "$ISO_HOME" --compact)"
  printf '%s\n' "$search_status_json" | jq -e '.ok == true' >/dev/null \
    || die "synchro search status failed: $search_status_json"
  assert_no_real_home_leak "search status" "$search_status_json"

  sem_status_json="$(run_iso semantic status --compact)"
  printf '%s\n' "$sem_status_json" | jq -e --arg sh "$ISO_HOME/synchro-home" '
    .model == "Qdrant/clip-ViT-B-32-vision"
    and (.databasePath | startswith($sh + "/"))
    and (.dependencies | type == "object")
  ' >/dev/null || die "synchro semantic status failed: $sem_status_json"
  assert_no_real_home_leak "semantic status" "$sem_status_json"

  idx_status_json="$(run_iso index status --quick --compact)"
  printf '%s\n' "$idx_status_json" | jq -e 'type == "object"' >/dev/null \
    || die "synchro index status failed: $idx_status_json"
  assert_no_real_home_leak "index status" "$idx_status_json"

  shadow_status_json="$(run_iso catalog shadow status --compact)"
  printf '%s\n' "$shadow_status_json" | jq -e 'type == "object"' >/dev/null \
    || die "synchro catalog shadow status failed: $shadow_status_json"
  assert_no_real_home_leak "catalog shadow status" "$shadow_status_json"
  printf 'synchro status subcommands (search/semantic/index/shadow) OK.\n'

  # 6. agent context --compact
  local ctx_json
  ctx_json="$(run_iso agent context --cwd "$ISO_HOME" --compact)"
  printf '%s\n' "$ctx_json" | jq -e --arg iso "$ISO_HOME" '
    .ok == true and .cwd == $iso and .capabilities.omaflow.available == false
  ' >/dev/null || die "synchro agent context --compact failed validation: $ctx_json"
  assert_no_real_home_leak "agent context" "$ctx_json"
  printf 'synchro agent context --compact -> isolated cwd, zero omaflow/host leak OK.\n'

  # 7. agent doctor --json (exits 1 in isolated HOME without defaultAgent/skills; validate JSON contract)
  local doctor_json doctor_rc=0
  doctor_json="$(run_iso agent doctor --json)" || doctor_rc=$?
  (( doctor_rc == 0 || doctor_rc == 1 )) \
    || die "synchro agent doctor --json unexpected exit code: $doctor_rc"
  printf '%s\n' "$doctor_json" | jq -e --argjson rc "$doctor_rc" '
    .catalogCli.available == true
    and .omaflow.available == false
    and (.ok == ($rc == 0))
  ' >/dev/null || die "synchro agent doctor --json failed validation (rc=$doctor_rc): $doctor_json"
  assert_no_real_home_leak "agent doctor" "$doctor_json"
  printf 'synchro agent doctor --json -> contract verified (rc=%d, zero host leak).\n' "$doctor_rc"

  # 8. Verify zero tripwire executions and zero host config/data/portal mutations
  if [[ -s "$BLOCKED_CMD_LOG" ]]; then
    printf 'Blocked host command(s) invoked during isolated CI:\n' >&2
    cat "$BLOCKED_CMD_LOG" >&2
    die "Fail-closed: isolated tests/smoke checks attempted to invoke blocked host commands"
  fi

  snapshot_host_state > "$HOST_SNAP_AFTER"
  if ! diff -u "$HOST_SNAP_BEFORE" "$HOST_SNAP_AFTER"; then
    die "Fail-closed: host ~/.config, ~/.local, portal, or skill paths mutated during CI"
  fi
  printf 'Zero blocked-command invocations and zero host ~/.config/~/.local mutations verified.\n'
}
run_stage "hermetic headless CLI smoke & non-mutation checks" run_cli_smoke

# Stage 6: Fail-closed gitleaks secret scan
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
  local nested
  nested="$(find . \( -path './.git' -o -path './build' -o -path './build-*' \) -prune \
    -o \( -name '.gitleaks.toml' -o -name '.gitleaksignore' \) -print)"
  if [[ -n "$nested" ]]; then
    printf 'Unexpected gitleaks override file in repository:\n%s\n' "$nested" >&2
    return 1
  fi
  printf 'No gitleaks override files found.\n'
}
run_stage "gitleaks override check" check_no_gitleaks_overrides

copy_for_scan() {
  local rel="$1"
  [[ -n "$rel" ]] || return 1
  if [[ "$rel" == /* || "$rel" == ".." || "$rel" == "../"* || "$rel" == *"/../"* || "$rel" == *"/.." ]]; then
    die "Refusing unsafe relative path during secret scan: $rel"
  fi
  [[ -f "$rel" && ! -L "$rel" ]] || return 1
  local canon
  canon="$(realpath -e -- "$rel")"
  [[ "$canon" == "$REPO_DIR/"* ]] || die "Refusing file resolving outside repo during secret scan: $rel -> $canon"
  local parent
  parent="$(dirname -- "$rel")"
  mkdir -p -- "$CI_WORK/wt-scan/$parent"
  cp -P -- "./$rel" "$CI_WORK/wt-scan/$rel"
  return 0
}

run_gitleaks_scan() {
  local git_top canon_top
  git_top="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  [[ -n "$git_top" && -d "$git_top" ]] || die "Fail-closed: $REPO_DIR is not a git repository"
  canon_top="$(realpath -e -- "$git_top")"
  [[ "$canon_top" == "$REPO_DIR" ]] || die "Fail-closed: git toplevel '$canon_top' does not match REPO_DIR '$REPO_DIR'"

  git rev-parse --verify HEAD >/dev/null 2>&1 || die "Fail-closed: HEAD commit missing in $REPO_DIR"
  git cat-file -e "${UPSTREAM_BASE}^{commit}" 2>/dev/null \
    || die "Fail-closed: upstream base commit $UPSTREAM_BASE missing (shallow clone not supported for fail-closed history scan)"
  git merge-base --is-ancestor "$UPSTREAM_BASE" HEAD \
    || die "Fail-closed: upstream base commit $UPSTREAM_BASE is not an ancestor of HEAD"

  printf 'Scanning all fork git history (excluding pinned upstream base %s)...\n' "${UPSTREAM_BASE:0:8}"
  env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML TMPDIR="$CI_WORK/tmp" \
    gitleaks git --log-opts="--full-history -m --all ^$UPSTREAM_BASE" \
    --no-banner --redact --ignore-gitleaks-allow --gitleaks-ignore-path "$EMPTY_IGNORE"

  local staged_rc=0
  git diff --cached --quiet -- || staged_rc=$?
  if (( staged_rc == 1 )); then
    printf 'Scanning staged changes with gitleaks...\n'
    env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML TMPDIR="$CI_WORK/tmp" \
      gitleaks git --staged --no-banner --redact \
      --ignore-gitleaks-allow --gitleaks-ignore-path "$EMPTY_IGNORE"
  elif (( staged_rc > 1 )); then
    die "git diff --cached --quiet failed with exit code $staged_rc"
  fi

  # Write NUL-delimited file lists to a file (never < <(...)) so git errors fail closed.
  local wt_list="$CI_WORK/wt-files.nul"
  : > "$wt_list"
  git ls-files -z >> "$wt_list"
  git diff -z --name-only --diff-filter=ACMRT >> "$wt_list"
  git ls-files -z --others --exclude-standard >> "$wt_list"

  local -A seen=()
  local copied=0 rel
  while IFS= read -r -d '' rel; do
    [[ -n "$rel" && -z "${seen[$rel]:-}" ]] || continue
    seen["$rel"]=1
    if copy_for_scan "$rel"; then
      copied=$((copied + 1))
    fi
  done < "$wt_list"

  (( copied > 0 )) || die "No working-tree files copied for gitleaks dir scan"
  printf 'Scanning %d tracked/working-tree file(s) with gitleaks dir...\n' "$copied"
  env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML TMPDIR="$CI_WORK/tmp" \
    gitleaks dir --max-archive-depth 2 --no-banner --redact \
    --ignore-gitleaks-allow --gitleaks-ignore-path "$EMPTY_IGNORE" \
    -- "$CI_WORK/wt-scan"
}
run_stage "gitleaks secret scan" run_gitleaks_scan

printf '\n[ci-local] ALL STAGES PASSED (%d stages)\n' "$stages_run"
