# PS3 Router NET Server — poradnik RGL Retro Gaming Lab

**Polski | [English](README.md)**

Chcesz uruchamiać własne kopie ISO gier PS3 z dysku USB podłączonego do routera? Router sam pełni funkcję serwera ps3netsrv. Komputer służy wyłącznie do konfiguracji i kopiowania plików. Nie musi działać podczas grania.

> Konfiguracja referencyjna RGL z 19.12.2026: ASUS TUF Gaming BE3600, fabryczny ASUSWRT 3.0.0.6.102_40338, Linux 4.19.294 (AArch64), ps3netsrv 20250803, webMAN MOD 1.47.50, dysk NTFS i Ethernet. Natywny autostart po restarcie routera nie został potwierdzony. To niezależny poradnik, nie instrukcja producenta.

## 0. Co przygotować

- Router ASUS z USB, lokalnym SSH, zapisywalną pamięcią /jffs i zgodnym środowiskiem Linux AArch64. Inne modele i firmware nie były testowane. ARMv7, MIPS i x86 wymagają innych binariów.
- Dysk USB z własnymi legalnie wykonanymi, zgodnymi obrazami ISO. Najpierw wykonaj kopię danych. Działający NTFS zostaje.
- PS3 z wcześniej działającym, zgodnym CFW lub HEN/Cobra oraz webMAN MOD. Po restarcie PS3 aktywuj HEN, jeśli wymaga tego konfiguracja.
- Komputer w tej samej zaufanej sieci domowej. Terminal macOS/Linux albo WSL na Windows, z narzędziami SSH, curl, unzip i tar. W Ubuntu/WSL brakujące programy zainstalujesz poleceniem `sudo apt install openssh-client curl unzip tar binutils coreutils`. To polecenie wykonuje się na komputerze, nie routerze.
- Kabel Ethernet: PS3 → port LAN routera. Nie przekierowuj portów, nie włączaj SSH od WAN ani dostępu gościa.

## 1. Jak to działa?

```mermaid
flowchart LR
 K[Komputer: kopiowanie po SMB] -->|LAN SMB| R[Router ASUS]
 D[(Dysk USB NTFS)] --- R
 R -->|TCP 38008 ps3netsrv| P[PS3: webMAN MOD /net0]
```

SMB służy do kopiowania danych z komputera. PS3 korzysta z osobnego protokołu PS3NETSRV; nie montuje bezpośrednio udziału SMB jako napędu gier.

## 2. Pobierz ten poradnik

Na GitHubie kliknij **Code → Download ZIP**. Rozpakuj ZIP. Otwórz Terminal w rozpakowanym katalogu: na Macu wpisz `cd ` (ze spacją), przeciągnij katalog do Terminala i naciśnij Enter. Na Linuxie/WSL użyj `cd /sciezka/do/katalogu`. Wpisz `ls`. Powinieneś widzieć README.md, README.pl.md, router i scripts. Dalsze polecenia wykonuj w tym katalogu na komputerze, chyba że wyraźnie zaznaczono inaczej.

## 3. Przygotuj dysk — bez formatowania

Podłącz dysk do USB routera. Otwórz panel ASUSWRT w przeglądarce pod adresem LAN routera (przykładowo https://192.168.1.1). Zaloguj się i sprawdź, czy router widzi dysk. Jeżeli dysk potrzebuje więcej prądu niż port USB zapewnia, użyj zasilanej obudowy.

Jeżeli masz działający NTFS, **nie formatuj dysku**. Dla nowego dysku wygodna jest prosta etykieta PS3_DATA; istniejącego nie trzeba zmieniać. W katalogu głównym dysku utwórz foldery o dokładnych nazwach:

```text
PS3_DATA/
  PS3ISO/    ← własne zgodne obrazy PS3 .iso
  PSXISO/    ← opcjonalnie obrazy PS1
  PS2ISO/    ← opcjonalnie obrazy PS2; widoczność ≠ grywalność
  THEMES/    ← opcjonalnie motywy; nie jest to folder gier PS3
```

Na początek użyj jednego sprawnego obrazu PS3. Nie nadpisuj ISO podczas jego uruchamiania. Ten poradnik dotyczy streamingu PS3 ISO; nie obiecujemy uruchamiania wszystkich gier, PS1 czy PS2 przez sieć.

## 4. Udostępnij dysk komputerowi przez SMB (opcjonalne)

W panelu ASUS: **USB Application → Servers Center → Network Place (Samba) Share / Cloud Disk** (nazwy mogą różnić się zależnie od języka i firmware). Włącz udostępnianie, wyłącz logowanie gości, utwórz/użyj autoryzowanego konta i daj mu odczyt/zapis (R/W) wyłącznie do potrzebnych katalogów. Zapisz.

- macOS: Finder → Idź → Połącz z serwerem (Cmd+K), wpisz `smb://192.168.1.1`, zaloguj się i wybierz udział.
- Windows: pasek adresu Eksploratora → `\\\\192.168.1.1` (dwa początkowe ukośniki wsteczne), zaloguj się.
- Linux: menedżer plików → `smb://192.168.1.1`.

Skopiuj niewielki plik testowy, odczytaj go i usuń tylko ten plik testowy. Jeżeli udział nie działa, popraw to przed kopiowaniem dużych obrazów. Dane logowania SMB nie są danymi PS3NETSRV.

## 5. Sprawdź adresy IP i zgodność routera

Na PS3 wejdź w Ustawienia → Ustawienia sieci → Lista ustawień i stanu połączenia. Zanotuj adres IP PS3 i adres bramy/routera. W ASUSWRT w **LAN → DHCP Server → Manually Assigned IP** (nazwy mogą się różnić) przypisz konsoli stały adres DHCP według jej własnego MAC.

W tym poradniku router ma przykładowy adres 192.168.1.1, a PS3 192.168.1.50. **Zastąp je swoimi adresami**.

W ASUSWRT przejdź do **Administration → System** i włącz SSH wyłącznie **LAN only**. Najlepiej użyć własnego klucza publicznego SSH. Nie włączaj Telnetu ani SSH od WAN. Na komputerze wpisz:

```sh
ssh admin@192.168.1.1
```

Zamiast admin wpisz swój login do routera. Przy pierwszym połączeniu sprawdź odcisk klucza hosta z zaufanym źródłem; nie wyłączaj tej kontroli. Po zalogowaniu jesteś w terminalu routera. Wpisz kolejno:

```sh
uname -m
uname -r
grep ' /jffs ' /proc/mounts
grep ' /tmp/mnt/' /proc/mounts
df -h /jffs
exit
```

W konfiguracji RGL wynik to aarch64, kernel 4.19.294, zapisywalne /jffs z wolnym miejscem, NTFS zamontowany w /tmp/mnt/PS3_DATA. Odczytaj rzeczywistą ścieżkę montowania, nie zgaduj na podstawie etykiety. Jeśli nie masz SSH, zgodnej architektury, zapisywalnego /jffs lub zamontowanego dysku — przerwij. Nie flashuj firmware i nie formatuj JFFS w celu obejścia problemu.

## 6. Pobierz dokładnie tę samą wersję ps3netsrv

Na **komputerze**, w katalogu poradnika, wpisz:

```sh
sh scripts/fetch-ps3netsrv.sh
```

Skrypt pobiera oryginalny [pakiet jhonathanc 20250803 AArch64](https://github.com/jhonathanc/ps3netsrv/releases/tag/20250803), sprawdza sumy SHA-256 ZIP, IPK i programu, a następnie zapisuje plik `downloads/ps3netsrv`. Wyodrębnia tylko program. **Nie instaluj pakietu IPK ani skryptów konfiguracyjnych/init OpenWrt na fabrycznym ASUSWRT.** Nie potrzebujesz Entware ani zmiany firmware.

Oczekiwana suma SHA-256 programu:

`c4ccf1ec57b40bea1e919590e613f87f396dc7c031cb48ad7226e05230f2f935`

To suma identyczna z kopią programu działającego na routerze RGL. Jeżeli suma się różni — przerwij. Nie pobieraj przypadkowych binariów.

## 7. Ustaw parametry i zainstaluj serwer

Otwórz plik `router/settings.conf` w zwykłym edytorze tekstu. Zmień DATA_ROOT na rzeczywistą ścieżkę montowania, PS3_IP na stały IPv4 Twojej PS3. Pozostaw PORT=38008. Użyj ścieżki bez spacji (skrypt sprawdza dosłownie /proc/mounts). Zapisz zwykły tekst, z końcami linii LF.

Przeczytaj pliki skryptów i wykonaj na komputerze:

```sh
sh scripts/install.sh admin@192.168.1.1
```

Wstaw własny login i adres routera. Możesz zostać poproszony kilka razy o hasło, jeśli nie używasz klucza SSH. Instalator sprawdza architekturę, JFFS i dysk, kopiuje program, konfigurację i skrypt do /jffs/rgl-ps3netsrv, nie nadpisuje różniących się istniejących plików, a potem uruchamia serwer. Nie formatuje dysku i nie zmienia ustawień firmware.

Oczekiwany rezultat: nasłuch TCP na porcie 38008. Sprawdź:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh status'
ssh admin@192.168.1.1 'tail -n 30 /tmp/rgl-ps3netsrv.log'
```

Opcjonalnie `nc -vz 192.168.1.1 38008` sprawdzi samą dostępność TCP. Filtr IP jest ustawiony na konsolę; połączenie z komputera może zostać zamknięte po zestawieniu. Nie wystawiaj portu 38008 do Internetu. Protokół nie zapewnia uwierzytelnianego i szyfrowanego udziału plików; trzymaj go w zaufanej sieci na dedykowanym dysku.

## 8. Ustaw webMAN MOD na PS3

Najpierw uruchom serwer na routerze. W przeglądarce komputera wpisz adres PS3, np. `http://192.168.1.50/setup.ps3`. Możesz też wejść na konsoli w webMAN Games → webMAN Setup.

1. W sekcji **Scan for content** włącz skanowanie obrazów PS3.
2. Zaznacz pierwsze pole z serwerem zdalnym (PS3NETSRV #1 / NET0).
3. Wpisz adres IP **routera**, np. 192.168.1.1. Port: **38008**. Nie wpisuj IP konsoli ani adresu SMB.
4. Zapisz konfigurację. Odśwież gry przez webMAN Games → Refresh albo `http://192.168.1.50/refresh.ps3`. Poczekaj na skanowanie; odśwież XMB lub zrestartuj PS3, jeśli plugin tego wymaga.
5. Otwórz na komputerze `http://192.168.1.50/net0/`. Powinien być widoczny katalog PS3ISO. Gdy skan przekroczył limit czasu, po naprawie ponownie włącz NET0, odśwież/restartuj konsolę.
6. W XMB wybierz **webMAN Games → PLAYSTATION®3** (nazwa może się różnić), wybierz sprawny obraz ISO, następnie uruchom ikonę zamontowanej płyty. Sprawdź, czy gra naprawdę się uruchamia i działa.

Ścieżka wirtualna /net0 wskazuje katalog główny dysku na routerze. [router/webman-settings.txt](router/webman-settings.txt) to lista ustawień — **nie** plik binarny do podmieniania w PS3.

## 9. Co po restarcie routera? Jak zatrzymać serwer?

Pliki zapisane w /jffs pozostają po zwykłym restarcie, proces nie. W fabrycznym ASUSWRT RGL nie potwierdził natywnego wyzwalacza autostartu. Po zamontowaniu dysku uruchom na komputerze:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh start'
```

To polecenie można bezpiecznie powtarzać: pasujący proces nie jest uruchamiany drugi raz. Aby zatrzymać, najpierw zakończ grę i odmontuj obraz na PS3, następnie wpisz:

```sh
ssh admin@192.168.1.1 '/bin/sh /jffs/rgl-ps3netsrv/start.sh stop'
```

Skrypt celuje tylko w zarządzany proces. Przed wypięciem dysku użyj bezpiecznego odłączania w panelu ASUS. Gdy zmieniasz IP PS3 lub ścieżkę dysku, zatrzymaj serwer ze starą konfiguracją, wykonaj kopię settings.conf, zmień ją na routerze, uruchom serwer i odśwież webMAN. Instalator celowo nie nadpisuje różniących się plików. Nie usuwaj całego JFFS ani nie zatrzymuj cudzych procesów.

Opcjonalnie zaufane urządzenie działające całodobowo w LAN może wykonywać to polecenie po powrocie routera, za pomocą własnego klucza SSH i zweryfikowanego klucza hosta. Nie zapisuj haseł w skryptach. Mechanizmy services-start/post-mount w Asuswrt-Merlin nie są gwarantowane w fabrycznym ASUSWRT. Natywny autostart nie należy do sprawdzonej konfiguracji.

## 10. Gdy coś nie działa

| Problem | Co sprawdzić |
|---|---|
| SSH nie działa | Adres bramy, login, SSH LAN only, klucz hosta i ta sama sieć. |
| Exec format error | Niewłaściwa architektura; uname -m. |
| Not found mimo pliku | ABI lub brak dynamicznego loadera; użyj zweryfikowanego statycznego programu AArch64. |
| PS3_DATA not mounted | Ścieżka z /proc/mounts, zasilanie USB, montowanie i stan systemu plików. |
| Port zajęty | netstat -ln i istniejący proces; nie zabijaj nieznanych usług. |
| /net0 pusty | Serwer, filtr IP PS3, IP routera, włączony NET0. |
| Nie ma ISO | Nazwa PS3ISO, sprawny ISO, skanowanie, odświeżenie XMB. |
| Gra się zawiesza | Kabel, poprawność obrazu, dysk/zasilanie i obciążenie routera. Sprawdź inny sprawny tytuł. |
| Po restarcie brak gier | Uruchom serwer po zamontowaniu USB, sprawdź NET0 i odśwież. |
| SMB działa, ISO nie | To osobne protokoły. Sprawdź port 38008 i webMAN. |

Test końcowy: jeden obraz widoczny w /net0/PS3ISO, montuje się i uruchamia na XMB; autoryzowane zarządzanie plikami przez SMB działa. Wyłącz komputer konfiguracyjny i sprawdź, że streaming nadal działa. Przy zgłaszaniu błędu podaj wersje firmware routera, webMAN oraz komunikat, ale nie hasła, klucze ani adresy publiczne.

## Autorzy i bezpieczeństwo

- [Kod ps3netsrv i dokumentacja (aldostools)](https://github.com/aldostools/ps3netsrv)
- [Dokładny pakiet upstream (jhonathanc)](https://github.com/jhonathanc/ps3netsrv/releases/tag/20250803), [opakowanie OpenWrt](https://github.com/jhonathanc/ps3netsrv-openwrt)
- [webMAN MOD](https://github.com/aldostools/webMAN-MOD), [Wiki PS3 NET Server](https://github.com/aldostools/webMAN-MOD/wiki/~-PS3-NET-Server)
- [Specyfikacja ASUS TUF-BE3600](https://www.asus.com/pl/networking-iot-servers/wifi-routers/asus-gaming-routers/tuf-gaming-be3600/techspec/), [oficjalna instrukcja SMB po polsku](https://rog.asus.com/pl/support/faq/1011279/)

Korzystaj wyłącznie z własnych legalnych kopii i homebrew, zgodnie z prawem. Repozytorium nie zawiera gier, kluczy, haseł ani prywatnych konfiguracji RGL. RGL nie jest autorem ps3netsrv ani webMAN MOD. Pakiet upstream deklaruje GPLv3; program pobierany jest bezpośrednio od autora wydania. Skrypty uogólniono na podstawie działającej konfiguracji. Zakres weryfikacji: [VALIDATION.md](VALIDATION.md).


## Opcjonalna hibernacja dysku USB

[Konfiguracja i kwalifikacja natywnego mechanizmu ASUS](HDD-HIBERNATION.pl.md). Mechaniczne uśpienie i wybudzenie pozostają niezweryfikowane.
