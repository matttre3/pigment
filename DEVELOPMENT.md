# Project Pigment — sviluppo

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

## Design consolidato e proposte

| Design Bible v0.3 | Applicazione nel prototipo |
| --- | --- |
| Lore legata a emozioni e memorie, corpo d'inchiostro senza identità (pp. 2–7, 11–12) | Risveglio nell'Archivio e primo dialogo frammentario. |
| Ruolo della bambina e del fiore come continuità fra incarnazioni (pp. 5–7, 29) | Incontro nel santuario, fiore rosso, flag di sessione conservato al ritorno. |
| Nemici come ricordi instabili, attacchi leggibili (pp. 9, 17–19) | Echi provvisori senza colore, silhouette e anticipazioni differenti. |
| Villaggio fisico, desaturato e persistente (pp. 23–24) | Hub visitabile, santuario, piazza, Archivista e varco. |
| Direzione laterale e colore usato con significato narrativo (pp. 26–29) | Geometrie placeholder, sfondo a basso contrasto e fiore saturo. |
| Restituzione conclusiva e dissoluzione come legge narrativa (pp. 5–6, 20–21, 33) | Evento di sconfitta e ritorno di prova; il rito completo appartiene alla milestone del ciclo narrativo. |

Nomi `Project Pigment`, `La Soglia`, `Lama d'archivio`, echi, topografia, battute, durata, statistiche e penalità sono provvisori. Quattro pigmenti, ricette di fusione, slot, economie, modalità di estrazione, Custodi e finali rimangono proposte della Bible da consolidare con playtest.

## Verifiche

- Editor headless Godot 4.4.1 su macOS arm64, import e caricamento scene.
- Avvio del prologo nel motore in modalità headless.
- Suite di integrazione `tests/prototype_test.gd` su controller, componenti, combattimento, percorso, dialogo, varchi e morte: **54 controlli superati, 0 fallimenti**.
- Verifica del renderer Compatibility su Apple M1, cattura e ispezione di Archivio, sandbox, villaggio, dialogo e arena.

## Limiti attuali (v0.2)

- Feeling e bilanciamento richiedono ulteriori sessioni di playtest umano; l'input gamepad è configurato ma resta da provare con hardware fisico.
- Placeholder grafici e animazioni semplificate. Gli effetti sonori sintetici restano da rifinire insieme all’identità audio.
- La persistenza della storia in questa iterazione è limitata alla sessione locale in memoria; F1 riavvia l'esperienza.
- La camera e le collisioni sono tarate sulle dimensioni iniziali di questa mappa e del personaggio.
- Il ritorno sperimentale dal combattimento serve a ripetere l'incontro e precede la regola completa di incarnazione e restituzione.

## Prossime milestone

1. **v0.2 Game feel — implementata.** Proseguire con playtest umano e affinamento dei valori.
2. **v0.3 Spedizione a stanze modulari.** Grafo, seed riproducibili, connessioni e spawn validati, ciclo di estrazione e morte.
3. **v0.4 Loot ed equipaggiamenti.** Definizioni, istanze rollate, drop, inventario, deposito e potenziamento.
4. **v0.5 Pigmenti.** Nuclei stabili, frammenti, infusioni e fusione di prova, con bilanciamento da validare.
5. **v0.6 Villaggio e narrazione persistente.** Memoria nominata, consenso, rito conclusivo, dissoluzione, rinascita e profilo locale versionato.
6. **v0.7 Vertical slice e polish.** Animazioni, sprite originali, effetti, suono e UX accessibile a partire da meccaniche validate.
