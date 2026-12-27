# WinReceipt

Generate an itemized before-and-after software installation receipt.

**0.1.0 · Experimental · MIT**

## Build and try

Use stable Rust 1.85+ and Windows x64. JSON analysis also runs on Linux. Try the included synthetic data first.

```powershell
cargo test --locked
cargo build --locked --release
.\target\release\winreceipt.exe before.json after.json
```

## Live Windows inventory

Run `.\capture.ps1 first.local.json` in Windows PowerShell. Use another unique filename for each capture. Replace the sample paths above with your snapshots. The collector reads uninstall entries, startup commands, service paths, desktop and Start menu shortcut targets, PATH and resource usage. It creates a new file and does not change settings. Access restrictions can omit entries. Reports may contain private paths and command lines. Keep them local.

Capture just before starting an installer and again after it exits. Counts cover observed inventory changes only. Unwatched file writes and arbitrary registry changes are outside the collector.

Add `-WatchFolder C:\Example` to both captures to compare filenames, lengths and modification times recursively. Store snapshots outside that folder. File contents are never copied. Changes preserving size and timestamp may be missed.
