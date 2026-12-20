# PS3 Router NET Server — RGL Retro Gaming Lab

**English | [Polski](README.pl.md)**

Stream your own PS3 ISO backups directly from a USB drive attached to an ASUS router. The router runs ps3netsrv itself; no PC, NAS or Raspberry Pi needs to remain powered on during gameplay.

> Tested reference: ASUS TUF Gaming BE3600, stock ASUSWRT 3.0.0.6.102_40338, Linux 4.19.294 (AArch64), ps3netsrv 20250803, webMAN MOD 1.47.50, NTFS and wired Ethernet. RGL observation: 2026-12-19. Router-native automatic startup after reboot was **not** verified. This is a community guide, not ASUS or Sony support.

## 0. What you need

- A compatible ASUS router with a USB port, local SSH access, writable persistent /jffs and an AArch64 Linux userspace/kernel capable of running the specified executable. Other models/firmware are untested; ARMv7, MIPS and x86 need different binaries.
- A USB drive with your own legally made, compatible ISO backups; back up the disk before working. Existing NTFS is fine on the reference model.
- A PS3 that already has compatible CFW or HEN/Cobra and webMAN MOD installed and working (activate HEN after a console reboot if required).
- A computer on the same trusted home LAN for initial setup. macOS Terminal, Linux shell or Windows WSL with SSH, curl, unzip and tar. On Ubuntu/WSL install missing tools with `sudo apt install openssh-client curl unzip tar binutils coreutils`. Do not run these commands on the router.
- An Ethernet cable from the PS3 to a LAN port on the router. No port forwarding, no WAN SSH, no guest access.

## 1. Understand the connection

```mermaid
flowchart LR
 PC[Computer: SMB file management] -->|SMB over LAN| R[ASUS router]
 D[(USB drive: NTFS)] --- R
 R -->|ps3netsrv TCP 38008| P[PS3: webMAN MOD /net0]
```

SMB is for copying files from the computer; PS3 uses the separate ps3netsrv protocol. It does not mount SMB as a game drive. The PC may be turned off after setup.

## 2. Download this guide

On GitHub click **Code → Download ZIP**. Extract it, open Terminal in the extracted folder (macOS: type `cd ` then drag that folder into Terminal and press Enter; Linux/WSL: use `cd /path/to/folder`). Run `ls`; you should see README.md, README.pl.md, router and scripts. All commands below assume this working directory unless stated otherwise.

## 3. Prepare the USB drive without formatting

Connect the drive to the ASUS USB port. Open the router web UI at its LAN gateway address (e.g. https://192.168.1.1; your address may differ). Sign in. Check that the drive is recognized. Use a powered enclosure if the drive needs more power than the router USB port can deliver.

If your current NTFS drive works, **do not format it**. Give the volume a simple label such as PS3_DATA if you are preparing a new drive; existing volumes do not need renaming. Create folders at the top level, using the exact names:

```text
PS3_DATA/
  PS3ISO/    ← your compatible PS3 .iso files
  PSXISO/    ← optional PS1 images
  PS2ISO/    ← optional PS2 images; listing ≠ playable over network
  THEMES/    ← optional; not a PS3 game folder
```

Start with one known-good PS3 ISO. Do not copy game files while the same game is mounted or running. PS2 behavior depends on console/firmware; this guide validates PS3 ISO streaming, not PS2 streaming, PS1 compatibility or every title.

## 4. Optional: enable SMB for easy file copying

In ASUSWRT choose **USB Application → Servers Center → Network Place (Samba) Share / Cloud Disk** (labels vary). Enable sharing, disable guest login, create/use an authorized account and grant read/write only to folders you want to manage. Apply. Keep SMB on LAN.

- macOS: Finder → Go → Connect to Server (Cmd+K), enter `smb://192.168.1.1`, sign in and choose the shared folder.
- Windows: File Explorer address bar → `\\\\192.168.1.1` (two leading backslashes), sign in.
- Linux: file manager → `smb://192.168.1.1`.

Copy one small test file, read it back, then delete just that test file. If SMB is inaccessible, fix this before copying large files. SMB credentials are not PS3NETSRV credentials.

## 5. Find addresses and check router compatibility

On PS3: Settings → Network Settings → Settings and Connection Status List. Note the PS3 IP and default router address. Reserve the PS3 address in ASUSWRT **LAN → DHCP Server → Manually Assigned IP** (wording varies); use its own MAC address. The example uses router 192.168.1.1 and PS3 192.168.1.50; replace both with yours.

In ASUSWRT **Administration → System** enable SSH for **LAN only**, preferably SSH public-key authentication. Do not enable Telnet or WAN SSH. In Terminal:

```sh
ssh admin@192.168.1.1
```

Replace admin with your actual router username. Verify the host key fingerprint with a trusted source before accepting a new host; do not disable host-key checking. On the router run:

```sh
uname -m
uname -r
grep ' /jffs ' /proc/mounts
grep ' /tmp/mnt/' /proc/mounts
df -h /jffs
exit
```

Expected reference: aarch64, kernel 4.19.294, writable /jffs with free space, and an NTFS volume at /tmp/mnt/PS3_DATA. Find your actual mount path in the output, not merely the volume name. Stop if SSH, CPU architecture, persistent writable storage, or mounted disk cannot be confirmed. Do not flash firmware or format /jffs to force compatibility.

## 6. Get the exact upstream binary

From your **computer**, in the guide folder:

```sh
sh scripts/fetch-ps3netsrv.sh
```

This downloads the original [jhonathanc 20250803 AArch64 release](https://github.com/jhonathanc/ps3netsrv/releases/tag/20250803), verifies the ZIP, IPK and extracted executable against the reference SHA-256 values, and writes `downloads/ps3netsrv`. It extracts only the program from the OpenWrt package. **Do not install the IPK or its OpenWrt init/config files on stock ASUSWRT.** No firmware changes.

Expected executable SHA-256:

`c4ccf1ec57b40bea1e919590e613f87f396dc7c031cb48ad7226e05230f2f935`

This exact checksum matches the binary recovered from RGL's working router. If a checksum differs, stop. The upstream GPLv3 program is not bundled here; follow its source/licensing links below.

## 7. Configure and install

Open `router/settings.conf` in a plain text editor. Change DATA_ROOT to the actual mount path and PS3_IP to the reserved console IPv4 address. Leave PORT=38008. Use a path without spaces; the supplied start script checks /proc/mounts literally. Save as plain text with LF line endings.

Review the two scripts, then run on your computer:

```sh
sh scripts/install.sh admin@192.168.1.1
```

Use your real SSH username and router address. You may be prompted for the router password multiple times unless a trusted SSH key is configured. The installer checks architecture, JFFS and mount, copies the executable, configuration and start script to /jffs/rgl-ps3netsrv, refuses to overwrite different files already present, and invokes the start script. It does not format storage or edit firmware settings. If any step fails, stop and read the output.

Expected: a TCP listener on 38008. Check from your computer:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh status'
ssh admin@192.168.1.1 'tail -n 30 /tmp/rgl-ps3netsrv.log'
```

Optionally `nc -vz 192.168.1.1 38008` verifies TCP reachability only, not ISO mounting. The server's allowed client IP is restricted to the PS3; the TCP probe may be accepted and then closed. Do not expose TCP 38008 to WAN. The protocol is not an authenticated/encrypted file share; use a trusted LAN and a dedicated drive.

## 8. Configure webMAN MOD on PS3

Start the router server first. On the computer, open the PS3's webMAN interface using its actual IP, e.g. `http://192.168.1.50/setup.ps3`. Alternatively on the console use webMAN Games → webMAN Setup.

1. Find **Scan for content** and enable PS3 ISO scanning.
2. Enable the first remote server entry (PS3NETSRV #1 / NET0).
3. Host/IP: router's LAN IP (example 192.168.1.1). Port: **38008**. Not the PS3's own address, and not an SMB URL.
4. Save settings. Refresh the games list using webMAN Games → Refresh (or `http://192.168.1.50/refresh.ps3`). Allow scanning to finish; refresh/reload XMB or reboot PS3 if the plugin requests it.
5. On the computer open `http://192.168.1.50/net0/` and check that PS3ISO is listed. If the server timed out during scanning, re-enable NET0 and refresh/reboot after fixing it.
6. On XMB choose **webMAN Games → PLAYSTATION®3** (label varies), choose the known-good ISO, then launch the mounted disc icon. Verify it actually starts and plays.

The virtual path /net0 points to the root on the router. The sample values also appear in [router/webman-settings.txt](router/webman-settings.txt). Do not replace a webMAN binary configuration file with that text: it is a checklist.

## 9. Restart, stop and update safely

The executable and scripts persist in /jffs, but the process does not survive a router reboot. On the reference stock ASUSWRT no native boot hook was verified. After the drive mounts, run from your computer:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh start'
```

You can run it repeatedly: an already-running instance with the matching configuration is left alone. For a controlled shutdown, unmount the virtual game on PS3, exit the game, then run:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh stop'
```

Only this managed process is targeted. Use the ASUS UI's safe removal before physically unplugging the disk. If you change the reserved PS3 IP or mount name, stop with the old config first, back up your config, edit settings.conf on the router, start again and refresh webMAN. The installer deliberately refuses different existing files. Do not kill unrelated services or remove JFFS wholesale.

Optional automation: a trusted always-on LAN host can run the exact start command after the router returns; use verified host keys and a dedicated SSH key, never embed credentials. Router-native hooks differ between ASUSWRT and Asuswrt-Merlin; do not assume Merlin's services-start/post-mount hooks exist on this stock router. Native autostart is outside the tested reference.

## 10. Troubleshooting / success checklist

| Symptom | What to check |
|---|---|
| SSH fails | Correct gateway/username, LAN-only SSH enabled, trusted host key, same LAN. |
| Exec format error | Wrong CPU binary; run uname -m. |
| Not found despite file present | Wrong executable/ABI or dynamic loader; use verified static AArch64 binary. |
| PS3_DATA not mounted | Use actual path from /proc/mounts; wait for USB mount, check power/filesystem. |
| Port occupied | Inspect netstat -ln and the existing process; do not terminate unknown processes. |
| /net0 empty | Server running, PS3 IP reservation/filter, correct server address and enabled NET0. |
| ISO not listed | Exact PS3ISO folder, correct ISO, content scan enabled, refresh XMB. |
| Game freezes | Ethernet, correct ISO, drive/power, router CPU/load; test another known-good title. Not all titles guaranteed. |
| Lost after router reboot | Run the start command after USB mount; verify NET0 and refresh. |
| SMB works but games don't | SMB and PS3NETSRV are different protocols. Check TCP 38008 and webMAN. |

Final check: one ISO is visible in /net0/PS3ISO, mounts in XMB, launches, and SMB still allows authorized file management. Turn off the setup computer and verify streaming still works. Record router firmware and webMAN versions before reporting an issue.

## Credits and safety

- [ps3netsrv source and documentation (aldostools)](https://github.com/aldostools/ps3netsrv)
- [Exact upstream package (jhonathanc)](https://github.com/jhonathanc/ps3netsrv/releases/tag/20250803) and [OpenWrt packaging](https://github.com/jhonathanc/ps3netsrv-openwrt)
- [webMAN MOD](https://github.com/aldostools/webMAN-MOD) and [PS3 NET Server wiki](https://github.com/aldostools/webMAN-MOD/wiki/~-PS3-NET-Server)
- [ASUS BE3600 specifications](https://www.asus.com/networking-iot-servers/wifi-routers/asus-gaming-routers/tuf-gaming-be3600/techspec/) and [official SMB setup](https://www.asus.com/support/faq/1011279/)

Use only your own lawfully made backups/homebrew, consistent with local law. No game images, keys, private router configuration or passwords are included. RGL does not claim authorship of ps3netsrv or webMAN MOD. The upstream IPK reports GPLv3; its program is downloaded directly from the original release, not redistributed here. The scripts are derived from RGL's tested setup, generalized and checked off-device; different firmware may behave differently. See [VALIDATION.md](VALIDATION.md) for what was and was not tested.


## Optional USB HDD hibernation

[Native ASUS USB idle configuration and qualification](HDD-HIBERNATION.md) · [Polski](HDD-HIBERNATION.pl.md). Physical standby and wake-up remain unverified.
