# Project Pigment — sviluppo

## Iterazione 0.10 — Ricordi nascosti e custodia

- M2 della Bible v0.4. Il carillon è la prima storia autentica pubblicata nel `MemoryCatalog`. Il selettore `ExpeditionSecret` usa seed, ledger permanente e quattro slot pre-boss progettati a mano su stadi obbligatori. Ogni percorso compatto offre una memoria sconosciuta compatibile oppure un'eco residua. Il segreto è opzionale, con indizio visivo e due cue sonori originali. Il boss non assegna più il carillon nel percorso compatto.
- Esame esplicito, frammento narrativo, `ExpeditionState.carried_memory_id`, slot HUD e diario N/L3 distinto dalle risorse ordinarie. La morte libera la memoria, l'estrazione anche anticipata la stabilizza in un'unica transazione con il profilo v3. Gli ID già custoditi, archiviati o restituiti non ricompaiono. Il rito può procedere se il ricordo è mancato.
- Resource generiche con ID univoci, proprietario, titolo, compatibilità, indizio, testo, consenso, dialogo di ritorno e accento cromatico. Un altro NPC con `memory_owner_id` può ricevere la propria memoria senza una nuova logica dedicata. La [guida alle nuove storie](docs/MEMORY_AUTHORING.md) documenta il flusso. Le modalità storiche conservano il comportamento precedente.
- Verifiche Godot 4.4.1 macOS arm64: import e 13 suite, **693 controlli superati, 0 fallimenti**. I 54 controlli di `memory_secret_test.gd` verificano 500 seed con slot obbligatori raggiungibili e variabili, unicità, validazione dei dati, miss, morte, ripetizione, custodia, estrazione senza boss, diario, restituzione, eco e seconda storia sintetica tramite un diverso proprietario con stato e accento distinti. Le 639 regressioni precedenti sono conservate.
- [Gameplay v0.10.0](docs/gameplay-v0.10.0.mp4) registrato in Compatibility su Apple M1, input simulati. Seed 8, il carillon viene esaminato alla quarta camera, custodito mentre si sceglie Polvere, estrazione dopo entrambe le fasi del Custode e sette camere. Stabilizzati 5 oggetti, 20 polvere, 10 frammenti rossi e il carillon, consultazione del diario e restituzione all’artigiano con ripristino del colore. Video 85,8 secondi, 1152 × 648, 60 FPS e audio stereo. Rimangono da validare ritmo, leggibilità e controller fisico nel playtest umano.
- Prossimo sviluppo M3, prelievo/rivelazione e finale di run con rifiuto, ripresa e skip idempotente. Il contenuto oltre il carillon sarà aggiunto attraverso le Resource per storie, memorie e proprietari.

## Iterazione 0.9.4 — Avventura isometrica

- M1b implementato: `world/isometric_game.tscn` è l’ingresso predefinito con prologo dell’Archivio e villaggio a camera isometrica di viaggio, camere compatte con camera fissa isometrica. Il coordinatore e le scene fisiche restano condivisi. Il renderer mostra il fiore, portali con etichette effettive, NPC, reliquiari, bottega, pericoli e Custode con telegraph sul piano. Le scene planari storiche e le sandbox di prova F2/F3/F6 restano accessibili.
- Godot 4.4.1 macOS arm64: import e 12 suite, 639 controlli superati, zero fallimenti (584 regressioni e 55 controlli isometrici di integrazione). Il nuovo test percorre il risveglio, colpisce realmente l’eco, parla con la bambina, avvia seed 8 e verifica le camere con clear, premi, porte, estrazione e rito. I profili di prova sono isolati.
- [Gameplay v0.9.4](docs/gameplay-v0.9.4.mp4): sessione motore con input simulati, seed 8, scelta Frammenti e Polvere, sette camere, entrambe le fasi del Custode e ritorno al villaggio con 5 oggetti, 20 polvere e 10 frammenti rossi stabilizzati. MP4 63 secondi a 1152 × 648, 60 FPS e audio stereo. La rappresentazione rimane provvisoria, il playtest umano e il controller fisico restano aperti.
- Prossimo passo M2 (carillon nascosto e custodia) secondo la Bible v0.4.

## Decisione di camera · 21 dicembre 2026

L’autore ha scelto la visuale isometrica 2.5D come direzione di sviluppo, dopo la consegna della sandbox v0.9.3. Il prossimo incremento pianificato è M1b/v0.9.4, integrazione isometrica del primo percorso dell’avventura attraverso il prologo e una camera di spedizione. Riferimento tecnico iniziale: proiezione 2D separata dal piano fisico; playtest umano e affinamento dei parametri restano aperti. La [roadmap](docs/ROADMAP.md) e l’[architettura](docs/ARCHITECTURE.md) recepiscono questa decisione.

## Iterazione 0.9.3 — Sandbox isometrica sperimentale

- Implementato M1 della [roadmap v0.4](docs/ROADMAP.md): `world/experiments/isometric_sandbox.tscn` è una scena autonoma con camera fissa, proiezione a 45° e rapporto verticale iniziale 0,58, pavimento, muri e ostacoli graybox, due echi, lama, falce e due varchi bloccati fino al clear. Tab alterna la vista isometrica e quella planare sul medesimo stato fisico. I parametri sono esposti su `ProjectedView`.
- `GroundProjection` trasforma il piano fisico in coordinate schermo e fornisce l'inversa per input e puntatore. `IsometricView` rappresenta i collider reali, i telegraph, i proiettili, l'impatto e gli attori con silhouette erette e trasparenza in caso di occlusione del protagonista. La scena riusa `PigmentGame`, `PlanarPlayer`, il combat, l'IA, l'equipaggiamento e l'HUD esistenti. Il profilo e le impostazioni del test sono in memoria. Il main scene, le scene storiche, i sistemi narrativi e di spedizione rimangono sulla base precedente.
- Avvio: `godot --path . res://world/experiments/isometric_sandbox.tscn` oppure F6 da editor con questa scena aperta. Tab cambia camera, Q arma, E/Y ripete tramite i varchi dopo il clear, R resetta, Esc applica la pausa.

### Verifiche v0.9.3

- Godot 4.4.1 su macOS arm64, import e avvio headless. Undici suite: **584 controlli superati, 0 fallimenti**. Le dieci regressioni originali conservano 541 controlli, comprese le verifiche dei 500 seed a camere e 500 seed spaziali.
- `tests/isometric_sandbox_test.gd`: **43 controlli superati**. Fit e inversa della proiezione, otto direzioni reali e magnitudine analogica, toggle senza sostituire il corpo/collider, puntatore inverso, dash evasivo e collisione al muro, trasparenza selettiva, mira e allineamento del collider, colpi con entrambe le armi, telegraph e proiettile reali, blocco e replay dei due varchi.
- [Video comparativo](docs/gameplay-v0.9.3-isometric.mp4) nel renderer Compatibility su Apple M1, input simulati. L'incontro isometrico è concluso con la lama e la mira al puntatore verificata, il secondo passa alla falce tramite il varco dedicato e viene concluso in vista planare. Entrambe le prove terminano con 4 punti salute su 5. Il confronto ha confermato il toggle al volo, due dash e sette hit totali. MP4 di 13,2 secondi, 1152 × 648, 60 FPS e audio stereo. Le registrazioni non costituiscono playtest umano.
- Rimane da provare il controllo con hardware fisico e confrontare leggibilità, orientamento, occlusione e affaticamento in una sessione umana. La migrazione definitiva della camera richiede la decisione dell'autore. Il prossimo milestone di gameplay proposto è M2, carillon nascosto e custodia narrativa.

## Allineamento alla Game Design Bible v0.4

21 dicembre 2026. La [Game Design Bible v0.4 Consolidated](docs/Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf) è stata letta integralmente (44 pagine e tavole concettuali) e adottata come riferimento principale. I documenti correnti sono [GAME_DESIGN](docs/GAME_DESIGN.md), [LORE](docs/LORE.md), [ARCHITECTURE](docs/ARCHITECTURE.md), [AUDIT](docs/AUDIT.md) e [ROADMAP](docs/ROADMAP.md). La roadmap proposta sostituisce le priorità della precedente pianificazione, conservata nel tag v0.9.2. Le sezioni successive di questo file raccontano il comportamento e le scelte delle rispettive versioni storiche.

- Baseline ispezionata `22a612f` (`v0.9.2`). Preservate scene planari, laterali e spaziali, codice, Resource e progressi persistenti. Questa iterazione riguarda audit e documentazione, senza modifiche funzionali. I nuovi requisiti del segreto narrativo, prelievo, rivelazione, prima vittoria regionale e isometria sono pianificati nell'audit e nella roadmap.
- Import finale della baseline eseguito con **Godot 4.4.1 su macOS arm64**. Nessun errore di script, risorsa o avviso rilevato nei log di import e delle suite. Tutte le dieci suite sono state rieseguite, con profili di prova isolati.

| Suite (`tests/…_test.gd`) | Controlli superati | Fallimenti |
| --- | ---: | ---: |
| prototype | 81 | 0 |
| expedition | 58 | 0 |
| gear | 33 | 0 |
| pigment | 41 | 0 |
| narrative | 34 | 0 |
| vertical_slice | 24 | 0 |
| spatial_layout | 23 | 0 |
| planar_slice | 58 | 0 |
| combat_feel | 29 | 0 |
| chamber_route | 160 | 0 |
| **Totale** | **541** | **0** |

Il controllo spaziale ha generato 500 layout e il controllo a camere 500 seed, con riproducibilità e validità del grafo. L'esecuzione riguarda il comportamento della v0.9.2. I nuovi criteri della v0.4 non sono ancora implementati. Il playtest umano e controller fisico restano aperti. Prossima proposta: sandbox isometrica separata M1, poi ciclo del ricordo e della Soglia.

## Iterazione 0.9.2 — Varchi di ricompensa multipli

- La spedizione resta a sette camere, con avanzamento a senso unico e camera fissa. Il seed crea due scelte, dopo la seconda camera fra due varchi e dopo la quarta fra tre. Tutte le alternative convergono alla tappa successiva e al riparo, quindi al Custode.
- Le categorie visibili sono Equipaggiamento (un combattimento ricompensato), Frammenti (4 polvere, 2 frammenti rossi e 1 blu con nucleo blu attivo) e Polvere (7 polvere e 1 frammento rosso). I valori sono proposte di bilanciamento, configurabili nella Resource della stanza. Il prompt contestuale mostra la quantità effettiva di materiali.
- Aggiunte la Sala dei tre sigilli e il Deposito d'inchiostro, portando il catalogo a 13 scene manuali. I varchi sono affiancati e bloccati fino alla liberazione della camera. Il tesoro si assegna entrando e il bottino resta volatile fino all'estrazione. Il generatore è versione 2 per rendere esplicita la compatibilità dei seed.
- Il catalogo precedente spaziale e le scene laterali restano disponibili per le regressioni. Il progetto predefinito continua a utilizzare il catalogo a camere.

### Verifiche v0.9.2

- `tests/chamber_route_test.gd`: 160 controlli superati, 13 scene e 500 seed riproducibili. Verifiche di due e tre varchi, blocco e apertura di ciascun ingresso, quantità esatte di entrambe le categorie materiali, raccolta automatica, unicità, percorso equipaggiamento, estrazione e rito.
- Nove suite precedenti: 381 controlli superati. Totale complessivo **541 controlli superati, 0 fallimenti**. Import eseguito con Godot 4.4.1.
- [Registrazione della v0.9.2](docs/gameplay-v0.9.2.mp4) nel renderer Compatibility su Apple M1, con input simulati. Seed 8, sette camere visitate, scelta Frammenti nella sala a due varchi e Polvere nella sala a tre varchi, Custode sconfitto dopo la seconda fase e ritorno al villaggio con 5 oggetti, 20 polvere e 10 frammenti rossi stabilizzati. Il video dura 63 secondi, a 1152 × 648, 60 FPS e audio stereo.
- Le quantità, la difficoltà e il ritmo richiedono ancora playtest umano.

## Iterazione 0.9.1 — Refactor delle spedizioni in camere

La struttura delle spedizioni segue la direzione scelta il 21 dicembre: camere di combattimento autonome, percorso breve e comprensibile, scelta di ricompensa e avanzamento.

- Il catalogo predefinito contiene 11 scene 2.5D originali, ciascuna con dimensioni e ostacoli progettati a mano. Il viewport fisso inquadra l'intera arena con margine per l'HUD. Il primo ingresso è già un combattimento.
- Il seed compone sette camere visitate. Il percorso procede da un combattimento al successivo, propone una sola biforcazione tra equipaggiamento e frammenti, passa al riparo e raggiunge il Custode. Le alternative hanno la stessa profondità e convergono nella camera seguente. I varchi sono raggruppati sulla stessa parete visibile, mostrano il blocco durante gli incontri e indicano la ricompensa nei due soli casi di scelta. L'estrazione anticipata resta al riparo.
- Il bottino degli echi viene registrato per slot e raccolto in un unico premio alla liberazione della camera. Il reliquiario della scelta conferisce quattro polvere, due frammenti rossi e, a nucleo blu acquisito, un frammento blu. La raccolta rimane volatile fino all'estrazione. L'HUD mostra l'avanzamento Camera N/7 e le ricompense in una notifica inferiore per mantenere visibili i varchi.
- Il generatore a camere è deterministico, riutilizza le risorse e i sistemi di combattimento, nemici, trappole, boss, loot, pigmenti e narrazione. La topologia spaziale con backtracking resta accessibile dalla scena di regressione `world/planar_spatial_game.tscn`. Il nuovo ingresso di gioco utilizza esclusivamente il catalogo a camere.
- Grafica e suono restano provvisori. La durata del ciclo e la distribuzione delle ricompense sono da valutare nel playtest umano.

### Verifiche v0.9.1

- `tests/chamber_route_test.gd`: **102 controlli superati**, 11 scene e 500 seed con percorsi forward-only, camera fissa, apertura dei varchi, premi automatici, entrambe le alternative di ricompensa, Custode, estrazione e rito.
- Nove suite precedenti: **381 controlli superati**. Totale complessivo **483 controlli superati, 0 fallimenti**.
- Registrazione effettiva nel renderer Compatibility su Apple M1 con input simulati. Seed 8, sette camere, scelta frammenti, Custode sconfitto dopo la fase radiale, 6 oggetti, 15 polvere e 10 frammenti rossi stabilizzati all'estrazione. Il file MP4 dura 63 secondi a 60 FPS con audio stereo e mostra il prologo, il villaggio, la spedizione e il ritorno. Il playtest umano resta da effettuare.

## Iterazione 0.9 — Game feel e combattimento 2.5D

- Il controller planare espone accelerazione, frenata e inversione più rapide, scatto con ricarica e tempi di buffer affinati, possibilità di accodare un attacco durante lo scatto e feedback della schivata riuscita una sola volta per scatto. La camera anticipa movimento e mira e usa uno zoom contestuale fra sale compatte e ampie. I colpi presentano una traiettoria provvisoria animata durante startup, fase attiva e recupero.
- La navigazione condivisa per stanza usa una griglia AStar con margine per i corpi, costruita una volta per livello dalle collisioni geometriche. Gli echi inseguono la figura aggirando gli ostacoli e mantengono la distanza reciproca. Il coordinatore ammette fino a due attacchi impegnati simultaneamente, con una sola carica alla volta. I tiratori mantengono distanza e alternano singolo proiettile e ventaglio a tre. Gli echi da mischia avanzano brevemente durante il colpo; le aree di avviso corrispondono alla geometria effettiva del colpo e alla sua estensione durante l'avanzata.
- Quattro slot di incontri hanno alternative di nemico determinate da seed, stanza e indice stabile dell'eco. Due sale includono echi dormienti visibili come sigilli, che manifestano il corpo con un preavviso prima di attaccare. Cinque camere della spedizione e le aree di prova includono sigilli pericolosi con avviso, impulso, ricarica e un solo tentativo di danno per attivazione. I pericoli sono attraversabili durante l'evasività; il validatore controlla accessibilità e distanza dai punti di arrivo. I pericoli periodici ripartono dalla fase iniziale quando si rientra nella stanza.
- Il Custode planare ha 12 salute, due fasi e tre pattern complessivi. Sotto metà salute introduce un impulso radiale e accelera carica e spazzata. L'impulso usa una hitbox circolare e knockback verso l'esterno; il passaggio di fase rispetta l'attacco già annunciato.
- I parametri precedenti della vertical slice laterale rimangono coperti dalle suite di regressione. Gli asset grafici e audio sono provvisori.

### Verifiche v0.9

- Editor e scene Godot 4.4.1 macOS arm64, regressioni dei sistemi condivisi e del ciclo 2.5D. **352 controlli precedenti** incluso il completamento della spedizione e l'unicità delle ricompense.
- `tests/combat_feel_test.gd`: **29 controlli superati**. Verifica impegno limitato nel gruppo, detour reale attorno a un pilastro, ventaglio di proiettili, imboscata, preavviso e danno del pericolo, schivata durante pericolo, buffer post-scatto, comportamento della camera, varianti riproducibili, transizione di fase e geometrie effettive degli attacchi del Custode. Totale complessivo **381 controlli superati, 0 fallimenti**.
- Validazione dei 15 moduli e dei 500 seed spaziali mantenuta, così come le aperture delle porte e il ritorno sui propri passi.
- Sessione effettiva nel renderer Compatibility su Apple M1, seed 8, 8 stanze, diramazione opzionale, trappola evitata con lo scatto, Custode sconfitto dopo la fase radiale, 3/5 salute alla fine del combattimento, 4 oggetti, 12 polvere e 8 frammenti rossi estratti. Fusione viola e seconda incarnazione verificate al ricaricamento del profilo temporaneo. Registrazione con input simulati, 1152 × 648, 60 FPS e audio stereo, conclusa senza errori o avvisi.

### Limiti e prossima milestone

La v0.10 approfondisce moveset, ricompense, build e bilanciamento dell'economia. La v0.9 offre una base più varia per testare combattimento, schivata e rischi. Il feeling, la difficoltà e il controller fisico richiedono ancora playtest umano; l'IA naviga e coordina gli incontri all'interno della stanza corrente.

## Iterazione 0.8 — Adventure 2.5D e spedizioni spaziali

Il 21 dicembre è stata scelta la direzione 2.5D a tre quarti. Questa decisione aggiorna la direzione di movimento laterale della Game Design Bible; lore, pigmenti, memorie, regole di estrazione, ricovero e progressione del prototipo continuano a usare i sistemi consolidati.

- `world/planar_game.tscn` è il nuovo ingresso predefinito. Il prologo, il villaggio, la sandbox e l'arena sono stati costruiti per il piano 2.5D. La scena laterale v0.7 resta disponibile come riferimento giocabile e per le regressioni. Il movimento planare usa CharacterBody2D in modalità floating, accelerazione, diagonale normalizzata, dash con invulnerabilità e controllo con tastiera, mouse e binding controller.
- `AttackRunner` con orientamento vettoriale ruota la hitbox e dirige il knockback sul piano. Le due armi, le combo, i pigmenti e il danno condividono le definizioni precedenti. Mischia, distanza, assalto e Custode adottano inseguimento sul piano, direzione fissata nel windup e telegraph leggibile.
- Geometrie, corpi, ombre, muri estrusi e ordine di profondità tramite Y-sort producono una visuale provvisoria a tre quarti. La collisione del personaggio è centrata ai piedi, separata dalla silhouette. La camera lascia un margine per i corpi e i portali lungo il perimetro.
- Catalogo planare di 15 scene manuali con impronte da una a quattro celle, rettangoli orizzontali/verticali e forme a L e T. Il generatore con versione esplicita usa il seed per scegliere posizione e connettori compatibili senza sovrapposizioni, con percorso principale, almeno una deviazione a reliquiario, connessioni nord/sud e possibili anelli. Le porte interattive conducono alla porta reciproca della stanza adiacente.
- La minimappa rivela la forma e la dimensione delle stanze visitate, la posizione attuale e le uscite. Nelle stanze attraversabili in entrambe le direzioni, gli echi sconfitti, le ricompense ancora a terra e le ricompense raccolte conservano lo stato per tutto il viaggio. Il riparo cura soltanto al primo ingresso. Il loot dipende da seed, stanza, slot nemico e profondità del grafo, indipendentemente dal percorso di ritorno.
- Il profilo di equipaggiamento e narrazione mantiene la versione esistente. Tutti gli asset visivi e audio sono provvisori.

### Verifiche v0.8

- Godot 4.4.1 macOS arm64, import e scene headless. Regressione delle sei suite della vertical slice precedente: **271 controlli superati**.
- `tests/spatial_layout_test.gd`: **23 controlli superati**, incluse le 15 scene con porte allineate e percorribilità interna verificata con margine per il corpo. 500 seed distinti verificati e riprodotti, 73 layout con anelli facoltativi.
- `tests/planar_slice_test.gd`: **58 controlli superati** di movimento, collisioni, dash, colpi nelle quattro direzioni, transizioni reciproche, backtracking e unicità del loot, estrazione, memoria, rito, salvataggio, minimappa, fusione dei pigmenti, dash infuso e sconfitta. Insieme alle regressioni e al layout, **352 controlli superati, 0 fallimenti**.
- Ciclo completo con input simulati attraverso il normale controller 2.5D, seed 8, 8 stanze visitate, diramazione facoltativa esplorata e ritorno sui propri passi, Custode sconfitto, estrazione con 4 oggetti, 12 polvere e 8 frammenti rossi, infusione viola e seconda incarnazione. Il profilo temporaneo di prova è stato ricaricato e rimosso. Registrazione effettiva nel renderer Compatibility su Apple M1, 1152 × 648, 60 FPS e audio stereo, chiusa senza errori o avvisi. La sessione usa input simulati.

### Limiti e prossima milestone

La v0.9 consoliderà il game feel planare con playtest umano, la leggibilità dei colpi, la varietà di combattimento fra ostacoli, l'IA di navigazione (attualmente usa sterzata locale) e l'economia delle spedizioni. La levetta fisica e la durata del primo ciclo restano da validare con giocatori. La rappresentazione 2.5D è una soluzione visiva sul piano 2D con geometria estrusa e profondità simulata; eventuali dislivelli navigabili e asset definitivi potranno essere valutati dopo il playtest.

## Iterazione 0.7 — Vertical slice

- Percorso completo dal risveglio nella prima incarnazione, attraverso il prologo e la Soglia, fino al Custode, al ritorno con bottino e memoria, alla restituzione e al rito. Le conseguenze rimangono nel profilo e sono disponibili nella seconda incarnazione.
- Direzione provvisoria a inchiostro e avorio con architetture, scaffali, urne, villaggio, cripta e riparo disegnati a geometrie originali. Contorni delle superfici solide evidenziati e testi tutorial leggibili. La cripta introduce un piccolo accento rosso nel Custode. Le rappresentazioni restano separate dai collider e dalle regole di danno.
- Reliquiari facoltativi nei tre moduli di traversata. Danno uno o due tipi di frammenti e due polvere per spedizione; l'identificativo comprende viaggio, stanza e indice del reliquiario. La validazione delle stanze controlla supporto fisico e unicità. Le ricompense passano per il medesimo flusso volatile di raccolta, estrazione e perdita.
- Tre ambienti musicali originali con loop e dissolvenze fra zone, bus separati Effects e Ambience e livello indipendente dalla scena. La pausa congela giocatore, nemici, timer di combattimento e HUD. Effetti, ambiente musicale e scossoni della camera sono regolabili e persistono in un ConfigFile dedicato. La sandbox autonoma riusa la scena principale.
- HUD con comandi essenziali contestuali, istruzioni ulteriori disponibili nella pausa. Le scorciatoie di sviluppo e i parametri esportati restano disponibili.

### Verifiche v0.7

- Import finale Godot 4.4.1 su macOS arm64 senza errori di script o risorsa.
- Sei suite sulle scene effettive, **271 controlli superati, 0 fallimenti** (81 controller/prologo, 58 spedizione, 33 loot, 41 pigmenti, 34 narrazione, 24 vertical slice). La suite nuova verifica pausa, persistenza delle impostazioni, assenza di movimento mentre in pausa, attraversamento tramite salti delle piattaforme del Vestibolo, unicità e volatilità del reliquiario, estrazione, sconfitta e sandbox autonoma.
- Renderer Compatibility su Apple M1 verificato con una sessione filmata di input simulati. Seed 11, cinque stanze, Custode sconfitto, raccolta fisica e reliquiario, due armi recuperate, 8 polvere e 6 frammenti rossi stabilizzati, potenziamento della falce a +1, attivazione del nucleo blu, fusione viola, carillon restituito con consenso e secondo corpo nato. Il profilo di test è stato ricaricato per verificare incarnazione, memoria, potenziamento e infusione. La registrazione finale si è chiusa senza errori o avvisi. Verificate visivamente anche le scene di Archivio, Soglia e pausa.
- Il video è una riproduzione automatizzata della sequenza. Non è stato svolto un playtest umano con misurazione di durata, difficoltà e divertimento; questi restano da validare.

## Iterazione 0.6 — Memorie e incarnazioni

- Memoria nominata unica, il carillon e la melodia dell'artigiano. Il Custode la libera durante il viaggio; la sconfitta prima dell'estrazione non la stabilizza. Dopo il ritorno si può restituire con il consenso esplicito del proprietario, affidare all'Archivio o rimandare. Una memoria archiviata può essere restituita successivamente.
- L'artigiano cambia dialogo e la sua bottega recupera selettivamente colore. Il fiore mostra le tracce delle incarnazioni, i nuclei acquisiti e la fusione scoperta; ogni nuova figura ha un saluto dedicato.
- Ritorno riuscito e dissoluzione prematura sono esiti distinti. Nel primo caso il corpo resta disponibile per inventario, laboratorio e ricordi. Il rito deliberato conclude quel viaggio, scioglie il corpo e genera la nuova incarnazione nel santuario. Nel secondo caso la nascita avviene al ritorno dopo la perdita volatile.
- Profilo JSON v3 con memoria unica, consenso/archivio, incarnazione, tracce, flag narrativi, risultato, estrazioni e sconfitte, ledger dei riti conclusi, stato di rito in attesa. Migrazione v1/v2 conserva il deposito, i pigmenti e i claim esistenti.
- Il risultato terminale è calcolato prima della scrittura: bottino e ritorno narrativo condividono una transazione atomica. Il rito salva la nuova incarnazione prima della breve dissoluzione visiva; riavviando il gioco il rito non viene ripetuto. Una sconfitta non conferma automaticamente memorie o bottino. Il salvataggio fallito lascia il viaggio riprovabile.

### Verifiche v0.6

- Regressione v0.1–0.5: 81 controlli di controller/prologo, 58 controlli di spedizione e rito, 33 di loot, 41 pigmenti.
- Suite `tests/narrative_test.gd`: **34 controlli superati**, migrazione, unicità, consenso, affidamento reversibile, sconfitta, ritorno, caricamento di rito pendente, restituzione, rito deliberato, rinascita e continuità del fiore.
- Scene narrative, scelta, bottega restaurata e dissoluzione verificate nel renderer Compatibility su Apple M1.

## Iterazione 0.5 — Sistema dei pigmenti

- Nucleo rosso acquisibile dal Custode al termine riuscito della spedizione. Frammenti fisici raccolti come bottino volatile e stabilizzati nella stessa transazione idempotente dell'estrazione.
- Altare blu di prova: si attiva dopo lo sblocco rosso, assegna quattro frammenti blu una sola volta e abilita i futuri drop blu.
- Catalogo dei tre effetti, formula commutativa rosso + blu, costi e anteprima nel laboratorio della Soglia. Infusione su istanza d'arma, rimovibile senza rimborso; i nuclei e la conoscenza della fusione sono persistenti.
- Rosso: cura al colpo letale d'arma e scatto offensivo. Blu: eco del primo bersaglio per attacco e eco nel luogo di partenza dello scatto. Viola: eco del secondo fendente e marchio ritardato sui bersagli attraversati. Gli effetti ritardati appartengono al corpo attivo e sono cancellati alla transizione di stanza, alla sconfitta o al cambio arma. Gli effetti rispettano l'ostruzione del terreno.
- Colore presente solo su pigmenti, frammenti e manifestazioni delle infusioni; il fiore resta l'unica nota di colore nel prologo. HUD con arma, natura dell'infusione e frammenti.
- Migrazione esplicita da profilo JSON v1 a v2, mantenendo inventario, equipaggiamento, potenziamenti, polvere e ledger. I dati v1 entrano con progresso pigmenti vuoto.

### Verifiche v0.5

- Regressione v0.1–0.4: 81 controlli di controller/prologo, 54 di spedizione e 33 di loot.
- Suite `tests/pigment_test.gd`: **41 controlli superati**, migrazione, trasferimenti atomici, perdita alla morte, sblocco dei nuclei, laboratorio, costi, commutatività, cura, scatto e colpi ritardati delle tre infusioni.
- Laboratorio, anteprima fusione e scatto viola verificati nel renderer Compatibility. Valori di cura, danni, costi e famiglia blu sperimentale sono provvisori.

### Ripresa esatta · v0.6

Integrare una memoria nominata unica (carillon dell'artigiano) recuperata dal Custode, preservata solo a estrazione confermata, con consenso esplicito, consegna oppure affidamento all'Archivio. Il villaggio deve cambiare visivamente e narrativamente dopo una restituzione. Completare il ciclo di ritorno riuscito, rito e nuova incarnazione; sconfitta come dissoluzione prematura distinta. Persistenza locale versionata di stati narrativi, fiore, ricordi unici, incarnazioni e risultato di ritorno, integrata al profilo v2. Verificare che il rito e le ricompense siano idempotenti anche dopo caricamento. F1 deve continuare a servire come reset di prova del prologo.

## Iterazione 0.4 — Loot ed equipaggiamenti

### Funzionalità implementate

- Catalogo dei due archetipi d'arma, rarità comune, non comune e rara, istanze con UID, livello oggetto, attributi rollati e potenziamento fino a +3. Tre affissi di test (danno, velocità d'attacco e knockback).
- Drop deterministici indipendenti dal grafo, con RNG locale per seed, stanza e slot dell'eco. UID univoci per viaggio; il primo eco di ogni camera e il Custode garantiscono un oggetto, oltre alla polvere d'inchiostro. La caduta del bottino usa collider e pickup indipendenti.
- Bottino volatile durante il viaggio. All'estrazione viene stabilizzato nel profilo una sola volta tramite run_id; la morte perde i drop del viaggio. L'estrazione resta in corso se il salvataggio non è riuscito.
- Deposito interattivo del villaggio (I), lista delle istanze, rarità, attributi, confronto del primo attacco, equipaggiamento e upgrade. Q / LB seleziona rapidamente nel villaggio e nella sandbox. Nessun cambio durante il combattimento di una spedizione.
- Profilo locale JSON versione 1 con inventario, arma equipaggiata, polvere, ledger delle estrazioni già consolidate. Scrittura su temporaneo e rename, recupero conservativo di file non validi. F1 riavvia il prologo con la lama di base senza cancellare il deposito.
- I parametri effettivi delle armi vengono calcolati da copie delle Resource originali; ogni istanza mantiene i propri affissi senza mutare definizioni condivise.

### Verifiche v0.4

- Le suite v0.1–0.3 restano verdi: 81 controlli di regressione e 54 di spedizione.
- Suite `tests/gear_test.gd`: **33 controlli superati**. Roll riproducibili e rarità, claim idempotente, copia transazionale, costi e potenziamento, salvataggio/reload, pickup nelle scene reali, deposito, equipaggiamento e perdita del bottino alla morte.
- Deposito verificato anche nel renderer Compatibility su Apple M1, con istanza rara, due affissi e confronto dei moveset.
- Bilanciamento, rarità e valori degli affissi sono impostazioni di prova, da regolare dopo il playtest.

### Ripresa esatta · v0.5 Pigmenti

Implementare il primo nucleo rosso in relazione alla vittoria sul Custode e all'estrazione, distinguendo sblocco di nucleo, frammenti volatili e infusione sull'istanza. Usare il profilo locale già introdotto e migrarne esplicitamente la versione, accettando i salvataggi v1. Aggiungere una tecnica di prova che cambia con il rosso e un secondo nucleo blu ottenibile in un contesto sperimentale, con fusione viola commutativa, costo e anteprima. Le quattro famiglie e l'economia definitiva rimangono proposte. Validare il trasferimento idempotente di frammenti, la sconfitta e il mantenimento dei percorsi con abilità base. Aggiornare le suite e il profilo transazionale; poi v0.6 restituzione e incarnazioni.

Il promemoria di ripresa orario è attivo nella chat. Il checkpoint corrente è la v0.6 completata sulla branch main; continuare dal commit più recente.

## Iterazione 0.3 — Prima spedizione

### Funzionalità implementate

- Nove scene modulari manuali, con catalogo di risorse `ExpeditionRoomDefinition`. Un seed genera un grafo di sei o sette nodi: vestibolo, scontro opzionale, bivio, due rami alternativi, riparo e Custode finale. I moduli di combattimento e attraversata sono scelti da pool. I collegamenti sono diretti in avanti.
- Il portale del villaggio avvia la spedizione dopo il dialogo del fiore; F4 è una scorciatoia di playtest. F6 conserva la camera sperimentale v0.2.
- I varchi mostrano la prossima stanza e rimangono bloccati nelle camere di combattimento fino alla dissoluzione di tutti gli echi. La validazione verifica raggiungibilità del grafo, indici delle uscite, supporto dei punti di spawn e assenza di intersezione con terreno.
- Salute condivisa durante il viaggio, scelta dell'arma preservata e riparo che ripristina fino a 2 salute. Estrazione anticipata oppure vittoria sul Custode. La morte chiude la spedizione e genera un nuovo corpo al villaggio.
- Custode del Lutto provvisorio con ampio fendente alternato a una carica, anticipazioni leggibili, recupero, 9 salute e attacchi che restano impegnati durante i danni ordinari. Il primo nucleo e i pigmenti sono previsti in v0.5.
- HUD con seed, stanza visitata, conteggio echi o salute del Custode; riepilogo del risultato al villaggio.

### Decisioni tecniche

`ExpeditionGenerator` converte i pool del catalogo in `ExpeditionGraph` usando un RNG locale. Il seed riproduce esattamente scene e collegamenti. `ExpeditionState` possiede il run_id, salute, stanza, visite, scontri completati e stato terminale; `ExpeditionResult` registra estrazione/sconfitta una sola volta. Il Game carica ogni modulo come livello reale attraverso lo stesso percorso della v0.2 e conserva `HubProgress.last_expedition` per la sessione. Le scorciatoie di debug chiudono un viaggio attivo senza assegnare un'estrazione.

### Verifiche v0.3

- Godot 4.4.1, suite di regressione v0.1–0.2: **81 controlli superati**.
- Suite `tests/expedition_test.gd`: **54 controlli superati**. Verifica 32 seed e rigenerazione deterministica, varchi e teleport sicuri, entrambe le stanze di attraversamento tramite input reali, salute condivisa, recupero del riparo, alternanza attacchi del Custode, estrazione parziale/vittoria/sconfitta e idempotenza terminale.
- Il seed 11 è stato registrato nel renderer Compatibility con input ordinari simulati: due scontri, ramo platform, riparo, vittoria sul Custode e rientro al villaggio. Gli effetti sonori vengono riprodotti nel renderer effettivo. In modalità headless si evita la riproduzione tramite driver audio fittizio, che in Godot 4.4.1 può trattenere riferimenti alle risorse WAV alla chiusura rapida delle scene.

### Piano v0.4 (completato nella milestone successiva)

Il prossimo passo è l'economia minima data-driven: definizioni di equipaggiamento e istanze univoche, RNG per i drop separato dal grafo, bonus casuali controllati e una regola di stabilizzazione del bottino all'estrazione. Il giocatore deve poter raccogliere un drop, confrontare/equipaggiare dal villaggio, conservare nello stash e provare un potenziamento. La sconfitta perde il bottino volatile. Il risultato della spedizione deve integrare il trasferimento idempotente al profilo locale, senza duplicare gli oggetti in caso di riapertura di una scena.

## Iterazione 0.2 — Game feel

### Funzionalità implementate

- Inversione più reattiva, frenata aerea, gravità ridotta all'apice del salto, buffer per lo scatto e l'attacco. Lo scatto a terra può concatenarsi a un salto dopo una breve fase di impegno.
- Camera modulare con anticipazione legata alla velocità, visibilità durante la caduta e micro-scossa regolabile sugli impatti.
- Falce delle urne con due fendenti pesanti, attacco aereo, portata maggiore e riduzione della mobilità durante il colpo. La lama conserva il suo ritmo rapido. La scelta dell'arma resta nella sessione e si cambia nella sandbox o nel villaggio.
- Eco d'assalto, con lunga anticipazione visiva e sonora, carica direzionale impegnata, danno doppio e finestra di recupero. Le cariche si arrestano presso pareti e bordi. La camera degli echi contiene ora tre archetipi e il tiratore è raggiungibile a livello del terreno.
- Posa di corsa, squash all'atterraggio, scie del dash, gesti delle due armi durante windup/attacco/recupero, particelle d'impatto, indicatori della carica, feedback sonoro originale per movimento e combattimento.
- Sandbox estesa con tre postazioni di prova, accesso diretto con F3, cambio arma con Q / LB, reset alla postazione di partenza e HUD per arma attiva e ricarica del dash.
- Le hitbox degli attacchi verificano l'ostruzione del terreno prima di applicare il danno.

### Valori di bilanciamento della v0.2

| Parametro | Lama d'archivio | Falce delle urne |
| --- | ---: | ---: |
| Windup primo / secondo attacco | 65 / 90 ms | 190 / 240 ms |
| Recupero primo / secondo | 140 / 220 ms | 290 / 340 ms |
| Danno combo | 1 + 2 | 2 + 3 |
| Portata del primo attacco | 84 px | 127 px |
| Mobilità durante il primo attacco | 85% | 48% |

L'eco d'assalto ha 5 punti salute, windup di 660 ms, velocità di carica 520 px/s, 2 danni e recupero di 960 ms dopo la conclusione dell'attacco. Le statistiche di base del protagonista restano da bilanciare con il playtest.

### Architettura e prove

`PigmentGame` espone le definizioni delle armi selezionabili; `Blade` applica la Resource scelta e cancella la combo al cambio. `CombatFeedback` è creato per ogni livello e ascolta segnali di movimento, fase attiva, hit confermati, anticipazioni e dissoluzione. Gli effetti audiovisivi sono indipendenti dalle regole del combattimento. `PlayerCamera` riceve velocità, direzione e intensità d'impatto. I parametri sono editabili nell'Inspector.

**Playtest consigliato.** F2 per provare inversioni, salti concatenati allo scatto e wall jump. F3 per confrontare due tentativi con ciascun'arma, misurando la capacità di leggere il windup, schivare un proiettile e contrattaccare la carica. R resetta la postazione. Registrare preferenza di arma, colpi subiti, chiarezza della telegraph e eventuali difficoltà con la camera. Il mapping gamepad va validato con hardware fisico.

### Verifiche v0.2

- Import delle nuove risorse audio e scene con Godot 4.4.1.
- Suite di integrazione estesa: **81 controlli superati, 0 fallimenti**, tra cui le regressioni v0.1, timing del dash, buffer di attacco, cambio arma, portata della falce, ostacoli, carica, evasione e selezione delle postazioni.
- Sessione registrata nel renderer Compatibility su Apple M1 con normali input simulati: scatto concatenato al salto, combattimento con lama, cambio alla falce, eliminazione dei tre nemici. Esito: 0 echi rimasti, 4/5 salute. Verificati anche la leggibilità dell'HUD e un segnale audio stereo effettivo con picco a -9,2 dBFS.

## Iterazione 0.1

Riferimento di design: *Project Pigment – Game Design Bible v0.3*, 20 dicembre 2026. Questa iterazione realizza il controller, il combattimento di base e l'atto iniziale del risveglio richiesti per il prototipo tecnico. Il vertical slice più esteso descritto alle pp. 30–34 rimane la pianificazione futura.

### Funzionalità completate

- **Movimento.** Corsa con accelerazione e frenata, controllo aereo, salto ad altezza variabile, coyote time, jump buffer, dash terrestre/aereo, wall slide e wall jump. Camera con smoothing e confini per livello. Input da tastiera e mapping gamepad.
- **Combattimento.** Lama d'archivio con due colpi concatenabili, attacco aereo, hitbox e hurtbox separate, danno, knockback, invulnerabilità, evasione durante il dash, hitstop, feedback visivi e morte. Eco da mischia e eco a distanza con anticipazioni, attacchi e recupero.
- **Mondo.** Sandbox dedicata, Archivio introduttivo costruito a mano, villaggio esplorabile, santuario, bambina col fiore rosso, Archivista, varco e camera di combattimento con tre echi. Ritiro e ritorno al villaggio.
- **Narrazione.** Risveglio senza nome, primo dialogo con la bambina, risonanza del fiore, sblocco del varco e permanenza dell'incontro durante la sessione.
- **Presentazione.** Sagome geometriche originali, palette carbone/avorio/grigi caldi, fiore rosso, HUD leggibile, animazioni provvisorie, variazioni di posa, indicatori di anticipazione e segno d'impatto.

## Decisioni tecniche

Scene riutilizzabili e componenti Godot composti nel tree. Le definizioni dei contenuti (`AttackDefinition`, `WeaponDefinition`, `DialogueDefinition`) sono Resource editabili. `AttackRunner` conserva localmente stato, direzione, timer e bersagli colpiti. Ogni istanza duplica la forma della propria hitbox. `HealthComponent` applica le regole del danno e comunica tramite segnali.

`PigmentGame` è il coordinatore di livello. Possiede `HubProgress`, crea player e livello, connette i segnali dell'HUD e implementa l'hitstop con una scadenza reale. Alla transizione ripristina il time scale. La scena di gioco è autosufficiente e non usa autoload.

Il player usa `CharacterBody2D.move_and_slide()`, contatti di pavimento e parete, `floor_snap_length` e collisioni sul terreno. I timer di permissività sono aggiornati in `_physics_process`. I collider del terreno e i nodi dei personaggi sono indipendenti dalle rispettive visualizzazioni.

| Layer fisico | Utilizzo |
| --- | --- |
| 1 | Terreno e geometrie solide |
| 2 | Hurtbox giocatore |
| 3 | Hurtbox nemici |
| 4 | Corpo giocatore |
| 5 | Corpi nemici |

I corpi dei personaggi collidono con il terreno per consentire traversata e dash senza incastri reciproci. Le hitbox dei colpi filtrano esclusivamente le hurtbox antagoniste. Un colpo può danneggiare ciascun bersaglio una volta durante la propria fase attiva. I nemici da mischia bloccano la direzione nel windup; quelli a distanza bloccano la mira e generano un proiettile leggibile.

### Valori iniziali di playtest

| Parametro | Valore |
| --- | --- |
| Velocità corsa | 310 px/s |
| Velocità iniziale salto | 670 px/s |
| Coyote / buffer | 115 / 130 ms |
| Dash | 850 px/s per 160 ms, 1 carica aerea |
| Salute giocatore | 5 |
| Danno combo | 1 + 2 |
| Invulnerabilità dopo danno | 780 ms |
| Windup mischia / distanza | 380 / 650 ms |

Sono impostazioni di partenza modificabili nelle scene o nelle Resource. I livelli sono costruiti per le capacità fondamentali: il percorso obbligatorio del prologo è attraversabile con movimento, salto e combattimento base.

## Design v0.3 storico e proposte dell’epoca

| Design Bible v0.3 | Applicazione nel prototipo |
| --- | --- |
| Lore legata a emozioni e memorie, corpo d'inchiostro senza identità (pp. 2–7, 11–12) | Risveglio nell'Archivio e primo dialogo frammentario. |
| Ruolo della bambina e del fiore come continuità fra incarnazioni (pp. 5–7, 29) | Incontro nel santuario, fiore rosso, flag di sessione conservato al ritorno. |
| Nemici come ricordi instabili, attacchi leggibili (pp. 9, 17–19) | Echi provvisori senza colore, silhouette e anticipazioni differenti. |
| Villaggio fisico, desaturato e persistente (pp. 23–24) | Hub visitabile, santuario, piazza, Archivista e varco. |
| Direzione laterale e colore usato con significato narrativo (pp. 26–29) | Geometrie placeholder, sfondo a basso contrasto e fiore saturo. |
| Restituzione conclusiva e dissoluzione come legge narrativa (pp. 5–6, 20–21, 33) | Sconfitta e dissoluzione prematura, ritorno riuscito e rito di restituzione deliberato, rinascita e continuità del fiore. |

Nomi `Project Pigment`, `La Soglia`, `Lama d'archivio`, echi, topografia, battute, durata, statistiche e penalità sono provvisori. Le famiglie di pigmenti oltre rosso e blu, le ulteriori ricette, gli slot, l’economia completa, le varianti di estrazione, gli altri Custodi e i finali rimangono proposte della Bible da consolidare con playtest. Le implementazioni di prova andranno bilanciate.

## Verifiche iniziali v0.1

- Editor headless Godot 4.4.1 su macOS arm64, import e caricamento scene.
- Avvio del prologo nel motore in modalità headless.
- Suite di integrazione `tests/prototype_test.gd` su controller, componenti, combattimento, percorso, dialogo, varchi e morte: **54 controlli superati, 0 fallimenti**.
- Verifica del renderer Compatibility su Apple M1, cattura e ispezione di Archivio, sandbox, villaggio, dialogo e arena.

## Limiti registrati nella v0.7

- Feeling e bilanciamento richiedono ulteriori sessioni di playtest umano; l'input gamepad è configurato ma resta da provare con hardware fisico.
- Illustrazioni geometriche, animazioni provvisorie e audio di sintesi. La definizione della direzione artistica e degli asset di produzione richiede un passaggio dedicato.
- Il progresso è persistente nel profilo locale; il viaggio attivo viene abbandonato al riavvio. La durata e l’equilibrio delle spedizioni richiedono playtest. L’obiettivo indicativo di 15–20 minuti per il primo ciclo resta da misurare con giocatori.
- La camera e le collisioni sono tarate sulle dimensioni iniziali di questa mappa e del personaggio.
- È disponibile una memoria nominata con due esiti e un rito. Ulteriori storie, pigmenti e sviluppi del villaggio appartengono alla produzione.

## Stato delle milestone

1. **v0.2 Game feel — implementata.** Proseguire con playtest umano e affinamento dei valori.
2. **v0.3 Spedizione a stanze modulari — implementata.** Grafo, seed riproducibili, connessioni e spawn validati, ciclo di estrazione e morte.
3. **v0.4 Loot ed equipaggiamenti — implementata.** Definizioni, istanze rollate, drop, inventario, deposito e potenziamento.
4. **v0.5 Pigmenti — implementata.** Nuclei stabili, frammenti, infusioni e fusione di prova, con bilanciamento da validare.
5. **v0.6 Villaggio e narrazione persistente — implementata.** Memoria nominata, consenso, rito conclusivo, dissoluzione, rinascita e profilo locale versionato.
6. **v0.7 Vertical slice e polish — implementata.** Percorso completo, reliquiari facoltativi, direzione provvisoria, audio, pausa e accessibilità di base.
7. **v0.8 Visuale 2.5D e spedizioni spaziali — implementata.** Nuovo controller e combattimento planare, 15 stanze con forme variabili, topologia dal seed, ritorni e minimappa.
8. **v0.9 Game feel e combattimento — implementata.** Navigazione, gruppo, ventaglio di proiettili, imboscate e sigilli instabili, fase radiale del Custode e feedback della schivata.
9. **v0.9.1 Refactor a camere — implementata.** Progressione predefinita di sette camere compatte con scelta di ricompensa e raccolta automatica.
10. **v0.9.2 Varchi multipli — implementata.** Scelta a due e a tre varchi, categorie di premio, 13 scene compatte e regressioni.

La roadmap corrente è mantenuta in [docs/ROADMAP.md](docs/ROADMAP.md). La roadmap precedente è recuperabile in [DEVELOPMENT del tag v0.9.2](https://github.com/matttre3/pigment/blob/v0.9.2/DEVELOPMENT.md).
