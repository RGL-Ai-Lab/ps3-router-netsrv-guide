# ASUS USB HDD hibernation

Reference: TUF-BE3600, stock ASUSWRT 3.0.0.6.102_40338, WD My Book USB bridge 1058:111d. Configuration verified; physical standby and wake-up NOT verified.

Use the native USB disk idle setting in ASUSWRT if available. Set 30 minutes. Do not change settings during gameplay or file transfers. Record previous values before applying.

## Read-only checks over existing LAN SSH

```sh
nvram get usb_idle_enable
nvram get usb_idle_timeout
nvram get usb_idle_exclude
ps | grep '[s]d-idle'
cat /proc/diskstats
netstat -ln
```

Reference values: enable=1, timeout=1800, exclude empty; one native sd-idle-2.6 process with -i 1800. On this firmware the UI applies changes via NVRAM commit and restart_usb_idle. Prefer the UI; do not assume these internal settings are portable. Restore the recorded previous settings through the UI if necessary.

## Qualification

Identify the correct disk in /proc/diskstats. Compare read/write and in-flight counters every 30 seconds for at least 30 minutes after the last change. These kernel counters do not prove mechanical standby. SCSI running, LED behavior and REQUEST SENSE No Sense are also inconclusive. Use a suitable non-waking power measurement or observe cessation of spindle vibration/sound. Only after confirmed standby, read an existing file over SMB and record wake latency. Test PS3NETSRV separately using an actual PS3, never interrupt a running game. Background indexing and clients may prevent idle.

Do not force STOP, install competing idle daemons, reboot the router or unplug a mounted drive. No SMART/ATA power-state utility was available on the reference router.

## Evidence (20 December 2026)

Configuration and daemon verified; SMB TCP 445 and PS3NETSRV TCP 38008 listening. Six samples over 150 seconds showed unchanged read/write counters and zero in-flight I/O. This observation was shorter than the configured timeout. Mechanical standby, wake latency, SMB/PS3 wake, reboot persistence and PS3NETSRV native autostart remain unverified. No full PASS claimed.
