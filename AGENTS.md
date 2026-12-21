# Project Pigment — passaggio di consegne

## Stato e direzione

- La base verificata è il tag `v0.9.2`. Godot 4.4.1, GDScript tipizzato e renderer Compatibility. Il progetto apre direttamente la versione 2.5D a tre quarti.
- La [Game Design Bible originale](docs/Project-Pigment-Game-Design-Bible-v0.3.pdf) definisce lore e sistemi. Le decisioni successive dell'autore sono in [DEVELOPMENT.md](DEVELOPMENT.md) e hanno precedenza sulla precedente direzione platformer.
- Il loop corrente comprende prologo, villaggio, spedizione di sette camere compatte, estrazione, memoria, equipaggiamento, pigmenti e rito di reincarnazione. La camera in spedizione è fissa, i varchi si aprono dopo il combattimento, il loot è raccolto automaticamente ed è volatile fino all'estrazione. Due scelte (rispettivamente due e tre porte) offrono equipaggiamento, frammenti e polvere.
- Gli asset visivi e audio sono originali e provvisori. Le reference Hades, Isaac, Dead Cells e Metin2 indicano meccaniche e ritmo.
- Prossimo lavoro concordato: v0.10, approfondimento di armi, loot e sinergie. La v0.9.2 ha completato le scelte di ricompensa a due e tre varchi. Il piano e i criteri di verifica sono nel DEVELOPMENT.

## Avvio e scene

Importa `project.godot` in Godot e avvia con F5. Da terminale: `godot --path .`. F2/F3 aprono la sandbox, F4 avvia una spedizione e F1 riapre il prologo. Il seed riproducibile si imposta su `expedition_seed_override` in Game.

- `world/planar_game.tscn`: scena predefinita, catalogo `data/expedition/chamber_catalog.tres`.
- `world/planar/chambers/`: moduli compatti manuali e progressione corrente.
- `world/planar_spatial_game.tscn`: precedente versione 2.5D con mappa spaziale, conservata per regressione.
- `world/game.tscn`: prototipo laterale storico, conservato per regressione.
- `world/game.gd`: coordinatore di scene e segnali; `expeditions/`: generatori, grafo e stato del viaggio; `player/`, `combat/`, `weapons/`, `enemies/`: meccaniche; `gear/`, `pigments/`, `hub/`, `narrative/`: persistenza e progressione. Le rappresentazioni provvisorie sono in `assets/`.

## Verifiche e collaborazione

Prima di una modifica consulta stato Git, README e DEVELOPMENT. Lavora su un branch dedicato per ridurre conflitti tra agent, conserva le modifiche concorrenti e aggiorna la documentazione insieme alle scene e alle Resource. Preferisci commit coerenti e riproducibili.

Importa le classi e le risorse con `godot --headless --path . --editor --import --quit`. Esegui le suite elencate nel README. Il checkpoint v0.9.2 ha 541 controlli passati, compresa la verifica di 500 seed per il nuovo percorso. Gli ultimi controlli coprono `tests/chamber_route_test.gd`. Ogni test che avvia Game usa un profilo temporaneo o `profile_path = ""` e `settings_path = ""` per preservare il progresso reale dell'utente. Il profilo persistente è in `user://pigment_gear_v1.json`; impostazioni in `user://pigment_settings.cfg`. Evita di committare profili, cache `.godot/` o build locali.

Per ogni milestone dichiara gli esiti reali dei test e distingui il playtest con input simulati dal playtest umano. Il [video della v0.9.2](docs/gameplay-v0.9.2.mp4) mostra il comportamento di riferimento.
