# Sendspin auf der Logitech Squeezebox Radio / UE Smart Radio

[English](README.md) · **Deutsch**

Aus einer alten Squeezebox Radio wird ein [Sendspin](https://github.com/Sendspin)-Player, der in
[Music Assistant](https://www.music-assistant.io/) **synchron** mit anderen Sendspin-Lautsprechern
spielt. Das Linux auf dem Gerät bleibt, nur die Logitech-Oberfläche wird durch ein eigenes, kleines
C++-Programm ersetzt, mit Anzeige, Tasten, Drehrädern und Menü.

![Wiedergabe](docs/screen-wiedergabe.png) ![Menü](docs/screen-menue-v6.png)

> Hobbyprojekt ohne Gewähr, nicht mit Logitech oder dem Sendspin-Projekt verbunden.
> Getestet mit **zwei** Geräten (**Squeezebox-Firmware 7.7.3 r16676**, Linux 2.6.26). Benutzung auf eigenes Risiko.

## Die drei Projekte

* **squeezebox-sendspin** (dieses Projekt): der Player: Musik, Anzeige, Tasten und Menü
* [ha-squeezebox-sendspin](https://github.com/olafkenfenheuer/ha-squeezebox-sendspin/blob/master/README.de.md): die Home-Assistant-Integration: installiert Player und Kernel und steuert das Radio
* [squeezebox-kernel](https://github.com/olafkenfenheuer/squeezebox-kernel/blob/main/README.de.md): der neue Linux-Kernel 6.18, optional

## Inhalt
* [Die drei Projekte](#die-drei-projekte)
* [Funktionen](#funktionen)
* [Voraussetzungen](#voraussetzungen)
* [Installation Schritt für Schritt](#installation-schritt-für-schritt)
  * [1. Radio vorbereiten](#1-radio-vorbereiten)
  * [2. Music Assistant vorbereiten](#2-music-assistant-vorbereiten)
  * [Weg A: über Home Assistant](#weg-a-über-home-assistant)
  * [Weg B: vom Linux-Rechner](#weg-b-vom-linux-rechner)
  * [Prüfen, ob alles läuft](#prüfen-ob-alles-läuft)
  * [Wenn es nicht klappt](#wenn-es-nicht-klappt)
  * [Aktualisieren](#aktualisieren)
  * [Selbst bauen](#selbst-bauen)
  * [Optionen](#optionen-von-getsh-und-installsh)
* [Bedienung](#bedienung)
* [Music Assistant](#music-assistant)
* [Home Assistant: Presets](#home-assistant-presets)
* [Entfernen und Notfälle](#entfernen-und-notfälle)
* [Fehlersuche](#fehlersuche)
* [Technik](#technik)

## Funktionen
* Wiedergabe in PCM oder FLAC, 44,1 und 48 kHz, synchron in Gruppen, über LAN oder WLAN
* Lautstärke, Stummschaltung und Ausgabeverzögerung aus Music Assistant steuerbar
* Display: Cover, Titel, Interpret, Album, Fortschritt, Uhr, Akkustand, Netz-Symbol, Stumm-Hinweis,
  Symbole für Zufall und Wiederholen
* Zufall und Wiederholen am Gerät umschaltbar (großes Rad drücken)
* Helligkeit automatisch nach Lichtsensor oder fest
* Kopfhörer: beim Einstecken schaltet der Lautsprecher ab
* Auf Wunsch eigenes Logo als Startbild und unter der Uhrzeit (`tools/logo.py LOGO.png`, auf Wunsch mit einer Textzeile darüber; beide Dateien nach `/etc` kopieren; ein Logo liegt nicht bei)
* Akkustand und Ladezustand werden an Home Assistant gemeldet
* Menü: Netzwerkstatus, WLAN suchen und Passwort eingeben, Helligkeit, Versionen, Neustart, Ausschalten, Originaloberfläche, Werksreset
* Mit Home Assistant: eigene Presets 1–6 je Radio, Plus-Taste fügt das Radio einer Gruppe hinzu
* Startet nach dem Einschalten selbst; stürzt das Programm wiederholt ab, kommt die Originaloberfläche

## Voraussetzungen
* Logitech **Squeezebox Radio** oder **UE Smart Radio** (Modell X-R0001) mit **Squeezebox-Firmware 7.7.3**
  (andere 7.x-Stände sind ungetestet; die UE-Firmware 8.x geht nicht)
* Music Assistant mit aktiviertem Sendspin-Anbieter
* Für Weg A: Home Assistant mit [HACS](https://hacs.xyz/)
* Für Weg B: Linux-Rechner mit `curl`, `ssh`, `md5sum` und `sha256sum`
* Nur zum Selbstbauen: zusätzlich `git`, `python3`, `python3-venv`
  (Debian/Ubuntu: `sudo apt install git python3-venv openssh-client`), etwa 1 GB Platz und Internetzugang

## Installation Schritt für Schritt
Es gibt zwei Wege. Beide installieren denselben Player und brauchen zuerst die Vorbereitung am Radio.

| Weg | Für wen |
|---|---|
| **[A: über Home Assistant](#weg-a-über-home-assistant)** (empfohlen) | Home Assistant mit HACS ist vorhanden. Presets, Display und Updates lassen sich danach dort bedienen |
| **[B: vom Linux-Rechner](#weg-b-vom-linux-rechner)** | ohne Home Assistant, oder für eigene Builds |

Die Logitech-Oberfläche bleibt auf dem Radio und lässt sich jederzeit
[wiederherstellen](#entfernen-und-notfälle).

### 1. Radio vorbereiten
1. **Strom anschließen:** Das Radio während der ganzen Installation am Netzteil lassen.
2. **Firmware prüfen:** Nötig ist die Squeezebox-Firmware **7.7.3**. Ein *UE Smart Radio* muss zuerst zurück
   auf die Squeezebox-Firmware, siehe [Anleitung von Lyrion](https://lyrion.org/getting-started/migrate-from-uesr/).
3. **Ersteinrichtung verlassen:** Nur die Sprache wählen, dann den **Pfeil links (Zurück) mehrere Sekunden gedrückt
   halten**, bis das Hauptmenü erscheint. Die Haus-Taste ist in der Einrichtung gesperrt. Wer die Einrichtung bis zum
   Ende durchgeht, bleibt bei mysqueezebox.com hängen, weil es den Dienst nicht mehr gibt. Auch dort hilft der lange
   Druck auf den Pfeil links.
4. **Mit dem Netzwerk verbinden:** Im Hauptmenü das Netzwerk auswählen, also WLAN oder Netzwerkkabel. Radio, Music
   Assistant und der Rechner für die Installation müssen sich im Netz erreichen.
5. **SSH einschalten:** *Einstellungen → Erweitert → Remote-Anmeldung → SSH aktivieren*.
6. **IP-Adresse notieren:** Sie steht auf derselben Seite, ebenso das Passwort (ab Werk `1234`).

Am besten im Router einstellen, dass das Radio immer dieselbe IP-Adresse bekommt. Kabel und WLAN benutzen
dieselbe Hardware-Adresse. Liegen sie in verschiedenen Netzen, hat das Radio trotzdem zwei IP-Adressen.

### 2. Music Assistant vorbereiten
1. In Music Assistant unter *Einstellungen → Anbieter* prüfen, ob **Sendspin** aktiv ist.
2. Die IP-Adresse des Rechners notieren, auf dem Music Assistant läuft. Das Radio verbindet sich dorthin über
   Port **8927**, eine Firewall dazwischen muss ihn durchlassen.

### Weg A: über Home Assistant
1. **Integration laden:** In HACS das benutzerdefinierte Repository
   `https://github.com/olafkenfenheuer/ha-squeezebox-sendspin` als Typ *Integration* hinzufügen und
   **Squeezebox Sendspin Radio** herunterladen.
2. **Home Assistant neu starten.**
3. **Radio hinzufügen:** *Einstellungen → Geräte & Dienste → Integration hinzufügen → Squeezebox Sendspin Radio*.
   Oft wird das Radio auch von selbst gefunden und dort angeboten.
4. **Dialog ausfüllen:**

   | Feld | Eintrag |
   |---|---|
   | IP-Adresse des Radios | aus Schritt 1 |
   | Name | so heißt der Player in Music Assistant, zum Beispiel `Küchenradio`; je Radio ein eigener |
   | Display-Überschrift | Text oben links im Display |
   | Display-Sprache | später auch am Radio umstellbar |
   | Music-Assistant-Rechner | IP-Adresse aus Schritt 2 |
   | Music-Assistant-Port | unverändert lassen |
   | Home-Assistant-Rechner | nur, wenn Home Assistant auf einem anderen Rechner läuft als Music Assistant |
   | Neuen Linux-Kernel installieren | am besten eingeschaltet lassen; das Originalsystem bleibt erhalten |
   | SSH-Passwort | leer lassen, wenn es noch `1234` ist |

5. **Bestätigen und warten:** Der Player wird kopiert, danach startet das Radio neu. Nicht ausschalten.

Weiter mit [Prüfen](#prüfen-ob-alles-läuft).

### Weg B: vom Linux-Rechner
1. **Programme installieren** (Debian/Ubuntu): `sudo apt install curl openssh-client`
2. **Installationsskript laden:**

       curl -fsSLO https://github.com/olafkenfenheuer/squeezebox-sendspin/releases/latest/download/get.sh

3. **Starten**, dabei beide Adressen und den Namen anpassen:

       sh get.sh -m 192.168.1.10 -n Küchenradio -l de 192.168.1.50

   Hinter `-m` steht die IP von Music Assistant, ganz am Ende die IP des Radios. Alle weiteren
   [Optionen](#optionen-von-getsh-und-installsh) stehen unten.
4. **Anmelden:** Beim ersten Mal die Frage nach dem Schlüssel mit `yes` bestätigen, dann das Passwort des
   Radios eingeben.
5. **Warten**, bis `Done.` erscheint. Das Skript lädt das neueste Release, prüft die Prüfsumme, kopiert die
   Dateien und startet das Radio neu. Bricht es vorher ab, einfach noch einmal starten.

### Prüfen, ob alles läuft
1. Nach ein bis zwei Minuten zeigt das Display die Uhr. Davor ist kurz noch das Logitech-Logo zu sehen, das ist normal.
2. In Music Assistant erscheint das Radio unter seinem Namen. Dort ein Lied starten.
3. Am Radio die **Haus-Taste** drücken: Unter *Info* stehen Netzwerk und Version.
4. Sicherheitshalber das Werkspasswort ändern, denn es ist allgemein bekannt: per SSH anmelden und `passwd` eingeben.

       ssh -o HostKeyAlgorithms=+ssh-rsa -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
           -o Ciphers=+aes128-cbc -o MACs=+hmac-sha1 root@IP-DES-RADIOS

### Wenn es nicht klappt
| Problem | Lösung |
|---|---|
| Keine Verbindung zum Radio | IP-Adresse prüfen und ob SSH noch aktiviert ist. Nach einem Wechsel zwischen Kabel und WLAN kann eine andere IP gelten |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | Kommt vor, wenn das Radio zurückgesetzt wurde oder die IP vorher ein anderes Gerät hatte: `ssh-keygen -R IP-DES-RADIOS`, dann erneut versuchen |
| „Not a Squeezebox Radio“ | Die IP gehört zu einem anderen Gerät, oder die Anmeldung ist fehlgeschlagen |
| Uhr erscheint, aber kein Player in Music Assistant | Sendspin-Anbieter aktiv? IP von Music Assistant richtig? Port 8927 frei? |
| Es kommt wieder die Logitech-Oberfläche | Radio einmal neu starten, sonst die Installation wiederholen |

Mehr dazu unter [Fehlersuche](#fehlersuche).

### Aktualisieren
* **Weg A:** In Home Assistant auf der Geräteseite des Radios beim Eintrag *Firmware* auf *Installieren* drücken.
  Neue Versionen der Integration kommen über HACS und sollten zuerst installiert werden.
* **Weg B:** `get.sh` neu laden und mit denselben Angaben noch einmal starten. Ohne `-n` heißt der Player
  danach wieder `Radio`.

Die Lautstärke und die Sprache bleiben dabei erhalten.

### Selbst bauen
Nur nötig, wenn man nicht das fertige Release nimmt.

    git clone https://github.com/olafkenfenheuer/squeezebox-sendspin
    cd squeezebox-sendspin
    ./setup.sh
    ./install.sh -m IP-VON-MUSIC-ASSISTANT IP-DES-RADIOS

`setup.sh` lädt sendspin-cpp und stb in festen Versionen, installiert [Zig](https://ziglang.org/) als
Cross-Compiler in eine lokale Python-Umgebung (`.venv`) und baut `build/sendspin-radio` (statisch,
ARMv5, etwa 1,5 MB). Am System wird nichts installiert.

### Optionen von get.sh und install.sh
| Option | Bedeutung | Standard |
|---|---|---|
| `-m` | IP von Music Assistant (Pflicht) | |
| `-n` | Name des Players in Music Assistant | `Radio` |
| `-l` | Sprache im Display: `de`, `en`, `fr`, `es`, `nl` (auch im Menü umstellbar) | `en` |
| `-t` | Überschrift oben links im Display | `Sendspin` |
| `-H`, `-w` | IP von Home Assistant und Webhook-ID (nur für Presets und Plus-Taste; Webhook-ID frei wählen) | |
| `-u` | alles wieder entfernen | |

Beispiel für ein zweites Gerät:

    ./install.sh -m 192.168.1.10 -n Küchenradio 192.168.1.51

Das Skript fragt das Passwort einmal ab, prüft, dass es wirklich eine Squeezebox Radio ist, kopiert
die Dateien mit Prüfsummenkontrolle und startet das Radio neu. Es legt vor allem neue Dateien an
und ersetzt ein Werksskript:

| Datei auf dem Radio | Zweck |
|---|---|
| `/usr/bin/sendspin-radio` | das Programm |
| `/etc/init.d/rcS.local` | Autostart anstelle der Originaloberfläche |
| `/etc/init.d/sendspin-radio.sh` | Startskript (Netzwerk, Mischer, Neustart bei Absturz) |
| `/etc/sendspin-url`, `-name`, `-titel` | Einstellungen |
| `/etc/sendspin-ha` | Home Assistant (nur mit `-H`/`-w`) |
| `/etc/sendspin-mixer.sh` | Audio-Mischer wie in der Originaloberfläche |
| `/etc/network/wpa_action` | ersetzt das Werksskript; behebt einen Boot-Wettlauf WLAN/DHCP (siehe Fehlersuche) |
| `/etc/network/interfaces` | aktiviert Kabel und WLAN gleichzeitig (die Werkseinrichtung startet automatisch nur die gewählte Verbindung) |

Ein erneuter Aufruf aktualisiert die Installation.

## Bedienung
| Element | Funktion |
|---|---|
| Lautstärkerad | lauter / leiser, drücken = stumm |
| Play, Pause | Wiedergabe starten, anhalten |
| Spulen | voriger / nächster Titel |
| Power | stumm und Display aus, erneut drücken zum Aufwecken; 3s halten für Neustart (mit Bestätigung) |
| Haus | Menü öffnen / schließen |
| Großes Rad | drehen: Preset wählen, drücken = starten; drücken ohne Drehen: Zufall / Wiederholen; im Menü: wählen und bestätigen |
| Pfeil links | zurück; bei der Passworteingabe Zeichen löschen |
| Preset 1–6 | über Home Assistant |
| Plus | Radio in die gewählte Gruppe aufnehmen / herausnehmen (Auswahl auf der Geräteseite in Home Assistant) |
| Glocke | Meldung an Home Assistant |

**Display-Schalter in Home Assistant:** Je Radio gibt es ein Licht „<Radio> Display“ (ein, aus, Helligkeit) und eine Auswahl „Display aus“ (nie, 1, 5, 15, 60 Minuten; wie im Menü).
`tools/ha_display.py` richtet beides auf der Geräteseite ein, die Automation aus `tools/ha_radio.py` nimmt die Statusmeldungen
an. Das Radio hört dafür auf Port 8929 (nur mit `-H`/`-w`, Befehle brauchen die Webhook-ID). Eine Taste am
Radio weckt das Display auch dann, wenn HA es ausgeschaltet hat.

**Sprachen:** Deutsch, Englisch, Französisch, Spanisch, Niederländisch.

**Menü:** Netzwerk (WLAN-Name, IP-Adressen, Verbindung) · WLAN wählen · Helligkeit · Display aus (nie, 1, 5, 15, 60 Minuten ohne Wiedergabe; jede Taste weckt) · Sprache · Info (Player- und Kernel-Version, Akku) ·
Neustart · Ausschalten (wieder an mit der Power-Taste) · Originaloberfläche (bis zum nächsten Neustart) ·
Werksreset (mit Rückfrage; löscht Player, WLAN und alle Einstellungen, es bleibt nur die Originaloberfläche).

**Symbole oben rechts:** Netzwerkstecker = Kabel, Balken = WLAN-Signal; Akku mit Ladestand
(farbig = lädt, rot = fast leer). Ohne Akku wird nichts angezeigt.

**Wiedergabebildschirm:** Ein rotes Feld „stumm“ bleibt stehen, solange stumm geschaltet ist. Unten
rechts erscheinen die Symbole für Zufall und Wiederholen (mit kleiner 1 bei „Titel wiederholen“).

**Zufall / Wiederholen:** großes Rad drücken, drehen zum Wählen, drücken zum Umschalten (aus → alle →
Titel). Pfeil links schließt, sonst verschwindet die Auswahl nach 8 Sekunden.

**Kabel und WLAN:** Beim Ziehen des Kabels wechselt der Player nach wenigen Sekunden auf WLAN. Wird es
im Betrieb wieder eingesteckt, bleibt er ohne Unterbrechung auf WLAN, bis die Verbindung neu aufgebaut
wird (z. B. beim nächsten Einschalten).

## Music Assistant
Das Radio erscheint unter seinem Namen als Sendspin-Player und kann in Sync-Gruppen aufgenommen
werden. Die Verbindung ist verschlüsselt, aber ohne Kopplung (*unpaired access*). Hört man im Raum
einen Versatz, lässt er sich in den Player-Einstellungen über die statische Verzögerung ausgleichen:
höherer Wert = Player spielt früher.

## Home Assistant: Presets
> **Einfachere Alternative:** [ha-squeezebox-sendspin](https://github.com/olafkenfenheuer/ha-squeezebox-sendspin) ist eine HACS-Integration, die den Player per SSH installiert und Presets, Gruppen-Taste und Display-Steuerung per Einrichtungsdialog statt der Skripte unten anlegt.

Jedes Radio hat **eigene** Presets 1-6. Eine Preset-Taste meldet Radionamen und Taste an einen Webhook
(nur im Heimnetz gültig), und die Automation *Squeezebox Radio Tasten* spielt das gewählte Programm auf
genau diesem Radio. Belegt werden die Presets über Auswahlfelder auf der Geräteseite des Radios.

1. Auf dem Linux-Rechner die Sender und Playlisten holen und auf Home Assistant kopieren:
   `MA_HOST=... MA_TOKEN=... python3 tools/ma_library.py`, `lib.json` nach `/tmp/lib.json`.
2. Auf Home Assistant (z. B. im SSH-Add-on, Python-Paket `websockets`), **je Radio einmal**:
   `WEBHOOK_ID=dieselbe-id-wie-bei--w RADIO="Radio Küche" python3 tools/ha_radio.py`
   Mit `COPY_FROM="anderes Radio"` werden dessen Presets als Startwerte übernommen.

Auf der Geräteseite gibt es außerdem **„Gruppe (Plus-Taste)“**: Die Plus-Taste nimmt das Radio in diese
Sync-Gruppe auf oder wieder heraus.

Zur Auswahl stehen alle Radiosender und die favorisierten Playlisten. `RADIO` muss genau dem Namen
entsprechen, der bei `install.sh -n` angegeben wurde; wird ein Radio umbenannt, `/etc/sendspin-name`
anpassen und die Entitäten in Home Assistant entsprechend umbenennen.

## Entfernen und Notfälle
* **Sauber entfernen:** `./install.sh -u IP-DES-RADIOS`
* **Nur Autostart abschalten:** auf dem Radio `touch /etc/sendspin-aus`, dann `reboot`
* **Einmal die Originaloberfläche:** Menü → Originaloberfläche
* **Gar nichts geht mehr:** beim Einschalten **ADD (Plus)** gedrückt halten. Der Werksreset löscht
  alle Änderungen, auch die SSH- und WLAN-Einstellung. Dasselbe macht Menü → Werksreset.
* **Nach dem Werksreset** bleibt die Einrichtung von Logitech bei mysqueezebox.com hängen, den Dienst gibt es
  nicht mehr. Die Haus-Taste ist dort gesperrt: **Pfeil links (Zurück) mehrere Sekunden gedrückt halten**, dann
  erscheint das Hauptmenü. Dort *Einstellungen → Erweitert → Remote-Anmeldung → SSH aktivieren* wählen und neu installieren.

## Fehlersuche
* Protokoll auf dem Radio: `cat /var/log/sendspin.log` (nach Neustart leer)
* Ereignisprotokoll mit Zeitstempeln, bleibt über Neustarts erhalten:
  `cat /etc/sendspin-ereignisse.log` (Starts, Abstürze, Verbindungsabbrüche mit WLAN-Zustand)
* Ist der Server 3 Minuten nicht verbunden, startet der Player neu, danach alle 5 Minuten erneut.
  Fehlt dabei das WLAN (und steckt kein Kabel), wird vorher der WLAN-Treiber neu geladen, denn er
  hängt sich gelegentlich auf. Hilft das zweimal nicht, startet das Radio neu (höchstens einmal pro
  Stunde und nur, wenn das WLAN seit dem Einschalten schon funktioniert hat).
* **SSH verweigert die Verbindung:** Der Server ist alt. Manuell so verbinden:

      ssh -o HostKeyAlgorithms=+ssh-rsa -o KexAlgorithms=+diffie-hellman-group14-sha1 \
          -o Ciphers=+aes128-cbc -o MACs=+hmac-sha1 root@IP-DES-RADIOS

* **`REMOTE HOST IDENTIFICATION HAS CHANGED`:** Unter der IP lief früher ein anderes Gerät:
  `ssh-keygen -R IP`
* **Player erscheint nicht:** IP von Music Assistant prüfen (`/etc/sendspin-url`), Port 8927
* **Aussetzer:** möglichst Netzwerkkabel verwenden
* **Keine IP auf WLAN nach Ziehen des Kabels, oder nach Neustart bei reinem WLAN-Betrieb:** Die
  Werkseinrichtung startet automatisch nur die eine gewählte Verbindung (Kabel oder WLAN), und ihr
  `wpa_action`-Skript erneuert nur einen bereits laufenden DHCP-Client statt einen neuen zu starten
  - die andere Verbindung bekommt dadurch nie eine Adresse. `install.sh` liefert
  `/etc/network/interfaces` mit `eth0` und `eth1` beide auf Autostart und ersetzt
  `/etc/network/wpa_action` durch eine Fassung, die den DHCP-Client selbst startet, sobald WLAN
  verbindet. Radios, die vor dieser Änderung eingerichtet wurden, haben nur eine Verbindung auf
  Autostart; `install.sh` erneut ausführen, um die zweite hinzuzufügen (die im Menü eingerichteten
  WLAN-Zugangsdaten bleiben erhalten).
* **Home Assistant entdeckt eine „squeezebox” / „Lyrion Music Server”-Integration:** Die
  MAC-Adresse (Slim-Devices-OUI) und der Hostname des Radios passen zur eingebauten
  Geräteerkennung von Home Assistants `squeezebox`-Integration, obwohl kein echter
  Logitech-/Lyrion-Media-Server läuft - nur die `sendspin-url`, mit der es installiert wurde.
  Kann gefahrlos ignoriert werden; taucht bei jeder neuen DHCP-Adresse des Radios wieder auf
  (z. B. nach einem Neustart).
* **Kein Ton:** Steht „stumm” im Display? Dann das Lautstärkerad drücken.

## Technik
Die Hardware: i.MX25 (ARM926, 400 MHz, ohne Gleitkommaeinheit), 64 MB RAM, 128 MB Flash, Display
320×240. Das Programm braucht rund 10–30 % CPU.

| Datei | Inhalt |
|---|---|
| `app/main.cpp` | Sendspin-Client, Tastenbelegung, Titelanzeige |
| `app/alsa_sink.h` | Tonausgabe direkt über Kernel-ioctls, meldet die Abspielzeit für die Synchronisation |
| `app/ui.h` | Framebuffer, Schrift, Cover, Eingabegeräte, Helligkeit |
| `app/menu.h` | Menü, WLAN, Akku- und Netzanzeige |
| `app/ha.h` | Webhook und Uhrzeit von Home Assistant |
| `tc/atomics_armv5.c` | atomare Operationen für ARMv5 |

Stolpersteine, falls jemand selbst portiert:
* `echo 2 > /proc/cpu/alignment`, sonst scheitert der Noise-Handshake mit MAC-Fehler
* Der Kernel kennt `CLOCK_MONOTONIC_RAW` nicht (Patch in `patches/`)
* `struct input_event` ist hier 16 Byte lang, nicht 24
* Der Konsolen-Bildschirmschoner schaltet das Display ab, wenn das Programm die Tasten greift
* Das Display ist hochkant (240×320) verbaut und wird im Programm gedreht
* Links hängt der Hochtöner, rechts der Tieftöner. `app/weiche.h` mischt zu Mono, trennt und begrenzt wie die Originalsoftware (`babydsp`)

## Lizenz
Apache 2.0. Verwendet [sendspin-cpp](https://github.com/Sendspin/sendspin-cpp) (Apache 2.0) und
[stb](https://github.com/nothings/stb) (MIT / Public Domain).
