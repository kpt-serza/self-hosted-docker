# Provoz, monitoring a CI/CD

## Ověření

`bash scripts/test.sh` ověřuje YAML strukturu, Bash a PHP syntaxi, XML a chování loggeru (prázdná historie, limit 20, duplicitní skladba, poškozené JSON). Po `init.py` použij skutečnou validaci `docker compose --profile '*' config --quiet`. Po spuštění `bash scripts/smoke.sh` ověří proxy a přihlášení do DB přes PHP aplikační účet. `docker compose ps` a `docker compose logs --tail 100` pomohou při diagnostice. Pro radio profil ručně ověř Icecast status, oba mounty, Liquidsoap logy a historii. Nginx, PHP, MariaDB, Icecast, Gitea mají healthcheck; Shoutcast, Liquidsoap, logger, runner a Portainer vyžadují i funkční kontroly. Docker samotný nerestartuje unhealthy kontejner, pouze při ukončení procesu.

## CI a release

CI pro Gitea používá runner `linux-ci`, instaluje PHP CLI a testovací závislosti a checkout je připnutý na konkrétní commit akce. Lokální PHP CLI verze může být odlišná od 8.3; integrační GitHub workflow používá skutečný PHP 8.3 Docker image. Pokud Gitea checkout nedosáhne instance, ověř `GITEA_INSTANCE_URL` a DNS z job kontejneru, runner config a případný Gitea ROOT_URL (localhost není z jobu hostitel); dle verze runneru nastav dosažitelnou adresu instancí pro clone. Nepovoluj insecure TLS. Při prvním běhu ověř, že job nemá přístup k Docker socketu.

`deploy.sh` sestaví nový web image s unikátním tagem, nahradí web container, ověří health a DB a při neúspěchu zkusí znovu nastartovat předchozí image. Až po úspěchu uloží nový tag do `.env`. Starý image ponechává lokálně; neprovádí DB schema migrace. Není zero-downtime. Pro rollback po úspěšném release nastav `WEB_IMAGE` na předchozí tag a spusť `docker compose up -d --no-build --no-deps --wait webik`, pak smoke test. Pokud používáš TLS override, při správě proxy vždy používej stejné `-f` soubory; web deploy skript používá základní compose a nesmí přepisovat legacy web.

Volitelná automatizace release: vyhrazený, důvěryhodný checkout hlavní větve na hostiteli, chráněná větev main (review, zelené CI, žádný přímý push), čtecí deploy klíč, oddělená identita. `scripts/approved-release.sh` provede fast-forward pouze na main, testy a deployment. Spouštěj jej z hostitelského scheduleru až po zavedení této politiky (např. systemd timer níže); **nespouštěj libovolný kód z nedůvěryhodného PR na hostiteli**. Hostitelská identita s Docker právy je privilegovaná. Při chybě zůstane checkout na nové verzi pro diagnostiku a je třeba ruční náprava; nepředstíráme automatický rollback databáze ani Git historie.

## Monitoring a zálohy

Rotace Docker stdout/stderr logů: 10 MB × 3 soubory na službu. Shoutcast zapisuje vlastní soubory do `runtime/shoutcast/logs`; nastav hostitelský logrotate podle chování konkrétní verze (nebo pravidelně archivuj při odstávce). Pro pravidelnou kontrolu používej `scripts/status.sh`; vrací nenulový kód při chybě. Příklad cron pod důvěryhodnou identitou (cestu uprav):

```cron
*/5 * * * * cd /opt/kolej-infra && bash scripts/status.sh >> /var/log/kolej-status.log 2>&1
0 3 * * 0 cd /opt/kolej-infra && bash scripts/backup.sh >> /var/log/kolej-backup.log 2>&1
```

Nastav logrotate a doručování chyb/alertů; cron sám alerty nezaručuje. Pro dlouhodobé metriky můžeš přidat Prometheus/Grafana a externí kontrolu dostupnosti, nejsou implementovány. `backup.sh` způsobí plánovaný výpadek; zastaví dříve běžící kontejnery, archivuje named volumes a runtime, vypočítá SHA256 a pokusí se nastartovat stejné služby. Záloha obsahuje secrets a DB. Chraň ji, šifruj a kopíruj mimo hostitele. Nevztahuje se na externí hudební knihovnu, legacy web ani externí MySQL; zálohuj je zvlášť. Skript předpokládá výchozí project name `kolej-infra`, vlastní názvy volume vyžadují úpravu. Zálohy starších verzí nemaž, dokud neproběhne restore test.

Obnova do nového volume:

```bash
cd backups/ADRESAR_ZALOHY
sha256sum -c SHA256SUMS
cd ../..
bash scripts/restore-volume.sh backups/ADRESAR_ZALOHY/db_data.tar.gz kolej-db-restore-test
```

Potom vytvoř testovací override s novým volume a oddělenými porty. Zkontroluj kompatibilitu verze image, data a aplikační přístup. Nikdy nespouštěj obnovu do existujícího produkčního volume. Ověř i obnovu Gitea a Portaineru. Automatická rotace záloh není zavedena, aby nedošlo k nechtěnému mazání.

Pro kontrolu zranitelností lze na hostiteli po sestavení spustit např. `trivy image homelab-web:local` a skenovat ostatní skutečné image. Scanner není součástí CI; před veřejným provozem nastav politiku aktualizací a ověř všechny výsledky.
