DTTCH V8 RC2 - includes RC1 UI and reconnect changes.
Run python Apply-V8.py from project root then Build-Windows.cmd.
Supports original uploaded source or RC1. Backup path printed on apply.
Rollback: python Apply-V8.py --rollback BACKUP_DIRECTORY
QoS: predictive 10% bitrate reduction for rising queue samples, existing cooldown and limits preserved.
File transfer: 256 KiB generic disk blocks, compressed extensions, safe compression fallback.
No server changes. Update both endpoints for testing. Rust tests added but not executed: toolchain unavailable. Windows build and throughput/latency benchmarks pending.
