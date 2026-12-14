# Orca Loom desktop

Parallel macOS shell for Orca. It does not replace `src/main`, `src/preload`, or `src/renderer`. Electron and the web client keep their current entry points.

The window is a [TelegramMessenger/Loom](https://github.com/TelegramMessenger/Loom) document (`Documents/shell.loom`) hosted by `host/`. Layout numbers, theme hex values, and the IPC channel names they mirror live in `protocol/` and `Sources/OrcaLoomCore`. A desktop bridge speaks newline-delimited JSON frames (`Sources/OrcaLoomBridge`). Nothing in the Electron main process consumes those frames yet.

The parity table is [`docs/loom-parity-report.md`](../../docs/loom-parity-report.md).

## Checks that run without a Mac

```sh
node native/loom/scripts/check-loom-contract.mjs
cd native/loom && swift test
cd native/loom/check && swift run -c release orca-loom-check ../Documents/shell.loom
```

`swift test` covers layout, theme hex, shortcuts, the snapshot, and the JSON frame codec. `orca-loom-check` compiles `shell.loom` with LoomCompiler and fails if the compiler reports a warning. Neither one opens a window.

## macOS build and run

From the repository root, with Swift 6 and Xcode 16 or newer:

```sh
cd native/loom && swift test
cd native/loom/host && swift build -c release
native/loom/scripts/macos-run.sh
native/loom/scripts/macos-run.sh --socket /tmp/orca-loom.sock
```

Window material is the snapshot field `material`: `off`, `blur`, or `translucent`. It is not a CLI flag.

After `swift build -c release --product loomc` in a checkout of TelegramMessenger/Loom:

```sh
loomc check native/loom/Documents
loomc test native/loom/Documents/shell.loom --trust app
loomc shot native/loom/Documents/shell.loom /tmp/orca-loom-shell.png --dark
loomc shot native/loom/Documents/shell.loom /tmp/orca-loom-shell-light.png
```
```

`scripts/macos-run.sh` builds the host and opens the fixture snapshot. Pass `--socket <path>` to connect a newline JSON bridge. The host sends `pty:write`, `worktrees:create`, and `nativeChat:send`. It appends inbound `pty:data` events to the terminal transcript.

Loom is pinned to `807243a9130147713cc12ff1c9c9e2dcf3e2a189` in `host/Package.swift`.
