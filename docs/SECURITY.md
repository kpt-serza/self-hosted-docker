# Bezpečnost a rotace

## Před zveřejněním

Původní ZIP obsahuje databázová hesla, streamovací hesla, runner token, Gitea konfigurační/JWT/SSH klíče, Portainer data a klíče, databázové soubory a interní Git objekty. Nový ZIP je neobsahuje. Nevypisujeme žádnou původní hodnotu. Pokud byly údaje sdíleny, považuj je za potenciálně kompromitované. Odstranění z nového archivu je **neodvolá**.

1. Zneplatni staré runner registrační a autentizační tokeny, odeber starého runnera, vytvoř nové tokeny. Zkontroluj Gitea Actions logy a audit. Změň účty/hesla a PAT/deploy klíče, které se dostaly do repozitářů. Prověř případné API/platební klíče ve skutečných webových zdrojích.
2. Změň stará streamovací hesla a aktualizuj všechny zdroje, relay a klienty koordinovaně. Authhash pro katalog obnov podle poskytovatele, pokud ho potřebuješ.
3. Změň databázová hesla **v běžící DB** pomocí `ALTER USER` pro přesnou kombinaci uživatel/host; nejprve ověř účty a přístupy, potom změň konfiguraci klientů. Pouhé přepsání Docker secretu stávající MariaDB účet nezmění. Nová čistá DB používá nově vygenerované hodnoty. Root heslo není dostupné PHP aplikaci.
4. Rotuj uniklé SSH host klíče, JWT klíče a certifikáty v rámci servisního postupu poskytovatele; ověř nové fingerprints důvěryhodným kanálem. U Gitea interních šifrovacích klíčů nejdřív záloha a kontrola dopadu na integrace. Neprováděj plošnou výměnu naslepo.
5. Zkontroluj staré Git commity, branches, tags, releases a vzdálené kopie. Nejjednodušší pro portfolio je založit nový čistý repozitář z tohoto ZIPu. Jestli zachováváš původní Git historii, použij `git filter-repo` pouze po záloze a dohodě se spolupracovníky, prověř všechny refs a řeš případné cache u hostingu. Již stažené klony nesmažeš. Starý ZIP bezpečně ulož jako neveřejnou zálohu nebo odstraň podle zálohovací politiky.

## Tajné údaje

`python3 scripts/init.py` tvoří `.env` (0600) a `runtime/` (0700), náhodná hex hesla a generované konfigurace. Nikdy nepřepisuje existující soubory. Secret soubory jsou uvnitř tohoto privátního adresáře čitelné pro UID služeb (0444); Docker Compose bind-mounted secrets nejsou šifrovaný vault. Přístup k hostiteli/Docker API znamená přístup k nim. Zálohuj je šifrovaně mimo Git. Pokud měníš radio hesla, regeneruj všechny tři výstupní konfigurace současně po odstavení rádia; `init.py` záměrně nepřepíše staré soubory. Nový token runneru zapiš bezpečně, např.:

```bash
chmod 600 runtime/runner_token
read -r -s -p 'Nový runner token: ' TOKEN; echo
printf '%s' "$TOKEN" > runtime/runner_token
unset TOKEN
chmod 444 runtime/runner_token
```

Při opětovné registraci odeber runner v Gitea a zneplatni token; po odstavení obnov jeho stav v **novém** prázdném volume, nikoli smazáním jiných dat. Nepovoluj nedůvěryhodné workflow. `docker_host: '-'` a `valid_volumes: []` mají zamezit běžnému přístupu jobů k hostitelskému socketu a bind mountům; ověř konkrétní chování použité verze. Samotný runner stále ovládá Docker host. Pro cizí kód použij oddělený VM/host/rootless izolaci a nepřipojuj produkční socket. Portainer je rovněž plně privilegovaný vůči Docker API. Obě služby jsou vypnuté do aktivace profilu.

## Přístup a TLS

Výchozí web, streamy, Gitea i Portainer jsou bindované na `127.0.0.1`, DB není publikovaná. Použij SSH tunel z klienta (příklad):

```bash
ssh -L 8080:127.0.0.1:8080 -L 3000:127.0.0.1:3000 -L 9443:127.0.0.1:9443 uzivatel@server
```

Pro webový TLS je připraven `compose.tls.yml`. Do `runtime/tls/` vlož vlastní důvěryhodný certifikát `fullchain.pem` a soukromý klíč `privkey.pem` (adresář 0700, klíč 0600, Nginx master musí mít právo čtení). Certifikát musí odpovídat doméně. V `.env` nastav `TLS_BIND_IP` (konkrétní povolená adresa hosta) a `TLS_PORT` (např. 443). Nech HTTP `BIND_IP=127.0.0.1`, jinak bude HTTP přístupné ze sítě. Spusť `docker compose -f docker-compose.yml -f compose.tls.yml up -d reverse-proxy`. TLS override se týká jen webu a Jellyfinu; Gitea a rádia potřebují vlastní TLS proxy/VPN, správný externí ROOT_URL a firewall. Portainer má vlastní HTTPS certifikát, pro vzdálený přístup použij důvěryhodný certifikát. Automatické získávání a obnova certifikátů nejsou implementovány; závisí na doméně a DNS. Pokud již máš externí TLS proxy, používej ji a uprav trusted proxy podle skutečné IP. Ověř firewall (Docker published ports mohou obejít běžné UFW rules) a přístup z jiné sítě.

## Zbývající rizika

Shoutcast je uzavřená binárka, Liquidsoap má zachovanou starší verzi, Portainer/runner mají socket a některé image používají pohyblivé minor/LTS tagy. Zaveď pravidelný security update a scanner (např. Trivy), otestuj fixy a připni ověřené digests. Audit skutečných PHP aplikací, hostitele, firewallu, certifikátů a runtime není součástí statické opravy. Nová architektura snižuje riziko, není potvrzením bezpečné produkce.
