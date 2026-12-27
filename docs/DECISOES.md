# Decisões tomadas durante a execução

| Data | Tarefa | Decisão | Motivo |
|---|---|---|---|
| 2026-12-27 | preparação | O app se chama Kairos em todo lugar; "rolê." (Figma) e "Bolhas" (kit) não são usados | Decisão do dono do projeto |
| 2026-12-27 | T01 | Tema claro com as cores do Figma e tema escuro com as de `docs/DESIGN.md`; o app segue o tema do aparelho | O Figma só tem telas claras e `docs/DESIGN.md` só define valores escuros |
| 2026-12-27 | T01 | O tipo das cores e as medidas ficam em `core/tema/`; os valores de cada tema, em `app/tema/` | As telas não podem importar `app/`, conforme `docs/ARQUITETURA.md` |
| 2026-12-27 | T01 | `API_URL` é obrigatória com `DEMO=false`; valor inválido abre uma tela que diz o que corrigir | Evita um app que abre e falha em toda consulta |
