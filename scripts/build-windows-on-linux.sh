#!/usr/bin/env bash
# Cross-builds the Buzz Desktop Windows installer (NSIS) on Linux.
# See docs/windows-local-build.md.
#
# Usage: VERSION=1.0.19 scripts/build-windows-on-linux.sh
#
# VERSION must be above the Buzz installed on Windows, or the installer offers
# a downgrade. tauri.conf.json lags the release tags (it said 1.0.1 when
# desktop-v1.0.18 was out): take the newest desktop-v* tag this source
# contains, plus one.
set -euo pipefail
VERSION=${VERSION:?set VERSION above the installed Buzz, e.g. VERSION=1.0.19}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TARGET=x86_64-pc-windows-msvc
OUT=$ROOT/target/windows-installer
export PATH=$HOME/.local/bin:$HOME/.cargo/bin:$PATH
# Node 24.23.0 from the nodejs.org tarball, if installed that way.
[ -d "$HOME/.local/node-v24.23.0-linux-x64/bin" ] && PATH=$HOME/.local/node-v24.23.0-linux-x64/bin:$PATH

cd "$ROOT"
# cargo-xwin's settings (clang-cl, lld-link, the MSVC CRT and Windows SDK) for
# every cargo call, including the build scripts' own `cargo build/install
# --target` for buzz-agent-command and the buzz CLI.
eval "$(cargo xwin env --target "$TARGET")"

pnpm install --frozen-lockfile
rm -f target/"$TARGET"/release/bundle/nsis/*.exe
pnpm tauri build --target "$TARGET" --no-sign --bundles nsis \
  --config "{\"version\":\"$VERSION\"}" -- --locked

mkdir -p "$OUT"
for f in target/"$TARGET"/release/bundle/nsis/*.exe; do
  name=$(basename "$f"); name=${name// /_}; name=${name/Buzz_Foundation/Buzz_foundation}
  cp -v "$f" "$OUT/$name"
done
(cd "$OUT" && sha256sum ./*.exe > SHA256SUMS && cat SHA256SUMS)
