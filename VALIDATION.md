# Validation / Zakres weryfikacji

## Reference deployment — 19 December 2026

- Hardware: ASUS TUF Gaming BE3600, stock ASUSWRT 3.0.0.6.102_40338; kernel Linux 4.19.294, AArch64.
- Storage: existing NTFS USB volume, mounted under /tmp/mnt; PS3ISO, PS2ISO, PSXISO and THEMES directories. No formatting.
- Server: upstream ps3netsrv 20250803, static AArch64 executable, TCP 38008, client IP filter. Persistent binary and recovery script stored under /jffs/rgl-ps3netsrv. Read-only inspection found the currently running reference instance launched from /tmp/rgl-ps3netsrv; both executable copies have the same verified SHA-256. The public installer targets a fresh installation under /jffs. It will refuse a port already occupied by the older running instance.
- PS3: webMAN MOD 1.47.50, first network server enabled, /net0 mapping, wired Ethernet.
- Reference records confirm a working network mapping and SMB access. They do not certify every game, PS2 streaming, native boot hooks, other routers or firmware.
- Recovered original OpenWrt IPK (GPLv3 metadata) and independently downloaded identical upstream ZIP. Extracted executable SHA-256 matches the router recovery archive.

| Artifact | SHA-256 |
|---|---|
| Upstream ZIP | `3870f825052287f6df81c9f4ceed5d7298534efdf93b9053f88494f68f303d8e` |
| IPK | `ac047ad2024ae1caa4a4e72ea3d552e3720100a63cd1918a4e7b251e70926af4` |
| Static ARM64 executable | `c4ccf1ec57b40bea1e919590e613f87f396dc7c031cb48ad7226e05230f2f935` |

Upstream: https://github.com/jhonathanc/ps3netsrv/releases/tag/20250803


## Publication checks — 19 December 2026

| Check | Result |
|---|---|
| Public repository ZIP retrieved on macOS and Debian | PASS |
| POSIX shell syntax (all three scripts) | PASS |
| macOS: fetch script, genuine upstream ZIP/IPK, exact executable checksum | PASS |
| Debian: fetch script using an isolated Python ZIP adapter because unzip was absent; GNU tar/ar path and hashes | PASS |
| Installer with local mock SSH and isolated temporary filesystem: initial copy, identical rerun, rejection of modified config | PASS (simulated, no router writes) |
| Live reference router: AArch64, NTFS read/write mount, matching RAM and JFFS executable hashes, TCP 38008 listener | PASS (read-only) |
| Live PS3 webMAN /net0/ lists PS3ISO | PASS (read-only) |
| Fresh physical deployment of the new public wrapper / automatic ASUSWRT boot | NOT TESTED |

PL: pobranie publicznego ZIP-a i skryptu, wszystkie trzy sumy SHA-256, składnia sh oraz test instalatora z symulowanym SSH przeszły poprawnie. Aktualnie działający router i widoczność PS3ISO na PS3 potwierdzono ponownym odczytem bez modyfikacji urządzeń. Test na Debianie użył tymczasowego adaptera ZIP (brak unzip). Nie przeprowadzano nowej instalacji ani restartu fizycznego routera na potrzeby publikacji.

## Public guide versus live deployment

The example IPs are generic. No private recovery archive, credentials, personal network settings, games or third-party binaries are committed. The public scripts generalize the reference shell script; do not assume they have been tested on every physical router. The reference setup is not changed by publishing this guide. A fresh physical installation and native router reboot autostart are not certified.

## PL

Powyższa konfiguracja referencyjna działała w RGL. Sumy SHA-256 oryginalnego wydania i wyodrębnionej binarki potwierdzają zgodność z kopią odzyskiwania. Przykładowe adresy IP są uniwersalne; nie publikujemy prywatnych konfiguracji, haseł, obrazów gier ani binariów. Publiczne skrypty są uogólnieniem sprawdzonej konfiguracji; instalacja od zera tym nowym instalatorem na prawdziwym routerze i natywny autostart po restarcie nie są potwierdzone. Nie gwarantujemy działania każdej gry i każdego modelu routera.
