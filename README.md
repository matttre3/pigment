# Project Pigment

**Prototipo giocabile 0.1.** Action roguelite platformer 2D single player, offline, sviluppato in Godot 4 e GDScript tipizzato.

Una figura d'inchiostro si risveglia fra le urne dell'Archivio. Attraversa le rovine, incontra la bambina del fiore rosso e scopre una camera abitata dagli echi dei ricordi estratti. Il prototipo dura pochi minuti ed è pensato per iterare rapidamente su movimento, combattimento e primo incontro narrativo.

## Avvio

Richiede **Godot 4.4.1 o successivo** con renderer Compatibility.

1. Importa `project.godot` dal Project Manager di Godot.
2. Premi **F5** per avviare il prologo.
3. Premi **F2** durante il gioco per aprire la sandbox. La scena `world/sandbox_game.tscn` è anche una scena autonoma avviabile con F6 dall'editor.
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
| Dialogo, portale | E o Invio | Y |
| Ripristina la stanza | R | — |
| Ricomincia il prologo | F1 | — |
| Sandbox di test | F2 | — |

Tieni premuto salto per raggiungere altezze maggiori. Tieni premuta la direzione verso una parete in aria per scivolare lungo di essa, quindi salta per spingerti via. Il dash può schivare i colpi e si recupera all'atterraggio. Premi di nuovo attacco durante la parte finale del colpo per eseguire il secondo fendente della combo.

### Percorso giocabile

- **Archivio**. Impara i comandi fra le urne, salta i dislivelli, affronta un eco e attraversa il varco.
- **La Soglia**. Esplora il villaggio, visita la bambina nel santuario e parla con l'Archivista.
- **Camera degli echi**. Attraversa il portale dopo il dialogo del fiore, affronta tre echi e torna al villaggio. Il varco d'ingresso permette anche di rientrare durante la prova.
- **Sandbox**. Prova salto variabile, coyote time, jump buffer, dash, pareti, combo e nemici su ostacoli costruiti a mano.

In caso di caduta o perdita di tutta la salute, il prototipo ripristina la stanza. La sconfitta nella camera degli echi riporta al villaggio; il primo incontro con la bambina viene conservato per la sessione.

## Architettura

| Directory | Responsabilità |
| --- | --- |
| `player/` | Controller, parametri esportati nell'Inspector, collegamento con salute, lama e camera. |
| `combat/` | Salute, dati del colpo, hurtbox, hitbox, tempi di attacco. |
| `weapons/` | Definizione immutabile della lama e sequenza runtime della combo. |
| `enemies/` | Echi da mischia e a distanza, attacchi, proiettili, IA a stati. |
| `world/` | Scene manuali, terreno, spawn, limiti, punti d'interazione e transizioni. |
| `narrative/` | Resource per i dialoghi. |
| `hub/` | Stato narrativo del villaggio durante la sessione. |
| `ui/` | HUD, salute, obiettivi, prompt e dialoghi. |
| `data/` | Resource editabili per moveset, attacchi e dialoghi. |
| `assets/` | Rappresentazioni visive originali e provvisorie, indipendenti dalle collisioni. |
| `tests/` | Test di integrazione headless. |

Il nodo `PigmentGame` in `world/game.tscn` coordina il ciclo della scena. Ogni livello è una `PrototypeLevel` con terreno, marker di spawn, punti d'interazione e oggetti istanziati nell'editor. Il giocatore è una scena riutilizzabile. I nemici comunicano con i bersagli attraverso componenti di combattimento e segnali.

Per regolare il movimento, apri `player/player.tscn` e seleziona il nodo **Player**. Le categorie Corsa, Salto, Parete, Dash e Mondo espongono i parametri. Per cambiare la camera seleziona **Camera2D**, mentre i rettangoli di limite sono esportati nelle scene di livello. La lama iniziale è descritta da `data/archive_blade.tres`. I collider di terreno sono rettangoli indipendenti da `PlatformVisual`.

## Test

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/prototype_test.gd
```

Il secondo comando esegue scenari sulle scene effettive e termina con codice diverso da zero se almeno un controllo fallisce. Include InputMap, movimento, collisioni, combattimento, traversabilità, dialogo e transizioni.

Per le verifiche di feeling usa la sandbox con i comandi indicati sopra. Vedi [DEVELOPMENT.md](DEVELOPMENT.md) per decisioni, esito delle verifiche e milestone successive.
