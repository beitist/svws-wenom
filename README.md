# WeNoM 1.5.2 für noten.example.org

Dieses unabhängige Repository verpackt das mitgelieferte WeNoM 1.5.2 für Docker Compose. Die Anwendung läuft hinter einem HTTPS-Reverse-Proxy, zum Beispiel auf `https://noten.deineschule.de`. Die Standardkonfiguration veröffentlicht keinen Host-Port; der Proxy verbindet sich mit Port 80 im Container. WeNoM verwendet eine eigene SQLite-Datenbank und wird mit dem bestehenden SVWS verbunden.

Die WeNoM-Version ist in `WeNoM-1.5.2/` und im lokalen Image-Tag `wenom-local:1.5.2` festgelegt. Das PHP-Apache-Basisimage ist auf PHP 8.3.37 und einen konkreten Multi-Arch-Image-Digest festgelegt. Es werden beim Build keine zusätzlichen Pakete aus einem Paketarchiv installiert. Dieses Projekt ist kein offizielles SVWS-Projekt.

Offizielle Quellen: [SVWS-Repository](https://github.com/SVWS-NRW/SVWS-Server), [Release 1.5.2](https://github.com/SVWS-NRW/SVWS-Server/releases/tag/v1.5.2), [WeNoM-Installation und Voraussetzungen](https://doku.svws-nrw.de/svws-wenom/installation/installation.html), [Ersteinrichtung und Synchronisation](https://doku.svws-nrw.de/svws-wenom/installation/ersteinrichtung.html) sowie [WeNoM-Handbuch](https://doku.svws-nrw.de/svws-wenom/).

Die mitgelieferten WeNoM-Dateien stammen aus dem SVWS-Projekt; dessen Repository verweist auf die [BSD-3-Clause-Lizenz](https://github.com/SVWS-NRW/SVWS-Server/blob/v1.5.2/LICENSE). Vor einer öffentlichen Weiterverbreitung sind die Lizenzhinweise des konkreten Release-Pakets und seiner Drittbestandteile zu prüfen und beizulegen.

## Voraussetzungen

- Ein Server mit Docker Engine und Compose-Plugin, Git und ausreichend dauerhaftem Speicher; der Server muss die verwendeten Images und Pakete beim Build herunterladen können.
- DNS für `noten.example.org` zeigt auf den Reverse-Proxy. Dieser benötigt ein gültiges TLS-Zertifikat sowie Erreichbarkeit auf HTTPS-Port 443; für die Zertifikatsausstellung gegebenenfalls auch Port 80. Keine zweite Anwendung darf denselben Hostnamen beanspruchen.
- Der SVWS-Server und die Browser der Lehrkräfte müssen `https://noten.example.org/` erreichen und dessen Zertifikat vertrauen. DNS, Firewall und gegebenenfalls ausgehende Proxy-Regeln entsprechend einrichten.
- Das mitgelieferte WeNoM prüft PHP >= 8.2; das Image nutzt PHP 8.3 mit PDO SQLite. WeNoM, API und Weboberfläche müssen unter demselben Ursprung und im Wurzelverzeichnis der Subdomain laufen.
- Prüft die konkrete SVWS-Version im bestehenden System. Die [offizielle Veröffentlichung 1.5.2](https://github.com/SVWS-NRW/SVWS-Server/releases/tag/v1.5.2) enthält SVWS und WeNoM 1.5.2 gemeinsam. Das spricht für diese Versionskombination; eine allgemeine Kompatibilität mit anderen SVWS-Versionen ist damit nicht belegt. Die produktive Verbindung und der Datenaustausch müssen vor Freigabe mit eurer Installation getestet werden.
- Für Passwortfunktionen bzw. Mailversand gegebenenfalls einen erreichbaren SMTP-Dienst im SVWS/WeNoM konfigurieren. Dienstliche E-Mail-Adressen, Berechtigungen und Zugänge der Lehrkräfte müssen im SVWS gepflegt sein.

## Deployment mit Coolify

1. Das Git-Repository in Coolify als Docker-Compose-Anwendung einrichten und `compose.yaml` laden. Die Standardkonfiguration veröffentlicht keinen Server-Port und verursacht daher keinen Konflikt auf Port 8080.
2. In Coolify unter **Domains** die gewünschte HTTPS-Domain dem Dienst `wenom` und dem **internen Container-Port 80** zuordnen. DNS muss auf den Server zeigen; die öffentlichen Ports 80 und 443 müssen den Coolify-Proxy erreichen. Die Lehrkräfte öffnen nur die HTTPS-Adresse ohne Portangabe. Für die automatische Konfiguration den Coolify-Proxy verwenden; bei einem eigenen Proxy Netzwerk und TLS gesondert einrichten. Siehe [Coolify: Domains](https://coolify.io/docs/core/networking/domains).
3. Änderungen ins Git übertragen, in Coolify die Compose-Konfiguration neu laden und deployen. Bei einer bereits angepassten Compose-Konfiguration in Coolify prüfen, dass kein `ports:`-Eintrag für `wenom` mehr vorhanden ist. Anschließend die Ersteinrichtung wie unten beschrieben durchführen. Initialisierung und Secret können im Container-Terminal von Coolify mit `php -r 'file_get_contents("http://127.0.0.1/api/setup");'` und `cat /var/www/wenom/db/client.sec` erfolgen. Das Secret vertraulich behandeln.

## Start ohne Coolify und Anbindung

1. Repository in euer Git hochladen und auf dem Server klonen. Zugangsdaten, Datenbank und Secret gehören nicht ins Git.
2. Im geklonten Verzeichnis starten:

   ```sh
   docker compose -f compose.yaml -f compose.local.yaml up -d --build
   docker compose ps
   curl -i http://127.0.0.1:8080/api/alive
   ```

   Der letzte Aufruf soll HTTP 204 liefern. Falls Port 8080 bereits belegt ist, z. B. `WENOM_PORT=8081 docker compose -f compose.yaml -f compose.local.yaml up -d --build` verwenden und im Reverse-Proxy denselben Port eintragen. Für dauerhafte Einstellungen `WENOM_PORT=8081` in eine lokale `.env` schreiben.
3. Vor der öffentlichen Freigabe lokal initialisieren:

   ```sh
   curl -i http://127.0.0.1:8080/api/setup
   ```

   Beim ersten Aufruf ist HTTP 204 zu erwarten; HTTP 409 bedeutet, dass die Anwendung bereits initialisiert ist. Der Aufruf erzeugt die Datenbank und das Client-Secret im Volume. Nur bei Bedarf das Secret auf dem Server auslesen:

   ```sh
   docker compose exec wenom cat /var/www/wenom/db/client.sec
   ```

   Das Secret vertraulich behandeln und ausschließlich für die Einrichtung der SVWS-Verbindung verwenden. Nicht in Git, Tickets oder öffentliche Logs kopieren.
4. DNS, Zertifikat und Reverse-Proxy konfigurieren. [nginx-noten.conf.example](docker/nginx-noten.conf.example) ist ein Beispiel für einen Nginx-Proxy auf demselben Host; Zertifikatspfade und Port anpassen. Eine vorhandene Proxy-Verwaltung kann dieselben Einstellungen übernehmen. Das Backend darf nicht direkt ins Internet freigegeben werden. Falls der Proxy in einem anderen Container oder auf einem anderen Host läuft, muss dessen Verbindung zum Backend gesondert privat eingerichtet werden; `127.0.0.1` bezeichnet jeweils den eigenen Netzwerk-Namespace.
5. Im SVWS unter **Noten → Administration → Serververbindungen → Server** die Verbindung mit `https://noten.deineschule.de` und dem Secret nach der [offiziellen Ersteinrichtung](https://doku.svws-nrw.de/svws-wenom/installation/ersteinrichtung.html) einrichten. Verbindung prüfen und Daten synchronisieren. Anschließend mit Testzugängen Anmeldung, Datenübertragung in beide Richtungen und gegebenenfalls Mailversand prüfen. `curl -i https://noten.example.org/api/alive` sollte HTTP 204 liefern; die Startseite sollte über HTTPS laden.

WeNoM kann Impressum und Datenschutzhinweise aus `Impressum.md` und `Datenschutz.md` im Datenverzeichnis lesen. Diese Inhalte und die organisatorische Freigabe für den Betrieb mit Schul- und Notendaten müssen von der Schule bereitgestellt werden.

## Betrieb, Sicherung und Updates

Das benannte Volume `wenom-data` enthält Datenbank **und** Client-Secret. Beide gemeinsam vertraulich und regelmäßig sichern; der Verlust des Secrets beeinträchtigt die Kopplung und geschützte Daten. Vor einem Update oder Backup die Anwendung anhalten, um einen konsistenten Stand zu sichern. Beispiel im Repository-Verzeichnis:

```sh
mkdir -p backup
chmod 700 backup
docker compose stop wenom
docker compose run --rm --no-deps -v "$PWD/backup:/backup" --entrypoint tar wenom -czf /backup/wenom-data.tar.gz -C /var/www/wenom/db .
docker compose start wenom
```

Falls die Sicherung fehlschlägt, `docker compose start wenom` trotzdem ausführen. Die Sicherung außerhalb des Servers verschlüsselt aufbewahren und die Wiederherstellung regelmäßig testen. Nicht `docker compose down -v` verwenden: Das löscht das Daten-Volume. Bei Wiederherstellung Datenbank und Secret zusammen auf einem gestoppten System zurückspielen und Dateirechte für `www-data` sicherstellen.

Updates nach einem Backup: Änderungen aus Git übernehmen und mit Coolify neu deployen. Bei lokalem Betrieb `docker compose -f compose.yaml -f compose.local.yaml up -d --build` ausführen. Anschließend Verbindung, Anmeldung und Datenaustausch prüfen. Das gepinnte Basisimage erhält keine automatischen Sicherheitsupdates: Für PHP- oder Apache-Updates Version und Digest im Dockerfile bewusst gemeinsam aktualisieren und neu bauen. Beim Wechsel der WeNoM-Version die Versionskompatibilität und Migrationshinweise erneut prüfen. Logs bei lokalem Betrieb: `docker compose logs -f wenom`.
