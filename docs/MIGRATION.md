# Migrace bez ztráty dat

## Zásadní zjištění ze zdrojového ZIP

- Původní Compose montuje `./db_data`, `./gitea_data`, `./gitea_runner_data` a `./portainer_data`; nový stack používá **jiné, nové named volumes**. Nespouštěj `docker compose down -v`, nemaž staré adresáře a nekopíruj je za běhu databáze.
- `/var/www/webik` a `/root/shoutcast/pisnicky` jsou externí hostitelské adresáře, v hlavním archivu chybí jejich kompletní živý obsah. Uložené Git repozitáře mohou být starší než skutečný web.
- Gitea v archivovaném `app.ini` používá **MySQL na externí adrese**, databázi `gitea`. V archivovaném `db_data` jsou systémová schémata a `tipovacka`, nikoli schéma `gitea`. Git objekty a konfigurace v ZIP tedy nestačí k obnově účtů, issues ani Actions. Je nutné získat zálohu skutečné databáze Gitea zvlášť. ZIP může být nekonzistentní snapshot; nepoužívej jako jedinou zálohu.
- Port 8084 použitý ve staré konfiguraci mohl znamenat další existující Icecast server. Nový stack míří na vlastní Icecast (`icecast:8000`). Potvrď, že chceš přesměrovat vysílání. Původní relay nebyl zachován.

## 1. Inventura a záloha

Na původním serveru zaznamenej `docker ps`, verze/digests skutečně běžících image, `docker volume ls`, mounty, síťová nastavení, přístupové adresy, firewall, velikosti dat a volné místo. Výpisy `inspect` a `config` mohou obsahovat tajné údaje, nezveřejňuj je. Udělej zabezpečený snapshot všech hostitelských adresářů, ideálně při odstavených službách. Pro MariaDB vytvoř i logický dump (tabulky, triggery, routines, events). Při původním Compose lze typicky použít:

```bash
umask 077
# Starý kontejner; příkaz neobsahuje skutečné heslo.
docker exec test_webik_db sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mariadb-dump -uroot --single-transaction --routines --events --triggers tipovacka' > tipovacka.sql
```

Pokud heslo bylo změněno nebo data nepoužívají InnoDB, uprav způsob exportu a zajisti konzistenci odstávkou. Ověř návratový kód a obnov dump na testovacím serveru. Zálohuj Gitea podle dokumentace včetně skutečné externí DB, Git repozitářů, LFS, attachments a app.ini. Portainer zálohuj jeho nativní funkcí nebo studeným snapshotem dat.

## 2. Nový stack bokem

Rozbal nový ZIP do nového adresáře. `python3 scripts/init.py`. Nastav v `.env` alternativní porty (např. WEB_PORT=18080, GITEA_PORT=13000, GITEA_SSH_PORT=12222, GITEA_ROOT_URL=http://localhost:13000/, ICECAST_PORT=18085, SHOUTCAST_PORT=18002, PORTAINER_PORT=19443), aby nebyla kolize se starým stackem. Vypni automatické veřejné vysílání. Spusť pouze databázi, web a proxy podle README. Neměň starý stack.

## 3. Tipovačka a web

Obnov prověřený dump do nového prázdného schématu. Nepřenášej staré systémové schéma `mysql` ani root účet. Tento příkaz spouštěj až po ověření, že pracuješ s **novým** stackem:

```bash
docker compose exec -T database sh -c 'MYSQL_PWD="$(cat /run/secrets/db_root)" mariadb -uroot tipovacka' < tipovacka.sql
```

Zkontroluj počet tabulek/řádků a skutečné chování aplikace. Aplikaci nastav na host `database`, DB `tipovacka`, uživatele `webik`, heslo čti z `/run/secrets/db_app`. Nepoužívej root. Pokud potřebuje další schémata, přidej samostatné účty s minimálními oprávněními.

Pro dočasné zachování externího webu přidej do `.env` `LEGACY_WEB_DIR=/var/www/webik`, uprav kód/konfiguraci DB v samostatné pracovní kopii a použij:

```bash
docker compose -f docker-compose.yml -f compose.legacy-web.yml up -d --build database webik reverse-proxy
```

Mount je read-only. Pokud aplikace zapisuje playlist, logy, uploady, cache nebo soubory tipovačky, před přepnutím vyčleň pouze potřebné zapisovatelné adresáře/soubory do volumes; nedávej celému webrootu právo zápisu. Ověř `/tickets`, `/playlist`, `/radio`, `/podatip`, `/icecast`, `/pixi` a Jellyfin. Pro image-based deployment přejdi na očištěné `web/app/`; s legacy override nepoužívej `deploy.sh`.

## 4. Gitea – dva různé scénáře

**Čistá instalace:** nové SQLite, vytvoř uživatele, importuj/mirroruj prověřené Git repozitáře. Issues, účty, Actions historie apod. se nepřenesou pouhým importem Git repozitářů.

**Plná migrace:** obnov kompletní zálohu Gitea na testovacím prostředí, včetně původní MySQL databáze do samostatné kopie. Neodkazuj novou Gitea na produkční původní DB. Zachovej původní verzi Gitea nejprve (`GITEA_IMAGE` nastav na ověřený tag/digest 1.21.x), ověř plnou obnovu a prováděj postupný upgrade podle oficiálních release notes a dokumentace Gitea (https://docs.gitea.com/installation/upgrade-from-gitea). Přechod mezi 1.21 a 1.26 zde nebyl otestován. Starší verzi drž izolovanou. Pro zachování MySQL je dodán `compose.gitea-mysql.yml`; nastav `GITEA_DB_HOST`, `GITEA_DB_NAME`, `GITEA_DB_USER`, vlož nové heslo do `runtime/gitea_db` (soubor pod `runtime` s právy 0444, adresář 0700, necommitovat). Při upgrade vždy zálohuj DB i data; zkontroluj kompatibilitu `app.ini`, zejména `PASSWD__FILE` na původní verzi, kde může být nutné ruční lokální nastavení. Připoj obnovu dat do nového volume pomocí explicitního override a ověř owner UID/GID 1000 a původní cesty. Neobnovuj starou `.runner` registraci, registruj novou. Rotaci klíčů prováděj řízeně; Gitea SECRET_KEY může šifrovat uložené údaje, slepá změna může znepřístupnit integrace.

Náhrady historických workflow pro `icecast`, `personal-dashboard` a `test` jsou v `ci/legacy/`. Po prověření zkopíruj příslušný soubor do `.gitea/workflows/` daného samostatného repozitáře, commitni a ověř. Automatický restart cizího kontejneru byl nahrazen bezpečnou validací; skutečný release provádí hostitelský skript.

## 5. Rádio, Portainer, přepnutí

Znovu připoj hudební adresář a originální binárku podle README; zkontroluj kompatibilitu, přístupová práva, metadata, historii a oba streamy. Staré heslo nepřebírej. Pokud klienti používají původní porty/IP, přepnutí udělej až po ověření streamů. Portainer nastav nově (nebo použij zálohu a upgrade podle verze). Vytvoř nového runnera s novým tokenem.

Naplánuj odstávku, zastav zápisy do starých služeb, udělej finální dump/snapshot, obnov změny a ověř data. Až pak zastav staré kontejnery, změň nové porty a směrování a ověř funkci. Původní stack a zálohy zachovej offline do potvrzení. Pro návrat zastav nové služby a spusť staré ze zachovaných dat, ale pokud už nové prostředí přijalo zápisy, nejdřív je bezpečně přenes/rekonciliuj; jinak by se ztratily. Automatické spojení dat není součástí balíku.
