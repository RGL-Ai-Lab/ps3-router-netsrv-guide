# Hibernacja dysku USB na ASUS

Model referencyjny: TUF-BE3600, ASUSWRT 3.0.0.6.102_40338, WD My Book (mostek USB 1058:111d). Potwierdzono konfigurację, nie mechaniczne uśpienie.

W panelu ASUSWRT ustaw natywny czas bezczynności dysku na 30 minut, jeśli opcja jest dostępna. Zapisz poprzednie ustawienia. Nie zmieniaj ich podczas gry ani kopiowania plików. Polecenia diagnostyczne znajdziesz w [wersji angielskiej](HDD-HIBERNATION.md).

W konfiguracji referencyjnej działa jeden sd-idle-2.6 z parametrem -i 1800. Nie instaluj konkurencyjnych daemonów. W razie problemów przywróć poprzednią konfigurację przez panel routera.

Obserwuj liczniki /proc/diskstats co 30 sekund przez minimum 30 minut od ostatniego I/O. Brak I/O, stan SCSI running i dioda LED nie dowodzą zatrzymania talerzy. Potwierdź stan pomiarem energii bez wybudzania lub obserwacją ustania drgań i odgłosu talerzy. Dopiero wtedy wykonaj odczyt pliku przez SMB i zmierz czas wybudzenia. PS3NETSRV testuj osobno na fizycznej konsoli, bez przerywania gry.

Wynik z 20.12.2026: konfiguracja i proces potwierdzone, porty 445 i 38008 nasłuchują. Sześć próbek przez 150 sekund bez zmian liczników i bez aktywnego I/O. To mniej niż ustawiony timeout. Mechaniczne STANDBY, wybudzenie, trwałość po restarcie i autostart PS3NETSRV pozostają niezweryfikowane. Nie wymuszaj STOP ani restartu routera.
