# Project Pigment

**Action roguelite desktop · Godot 4 · GDScript tipizzato · single player offline.**

Una figura d'inchiostro nata da memorie estratte attraversa gli Archivi, ritrova una bambina e il suo fiore rosso, combatte i Custodi e riporta ricordi ai proprietari. Il villaggio, le conoscenze e l'equipaggiamento sopravvivono alle incarnazioni.

La build **v0.10.0** apre l’avventura isometrica 2.5D a tre quarti, riutilizzando il percorso verificato della v0.9.2, prologo, villaggio, spedizione di sette camere compatte a seed, due scelte di ricompensa, un segreto narrativo facoltativo in ogni spedizione, Custode del Lutto, deposito, infusioni di prova e rito di reincarnazione. Grafica e audio sono placeholder originali. Dal 21 dicembre 2026 la nuova fonte principale per lo sviluppo è la **[Game Design Bible v0.4 Consolidated](docs/Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf)**. La baseline dell’avventura è dettagliata nell’[audit](docs/AUDIT.md).

## Documentazione

| Documento | Contenuto |
| --- | --- |
| [GAME_DESIGN](docs/GAME_DESIGN.md) | Regole consolidate, sistemi e direzione artistica. |
| [MEMORY_AUTHORING](docs/MEMORY_AUTHORING.md) | Come aggiungere ricordi, indizi, proprietari e storie. |
| [LORE](docs/LORE.md) | Mondo, personaggi, prima restituzione e campagna. |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | Componenti, transazioni, valutazione tecnica della camera e proposta incrementale. |
| [AUDIT](docs/AUDIT.md) | Stato verificato della build e incompatibilità con la v0.4. |
| [ROADMAP](docs/ROADMAP.md) | Milestone ordinate, criteri di accettazione e approvazioni aperte. |
| [DEVELOPMENT](DEVELOPMENT.md) | Storico, risultati dei test e checkpoint. |
| [AGENTS](AGENTS.md) | Handoff per agent e collaboratori. |

La [Bible v0.3](docs/Project-Pigment-Game-Design-Bible-v0.3.pdf) e i gameplay [v0.9.1](docs/gameplay-v0.9.1.mp4) / [v0.9.2](docs/gameplay-v0.9.2.mp4) documentano i checkpoint storici.

## Avvio

Richiede **Godot 4.4.1 o successivo** con renderer Compatibility. Nessuna estensione o risorsa esterna da scaricare.

```bash
git clone https://github.com/matttre3/pigment.git
cd pigment
godot --path . --editor
```

Importa `project.godot` nel Project Manager di Godot e avvia con **F5**. Puoi anche avviare direttamente da terminale.

```bash
godot --path .
godot --path . res://world/planar_sandbox_game.tscn
```

Su macOS, con Godot installato in Applicazioni, usa `/Applications/Godot.app/Contents/MacOS/Godot` in luogo di `godot` se l'eseguibile non è nel PATH. `world/planar_sandbox_game.tscn` è anche una scena autonoma, avviabile dall'editor con F6 sulla scena aperta.

## Avventura isometrica

F5 avvia `world/isometric_game.tscn` in Godot. Il prologo e il villaggio utilizzano una camera isometrica che segue il personaggio. Le camere compatte della spedizione sono inquadrate interamente, con varchi e ricompense della progressione già disponibile. Il movimento e la mira restano orientati allo schermo. La proiezione, gli oggetti e gli NPC sono ancora graybox, mentre la fisica, l'equipaggiamento e le transizioni utilizzano il sistema esistente. La [registrazione v0.9.4](docs/gameplay-v0.9.4.mp4) dimostra il percorso con input simulati.

La precedente scena planare `world/planar_game.tscn` è disponibile direttamente con F6 dall'editor e da terminale. Le prove F2/F3/F6 interne all'avventura usano ancora la sandbox/arena planare storica.

## Ricordi e diario v0.10

Ogni spedizione compatta riserva un segreto facoltativo in una camera antecedente al Custode. Il primo contenuto autentico è il carillon. Segui una risonanza laterale, ascolta le note, libera la camera ed esamina il punto con E/Y. Il ricordo rimane nello slot narrativo fino all’estrazione. **N / L3** apre il diario dei ricordi nelle aree sicure e mostra lo stato della memoria. Dopo il ritorno puoi offrirla al proprietario o custodirla nell'Archivio. Se perdi o manchi la memoria, resta disponibile in una successiva spedizione. Dopo stabilizzazione/restauro vengono proposte eco residue finché non si aggiungono altre storie compatibili.

[Video gameplay v0.10.0](docs/gameplay-v0.10.0.mp4). Per creare altri contenuti consulta la [guida alle memorie](docs/MEMORY_AUTHORING.md).

## Prova isometrica v0.9.3

Apri `world/experiments/isometric_sandbox.tscn` in Godot e premi **F6**, oppure esegui da terminale:

```bash
godot --path . res://world/experiments/isometric_sandbox.tscn
```

La stanza sperimentale contiene un pilastro alto, ostacoli, due echi, due armi e due varchi di ripetizione dell'incontro. **Tab** consente di alternare in tempo reale proiezione isometrica e planare sullo stesso stato di gioco. WASD/frecce o stick muovono sullo schermo, Spazio/B scatta, J/X o clic attacca, Q/LB cambia arma, R ripete la prova. Dopo aver liberato l'arena, E/Y al varco Ripeti o Cambia arma avvia un nuovo incontro. In `ProjectedView` puoi regolare angolo, rapporto verticale, zoom e trasparenza degli ostacoli.

La sandbox usa un profilo temporaneo in memoria. F5 avvia l’avventura isometrica. La [registrazione comparativa](docs/gameplay-v0.9.3-isometric.mp4) mostra due combattimenti completati con input simulati. Il 21 dicembre 2026 l’autore ha scelto l’isometria 2.5D come direzione del progetto. L’integrazione nelle scene dell’avventura procede per incrementi, con playtest di leggibilità e controllo.

## Comandi della build

| Azione | Tastiera / mouse | Controller (layout Xbox) |
| --- | --- | --- |
| Movimento | WASD o frecce | Stick sinistro / D-pad |
| Mira | Direzione di movimento / cursore col clic | Stick destro |
| Scatto | Spazio, Shift o K | A / B / RB |
| Attacco | J, X o clic sinistro | X |
| Cambia arma (villaggio e sandbox) | Q | LB |
| Deposito del villaggio | I | Back / View |
| Potenzia selezione nel deposito | U | RB |
| Dialogo, portale | E o Invio | Y |
| Diario dei ricordi (aree sicure) | N | L3 |
| Pausa e impostazioni | Esc | Start / Menu |
| Ripristina la stanza di prova | R | — |
| Ricomincia il prologo | F1 | — |
| Sandbox movimento | F2 | — |
| Sandbox combattimento | F3 | — |
| Spedizione di test | F4 | — |
| Arena sperimentale | F6 | — |

Le scorciatoie F1–F6 sono strumenti di sviluppo durante il gioco. F4 permette di provare subito una spedizione. Il dash può schivare attacchi, l'HUD ne mostra la ricarica. Muovendoti, puntando col mouse o con la levetta destra scegli la direzione del fendente. La lama ha attacchi rapidi (1+2 danni base), la falce maggiore portata e tempi più lunghi (2+3). Esc mette in pausa e permette di regolare effetti, ambiente musicale e scuotimento camera. I binding controller sono implementati. La prova fisica resta da svolgere.

## Percorso giocabile attuale

1. Risvegliati nell'Archivio, affronta un eco e attraversa il varco.
2. Visita bambina, Archivista, artigiano, laboratorio nel villaggio. Il dialogo del fiore permette di partire.
3. Attraversa sette camere con due scelte di premio dopo le camere 2 e 4. I varchi si aprono al clear, il bottino è raccolto automaticamente. Puoi scegliere Equipaggiamento, Frammenti o Polvere dove disponibili. Il riparo cura e consente estrazione anticipata oppure accesso al Custode.
4. Esplora la deviazione del ricordo facoltativo, affronta il Custode del Lutto oppure estrai dal riparo. Il carillon viene scoperto attraverso un’interazione esplicita, custodito nella run e stabilizzato con l’estrazione. Il nucleo rosso della build corrente proviene dal Custode; la restituzione consensuale, la custodia nell’Archivio e il rinvio rimangono disponibili.
5. Dopo l'estrazione concludi il rito al santuario per iniziare una nuova incarnazione. Il profilo conserva deposito e conseguenze narrative. La sconfitta perde le risorse volatili della run. L'altare blu sperimentale e il laboratorio permettono di provare rosso, blu e viola.

Questi sono i comportamenti della build attuale. Il prelievo da parte del Custode della Soglia e la rivelazione sono le prossime milestone, specificate nel [design v0.4](docs/GAME_DESIGN.md) e nella [roadmap](docs/ROADMAP.md).

Per riprodurre un seed, nell'Inspector di `Game` delle scene planari imposta `expedition_seed_override` a un intero non negativo. `-1` genera un nuovo seed. La riproducibilità del percorso vale a parità di catalogo e versione del generatore. La selezione del segreto dipende anche dalle memorie già stabilizzate nel profilo. La build mostra il seed nell'HUD.

## Architettura e scene

Le scene modulari principali sono `world/isometric_game.tscn` (avventura), `world/planar_game.tscn` (regressione planare), `world/planar_sandbox_game.tscn` (test di movimento e combat), `world/planar_spatial_game.tscn` (grafo spaziale storico), `world/game.tscn` e `world/sandbox_game.tscn` (riferimento laterale). Il controller planare espone i parametri nell'Inspector di `player/planar_player.tscn`. Mosse, stanze, attacchi e dialoghi sono configurabili nelle Resource di `data/`.

`player/`, `combat/`, `weapons/`, `enemies/` gestiscono il controllo e gli scontri. `world/` ed `expeditions/` i livelli e le run. `gear/`, `pigments/`, `hub/`, `narrative/` il progresso. `ui/` e `assets/` la presentazione. Il profilo locale in `user://pigment_gear_v1.json` ha schema interno v3, con migrazioni da v1 e v2. Le impostazioni sono in `user://pigment_settings.cfg`. Trovi i contratti, gli entry point e l'analisi della camera in [ARCHITECTURE](docs/ARCHITECTURE.md).

## Verifiche

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/prototype_test.gd
godot --headless --path . --script res://tests/expedition_test.gd
godot --headless --path . --script res://tests/gear_test.gd
godot --headless --path . --script res://tests/pigment_test.gd
godot --headless --path . --script res://tests/narrative_test.gd
godot --headless --path . --script res://tests/vertical_slice_test.gd
godot --headless --path . --script res://tests/spatial_layout_test.gd
godot --headless --path . --script res://tests/planar_slice_test.gd
godot --headless --path . --script res://tests/combat_feel_test.gd
godot --headless --path . --script res://tests/chamber_route_test.gd
godot --headless --path . --script res://tests/isometric_sandbox_test.gd
godot --headless --path . --script res://tests/isometric_adventure_test.gd
godot --headless --path . --script res://tests/memory_secret_test.gd
```

Verifica della v0.10.0 con Godot 4.4.1 su macOS arm64. **693 controlli superati, 0 fallimenti** in tredici suite (639 regressioni e 54 controlli delle nuove memorie). Le verifiche includono 500 seed per la scelta dei segreti, 500 per il grafo compatto e 500 per quello spaziale storico. I test usano profili isolati. I nuovi stati di restituzione e gli sblocchi regionali della v0.4 restano in roadmap. Vedi [DEVELOPMENT](DEVELOPMENT.md#iterazione-010--ricordi-nascosti-e-custodia).
