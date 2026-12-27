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
| 2026-12-27 | T03 | A distância vai de 0 a 3 km na escala de 112 a 56 dp; além disso a bolha fica em 56 | A spec dá os tamanhos, mas não as distâncias; 3 km é o raio padrão da busca |
| 2026-12-27 | T03 | Cada bolha fica no ponto exato ou se afasta na reta que sai do usuário; se o ponto está fora da tela, para na borda; sem espaço, vai para o grupo, mesmo que outra mais distante caiba em direção livre | Puxar para dentro faria um lugar distante parecer perto, e a spec só prevê afastar ou agrupar |
| 2026-12-27 | T03 | O espaço reservado inclui o nome e a distância abaixo da bolha | No Figma os dois rótulos ficam ali e cobririam a bolha vizinha |
