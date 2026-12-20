#!/data/data/com.termux/files/usr/bin/bash
# Read-only Termux Git/exec environment probe. Never clears or changes LD_PRELOAD.
set -u

PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
GIT="${PREFIX_DIR}/bin/git"
EXEC_PATH=""
say() { printf '%s\n' "$*"; }

say "=== Termux Git environment probe (read-only) ==="
say "HOME=$HOME"
say "PREFIX=$PREFIX_DIR"
say "LD_PRELOAD=${LD_PRELOAD:-<unset>}"
say "Expected exec shim=$PREFIX_DIR/lib/libtermux-exec.so"

if [[ -z "${LD_PRELOAD:-}" ]]; then
  say "RESULT=BLOCKED: LD_PRELOAD is unset."
  say "Action: fully exit/force-stop Termux, reopen the Termux app, then rerun this probe."
  say "Do not run 'unset LD_PRELOAD'; Termux needs its exec shim on Android 10+."
  exit 2
fi

case "$LD_PRELOAD" in
  *libtermux-exec.so*) say "EXEC_SHIM=present in LD_PRELOAD" ;;
  *) say "WARNING: LD_PRELOAD does not name libtermux-exec.so" ;;
esac
if [[ ! -r "$PREFIX_DIR/lib/libtermux-exec.so" ]]; then
  say "RESULT=BLOCKED: expected Termux exec shim is not readable."
  exit 2
fi

if [[ ! -x "$GIT" ]]; then
  say "RESULT=BLOCKED: Git executable missing/not executable: $GIT"
  exit 2
fi

say "=== Git executable ==="
"$GIT" --version || exit $?
EXEC_PATH="$("$GIT" --exec-path 2>/dev/null)" || exit $?
say "GIT_EXEC_PATH=$EXEC_PATH"
for helper in git-fetch git-remote-https git-remote-http; do
  path="$EXEC_PATH/$helper"
  if [[ -e "$path" ]]; then
    ls -l "$path"
    [[ -x "$path" ]] && say "EXECUTABLE: $helper" || say "NOT_EXECUTABLE: $helper"
  else
    say "NOT_PRESENT: $helper"
  fi
done

say "=== Repository metadata (remote URLs are intentionally hidden) ==="
git -C "$PWD" rev-parse --show-toplevel 2>&1 || exit $?
git -C "$PWD" remote 2>&1 || exit $?

say "=== Read-only GitHub transport probe ==="
if git -C "$PWD" ls-remote --heads origin android-pc; then
  say "RESULT=PASS: Git can execute its transport helper and query origin."
  say "Next: git fetch origin android-pc && git pull --ff-only origin android-pc"
else
  rc=$?
  say "RESULT=FAIL: git ls-remote failed with exit $rc."
  say "Keep this output; do not reset, clean, reclone, or reinstall Termux yet."
  exit "$rc"
fi
