# Aggiungere una storia di memoria

La v0.10 introduce un flusso condiviso per racconti autentici, con il carillon come primo contenuto. Le regole di prodotto e le fasi successive sono in [GAME_DESIGN](GAME_DESIGN.md) e [ROADMAP](ROADMAP.md).

## Contenuto da scrivere

Per ogni storia definire il frammento che il protagonista percepisce durante il ritrovamento, il proprietario che può riconoscerlo, la decisione di restituzione e la conseguenza nel mondo. L'oggetto e il suo significato appartengono alla storia, non alle tabelle di loot. Ogni ID autentico rappresenta una memoria unica.

## Dati da configurare in Godot

Aprire `data/memories/catalog.tres` nell'Inspector e aggiungere una nuova Resource `MemoryDefinition` nell'array `definitions`. Si può anche salvare la singola Resource in un file `.tres` separato e assegnarla al catalogo. Il carillon è l'esempio funzionante. La Resource contiene:

| Campo | Funzione |
| --- | --- |
| `id` | ID stabile, univoco e non rinominabile dopo un salvataggio, per esempio `lettera_artigiano`. |
| `display_name`, `artifact_name` | Titolo della storia e nome dell'oggetto visibile al giocatore. |
| `owner_id`, `owner_name` | ID usato per collegare l'NPC e nome leggibile nel diario. |
| `secret_room_ids` | ID dei moduli compatibili. Vuoto permette tutti gli slot validi del catalogo. |
| `clue_text`, `clue_audio` | Indizio di prossimità, testo e suono facoltativo specifico per la storia. |
| `discovery_text` | Frammento narrativo mostrato quando il giocatore esamina la risonanza. |
| `offer_text`, `archive_text` | Dialoghi del proprietario quando il ricordo è custodito o affidato all'Archivio. |
| `owner_consents_return`, `owner_consents_archive` | Consensi del proprietario per la versione iniziale del flusso. |
| `return_dialogue` | `DialogueDefinition` facoltativa specifica della storia, mostrata dopo il consenso e il salvataggio. |
| `restoration_color` | Tonalità dell'ultimo ricordo accettato, applicata alla rappresentazione del proprietario. |

Sul nodo `InteractionPoint` dell'NPC nel villaggio assegnare `memory_owner_id` uguale all'ID del proprietario. Configurare anche il dialogo di base e quello ripetuto se desiderati. L'artigiano esistente conserva la corrispondenza `artisan`. Gli NPC configurati riutilizzano la stessa UI di offerta, che dà precedenza alle memorie custodite e poi alle archiviate. L'accento cromatico è generico, mentre trasformazioni ambientali specifiche della quest, come la bottega restaurata dopo il carillon, sono contenuti da realizzare per la storia.

## Dove compare il segreto

In `data/expedition/chamber_catalog.tres` un modulo ha `secret_anchor` in coordinate del suo piano fisico. Il prototipo contiene quattro slot disegnati in aree laterali raggiungibili. Il generatore seleziona un solo segreto sfruttando seed e stato del ledger. Considera slot a stadio obbligatorio pre-boss, così tutte le scelte di ricompensa mantengono l'occasione di ritrovarlo. Il validatore controlla collisioni, margine dai pericoli e raggiungibilità.

Quando più memorie sono disponibili e compatibili, la selezione sceglie una delle definizioni e uno dei suoi slot compatibili. Se non esistono memorie autentiche compatibili ancora sconosciute, riserva un'eco con il testo e l'audio impostati nel `MemoryCatalog`. Un ricordo già custodito, archiviato o restituito non torna nel pool. Le memorie mancate o perse durante la morte prematura possono ricomparire.

La risonanza è un'interazione facoltativa, separata dai premi automatici della camera. Il giocatore la trova con indizio visivo e sonoro, la esamina dopo il clear e consulta il frammento nel diario (N / L3). La stabilizzazione avviene soltanto all'estrazione, anche se il Custode non è stato sconfitto. Il salvataggio registra l'ID autentico usando il ledger esistente, mantenendo lo schema v3. La sconfitta non acquisisce il ricordo. Le eco sono impressioni temporanee e non creano nuovi ID nel ledger.

## Criteri di verifica di una nuova storia

- L'ID deve essere unico, con nome, titolo, proprietario, indizio e frammento leggibile. `MemoryCatalog.is_valid()` rifiuta definizioni duplicate o incomplete.
- Eseguire `godot --headless --path . --editor --import --quit` e `godot --headless --path . --script res://tests/memory_secret_test.gd`, poi le regressioni riportate nel [README](../README.md#verifiche). Il test usa una seconda Resource e un altro proprietario esclusivamente in memoria per provare selezione, custodia, consenso, accento e salvataggio distinti.
- Provare un seed con l'ID ancora sconosciuto, un secondo viaggio dopo miss o morte, ritorno con il ricordo, offerta al proprietario corretto e visita dopo la restituzione. Se necessario, usare un profilo temporaneo di sviluppo, preservando il salvataggio reale.

La v0.10 contiene il carillon come unica storia autentica pubblicata. M3 aggiungerà la finestra di restituzione con prelievo, rivelazione, rifiuto e ripresa della chiusura. I futuri archi composti da più ricordi, prerequisiti e cambiamenti dedicati del villaggio saranno sviluppati in incrementi sulla stessa base.
