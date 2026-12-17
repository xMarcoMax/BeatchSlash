# Audacity per Beatch Slash! — guida operativa

Guida all'uso di Audacity per l'audio del gioco. Le procedure generiche sono nella skill condivisa `game-tools`, in `C:/Users/stefa/.agent-knowledge/game-tools/references/audacity.md`; qui si conservano le scelte e le verifiche di questo progetto.

## 1. Ambiente e collegamento MCP

- Il server `audacity` è disponibile in Codex. Il collegamento ad Audacity non è ancora operativo: `project_get_info` e `track_get_info` hanno restituito `PIPE_OPEN_FAILED (1001)`, con `\\.\pipe\FromSrvPipe` occupata.
- Verificato il 16/12/2026: con Audacity aperto `project_get_info` risponde (`success: true`, progetto vuoto), quindi la pipe ora funziona. Non è ancora stato usato per modificare audio del gioco.
- Audacity deve essere aperto con `mod-script-pipe` abilitato. Una volta risolta la causa della pipe occupata, ripetere una richiesta di sola lettura prima di lavorare sul progetto.

## 2. File e risorse

Non ancora verificati file o progetti Audacity specifici del gioco.

## 3. Procedure

Non ancora verificate procedure di modifica o esportazione per questo progetto.

## 4. Verifica dei risultati

Non ancora verificati risultati audio del progetto.

## 5. Problemi e soluzioni

- Pipe occupata: verificare se altri client stanno usando Audacity o se una finestra di dialogo lo blocca; se necessario, chiudere gli altri client o riavviare Audacity e riprovare. La causa non è ancora stata accertata.
