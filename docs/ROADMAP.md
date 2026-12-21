# Roadmap di sviluppo · Bible v0.4

Avventura isometrica `v0.9.4`, basata sul percorso v0.9.2 e sulla sandbox isometrica v0.9.3. Direzione isometrica 2.5D approvata dall’autore il 21 dicembre 2026. Questa roadmap sostituisce la precedente pianificazione v0.10 dedicata all'espansione delle build. Le milestone e i numeri di versione futuri sono una proposta di lavoro, ordinata per dipendenze. La priorità è un ciclo di riferimento realmente giocabile, con placeholder e test, secondo la [Bible v0.4](Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf), pp. 39–44.

## Stato delle fondamenta

| Filone | Baseline | Esigenza v0.4 |
| --- | --- | --- |
| A · Movimento e camera | Planare e laterale giocabili, confronto isometrico isolato v0.9.3 disponibile | Integrazione incrementale e playtest umano |
| B · Combat | Due armi, tre nemici, pericoli, Custode a due fasi | Conservare, validare feeling e leggibilità |
| C · Dungeon | Camere compatte deterministiche, scelte, riparo, estrazione | Primo percorso manuale e segreto raggiungibile in ogni run |
| D · Loot | Istanze, affissi, deposito, upgrade | Conservare e bilanciare dopo il ciclo narrativo |
| E · Pigmenti | Rosso, blu di prova, fusione viola | Sblocco rosso alla prima vittoria, quattro primari in seguito |
| F · Lore | Prima bambina, carillon, consenso, rito, rinascita | Carillon nascosto, Custode della Soglia, rivelazione, ramo senza memoria, ripresa |

I dettagli delle incompatibilità e delle implementazioni sono nell'[audit](AUDIT.md). L'implementazione per responsabilità è in [ARCHITECTURE](ARCHITECTURE.md).

## Milestone ordinate

### M1 · v0.9.3 — Sandbox camera isometrica

**Implementata e verificata. Direzione isometrica approvata dall’autore.** La scena sperimentale [`world/experiments/isometric_sandbox.tscn`](../world/experiments/isometric_sandbox.tscn) è avviabile autonomamente, usa il piano fisico 2D esistente e una proiezione visiva separata. Il [video comparativo](gameplay-v0.9.3-isometric.mp4) mostra il medesimo incontro nelle due viste. La stanza graybox con ostacoli che possono coprire il personaggio, due varchi e i due archetipi essenziali riusa moveset, dash, salute, nemici, input e feedback. Prologo e avventura usano la visuale predefinita. La prova non include nuovi livelli completi, progressione persistente o artwork finale.

Criteri di consegna e confronto:

- Scena sperimentale e uno o pochi componenti locali di proiezione/input, con angolo/rapporto, zoom e occlusione configurabili.
- Movimento in otto direzioni rispetto allo schermo, dash e attacco con tastiera, mouse e predisposizione gamepad. Collisioni, proiettili, tell e hitbox restano coerenti col piano. Il personaggio è leggibile dietro gli ostacoli e i varchi sono inquadrati.
- Test di trasformazione avanti/inversa, direzioni normalizzate, dash contro muri, mira, colpi e occlusione, oltre alle dieci suite attuali. Clip del medesimo incontro nella sandbox isometrica e planare, con la versione laterale a disposizione come confronto storico.
- Playtest umano su leggibilità, precisione dei comandi, anticipazioni, occlusione e affaticamento. L’autore ha scelto la direzione isometrica. Vedi [valutazione tecnica](ARCHITECTURE.md#valutazione-tecnica-della-camera).

**Gate chiuso:** la direzione visuale è approvata. Il playtest umano e le misure di leggibilità restano necessari per l’affinamento.

### M1b · v0.9.4 — Primo percorso di avventura isometrico

**Implementato e verificato.** `world/isometric_game.tscn` è il nuovo ingresso predefinito: Archivio, villaggio e camere compatte sono proiettati in isometria con le scene, collisioni, ricompense e transizioni esistenti. F2/F3/F6 e le scene storiche restano disponibili come prove planari. La milestone ha come obiettivo trasferire gradualmente la proiezione della sandbox nella scena di avventura, a partire dal prologo dell’Archivio e da una camera di spedizione. Riutilizzare le scene Resource, il piano fisico 2D, il controller, il catalogo, il combat e i flussi di transizione. Estendere la rappresentazione solo ai tipi visuali richiesti dal percorso (terreno, NPC/interazioni, pericoli, varchi e HUD). Conservare una scena planare di regressione e il checkpoint v0.9.3. Includere il primo incontro e raggiungere il villaggio, anche se la migrazione della rappresentazione del villaggio è completata in un incremento successivo.

**Accettazione:** avvio separato o progressivamente integrato, prologo percorribile in isometria, combattimento reale, varco e transizione al villaggio, una camera di spedizione isometrica con clear e ricompense, nessuna perdita del profilo o regressione dei percorsi storici. Import e suite verificate, clip reale e documentazione. Le altre camere e gli NPC si integrano per incrementi parallelamente ai milestone narrativi. Eventuali modifiche massive al coordinatore o alla fisica richiedono approvazione specifica.

### M2 · v0.10 proposta — Segreto del carillon e custodia

**Prossima funzionalità di gioco.**

Costruire il primo percorso introduttivo controllato a partire dai moduli manuali già esistenti. Aggiungere una piccola deviazione pre-boss presso un archivio crollato, con risonanza visiva e suono del carillon. L'accesso può sfruttare una camera comune o un'alcova opzionale che non aumenta inutilmente il numero di varchi obbligatori. Raccogliere con interazione, mostrare il ricordo nello slot/journal narrativo minimo e conservarlo al ritorno. Rimuovere l'assegnazione narrativa automatica del Custode nel percorso di produzione. Continuare a raccogliere automaticamente il loot ordinario delle camere.

Estendere la selezione del segreto per le run a seed, con memorie disponibili compatibili e un'eco minimale quando il pool è esaurito. Non inserire altre quest complete. La prima deviazione va provata manualmente prima di generalizzarla al generatore. La run senza memoria resta completabile. Se il carillon viene perso, torna trovabile in una run successiva. Le memorie già in custodia o restaurate sono escluse dal pool.

**Accettazione:** due percorsi completi (segreto raccolto/skippato), perdita prima della stabilizzazione, ripetizione dopo miss e morte, estrazione, esclusione dei memory ID custoditi/restaurati e fallback eco. Verificare determinismo e raggiungibilità su almeno 500 seed, compresi tutti i rami di ricompensa, e aggiornare le regressioni che oggi aspettano il carillon come drop.

### M3 · v0.10.1 proposta — Custode della Soglia e rinascita

Estendere l'attuale stato narrativo con finestra di restituzione dopo ritorno, rifiuto/rinvio/custodia e nuovo terminale di prelievo. Integrare una scena breve della Soglia con silhouette originale, frammenti di ricordi, dialogo della prima rivelazione, dissoluzione e nuova figura. La restituzione accettata salva le conseguenze prima di innescare il prelievo. In assenza di memoria o per rifiuto si chiude al santuario. Le scene successive sono abbreviabili. Il salvataggio conserva le fasi e il momento della prima rivelazione con migrazione dal profilo v3.

**Accettazione:** tre chiusure distinte (accettata, senza ritrovamento, rifiutata), altra offerta futura di un ricordo custodito, morte anticipata, ricaricamento dopo estrazione, dopo consenso e durante prelievo, skip, una sola chiusura del `run_id`, nuovo `incarnation_id`, stessa bottega restaurata e loot stabile. La rivelazione appare alla prima restituzione accettata anche se avviene dopo altri viaggi. I controlli debug non alterano il profilo di produzione. Preparazione e menu hanno una fase chiara prima della conferma del termine.

### M4 · v0.10.2 proposta — Fondamenta regionali e difficoltà fissa

Rappresentare il dominio rosso tramite una Resource di regione/profilo statico, mantenendo i valori attuali come baseline. Integrare il punto di vittoria (prima vittoria del Custode) con sblocco atomico del nucleo rosso e accesso permanente alla successiva regione. Conservare il deposito all'estrazione. UI minimale del portale con regione sbloccata e regione successiva. Usare un profilo/arena di test blu per dimostrare la regola, senza produrre l'intero bioma. Mantenere l'altare blu sperimentale come strumento di test della fusione.

**Accettazione:** a seed, regione e profondità uguali cambiare build/upgrade/progresso mantiene gli stessi HP, danni, composizione e budget. Regione successiva bloccata prima della vittoria, sblocco una sola volta dopo vittoria anche se si muore prima dell'estrazione, reload sicuro, accesso continuato al rosso a difficoltà originale, loot e memoria con transazioni separate. Migrazione v3 provata con vecchi sblocchi e memorie intatti. Non attribuire una vittoria blu al nucleo dell'altare di prova.

### M5 · v0.11 proposta — Vertical slice v0.4 completo e playtest

Integrare il risveglio, la breve visione domestica, il dialogo della bambina e l'invito dell'Archivista con i passaggi M2–M4. Il primo ciclo completo ha l'incontro col Custode del Lutto, un ricordo opzionale, restituzione, prelievo/rivelazione, morte e nuova nascita. Completare gradualmente l’integrazione isometrica del slice avviata in M1b. La prima area deve poter essere completata con movimento e combattimento base. Il laboratorio e due primari di prova permettono di verificare le prime sinergie. Il playtest umano determina se controllo, durata, difficoltà e significato narrativo funzionano insieme. I placeholder restano per la verifica.

**Accettazione:** percorso dei dieci passaggi richiesti nell’[audit](AUDIT.md#percorso-richiesto-del-vertical-slice), osservabile in una sessione reale del motore. Run riuscite senza memoria, rifiuto e morte funzionano. Progressi, corpo, bottega, fiore, regioni, item e ricette sopravvivono ai reload appropriati. Suite precedenti e nuove superate, registrazione, limiti documentati, avvio desktop. La prima approvazione del vertical slice è il gate per la produzione degli asset.

### M6 · Espansione dopo il slice — Regione blu e qualità delle build

Progettare incontri e Custode della Nostalgia con difficoltà moderatamente superiore e profili distinti. Implementare accesso/ritorno, drop ponderati per regione, primo arco narrativo con NPC che può rifiutare. Approfondire le due famiglie base, confronto equipaggiamento e affissi. Nuove famiglie soltanto con moveset e ruolo chiari. Playtest su build a pari seed, potenziamenti, farming facoltativo e valore delle infusioni pure e ibride. Aprire giallo/verde e ulteriori ricette in incrementi indipendenti, con eventuali slot/abilità/talenti approvati e migrazioni.

### M7 · Campagna, profondità e produzione

Estendere biomi, NPC, archi di memoria e Custodi successivi secondo il piano narrativo. Costruire il confronto con l'Ordine e il Custode Pallido quando il contenuto è approvato. Le profondità opzionali devono avere profili prefissati, pool di minacce e tabelle specifiche. Echi e nuovi contenuti compatibili mantengono le spedizioni ripetibili dopo la conclusione della storia. Sostituire progressivamente i placeholder con asset originali ink pixel art, animazioni, audio e UI coerenti dopo le validazioni di M1/M5. Consolidare rimappatura, leggibilità/accessibilità e build desktop distribuibile.

## Decisioni aperte e approvazioni

| Decisione | Stato / momento |
| --- | --- |
| Visuale/renderer/controller definitivi e migrazione delle scene | **Direzione isometrica approvata il 21 dicembre.** Proiezione 2D come base tecnica iniziale, affinamento attraverso playtest e migrazione per incrementi. |
| Eventuale refactor massivo di `PigmentGame`, migrazione 3D o sostituzione del sistema fisico | **Approvazione richiesta prima dell'intervento.** Le prossime milestone sono implementabili tramite cambi mirati. |
| Struttura della prima spedizione, durata, tipo di deviazione, numero/frequenza di varchi e stanze | Le attuali sette tappe e le due scelte sono una baseline. Prova e verifica M2/M5. Un cambiamento sostanziale al ritmo va concordato. |
| Morte prematura, perdita di bottino volatile, chiusura dell'app durante una run e prosecuzione fra regioni | La perdita volatile è una regola di prova già implementata. Confermare economia e politica di abbandono/ripresa (pp. 25, 26, 44). Per il slice preferire una singola spedizione che termina col ritorno e il prelievo. |
| Migrazione delle memorie già restaurate senza rivelazione, evidenza di prime vittorie in profili storici | **Approvare la regola di legacy prima di cambiare schema.** Conservare memorie, nuclei, inventario e corpo. Evitare che il nuovo finale venga ripetuto a causa di un reload. Un profilo già restaurato può ricevere la nuova rivelazione in una scena compatibile da definire. |
| Origine esatta del fiore, nomi, luogo preciso della prima rinascita (Bible p. 16 / pp. 25 e 42), dettagli della Soglia, medico e finale | Direzione narrativa corrente in [LORE](LORE.md). Concordare dettagli prima di produrre dialoghi/scene definitivi. |
| Numeri delle regioni e profondità, slot loadout, rarità/affissi, drop/upgrade, costi e compatibilità di fusione | Proposte da confermare e misurare tramite playtest. Nessuna urgenza di implementare l'intero modello della Bible. |
| Pixel art, audio, HUD, accessibilità definitiva | Prova di leggibilità prima. Approvare linguaggio visuale e asset definitivi dopo camera e slice. |

## Criteri generali di consegna

Ogni milestone ha un branch/commit coerente, una prova avviabile, verifica delle regressioni e aggiornamento di README/documenti applicabili. La Bible è il contratto di prodotto, l'audit e DEVELOPMENT registrano ciò che è verificato. Le animazioni non governano le transazioni permanenti. I dati dei test usano profili isolati. Quando un criterio non è stato eseguito o richiede giocatori, indicarlo esplicitamente.
