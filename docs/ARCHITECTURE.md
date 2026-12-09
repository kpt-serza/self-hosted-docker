# Architektura

```mermaid
flowchart LR
  U[Klient přes loopback / SSH / TLS] --> P[Nginx]
  P --> W[PHP Apache]
  W --> DB[(MariaDB)]
  P --> J[Jellyfin na hostiteli]
  L[Liquidsoap] --> I[Icecast 320 kbps]
  L --> S[Shoutcast 128 kbps]
  S --> H[History logger]
  H --> F[(history.json)]
  F --> W
  G[Gitea] --> R[Act Runner]
  R --> C[Izolované CI joby]
  R -. Docker API .-> D[Docker host]
  M[Portainer] -. Docker API .-> D
```

| Síť | Služby | Důvod |
|---|---|---|
| frontend | reverse-proxy, webik | jediný webový vstup |
| backend (internal) | webik, database | databáze bez publikovaného portu |
| radio | liquidsoap, icecast, shoutcast, history | streaming |
| ci (`kolej-ci`) | gitea, gitea-runner, CI joby | stabilní DNS a izolace od DB |
| management | portainer | oddělený management |

Sítě omezují běžnou komunikaci, nejsou bezpečnostní hranicí vůči službě s Docker socketem. Data se předávají z loggeru do webu přes read-only bind mount; web nemusí vstupovat do radio sítě. PHP aplikace může volat externí API přes frontend síť. Nginx obnovuje DNS webového backendu, takže po nahrazení kontejneru není nutný jeho restart. Jellyfin musí na hostiteli poslouchat na adrese dosažitelné z Docker bridge (ne jen na hostitelském 127.0.0.1) a pro `/jellyfin/` mít nastaven Base URL `/jellyfin`.

Výchozí persistentní named volumes: `kolej-infra_db_data`, `kolej-infra_gitea_data`, `kolej-infra_runner_data`, `kolej-infra_portainer_data`. Runtime konfigurace a historie jsou lokální mimo Git; hudba mimo image. Pro novou Gitea instalaci používáme SQLite, pro migraci původní externí MySQL je samostatný override.

Tagy PHP, MariaDB, Nginx a Gitea jsou připnuty na větev verze, Portainer na LTS kanál, Runner na 0.2.13 a Liquidsoap na 2.1.4. Nejde o immutable digests; po ověření na serveru je zaznamenej (`docker compose images`, `docker image inspect`), použij digests pro reprodukovatelné produkční nasazení a aktualizuj řízeně. Debian balíčky se instalují při buildu, nikoli ze snapshotu.
