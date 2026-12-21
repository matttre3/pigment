# Game design · v0.4 Consolidated

Fonte primaria: [Game Design Bible v0.4 Consolidated](Project-Pigment-Game-Design-Bible-v0.4-Consolidated.pdf), 21 dicembre 2026, 44 pagine. La v0.4 sostituisce le regole contrastanti della v0.3 e delle note precedenti. Questo documento sintetizza il contratto di design corrente. Per storia e personaggi si veda [LORE](LORE.md), per quanto è realmente giocabile [AUDIT](AUDIT.md), per l'ordine dei lavori e le approvazioni [ROADMAP](ROADMAP.md).

## Decisioni consolidate

### Identità e combattimento (pp. 2, 27–28, 33–35, 39)

- Action roguelite desktop, single player e offline. Controllo responsivo, combattimento attivo, lettura dei pattern, dash fondamentale e mira direzionabile. La potenza dell'equipaggiamento offre margine di errore e alternative tattiche. La tecnica del giocatore rimane rilevante.
- Il protagonista costruisce la propria identità attraverso armi, tecniche, affissi e pigmenti. Le tecniche fondamentali di movimento sono sempre disponibili e la classe è libera.
- Attacchi pericolosi anticipati visivamente e sonoramente, con un budget di minacce e finestre di reazione. Un incontro deve essere imparabile. L'abilità dell'avversario deve essere leggibile anche senza distinguere i colori.
- Prima esperienza con asset provvisori originali. Due famiglie di armi con moveset distinti e almeno due nemici leggibili sono sufficienti per il primo slice.

### Spedizioni e segreti (pp. 6, 12, 24–29)

- La run nasce da un `run_id`, una regione, una profondità scelta e un seed. I moduli manuali compongono un grafo compatibile con il profilo della regione. Il percorso principale conduce a un Custode o a un punto di ritorno previsto, alternando scontri, riposo e scelte.
- Ogni spedizione offre un segreto raggiungibile, facoltativo e leggibile attraverso almeno un indizio visivo più un suono o un simbolo. Il pool privilegia le memorie autentiche compatibili ancora disponibili. Esaurito il pool, offre un'eco residua. Il completamento del percorso principale non richiede il segreto o un pigmento ancora da acquisire.
- Un ricordo autentico ha un ID unico, un proprietario e uno stato persistente. Si raccoglie con un'interazione esplicita, occupa uno slot narrativo dedicato ed è consultabile nel journal. Durante la spedizione è custodito, al ritorno riuscito è stabilizzato. Se perso prima della stabilizzazione, torna nel pool. Se stabilizzato e custodito nell'hub, resta disponibile per l'offerta al proprietario. Se restituito, esce definitivamente dal pool.
- Un'eco può ricomparire e raccontare un residuo, senza alterare una memoria autentica già restituita. I frammenti anonimi sono materiali di crafting, i nuclei sono conoscenze permanenti, le memorie autentiche sono oggetti narrativi indisponibili al commercio, al consumo e alla fusione.
- Al ritorno il bottino certificato si accredita una sola volta. La restituzione è consensuale e porta conseguenze permanenti. L'accettazione durante la finestra di chiusura innesca il prelievo da parte del Custode della Soglia e la dissoluzione. In caso di rinuncia, rifiuto o mancato ritrovamento la chiusura al santuario procede comunque. Ogni incarnazione termina, sia in caso di successo sia di fallimento.
- La prima restituzione accettata innesca la rivelazione completa. Le successive chiusure sono brevi o saltabili. Le conoscenze, le tecniche apprese, i nuclei, le regioni sbloccate, il deposito e le conseguenze narrative sopravvivono attraverso il profilo, il villaggio, la bambina e il fiore. Salute del corpo, bottino volatile e stati temporanei appartengono alla run.

L'ultima versione giocabile mantiene camere compatte, avanzamento a senso unico, camera fissa, varchi affiancati e ricompense ordinarie automatiche alla liberazione (v0.9.2). Questa struttura resta la base per inserire un segreto opzionale negli Archivi. La lunghezza, la frequenza e il numero delle scelte sono parametri di playtest.

### Regioni, progressione e difficoltà (pp. 20, 22, 24–27, 41–43)

Ogni regione/profondità ha un profilo di difficoltà prefissato: famiglie e quantità di nemici, HP, danno, frequenza di élite, budget e pattern del Custode. Il generatore usa il profilo e il seed. Livello del giocatore, ore di gioco, sblocchi e build non alterano la difficoltà. I drop possono dipendere dalla regione e dalla profondità, non dalla potenza del personaggio.

La prima vittoria su un Custode salva permanentemente il suo nucleo e apre la regione successiva al momento della vittoria. L'estrazione è la transazione distinta che stabilizza il bottino. Il portale consente di ripetere una regione già superata con la difficoltà originale, anche per migliorare l'equipaggiamento. Nessun obbligo di ripetere l'intera campagna o di farmare prima di avanzare.

| Progressione proposta | Identità dell'incontro | Difficoltà relativa |
| --- | --- | --- |
| I · Lutto / rosso | Impulsi aggressivi, scatti, difesa di zone | Introduzione |
| II · Nostalgia / blu | Echi e attacchi in ritardo | Leggermente superiore |
| III · Profeta / giallo | Barriere, segnali, proiettili | Intermedia |
| IV · Giardiniere / verde | Radici, controllo di spazio, rigenerazione | Avanzata |
| Archivi profondi | Varianti ibride e combinazioni apprese | Opzionale, elevata |

Il numero definitivo delle regioni e l'ordine oltre le dipendenze narrative minime sono aperti. La campagna ha una conclusione, con villaggio persistente. L'endgame ripete regioni e profondità selezionabili con profili definiti e validati, élite, varianti, modificatori espliciti e loot specifico. L'entità della sfida è una scelta all'ingresso. Un livello ulteriore va progettato, evitando una crescita infinita di sole statistiche.

### Equipaggiamento e pigmenti (pp. 21, 30–35)

L'archetipo dell'oggetto definisce la famiglia e il moveset. La singola istanza ha un ID, rarità, livello oggetto, attributi rollati, potenziamento e infusione distinta dagli affissi. Il potenziamento +N è separato dalla rarità. Le famiglie hanno cadenza, portata e uso riconoscibili. Boss e nemici hanno tabelle di loot ponderate e l'arma neutra rimane praticabile. Niente distruzione casuale dell'arma nel prototipo, niente grind obbligatorio. Rarità indicata anche mediante testo, forma e icone.

Quattro primari e ibridi ottenibili per fusione sono la direzione di riferimento richiesta. I seguenti nomi ed effetti sono proposte da bilanciare e prototipare.

| Primario | Tema | Possibili effetti e tecnica |
| --- | --- | --- |
| Rosso / Crimson | Amore | Vitalità, rischio, dash offensivo |
| Blu / Azure | Memoria | Ritardo, eco, ripetizione |
| Giallo / Amber | Speranza | Protezione, luce, barriere |
| Verde / Viridian | Desiderio | Crescita, controllo, rigenerazione |

| Ricetta commutativa proposta | Ibrido | Identità |
| --- | --- | --- |
| Rosso + Blu | Viola · Ossessione | Echi, marchi e ripetizione |
| Rosso + Giallo | Arancio · Furia | Assalto, colpi esplosivi e schivata precisa |
| Rosso + Verde | Rame · Attaccamento | Recupero condizionato e tenuta |
| Blu + Giallo | Celeste · Nostalgia serena | Barriere e ritorni temporanei |
| Blu + Verde | Turchese · Serenità | Rallentamento e posizionamento |
| Giallo + Verde | Lime · Rinascita | Protezione crescente e reazione |

A+B e B+A producono lo stesso ibrido. L'infusione ibrida sostituisce l'effetto nello slot, con un'identità distinta da entrambi i primari. Ricette ricorsive illimitate sono fuori dal primo slice. Prima conferma il costo, il risultato e la compatibilità nel laboratorio, poi applica la transazione all'istanza. Una tecnica specializzata può variare con l'infusione. Il dash base resta sempre disponibile. Un solo slot per arma è il contratto iniziale. Le ipotesi su tre abilità attive, una suprema, quattro passivi, socket, armature e accessori appartengono a fasi successive.

### Art direction e camera (pp. 7–8, 28, 36–38)

Linguaggio visivo ink pixel art/woodcut, geometrie leggibili, silhouette distinte e volto del protagonista indistinto, dominanti avorio, grigio e nero. Saturazione associata a pigmenti, memoria e conseguenze narrative. Il villaggio resta riconoscibile e la restituzione riporta selettivamente colore e suoni. Segnali, telegraph sul piano, contrasto, icone e animazioni devono comunicare senza dipendere dalla sola tinta. Placeholder originali durante i test del controllo e del loop.

**Direzione approvata dall’autore il 21 dicembre 2026.** Il gameplay futuro adotta la visuale isometrica 2.5D a tre quarti con movimento multidirezionale, sulla base della sandbox v0.9.3. La proiezione visiva separata dalla fisica 2D è il riferimento tecnico iniziale. Angoli, zoom, occlusione, dislivelli, eventuale salto, proporzioni, asset definitivi e UI restano da affinare con playtest. Le scene planari e laterali servono da riferimento storico e regressione. Vedi [valutazione tecnica della camera](ARCHITECTURE.md#valutazione-tecnica-della-camera).

## Limiti di produzione

La prima consegna funzionale copre risveglio, villaggio, spedizione rossa, due armi, segreto del carillon, Custode del Lutto, ritorno, consenso, prelievo, rivelazione e reincarnazione. Il secondo nucleo di prova è ammesso per validare la prima fusione senza costruire un bioma blu. Sistemi e contenuti successivi sono subordinati al ciclo completo e al playtest. Le decisioni ancora da approvare sono raccolte nella [roadmap](ROADMAP.md#decisioni-aperte-e-approvazioni).
