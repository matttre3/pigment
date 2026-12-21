# Architettura tecnica

Stack verificato sulla v0.9.2 (commit `22a612f`): Godot 4.4.1, GDScript tipizzato, renderer Compatibility, scene 2D modulari, Resource editabili, profilo JSON locale. Il progetto è offline, senza estensioni o servizi di rete. La [Bible v0.4](Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf), pp. 39–43, definisce le invarianti future. I contratti qui descritti come proposte non sono classi già implementate.

## Composizione attuale

| Area | Responsabilità ed entry point |
| --- | --- |
| `project.godot`, `world/planar_game.tscn` | Configurazione, InputMap e ingresso predefinito. Il nodo `PigmentGame` in `world/game.gd` carica la scena di livello, istanzia il player, collega interazioni, combattimento, HUD e persistenza. |
| `player/` | `PlanarPlayer` estende `PigmentPlayer` e usa `CharacterBody2D` sul piano. Input, velocità, dash, mira con mouse/levetta, legame con la salute e con l'arma. `PlayerCamera` è una `Camera2D`. Il `player/player.tscn` storico implementa il controller laterale. |
| `combat/`, `weapons/` | `Health`, `Hurtbox`, `HitData`, `AttackRunner`, `AttackDefinition`, `WeaponDefinition`, `Blade`. Hitbox in `AttackRunner` orientata vettorialmente. Invulnerabilità, knockback, fasi e combo. Moveset editabili in `data/archive_blade.tres` e `data/scythe.tres`. |
| `enemies/` | `MemoryEnemy`, `PlanarEncounter`, `PlanarCustodian`, proiettili, pattern e coordinamento. Scene e risorse definiscono i valori HP, danno, range, telegraph, recovery. |
| `world/`, `assets/` | `PrototypeLevel`, collisioni, marker, `InteractionPoint`, `PlanarNavigation`, `InkHazard`. Corpi sul pavimento separati da `planar_floor.gd`, `planar_wall.gd`, `planar_player_visual.gd`, `planar_enemy_visual.gd`, ombre e Y-sort. Audio/feedback e bottega restaurata hanno componenti dedicati. |
| `expeditions/` | `ExpeditionGenerator` delega a `ChamberExpeditionGenerator` (v2), `SpatialExpeditionGenerator` o al grafo laterale. `ExpeditionCatalog`, `ExpeditionRoomDefinition` e `ExpeditionGraph` definiscono e validano i moduli. `ExpeditionState` e `ExpeditionResult` gestiscono la run corrente e i risultati. |
| `gear/` | `GearCatalog`, `GearDefinition`, `GearItem`, `GearAffixDefinition`, `GearAffixRoll`, `LootRoller`, `RunLoot`. `GearProfile` è oggi anche il contenitore della progressione permanente. `GearProfileStore` gestisce salvataggio e caricamento. |
| `pigments/` | `PigmentCatalog`, `PigmentDefinition`, `PigmentRecipe`, `PigmentStock`, `PigmentCombat`. Due primari e un ibrido di prova. `GearProfile` convalida i costi e le ricette. |
| `narrative/`, `hub/` | `DialogueDefinition`, `MemoryDefinition`, `MemoryCatalog`, `MemoryLedger` e `HubProgress`. Ledger delle memorie, consenso di prova, rituale, incarnazioni e tracce del fiore. |
| `ui/` | HUD, minimappa della modalità spaziale storica, pannelli deposito, laboratorio, scelta narrativa, pausa e `PlaySettings`. La UI invia richieste al coordinatore e legge lo stato. |
| `data/`, `tests/` | Resource di configurazione condivise e dieci suite headless. Vedi [README](../README.md#verifiche). |

Flusso corrente (semplificato).

```mermaid
flowchart TD
  Game[PigmentGame] --> Level[PrototypeLevel]
  Game --> State[ExpeditionState]
  Catalog[ExpeditionCatalog] --> Generator[ExpeditionGenerator]
  Generator --> State
  Level --> Player[PlanarPlayer]
  Level --> Enemies[MemoryEnemy / Custode]
  Player --> Combat[Health / AttackRunner]
  Enemies --> Combat
  State --> Loot[RunLoot]
  Game --> Profile[GearProfile]
  Profile --> Hub[HubProgress / MemoryLedger]
  Profile --> Store[GearProfileStore]
  Game --> UI[HUD / pannelli]
```

Scene di ingresso conservate e caricate separatamente:

| Scena | Uso |
| --- | --- |
| [`world/planar_game.tscn`](../world/planar_game.tscn) | Build predefinita con 13 moduli compatti, camera fissa e seed. |
| [`world/planar_sandbox_game.tscn`](../world/planar_sandbox_game.tscn) | Prove planari di movimento e combattimento (stessa logica della build). |
| [`world/planar_spatial_game.tscn`](../world/planar_spatial_game.tscn) | Catalogo precedente di 15 stanze con connessioni reciproche e minimappa. |
| [`world/game.tscn`](../world/game.tscn), [`world/sandbox_game.tscn`](../world/sandbox_game.tscn) | Prototipo laterale e sandbox storici, utilizzati nelle regressioni dei sistemi condivisi. |

Il `PigmentGame` ha circa 890 righe e concentra caricamento delle scene, flussi UI, generazione, ricompense e transazioni narrative. È il punto di rischio per modifiche concorrenti. Per la prossima funzionalità estendere i componenti esistenti e introdurre un confine esplicito solo per il nuovo comportamento. Evitare di spezzarlo preventivamente o sostituire le scene funzionanti in blocco.

## Persistenza e transazioni attuali

- `user://pigment_gear_v1.json` è il nome storico del profilo. Lo schema interno attuale vale **3**, con migrazioni da 1 e 2. Conserva deposito, equipaggiamento, nuclei, frammenti, ricette, memorie, progressione narrativa, run reclamate, ultima spedizione, rito in attesa, ID del corpo attuale e storico di chiusure. `user://pigment_settings.cfg` è indipendente.
- `GearProfile.copy()` convalida la copia mediante serializzazione. `Game._commit_profile()` salva un candidato tramite file temporaneo e rename, poi sostituisce il profilo in memoria. Se fallisce, il flusso può essere riprovato. I profili non validi vengono preservati in una copia di recupero se possibile.
- `ExpeditionState` è soltanto runtime. L'estrazione convalida `RunLoot` e registra `run_id` una sola volta. `HubProgress` crea il nuovo `incarnation_id` quando chiude il rito o la sconfitta. Un riavvio dopo l'estrazione riprende la finestra del rito. Un viaggio attivo non è oggi ripristinabile. I tasti di debug possono uscire dalla run attiva senza un esito di produzione.

## Evoluzione incrementale proposta dalla v0.4

| Contratto futuro (Bible p. 41) | Riutilizzo ed estensione minima |
| --- | --- |
| ProfileSave | Estendere `GearProfile`/`HubProgress` al prossimo schema solo quando occorrono nuovi campi. ID di regioni vinte/sbloccate, conoscenze tecniche e rivelazione persistente. Preservare UID, nuclei, ricette, claim, memorie e conseguenze esistenti. |
| RunState | Estendere `ExpeditionState` con `region_id`, `depth_id`, fase e slot narrativo (`carried_memory_id`). Eventuale segreto pianificato separato da quello raccolto. `RunLoot` rimane per le risorse ordinarie. |
| RegionDefinition e difficoltà | Resource statiche con ID, catalogo di stanze, pool nemici, boss, regione successiva, profilo HP/danni/budget/élite e riferimento alle tabelle drop. Inizialmente estrarre i valori del dominio rosso attuale, con un secondo profilo di test. Il generatore riceve seed, regione e profondità. Nessuna dipendenza dal livello o dal loadout del giocatore. La compatibilità delle memorie può influenzare il segreto, senza scalare il combattimento. |
| ItemDefinition / Instance | Conservare `GearDefinition` / `GearItem`, `GearCatalog` e RNG basato su seed/stanza/slot. Aggiungere tabelle e campi effettivamente richiesti dalle successive milestone. |
| PigmentDefinition / FusionRecipe | Conservare ID `crimson`, `azure`, `violet`, commutatività e transazioni di costo. Quando serviranno giallo e verde, estendere stock, catalogo, ricette, effetti, validatori, UI e migrazione insieme. La prova blu resta distinta dalla vittoria blu. |
| MemoryDefinition / MemoryState | Estendere la definizione con tipo autentico/eco, compatibilità, prerequisiti, indizi, condizione del proprietario e conseguenze. `MemoryLedger` mantiene l'autorità sulla custodia stabile/restauro. Lo stato carried appartiene alla run. Uno slot, journal dedicato e interazione esplicita rimpiazzano il premio narrativo del boss. |
| Flower / Narrative | Conservare ID dei corpi, tracce, flag, ultimo risultato e ledger. Registrare esplicitamente le conoscenze e gli eventi della Soglia richiesti dalla prima rivelazione. |

La progressione richiede un commit idempotente **alla prima vittoria** anche in caso di morte successiva e un commit separato per l'estrazione del bottino. Definire la migrazione dei profili v3 con prove di compatibilità prima di attivare il nuovo schema. La presenza di un nucleo blu ottenuto dall'altare sperimentale, per esempio, non prova una vittoria nella regione blu. Il flag `trial_completed` può provenire anche dall'arena di prova. Preservare i progressi legittimi e sottoporre eventuali inferenze ambigue all'autore.

### Macchina a stati obiettivo (Bible pp. 25, 42)

```mermaid
stateDiagram-v2
  [*] --> HUB_READY
  HUB_READY --> RUN_ACTIVE: ingresso / run_id e seed
  RUN_ACTIVE --> EXTRACTION_AVAILABLE: Custode o punto di ritorno
  EXTRACTION_AVAILABLE --> RUN_ACTIVE: prosecuzione ammessa nella stessa run
  RUN_ACTIVE --> RUN_FAILED: morte
  EXTRACTION_AVAILABLE --> RUN_FAILED: morte prima del ritorno
  EXTRACTION_AVAILABLE --> HUB_RETURNED: estrazione una volta
  HUB_RETURNED --> MEMORY_RESTORED: offerta accettata
  MEMORY_RESTORED --> THRESHOLD_RECALL: prelievo
  HUB_RETURNED --> THRESHOLD_RECALL: santuario / senza offerta accettata
  THRESHOLD_RECALL --> RITUAL_COMPLETE: separazione
  RITUAL_COMPLETE --> REBIRTH
  RUN_FAILED --> REBIRTH
  REBIRTH --> HUB_READY
```

La prima vittoria per regione si salva quando diviene effettiva. `HUB_RETURNED` certifica il bottino e custodisce il ricordo se presente. `MEMORY_RESTORED` salva consenso, memoria e NPC atomici insieme alla fase di prelievo in attesa, così una chiusura dell'app o uno skip non lasciano una restituzione senza prelievo. Le presentazioni leggono la fase e possono essere riprese. La rivelazione completa si registra una sola volta al relativo evento riuscito (o allo skip confermato). `RITUAL_COMPLETE` conclude una sola volta l'ID del corpo/run e genera la nuova incarnazione. Il journal e i menu operano su richieste valide della fase. Lo stato permanente non dipende da timer, animazioni o dialoghi conclusi visivamente.

Quando il viaggio ancora attivo viene chiuso dall'app, serve una politica concordata di abbandono o ripresa. Per la release di produzione i tasti di debug non possono aggirare il terminale della run. La v0.4 permette ritorno/continuazione dove prevista: eventuali spedizioni consecutive su più regioni hanno bisogno di una definizione di confini coerente con la morte di ogni incarnazione. Per il primo slice basta una regione e il ritorno.

## Valutazione tecnica della camera

La v0.9.2 usa `CharacterBody2D` floating, mondo `Vector2`, collider rettangolari, pavimento ortogonale disegnato in `_draw()`, muri estrusi verticalmente e Y-sort. Il personaggio è ancorato ai piedi, mira e distanza sono calcolate sul piano, `PlayerCamera.configure_chamber_bounds()` adatta il viewport 1152×648 all'arena. Questo permette movimento in otto direzioni già oggi. La camera non proietta i due assi del terreno in diagonale come i concept isometrici delle pp. 28 e 37–38.

| Percorso | Vantaggi | Rischi e impatto |
| --- | --- | --- |
| A · 2D con proiezione visiva separata (prima prova proposta) | Conserva fisica 2D, hitbox, combattimento, navigazione, seed, Resource e collisioni. Replica l'estetica ortografica a tre quarti con geometria semplice. Usa una scena isolata e Compatibility. | Proiezione esplicita di pavimenti, muri, effetti e posizioni. Sort per piede proiettato, ostacoli che coprono il personaggio, camera e mira da convertire. Un canvas deformato in blocco distorcerebbe sprite e HUD. |
| B · Scena 3D ortografica con sprite 2D | Profondità, pavimento e altezza derivano naturalmente dalla geometria. Utile se servono dislivelli, strutture sovrapposte e luci 3D. | Riscrittura/adapter molto più esteso: `CharacterBody3D`, `Area3D`, sweep e raycast, navigazione sul piano XZ, input e picking, proiezione dei telegraph. Richiede nuove scene e regressioni. |
| Riferimento · planare corrente e laterale storico | Basi funzionanti per confronto del feeling e dei sistemi comuni. | Visivamente diverse dalla nuova tavola isometrica, soprattutto geometria e profondità. |

### Integrazione dell’avventura v0.9.4

`IsometricAdventure` estende il coordinatore `PigmentGame`. A ogni caricamento supportato associa `AdventureProjectionView` al nuovo livello e al player, disattiva la Camera2D e nasconde solo il canvas del livello fisico. In Archivio e villaggio la proiezione segue il player con zoom di viaggio e limiti sul piano; nelle camere compatte usa il fit dell’intera arena. La matrice inversa di `GroundProjection` guida input e puntatore. I varchi leggono `route_label` e `action_name` effettive. NPC, reliquiari, pericoli, boss e bottega sono rappresentati in graybox usando lo stato reale, e i pannelli HUD restano condivisi. Le scene planari esplicite restano disponibili, così come le aree di test interne F2/F3/F6 ancora planari. La scena predefinita è `world/isometric_game.tscn`.

### Esperimento reversibile A

La v0.9.3 implementa questa prova in `world/experiments/`. `GroundProjection.fit()` crea la trasformazione affine da piano fisico a viewport, `IsometricView` proietta il terreno e i volumi, ordina gli ancoraggi per profondità sullo schermo, disegna tell e hitbox e attenua la parete davanti al personaggio. Le sagome rimangono erette. `IsometricSandbox` riusa `PigmentGame`, HUD, nemici, armi, feedback e reset con un profilo in memoria. La sola estensione condivisa è `PlanarPlayer.screen_to_plane`, inversa identità nelle scene normali, con direzioni di input normalizzate dopo la trasformazione e picking del puntatore. Tab cambia la proiezione in tempo reale mantenendo i nodi fisici e il loro stato. La camera sperimentale è fissa sull’arena e configurabile tramite `ProjectedView`. I dettagli di prova sono in [DEVELOPMENT](../DEVELOPMENT.md#iterazione-093--sandbox-isometrica-sperimentale).


- Nuova scena separata di sandbox con pavimento, ostacolo alto, due varchi, player, un eco da mischia e uno a distanza, lama e falce già esistenti. Camera ortografica simulata con proiezione 2D e zoom fisso modificabile. Per il confronto usare la sandbox planare attuale e quella laterale di regressione.
- Mantenere posizione, velocità, raggi, distanze, navigazione e collisioni nel piano logico. Il renderer dedicato proietta gli ancoraggi al suolo: per esempio `P(x,y) = (a*(x-y), b*(x+y))` con `a > 0`, `b > 0`. Rapporto `b/a`, yaw e scala sono parametri della prova. Per una proiezione ortografica a yaw 45° e elevazione ~35° il rapporto è circa 0,58. Un valore 0,5 è un'altra baseline dimetrica da confrontare. L'altezza visiva si aggiunge nella direzione dello schermo verticale. Silhouette e testo restano eretti.
- Renderizzare pavimento e ostacoli proiettando i vertici. Visual/player/enemy e ombre seguono il piede proiettato. Gli ostacoli possono svanire quando coprono l'avatar, con sort deterministico. I telegraph, gli archi dei fendenti, i proiettili e i raggi dei pericoli usano la stessa proiezione, così il bordo visivo coincide con l'area fisica. L'HUD resta in coordinate schermo.
- Convertire l'input e la mira dal sistema di riferimento dello schermo al piano con l'inversa di `P`, normalizzando le diagonali e preservando l'intensità analogica. La mira col mouse usa la trasformazione inversa della camera e poi `P⁻¹`. Verificare che premere su, giù, destra o sinistra sposti il personaggio nella direzione percepita. Una semplice rotazione della Camera2D non simula l'inclinazione del terreno.
- La logica di gioco rimane condivisa se possibile, con un adapter visuale/input limitato e profilo temporaneo. Evitare di applicare trasformazioni non uniformi al root fisico. Per i test misurare la coincidenza tra collisione e tell, direzione dopo inverse, otto direzioni, dash, distanza, sort e leggibilità durante due scontri. Registrare brevi clip comparabili, quindi playtest umano su tastiera, mouse e controller reale.

Passare a B solo se il test A evidenzia un bisogno di geometria o occlusione che non può essere risolto a costo ragionevole. L’autore ha approvato il 21 dicembre 2026 l’isometria 2.5D come direzione. La prossima integrazione riusa la proiezione A e procede per scene, preservando la modalità planare di regressione, i salvataggi e i tag storici. Un eventuale passaggio 3D o refactor massivo richiede una decisione distinta. Criteri e ordine sono in [ROADMAP](ROADMAP.md).


## Memorie opzionali v0.10.0

`ExpeditionSecret.select()` riserva una sola risonanza per il percorso compatto usando RNG locale, `ExpeditionGraph`, slot `ExpeditionRoomDefinition.secret_anchor` su stadi obbligatori e `MemoryCatalog`/`MemoryLedger`. Il vincolo di compatibilità è l’array di ID delle stanze della `MemoryDefinition`. Il grafo conserva la versione 2 per la topologia invariata. `ExpeditionState.secret` e `carried_memory_id` conservano stato temporaneo distinto da `RunLoot`. La risonanza è raccolta tramite `InteractionPoint.Kind.SECRET`, con suono, frammento, HUD e diario. `GearProfile.claim()` riceve l’eventuale ID custodito come argomento separato e lo stabilizza nella stessa transazione dell’estrazione, preservando lo schema di salvataggio v3. Il boss continua a garantire il nucleo rosso con la regola di stabilizzazione corrente. Le modalità laterale/spaziale storiche mantengono le vecchie ricompense narrative per regressioni. Il catalogo seleziona il ricordo custodito o archiviato per `memory_owner_id` dell’NPC; consenso, dialoghi e colore sono configurabili. Le scene narrative specifiche possono aggiungere conseguenze dedicate. Vedi [MEMORY_AUTHORING](MEMORY_AUTHORING.md).
