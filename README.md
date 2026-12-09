# Radio Kolej · Docker infrastructure

Vyčištěná modernizace původního `kpt-serza/docker`. Odděluje zdrojový kód, provozní data a tajné údaje. Deset služeb (původních devět + logger historie), pět izolovaných Docker sítí a volitelné profily. Primárně pro Linux / Docker Compose v2.

> Tato verze je staticky otestovaná, ne ověřená na původním serveru. Je to nová instalace, nikoli automatická aktualizace běžícího stacku. Pro zachování dat nejdřív čti [migraci](docs/MIGRATION.md).

## Rychlý start – nové prostředí

Předpoklady: Docker Engine, Compose v2 s `up --wait`, Python 3, Bash, volné porty. Pro testy také PHP CLI, jq, xmlstarlet a PyYAML.

```bash
python3 scripts/init.py
# Zkontroluj .env (lokální soubor, necommitovat).
docker compose config --quiet
docker compose up -d --build --wait --wait-timeout 240 database webik reverse-proxy
bash scripts/smoke.sh
# Git server: dokonči úvodní instalaci přes prohlížeč, zvol SQLite3 a vytvoř admin účet.
docker compose up -d gitea
```

Výchozí adresy jsou pouze na loopback hostitele:

| Služba | Adresa | Režim |
|---|---|---|
| Web + Jellyfin proxy | http://127.0.0.1:8080 | základ |
| Historie | http://127.0.0.1:8080/_radio/history.json | základ + logger |
| Gitea | http://127.0.0.1:3000 | základ |
| Gitea SSH | ssh://git@localhost:2222 | základ |
| Icecast | http://127.0.0.1:8085/radio.mp3 | radio |
| Shoutcast | http://127.0.0.1:8002/stream | radio |
| Portainer | https://127.0.0.1:9443 | management |

## Rádio

1. Zkopíruj legálně získanou binárku `sc_serv` z původního serveru do `shoutcast/sc_serv`, nastav `chmod +x shoutcast/sc_serv`. Původní binárka je Linux x86-64; ARM není bez emulace podporován. Binárka není součástí tohoto veřejně sdíleného balíku. Ověř původ, verzi a licenci. Alternativně nastav absolutní `SHOUTCAST_BINARY` v `.env`.
2. Do `music/` vlož hudbu nebo nastav `MUSIC_DIR` na existující adresář. Uživatel `SERVICE_UID:GID` musí mít právo hudbu číst. Nedávej hudební soubory do Gitu.
3. `docker compose --profile radio up -d --build icecast shoutcast liquidsoap history`
4. `docker compose logs -f liquidsoap` a ověř přehrávání na obou adresách. Historie se zapisuje do `runtime/history/history.json`.

Icecast dostává 320 kbps a Shoutcast 128 kbps přímo z Liquidsoapu. Původní relay odstraněn, aby se nesnažil současně obsadit stejný stream a neodkazoval na neověřený externí port. Veřejný katalog Shoutcast je vypnut; při jeho používání obnov vlastní authhash mimo Git. Ponechána původní verze Liquidsoap 2.1.4 kvůli kompatibilitě syntaxe; před veřejným provozem otestuj podporovanou verzi. V případě problémů spusť `docker compose --profile radio run --rm --no-deps liquidsoap --check /app/script.liq`.

## Gitea CI a Portainer

Po dokončení instalace Gitea vytvoř důvěryhodný privátní repozitář a runner registrační token v nastavení Actions. Zapiš token do `runtime/runner_token` (soubor je záměrně prázdný; viz [bezpečnost](docs/SECURITY.md)). Potom `docker compose --profile ci up -d gitea-runner`. Runner registruj pouze pro důvěryhodné repozitáře, nikoli pro veřejné projekty. Job síť se jmenuje `kolej-ci` a label `linux-ci` poskytuje Node pro checkout. Soubory `.gitea/workflows/ci.yml` a `.github/workflows/ci.yml` validují infrastrukturu; GitHub workflow navíc spustí testovací webový stack.

`docker compose --profile management up -d portainer` pouze pokud ho potřebuješ. První admin účet vytvoř ihned. Obě služby mají z principu přístup k Docker API a nesmí být zpřístupněny nedůvěryhodným uživatelům. Viz [bezpečnost](docs/SECURITY.md).

## Deployment a zálohy

`web/app/` je čistá startovní aplikace, ne původní web. Přenes prověřený kód vlastního webu sem, odstraň hesla a uprav databázové připojení podle `web/db.example.php`. PHP image obsahuje mysqli a PDO MySQL. Zápis aplikace do document root není podporovaný výchozí režim; pro uploady a podobná data přidej konkrétní volume.

```bash
bash scripts/test.sh        # statické testy + jednotkové testy loggeru
bash scripts/deploy.sh      # sestavení nové verze, health + DB kontrola, návrat při selhání
bash scripts/status.sh      # stav služeb + smoke test
bash scripts/backup.sh      # konzistentní offline snapshot, krátký výpadek
```

Release skript je určen pro image build, nikoli pro režim legacy bind mount. Automatický deployment po schválení změny je možný přes `scripts/approved-release.sh` na vyhrazeném hostitelském checkoutu (viz dokumentace). Nepropojuje CI joby s hostitelským Docker socketem.

## Dokumentace

- [Architektura a provoz](docs/ARCHITECTURE.md)
- [Migrace původního serveru](docs/MIGRATION.md)
- [Bezpečnost, TLS a rotace tajných údajů](docs/SECURITY.md)
- [Testy, deployment, monitoring a zálohy](docs/OPERATIONS.md)
- [Změny oproti původní verzi](CHANGELOG.md)
- [Výsledek lokální validace](docs/VALIDATION.md)

Projekt nepřidává Kubernetes: pro tento rozsah je Compose vhodný. Vlastní zdrojový kód, licence použitých komponent a provozní data zůstávají oddělené.
