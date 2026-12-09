# Lokální validace

Provedeno nad novými soubory v izolovaném prostředí, nikoli nad produkčním serverem.

| Kontrola | Výsledek |
|---|---|
| Bash syntaxe všech skriptů | OK |
| PHP syntaxe všech tří PHP souborů | OK |
| YAML struktura hlavního Compose, workflow a runner config | OK (PyYAML, ne Docker Compose) |
| XML šablona Icecast a generovaná konfigurace | OK |
| Historie: prázdný soubor, 25 skladeb → posledních 20, duplicita, neplatný JSON | OK |
| Init: oprávnění, náhodné tajné údaje, opakované spuštění nepřepíše data, shoda konfigurací | OK |
| Git ignore pro runtime, .env, hudbu a Shoutcast binárku | OK |
| Nginx HTTP a TLS (`nginx -t`, dočasný lokální certifikát a lokální Jellyfin adresa) | OK |
| Porovnání detekovaných starých hesel a tokenů s novými soubory, kontrola PEM markerů | OK; omezená kontrola, nikoli úplný secret audit |
| Docker build, Compose engine, skutečné kontejnery a CI běh | NEPROVEDENO – zde není Docker daemon/CLI |
| Shoutcast/Liquidsoap funkční stream a Jellyfin | NEPROVEDENO – chybí živé prostředí/hudba |
| Obnova DB, plný upgrade Gitea, migrace aplikace, TLS certifikát uživatele | NEPROVEDENO – nutný skutečný server a zálohy |

Před produkčním nasazením proveď kroky v MIGRATION.md a OPERATIONS.md. Původní archiv nebyl změněn.
