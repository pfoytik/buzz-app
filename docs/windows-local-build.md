# Building this fork's Windows installer

This branch (`goose-any-member`) changes Buzz Desktop so that your **Goose** agent also does
work for **people** who mention it in a chat **you are a member of**. Upstream Buzz only lets
the agent's owner direct it.

Still ignored, as upstream:
- mentions from other people's agents (their messages carry an `auth` tag);
- mentions in a chat you are not in, such as someone's private DM to the agent alone;
- workflow mentions Buzz already refuses.

Other agent types (Claude Code, Codex, Pi, custom ACP) are unchanged and stay owner-only.

Only the computer that hosts the agent needs this build: the check runs in its desktop app.
Colleagues keep the normal Buzz.

> **Goose runs commands as you.** Anyone in those chats can now direct the agent. Turn off
> Goose's developer/shell extension for this agent, especially if it uses an ordinary model.

## Option A: cross-build on Linux (used for 1.0.19, 2026-12-14)

Tauri calls this experimental; it worked for this app. Tested on Ubuntu 24.04.

Once:

```bash
sudo apt install clang lld llvm nsis cmake ninja-build unzip
curl -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal --default-toolchain 1.100.1
~/.cargo/bin/rustup target add x86_64-pc-windows-msvc
~/.cargo/bin/cargo install --locked cargo-xwin
mkdir -p ~/.local/bin && ln -sf /usr/bin/clang ~/.local/bin/clang-cl   # Ubuntu ships no clang-cl
# Node 24.23.0 on PATH (e.g. the nodejs.org tarball), then:
npm install -g pnpm@11.28.8
```

The first `cargo xwin` run downloads Microsoft's CRT and Windows SDK, under Microsoft's licence.

Build:

```bash
VERSION=1.0.19 scripts/build-windows-on-linux.sh
```

The installer and a `SHA256SUMS` land in `target/windows-installer/`. The first build takes
20–40 minutes, later ones a few.

`VERSION` must be above the Buzz installed on Windows. `tauri.conf.json` is not bumped by
releases (they set the version from their tag), so without it the installer reads as a
downgrade. Use the newest `desktop-v*` tag the source contains, plus one:

```bash
git tag --merged HEAD --list 'desktop-v*' --sort=-v:refname | head -1
```

## Option B: build on Windows

Prerequisites: Git for Windows, Visual Studio 2022 Build Tools ("Desktop development with C++"),
Rust from rustup.rs (`rust-toolchain.toml` picks 1.100.1), Node.js 24.23.0 and
`npm install -g pnpm@11.28.8`. In Git Bash:

```bash
pnpm install --frozen-lockfile
pnpm tauri build --no-sign --bundles nsis --config '{"version":"1.0.19"}' -- --locked
```

The installer is in `target\release\bundle\nsis\`.

## Installing

1. Quit Buzz. Optionally back up `%APPDATA%\xyz.block.buzz.desktop` and
   `%LOCALAPPDATA%\xyz.block.buzz.desktop`.
2. Run the installer; SmartScreen warns that it is unsigned (More info, Run anyway).
3. It offers to uninstall the older version first. Either choice keeps your data, as long as
   **"Delete the application data"** stays unticked if the uninstaller shows it.

Same app identifier as the official build, so settings, sign-in (Credential Manager) and agents
carry over.

## Limits

- **No auto-updater**: it is registered only when the release signing key and update feed are
  set at build time. To pick up a Buzz release, rebase this branch on upstream and rebuild with a
  higher `VERSION`; reinstalling the official Buzz undoes the change.
- **Sign-in servers**: self-built apps trust only Buzz's built-in sign-in server. A community
  that signs in through its own server needs `BUZZ_BUILD_FEDERATED_IDENTITY_CONFIG` at build time.
- **Key backup**: the official build sets `BUZZ_NSEC_BACKUP_SERVICE_URL`; this one does not, so
  the key-backup feature may be unavailable. The key itself stays in Credential Manager.

## Keeping up with upstream

```bash
git remote add upstream https://github.com/block/buzz-app.git   # once
git fetch upstream
git rebase upstream/main goose-any-member
pnpm vitest run src/bundled/goose/runtime.test.ts   # the 4 "local patch" tests
```
