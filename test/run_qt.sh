#!/usr/bin/env bash
# Run the hikap Qt backend test offscreen: ./run_qt.sh [path/to/cljn-qt]
# Needs Qt 6 Widgets (pkg-config), patchelf for a Nix jank on a non-Nix host,
# and the sibling reakt checkout. The Nix jank is copied and patched into
# ${JQT_SYS:-/tmp/jank-sys} the way cljn-qt/build.sh does.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
qt_dir=${1:-$here/../../cljn-qt}
JANK=${JANK:-jank}
flags=(-D QT_NO_KEYWORDS)
for f in $(pkg-config --cflags --libs Qt6Widgets); do
  case $f in
    -I*|-D*|-L*) flags+=("${f:0:2}" "${f:2}") ;;
    -l*) flags+=("$f") ;;
  esac
done
jank_real=$(readlink -f "$(command -v "$JANK")")
if [[ $jank_real == /nix/store/* ]]; then
  nix_bin=$(dirname "$jank_real")
  sys=${JQT_SYS:-/tmp/jank-sys}
  if [[ ! -x $sys/bin/.jank-wrapped || $sys/bin/.jank-wrapped -ot $nix_bin/.jank-wrapped ]]; then
    mkdir -p "$sys/bin"
    install -m 755 "$nix_bin/.jank-wrapped" "$sys/bin/.jank-wrapped"
    rpath=$(patchelf --print-rpath "$sys/bin/.jank-wrapped")
    patchelf --set-interpreter /lib64/ld-linux-x86-64.so.2 \
             --set-rpath "/usr/lib64:$rpath" "$sys/bin/.jank-wrapped"
    ln -sfn "$(dirname "$nix_bin")/lib" "$sys/lib"
    { sed '$d' "$nix_bin/jank"; echo "exec \"$sys/bin/.jank-wrapped\" \"\$@\""; } > "$sys/bin/jank"
    chmod +x "$sys/bin/jank"
  fi
  JANK=$sys/bin/jank
  export JANK_EXTRA_FLAGS=" -Wl,--allow-shlib-undefined -Wl,--dynamic-linker=/lib64/ld-linux-x86-64.so.2${JANK_EXTRA_FLAGS:+ $JANK_EXTRA_FLAGS}"
fi
export QT_QPA_PLATFORM=${QT_QPA_PLATFORM:-offscreen}
cd "$qt_dir"
out=$(timeout "${HIKAP_QT_TIMEOUT:-280}" "$JANK" "${flags[@]}" -I src -L /usr/lib64 \
  --module-path "src:$here/src:$here/test:$here/../reakt/src" \
  run-main native-hikap-qt 2>&1) || { printf '%s\n' "$out"; echo "run_qt: failed" >&2; exit 1; }
printf '%s\n' "$out"
grep -q '^hikap qt backend passed$' <<<"$out" || { echo "run_qt: did not report success" >&2; exit 1; }
