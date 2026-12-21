# Project Pigment

**Vertical slice 0.9.2 — La Soglia, camere di ricompensa.** Action roguelite single player, offline, sviluppato in Godot 4 e GDScript tipizzato. La visuale a tre quarti utilizza il motore 2D, con corpi sul piano, ombre, occlusioni in profondità e geometrie estruse provvisorie.

Una figura d'inchiostro si risveglia fra le urne dell'Archivio. Attraversa le rovine, incontra la bambina del fiore rosso e intraprende una spedizione negli Archivi. Tredici camere di dimensioni e configurazioni differenti vengono combinate dal seed in una spedizione di sette tappe con due scelte di ricompensa, un riparo e il Custode del Lutto.

## Materiale di progetto

- [Game Design Bible v0.3](docs/Project-Pigment-Game-Design-Bible-v0.3.pdf), documento originale. Le scelte di design successive sono registrate nel DEVELOPMENT.
- [Roadmap, cronologia tecnica e verifiche](DEVELOPMENT.md).
- [Passaggio di consegne per agent e sviluppatori](AGENTS.md).
- [Gameplay dimostrativo v0.9.2](docs/gameplay-v0.9.2.mp4) e [riferimento v0.9.1](docs/gameplay-v0.9.1.mp4).

Per ottenere il progetto in locale usa `git clone https://github.com/matttre3/pigment.git`.

## Avvio

Richiede **Godot 4.4.1 o successivo** con renderer Compatibility.

1. Importa `project.godot` dal Project Manager di Godot.
2. Premi **F5** per avviare il prologo.
3. Premi **F2** per il percorso di movimento oppure **F3** per entrare direttamente nella zona di combattimento. La scena `world/planar_sandbox_game.tscn` è anche una scena autonoma avviabile con F6 dall'editor.
4. Premi **F4** per provare direttamente una spedizione, oppure raggiungi il varco del villaggio dopo il dialogo del fiore.
5. Premi **F1** per ricominciare il prologo.

Non sono necessarie estensioni, servizi di rete o asset da scaricare.

Da terminale, nella directory del progetto, se l'eseguibile Godot è nel PATH:

```bash
godot --path . --editor
godot --path .
godot --path . res://world/planar_sandbox_game.tscn
```

Su macOS, se Godot è installato nella cartella Applicazioni, puoi sostituire `godot` con `/Applications/Godot.app/Contents/MacOS/Godot`.

## Comandi

| Azione | Tastiera | Controller (layout Xbox) |
| --- | --- | --- |
| Movimento | WASD o frecce | Stick sinistro / D-pad |
| Mira | Direzione di movimento / cursore col clic | Stick destro |
| Scatto | Spazio, Shift o K | A / B / RB |
| Attacco | J, X o clic sinistro | X |
| Cambia arma (villaggio e sandbox) | Q | LB |
| Deposito del villaggio | I | Back / View |
| Potenzia selezione nel deposito | U | RB |
| Dialogo, portale | E o Invio | Y |
| Pausa e impostazioni | Esc | Start / Menu |
| Ripristina la stanza di prova | R | — |
| Ricomincia il prologo | F1 | — |
| Sandbox movimento | F2 | — |
| Sandbox combattimento | F3 | — |
| Spedizione di test | F4 | — |
| Arena sperimentale 2.5D | F6 | — |

Muoviti liberamente sul piano e usa lo scatto per riposizionarti o attraversare un attacco. La mira segue l'ultima direzione di movimento, il cursore quando attacchi con il mouse oppure la levetta destra. La direzione rimane fissata durante il colpo. L'HUD mostra la ricarica dello scatto. Puoi anticipare lo scatto e l'attacco, anche durante lo scatto, e concatenare il secondo colpo della combo. Una schivata che evita un colpo produce un segnale sonoro e un breve anello d'impatto. Nelle spedizioni la camera fissa inquadra l’intera sala. Nel prologo, nel villaggio e nelle aree di prova segue la figura.

Premi **Esc / Start** per mettere in pausa il mondo e regolare separatamente effetti sonori, ambiente musicale e vibrazione visiva della camera. Impostando a zero la vibrazione vengono disattivati gli scossoni da impatto. Le impostazioni sono salvate in `user://pigment_settings.cfg` quando riprendi.

### Armi

| Arma | Stile | Danno combo |
| --- | --- | --- |
| Lama d'archivio | Rapida, corta, mobile | 1 + 2 |
| Falce delle urne | Portata più ampia, caricamento e recupero più lunghi | 2 + 3 |

Le due armi hanno combo multidirezionali sul piano. Cambiale con Q / LB nel villaggio o nella sandbox. La scelta è conservata entrando nella spedizione e durante il reset di prova. F1 ricomincia con la lama.

### Percorso giocabile

- **Archivio**. Impara i comandi fra le urne, impara a muoverti in profondità, affronta un eco e attraversa il varco.
- **La Soglia**. Esplora il villaggio, visita la bambina nel santuario e parla con l'Archivista.
- **Spedizione**. Attraversa il portale dopo il dialogo del fiore. Combatti subito nella prima arena. Quando tutti gli echi sono sconfitti, raccogli automaticamente la ricompensa e attraversa il varco in fondo alla camera. Dopo la seconda e la quarta camera trovi rispettivamente due e tre varchi di ricompensa affiancati. Puoi scegliere uno scontro aggiuntivo per l'equipaggiamento oppure un deposito di materiali. Poi raggiungi il riparo e decidi se estrarre oppure affrontare il Custode del Lutto. Al termine ritorni al villaggio.
- **Camera degli echi (F6)**. Arena sperimentale indipendente con i tre archetipi della v0.2.
- **Sandbox**. F2 apre la sandbox di movimento e dash fra ostacoli sul piano; F3 ti porta direttamente alle tre postazioni di combattimento. R ripristina la zona di partenza selezionata e gli echi.

Le stanze della spedizione condividono la salute. Alcuni incontri variano gli archetipi degli echi a parità di slot in funzione del seed. Le imboscate appaiono come sigilli dormienti e si attivano con un preavviso quando ti avvicini. I sigilli instabili a terra avvertono prima di ogni impulso: fuori dal raggio di azione sei al sicuro; puoi attraversarli durante una schivata. Gli echi aggirano gli ostacoli, si coordinano per evitare un eccesso di attacchi simultanei e i tiratori alternano colpi singoli e raffiche a ventaglio. Il Custode ha due fasi e, sotto metà salute, introduce un attacco radiale. Il riparo recupera fino a due punti salute al primo ingresso e offre un'estrazione anticipata. La vittoria sul Custode apre l'estrazione finale. La morte negli Archivi interrompe la spedizione e ti riporta al villaggio con un nuovo corpo. Il risultato dell'ultimo viaggio, il corpo attuale e il contatore delle estrazioni sono salvati. Nei livelli di prova R ripristina la stanza.

### Bottino e deposito

Nelle camere, polvere, frammenti ed equipaggiamento diventano automaticamente bottino volatile quando sconfiggi l'ultimo eco. I reliquiari assegnano la ricompensa entrando nella sala. Il varco Frammenti assegna 4 polvere d’inchiostro e 2 frammenti rossi, più un frammento blu se il nucleo è attivo. Il varco Polvere assegna 7 polvere e 1 frammento rosso. I valori sono impostazioni di playtest modificabili nel catalogo. Le ricompense vengono assegnate una sola volta. Le armi possono essere comuni, non comuni o rare, con zero, uno o due attributi casuali. I bonus influenzano danno, ritmo dei colpi e knockback. Il Custode offre un drop garantito con maggiore probabilità di rarità elevata.

Il bottino del viaggio diventa stabile quando estrai. Alla sconfitta perdi il bottino volatile e conservi gli oggetti già depositati. Nel villaggio premi **I** per aprire il deposito, confrontare ed equipaggiare gli oggetti e potenziarli fino a +3 spendendo polvere. Il salvataggio locale versionato conserva equipaggiamento, polvere e registro di estrazioni in user://pigment_gear_v1.json.

### Nuclei, frammenti e infusioni

La prima vittoria sul Custode del Lutto produce un nucleo rosso in attesa di stabilizzazione. Il nucleo è acquisito all'estrazione, insieme ai frammenti raccolti. La morte perde entrambi. Nel villaggio il nucleo permette di attivare l'altare blu sperimentale una sola volta; nelle spedizioni successive compaiono anche frammenti blu.

Interagisci con il **laboratorio** nella zona delle botteghe per scegliere un'istanza d'arma e una formula. L'anteprima indica costo, disponibilità dei nuclei ed effetto. L'infusione neutra resta disponibile gratuitamente.

| Infusione | Costo | Arma | Scatto |
| --- | --- | --- | --- |
| Rosso | 2 R | Un punto salute alla dissoluzione di un eco da colpo d'arma | Un danno ai bersagli attraversati |
| Blu | 2 B | Un danno ritardato al primo bersaglio del colpo | Un'eco nel punto di partenza |
| Viola | 2 R + 2 B | Eco da 2 danni del secondo colpo | Marca e colpisce dopo 240 ms |

La fusione rosso-blu è commutativa. Il profilo versione 2 conserva nuclei, frammenti, conoscenza della fusione e infusioni delle singole armi. I salvataggi versione 1 vengono caricati e migrati al primo salvataggio successivo. P, R e B nell'HUD indicano polvere e frammenti rossi e blu.

### Memorie, consenso e incarnazioni

La prima vittoria sul Custode recupera il carillon dell'artigiano, una memoria nominata unica. La memoria si stabilizza all'estrazione. Nel villaggio puoi restituirla all'artigiano con il suo consenso, affidarla all'Archivio oppure rimandare. La restituzione trasforma la bottega e il suo dialogo.

Dopo il ritorno puoi sistemare l'equipaggiamento e le memorie. Per partire ancora visita il rito presso il santuario e conferma la dissoluzione intenzionale. La nuova figura emerge accanto alla bambina, il cui fiore conserva le tracce delle incarnazioni. Una sconfitta durante la spedizione genera invece una nuova incarnazione prematura e perde il bottino volatile.

Il profilo locale versione 3 conserva lo stato narrativo, il carillon, la storia delle incarnazioni e il rito in attesa. Se chiudi dopo l'estrazione, la riapertura riprende dallo stesso viaggio concluso. F1 riapre il prologo di prova e conserva il profilo. Le versioni 1 e 2 dei salvataggi sono migrate esplicitamente.

### Seed riproducibili

L'HUD mostra il seed, il numero della camera e gli echi ancora in vita. La spedizione predefinita comprende sette camere compatte, ciascuna visibile interamente, con i varchi sulla stessa parete. Alla camera 2 compaiono due opzioni e alla camera 4 tre, chiaramente indicate per categoria di ricompensa. Le alternative convergono nella tappa successiva. Nella scelta a tre varchi sono presenti Equipaggiamento, Frammenti e Polvere. Il riparo offre estrazione anticipata oppure l'accesso al Custode.

Il catalogo contiene tredici scene disegnate a mano con dimensioni e ostacoli variabili. Il seed determina la selezione, l'ordine e gli archetipi degli incontri, oltre alla posizione relativa delle due scelte. L'avanzamento è a senso unico; non occorre consultare una mappa o ricercare porte in ambienti già completati.

Per riprodurre un seed, nell'Inspector di Game (scene `planar_game.tscn` e `planar_sandbox_game.tscn`) imposta il parametro `expedition_seed_override`. Il valore -1 genera un nuovo seed. La scelta vale sia per il portale del villaggio sia per F4. La riproducibilità si riferisce alla stessa versione del generatore e al catalogo.

La v0.9 spaziale con percorsi reciproci e minimappa è disponibile come scena di regressione `res://world/planar_spatial_game.tscn`. La vertical slice laterale v0.7 è disponibile con `res://world/game.tscn` e `res://world/sandbox_game.tscn`.

## Architettura

| Directory | Responsabilità |
| --- | --- |
| `player/` | Controller `PlanarPlayer`, parametri esportati nell'Inspector, collegamento con salute, lama e camera. |
| `combat/` | Salute, dati del colpo, hurtbox, hitbox, tempi di attacco. |
| `weapons/` | Definizioni dei moveset, cambio arma e sequenza runtime della combo. |
| `enemies/` | Echi da mischia, distanza e assalto, attacchi, proiettili, coordinamento di gruppo e Custode a due fasi. |
| `world/` | Scene manuali, terreno, griglia di navigazione, pericoli, spawn, limiti, punti d'interazione e transizioni. |
| `expeditions/` | Cataloghi, progressione di camere e grafo spaziale precedente, stato del viaggio, estrazione e risultati. |
| `gear/` | Archetipi e istanze, affissi, RNG drop, deposito e transazioni di salvataggio locale. |
| `pigments/` | Nuclei, frammenti, ricette e combattimento infuso. |
| `narrative/` | Resource per i dialoghi. |
| `hub/` | Stato narrativo persistente, reincarnazioni, risultato e chiusura del viaggio. |
| `ui/` | HUD, interazioni, dialoghi, inventario, laboratorio e pausa con impostazioni locali. |
| `data/` | Resource editabili per moveset, attacchi e dialoghi. |
| `assets/` | Rappresentazioni visive a inchiostro, feedback e tre ambienti musicali originali. |
| `tests/` | Test di integrazione headless. |

Il nodo `PigmentGame` in `world/planar_game.tscn` coordina il ciclo della scena. Ogni livello è una `PrototypeLevel` con terreno, marker di spawn, punti d'interazione e oggetti istanziati nell'editor. Il giocatore è una scena riutilizzabile. I nemici comunicano con i bersagli attraverso componenti di combattimento e segnali.

Per regolare il movimento, apri `player/planar_player.tscn` e seleziona il nodo **Player**. Le velocità, l'accelerazione, la durata e la ricarica dello scatto planare sono configurabili dal nodo. Per cambiare la camera seleziona **Camera2D**, mentre i rettangoli di limite sono esportati nelle scene di livello. I moveset sono descritti da `data/archive_blade.tres` e `data/scythe.tres`. Le risorse delle armi espongono i tempi, la portata, il danno, la mobilità durante il colpo e il suono. La Camera2D espone anche anticipazione e intensità del feedback visivo. I collider di terreno sono rettangoli sul piano separati dalle rappresentazioni `planar_floor.gd` e `planar_wall.gd`; i personaggi sono ordinati per profondità.

## Test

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
```

Le suite eseguono scenari sulle scene effettive e terminano con codice diverso da zero se almeno un controllo fallisce. Le prime sei suite coprono la regressione della vertical slice precedente e dei sistemi comuni; le suite planari coprono il generatore spaziale precedente, il gameplay 2.5D, i comportamenti di combattimento e la progressione compatta predefinita. Includono InputMap, movimento, collisioni, combattimento, dialogo, determinismo del grafo, traversabilità dei moduli, salute fra stanze, boss, estrazione, morte, drop, potenziamenti, salvataggi, reliquiari d’esplorazione e pausa con impostazioni persistenti.

Per le verifiche di feeling usa la sandbox con i comandi indicati sopra. Vedi [DEVELOPMENT.md](DEVELOPMENT.md) per decisioni, esito delle verifiche e milestone successive.
