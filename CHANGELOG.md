# Modernizace

- Odstraněny z distribuovaného projektu databázové soubory, Gitea/Portainer runtime, interní Git historie, klíče, hesla, tokeny, logy, historie přehrávání a proprietární Shoutcast binárka. Nový lokální generátor konfigurace a náhodných hesel.
- Nahrazená síť master_network pěti sítěmi, neveřejné DB, loopback porty, volitelný TLS webu, vypnuté otevřené registrace Gitea, opt-in služby s Docker socketem.
- Interní DNS pro web, Icecast, Shoutcast a Gitea runner. Gitea SSH port sjednocen s publikovaným portem. Původní Icecast image s neurčeným nastavením nahrazen vlastním Debian image, explicitní config a heslo. Shoutcast relay odstraněn ve prospěch přímého 128 kbps streamu, debug logy vypnuty. Liquidsoap a Shoutcast běží pod nenulovým UID.
- Logger historie v samostatném kontejneru, atomický zápis, limit 20, kontrola duplicit, validace JSON, timeout curl. Ochrana poškozeného souboru namísto tichého přepsání.
- PHP image, healthchecky, log rotation, CI testy, image-based release + rollback pokus, offline backup/restore, stavové kontroly, dokumentace.
- Původní live web, hudba a kompletní externí Gitea MySQL nebyly dostupné. Zachování dat vyžaduje migraci. Žádné původní produkční služby ani GitHub repozitář nebyly změněny.
