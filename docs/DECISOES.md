# Decisões tomadas durante a execução

| Data | Tarefa | Decisão | Motivo |
|---|---|---|---|
| 2026-12-27 | preparação | O app se chama Kairos em todo lugar; "rolê." (Figma) e "Bolhas" (kit) não são usados | Decisão do dono do projeto |
| 2026-12-27 | T01 | Tema claro com as cores do Figma e tema escuro com as de `docs/DESIGN.md`; o app segue o tema do aparelho | O Figma só tem telas claras e `docs/DESIGN.md` só define valores escuros |
| 2026-12-27 | T01 | O tipo das cores e as medidas ficam em `core/tema/`; os valores de cada tema, em `app/tema/` | As telas não podem importar `app/`, conforme `docs/ARQUITETURA.md` |
| 2026-12-27 | T01 | `API_URL` é obrigatória com `DEMO=false`; valor inválido abre uma tela que diz o que corrigir | Evita um app que abre e falha em toda consulta |
| 2026-12-27 | T02 | O servidor tem só a fonte de demonstração, com lugares fictícios em São Paulo e no Rio | As fontes reais são da T11 |
| 2026-12-27 | T02 | Fonte fora do ar responde 503, e não lista vazia | O app precisa diferenciar "não há lugares" de "não consegui consultar" |
| 2026-12-27 | T02 | O limite por IP usa o endereço da conexão e ignora `X-Forwarded-For` | O cabeçalho pode ser forjado; atrás de um proxy será preciso configurar quais são confiáveis |
| 2026-12-27 | T02 | `server/analysis_options.yaml` não foi criado, então o servidor tem a análise padrão do Dart, sem as regras de lint | O arquivo é protegido pelo harness, e o da raiz depende de `flutter_lints`, que o servidor não tem. O dono pode criá-lo com o conteúdo de `scripts/comecar.sh` |
