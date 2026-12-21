# Project Pigment · passaggio di consegne

## Fonte di riferimento e baseline

- La fonte primaria è la [Game Design Bible v0.4 Consolidated](docs/Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf), 21 dicembre 2026. Consultala prima di implementare una nuova meccanica. Prevale sulla v0.3 e sulle precedenti note in conflitto.
- Base giocabile e verificata `v0.9.2` (commit `22a612f`), Godot 4.4.1, GDScript tipizzato, Compatibility, motore 2D planare a tre quarti. La v0.9.3 aggiunge l’esperimento riproducibile `world/experiments/isometric_sandbox.tscn` in una sandbox separata. Tab alterna le due proiezioni nel medesimo incontro. Il progetto contiene anche riferimenti spaziale e laterale funzionanti.
- [GAME_DESIGN.md](docs/GAME_DESIGN.md) e [LORE.md](docs/LORE.md) descrivono il contratto di prodotto. [AUDIT.md](docs/AUDIT.md) descrive esattamente lo stato attuale e le incompatibilità con la v0.4. [ARCHITECTURE.md](docs/ARCHITECTURE.md) contiene i contratti tecnici attuali e proposti. [ROADMAP.md](docs/ROADMAP.md) ordina le milestone e raccoglie le decisioni aperte. [DEVELOPMENT.md](DEVELOPMENT.md) è lo storico delle verifiche. README contiene avvio, comandi e test.
- L’autore ha approvato l’isometria 2.5D il 21 dicembre 2026. M1b/v0.9.4 ha integrato la proiezione in `world/isometric_game.tscn` (avventura predefinita), mantenendo le scene planari storiche. Prossimo sviluppo M2 segreto del carillon, prelievo/rivelazione, sblocco regionale e vertical slice v0.4. Conservare il motore 2D e la proiezione separata come base iniziale, con playtest umano ancora aperto. Richiedere approvazione prima di un refactor massivo o passaggio alla fisica 3D. Evitare di anticipare regioni, ricette, slot, finali e asset definitivi.

## Vincoli di prodotto da rispettare nelle future implementazioni

- Difficoltà fissa per regione e profondità, selezionabile, senza scaling legato al personaggio. La prima vittoria salva permanentemente nucleo e prossima regione. Il loot si stabilizza all'estrazione. Le regioni superate restano accessibili.
- Ogni run contiene un segreto raggiungibile ma facoltativo, memoria autentica unica e disponibile oppure eco. Memorie in custodia separate dal loot. Restituzione nella finestra di chiusura solo con consenso, conseguenza atomica e permanente. Il prelievo del Custode della Soglia segue l'accettazione. La prima restituzione accettata rivela l'identità della figura. Anche miss/rifiuto e morte prematura permettono di chiudere l'incarnazione. Fiore, bambina, profilo e villaggio garantiscono continuità.
- L'attuale v0.9.2 non soddisfa ancora questi criteri in tutte le parti. In particolare assegna il carillon al boss e il nucleo all'estrazione, prevede un rito separato dopo restituzione e non ha regioni selezionabili. Proteggere il lavoro funzionante mentre si implementano le correzioni pianificate, adeguando le aspettative dei test pertinenti.
- Gioco single player offline, struttura modulare esistente, Resource per le definizioni, dati temporanei di run distinti dal profilo, componenti separati dalla presentazione. Asset originali provvisori, palette grigia/avorio e saturazione associata a pigmenti e conseguenze. Nessuna classe obbligatoria. I valori economici, gli effetti e gli slot futuri vanno confermati tramite playtest.

## Avvio e lavoro nel repository

Importare `project.godot`, F5 per avventura. F2/F3 sandbox, F4 spedizione, F1 prologo di prova. Da terminale `godot --path .`. `world/isometric_game.tscn` e `world/planar_game.tscn` usano `data/expedition/chamber_catalog.tres`. `world/planar_sandbox_game.tscn` è la sandbox planare. Le scene `world/planar_spatial_game.tscn` e `world/game.tscn` servono anche per le regressioni. Il seed riproducibile va impostato su `Game.expedition_seed_override`. La nuova sandbox si avvia con `godot --path . res://world/experiments/isometric_sandbox.tscn`. Tab cambia solo la proiezione di confronto.

Prima di lavorare consultare stato Git, branch remoti e ROADMAP per evitare duplicazioni. Lavorare su un branch dedicato con commit coerenti, preservare modifiche concorrenti e tag storici, evitare force push. Coordinare interventi su `world/game.gd`, `GearProfile`/`HubProgress` e cataloghi condivisi quando più agent lavorano contemporaneamente. Aggiornare solo i documenti pertinenti. La ROADMAP resta la fonte delle priorità correnti.

## Verifiche e dati di prova

Eseguire prima `godot --headless --path . --editor --import --quit`, poi le suite elencate nel [README](README.md#verifiche). La v0.9.4 ha superato 639 controlli in 12 suite (584 regressioni e 55 controlli di integrazione), incluse le verifiche di 500 seed del grafo compatto e 500 di quello spaziale. I test e le registrazioni devono usare `profile_path = ""` / `settings_path = ""` oppure file di prova isolati. Preservare il profilo reale `user://pigment_gear_v1.json` (schema v3) e `user://pigment_settings.cfg`. Mantenere migrazioni e compatibilità degli UID, delle memorie e dei progressi già acquisiti. Non committare profili, cache `.godot/` o build locali.

Per ogni milestone documentare risultati reali dei test e limiti. Le registrazioni di gioco automatizzate come il [video v0.9.2](docs/gameplay-v0.9.2.mp4) sono verifiche del motore con input simulati. Il playtest umano e la prova gamepad richiedono una sessione dedicata. Se Godot non può essere eseguito, dichiararlo.
