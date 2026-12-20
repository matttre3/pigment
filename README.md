# Project Pigment

**Prototipo giocabile 0.2 — Game feel.** Action roguelite platformer 2D single player, offline, sviluppato in Godot 4 e GDScript tipizzato.

Una figura d'inchiostro si risveglia fra le urne dell'Archivio. Attraversa le rovine, incontra la bambina del fiore rosso e scopre una camera abitata dagli echi dei ricordi estratti. Il prototipo dura pochi minuti ed è pensato per iterare rapidamente su movimento, combattimento e primo incontro narrativo.

## Avvio

Richiede **Godot 4.4.1 o successivo** con renderer Compatibility.

1. Importa `project.godot` dal Project Manager di Godot.
2. Premi **F5** per avviare il prologo.
3. Premi **F2** per il percorso di movimento oppure **F3** per entrare direttamente nella zona di combattimento. La scena `world/sandbox_game.tscn` è anche una scena autonoma avviabile con F6 dall'editor.
4. Premi **F1** per ricominciare il prologo.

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
| Dialogo, portale | E o Invio | Y |
| Ripristina la stanza | R | — |
| Ricomincia il prologo | F1 | — |
| Sandbox movimento | F2 | — |
| Sandbox combattimento | F3 | — |

Tieni premuto salto per raggiungere altezze maggiori. Tieni premuta la direzione verso una parete in aria per scivolare lungo di essa, quindi salta per spingerti via. Lo scatto schiva i colpi, può concatenarsi al salto da terra e si recupera all'atterraggio. L'HUD ne mostra la disponibilità. Puoi anticipare leggermente lo scatto e l'attacco. Premi di nuovo attacco durante la parte finale del colpo per concatenare la combo.

### Armi

| Arma | Stile | Danno combo |
| --- | --- | --- |
| Lama d'archivio | Rapida, corta, mobile | 1 + 2 |
| Falce delle urne | Portata più ampia, caricamento e recupero più lunghi | 2 + 3 |

Le due armi hanno anche attacchi aerei dedicati. Cambiale con Q / LB nel villaggio o nella sandbox. La scelta è conservata entrando nella camera degli echi e durante il reset di prova. F1 ricomincia con la lama.

### Percorso giocabile

- **Archivio**. Impara i comandi fra le urne, salta i dislivelli, affronta un eco e attraversa il varco.
- **La Soglia**. Esplora il villaggio, visita la bambina nel santuario e parla con l'Archivista.
- **Camera degli echi**. Attraversa il portale dopo il dialogo del fiore, affronta un eco da mischia, uno a distanza e uno d’assalto, quindi torna al villaggio. Il varco d'ingresso permette anche di rientrare durante la prova.
- **Sandbox**. F2 apre il percorso di salto, coyote time, dash e pareti; F3 ti porta direttamente alle tre postazioni di combattimento. R ripristina la zona di partenza selezionata e gli echi.

In caso di caduta o perdita di tutta la salute, il prototipo ripristina la stanza. La sconfitta nella camera degli echi riporta al villaggio; il primo incontro con la bambina viene conservato per la sessione.

## Architettura

| Directory | Responsabilità |
| --- | --- |
| `player/` | Controller, parametri esportati nell'Inspector, collegamento con salute, lama e camera. |
| `combat/` | Salute, dati del colpo, hurtbox, hitbox, tempi di attacco. |
| `weapons/` | Definizioni dei moveset, cambio arma e sequenza runtime della combo. |
| `enemies/` | Echi da mischia, a distanza e d’assalto, attacchi, proiettili, IA a stati. |
| `world/` | Scene manuali, terreno, spawn, limiti, punti d'interazione e transizioni. |
| `narrative/` | Resource per i dialoghi. |
| `hub/` | Stato narrativo del villaggio durante la sessione. |
| `ui/` | HUD, salute, obiettivi, prompt e dialoghi. |
| `data/` | Resource editabili per moveset, attacchi e dialoghi. |
| `assets/` | Rappresentazioni visive, effetti d’impatto e feedback audio originali e provvisori. |
| `tests/` | Test di integrazione headless. |

Il nodo `PigmentGame` in `world/game.tscn` coordina il ciclo della scena. Ogni livello è una `PrototypeLevel` con terreno, marker di spawn, punti d'interazione e oggetti istanziati nell'editor. Il giocatore è una scena riutilizzabile. I nemici comunicano con i bersagli attraverso componenti di combattimento e segnali.

Per regolare il movimento, apri `player/player.tscn` e seleziona il nodo **Player**. Le categorie Corsa, Salto, Parete, Dash e Mondo espongono i parametri. Per cambiare la camera seleziona **Camera2D**, mentre i rettangoli di limite sono esportati nelle scene di livello. I moveset sono descritti da `data/archive_blade.tres` e `data/scythe.tres`. Le risorse delle armi espongono i tempi, la portata, il danno, la mobilità durante il colpo e il suono. La Camera2D espone anche anticipazione e intensità del feedback visivo. I collider di terreno sono rettangoli indipendenti da `PlatformVisual`.

## Test

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/prototype_test.gd
```

Il secondo comando esegue scenari sulle scene effettive e termina con codice diverso da zero se almeno un controllo fallisce. Include InputMap, movimento, collisioni, combattimento, traversabilità, dialogo e transizioni.

Per le verifiche di feeling usa la sandbox con i comandi indicati sopra. Vedi [DEVELOPMENT.md](DEVELOPMENT.md) per decisioni, esito delle verifiche e milestone successive.
