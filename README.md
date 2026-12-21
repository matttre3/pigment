# Project Pigment

**Vertical slice 0.7 — La Soglia.** Action roguelite platformer 2D single player, offline, sviluppato in Godot 4 e GDScript tipizzato.

Una figura d'inchiostro si risveglia fra le urne dell'Archivio. Attraversa le rovine, incontra la bambina del fiore rosso e intraprende una spedizione negli Archivi. Le stanze costruite a mano vengono collegate da un grafo riproducibile, con un bivio, un riparo e il Custode del Lutto.

## Avvio

Richiede **Godot 4.4.1 o successivo** con renderer Compatibility.

1. Importa `project.godot` dal Project Manager di Godot.
2. Premi **F5** per avviare il prologo.
3. Premi **F2** per il percorso di movimento oppure **F3** per entrare direttamente nella zona di combattimento. La scena `world/sandbox_game.tscn` è anche una scena autonoma avviabile con F6 dall'editor.
4. Premi **F4** per provare direttamente una spedizione, oppure raggiungi il varco del villaggio dopo il dialogo del fiore.
5. Premi **F1** per ricominciare il prologo.

Non sono necessarie estensioni, servizi di rete o asset da scaricare.

Da terminale, nella directory del progetto, se l'eseguibile Godot è nel PATH:

```bash
godot --path . --editor
godot --path .
godot --path . res://world/sandbox_game.tscn
```

Su macOS, se Godot è installato nella cartella Applicazioni, puoi sostituire `godot` con `/Applications/Godot.app/Contents/MacOS/Godot`.

## Comandi

| Azione | Tastiera | Controller (layout Xbox) |
| --- | --- | --- |
| Movimento | A / D o frecce | Stick sinistro / D-pad |
| Salto, wall jump | Spazio, W o ↑ | A |
| Dash | Shift o K | B / RB |
| Attacco | J o X | X |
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
| Arena sperimentale v0.2 | F6 | — |

Tieni premuto salto per raggiungere altezze maggiori. Tieni premuta la direzione verso una parete in aria per scivolare lungo di essa, quindi salta per spingerti via. Lo scatto schiva i colpi, può concatenarsi al salto da terra e si recupera all'atterraggio. L'HUD ne mostra la disponibilità. Puoi anticipare leggermente lo scatto e l'attacco. Premi di nuovo attacco durante la parte finale del colpo per concatenare la combo.

Premi **Esc / Start** per mettere in pausa il mondo e regolare separatamente effetti sonori, ambiente musicale e vibrazione visiva della camera. Impostando a zero la vibrazione vengono disattivati gli scossoni da impatto. Le impostazioni sono salvate in `user://pigment_settings.cfg` quando riprendi.

### Armi

| Arma | Stile | Danno combo |
| --- | --- | --- |
| Lama d'archivio | Rapida, corta, mobile | 1 + 2 |
| Falce delle urne | Portata più ampia, caricamento e recupero più lunghi | 2 + 3 |

Le due armi hanno anche attacchi aerei dedicati. Cambiale con Q / LB nel villaggio o nella sandbox. La scelta è conservata entrando nella spedizione e durante il reset di prova. F1 ricomincia con la lama.

### Percorso giocabile

- **Archivio**. Impara i comandi fra le urne, salta i dislivelli, affronta un eco e attraversa il varco.
- **La Soglia**. Esplora il villaggio, visita la bambina nel santuario e parla con l'Archivista.
- **Spedizione**. Attraversa il portale dopo il dialogo del fiore. Affronta una o due camere di combattimento, scegli una via fra piattaforme e combattimento, raggiungi il riparo e decidi se estrarre oppure affrontare il Custode del Lutto. Al termine ritorni al villaggio.
- **Camera degli echi (F6)**. Arena sperimentale indipendente con i tre archetipi della v0.2.
- **Sandbox**. F2 apre il percorso di salto, coyote time, dash e pareti; F3 ti porta direttamente alle tre postazioni di combattimento. R ripristina la zona di partenza selezionata e gli echi.

Le stanze della spedizione condividono la salute. Il riparo recupera fino a due punti salute e offre un'estrazione anticipata. La vittoria sul Custode apre l'estrazione finale. La morte negli Archivi interrompe la spedizione e ti riporta al villaggio con un nuovo corpo. Il risultato dell'ultimo viaggio, il corpo attuale e il contatore delle estrazioni sono salvati. Nei livelli di prova R ripristina la stanza.

### Bottino e deposito

Cammina sui sigilli lasciati dagli echi per raccogliere polvere d'inchiostro ed equipaggiamento. Nei moduli di traversata puoi raggiungere reliquiari facoltativi sulle piattaforme superiori e interagire per ricavare polvere e frammenti volatili. Ogni reliquiario può essere aperto una volta per spedizione. Le armi possono essere comuni, non comuni o rare, con zero, uno o due attributi casuali. I bonus influenzano danno, ritmo dei colpi e knockback. Il Custode offre un drop garantito con maggiore probabilità di rarità elevata.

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

L'HUD mostra il seed e il numero di stanze visitate. Il generatore sceglie i moduli da nove scene manuali e costruisce un percorso diretto con una diramazione e una convergenza al riparo. Percorsi diversi possono richiedere più combattimenti o salti.

Per riprodurre un seed, nell'Inspector di Game (scene game.tscn e sandbox_game.tscn) imposta il parametro expedition_seed_override con il valore mostrato durante il viaggio. Il valore -1 genera un nuovo seed. La scelta vale sia per il portale del villaggio sia per F4.

## Architettura

| Directory | Responsabilità |
| --- | --- |
| `player/` | Controller, parametri esportati nell'Inspector, collegamento con salute, lama e camera. |
| `combat/` | Salute, dati del colpo, hurtbox, hitbox, tempi di attacco. |
| `weapons/` | Definizioni dei moveset, cambio arma e sequenza runtime della combo. |
| `enemies/` | Echi da mischia, a distanza e d’assalto, attacchi, proiettili, IA a stati. |
| `world/` | Scene manuali, terreno, spawn, limiti, punti d'interazione e transizioni. |
| `expeditions/` | Catalogo, grafo deterministico, stato del viaggio, estrazione e risultati. |
| `gear/` | Archetipi e istanze, affissi, RNG drop, deposito e transazioni di salvataggio locale. |
| `pigments/` | Nuclei, frammenti, ricette e combattimento infuso. |
| `narrative/` | Resource per i dialoghi. |
| `hub/` | Stato narrativo persistente, reincarnazioni, risultato e chiusura del viaggio. |
| `ui/` | HUD, interazioni, dialoghi, inventario, laboratorio e pausa con impostazioni locali. |
| `data/` | Resource editabili per moveset, attacchi e dialoghi. |
| `assets/` | Rappresentazioni visive a inchiostro, feedback e tre ambienti musicali originali. |
| `tests/` | Test di integrazione headless. |

Il nodo `PigmentGame` in `world/game.tscn` coordina il ciclo della scena. Ogni livello è una `PrototypeLevel` con terreno, marker di spawn, punti d'interazione e oggetti istanziati nell'editor. Il giocatore è una scena riutilizzabile. I nemici comunicano con i bersagli attraverso componenti di combattimento e segnali.

Per regolare il movimento, apri `player/player.tscn` e seleziona il nodo **Player**. Le categorie Corsa, Salto, Parete, Dash e Mondo espongono i parametri. Per cambiare la camera seleziona **Camera2D**, mentre i rettangoli di limite sono esportati nelle scene di livello. I moveset sono descritti da `data/archive_blade.tres` e `data/scythe.tres`. Le risorse delle armi espongono i tempi, la portata, il danno, la mobilità durante il colpo e il suono. La Camera2D espone anche anticipazione e intensità del feedback visivo. I collider di terreno sono rettangoli indipendenti da `PlatformVisual`.

## Test

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/prototype_test.gd
godot --headless --path . --script res://tests/expedition_test.gd
godot --headless --path . --script res://tests/gear_test.gd
godot --headless --path . --script res://tests/pigment_test.gd
godot --headless --path . --script res://tests/narrative_test.gd
godot --headless --path . --script res://tests/vertical_slice_test.gd
```

Le suite eseguono scenari sulle scene effettive e terminano con codice diverso da zero se almeno un controllo fallisce. Includono InputMap, movimento, collisioni, combattimento, dialogo, determinismo del grafo, traversabilità dei moduli, salute fra stanze, boss, estrazione, morte, drop, potenziamenti, salvataggi, reliquiari d’esplorazione e pausa con impostazioni persistenti.

Per le verifiche di feeling usa la sandbox con i comandi indicati sopra. Vedi [DEVELOPMENT.md](DEVELOPMENT.md) per decisioni, esito delle verifiche e milestone successive.
