# Métricas do desenvolvimento

Uma linha por tarefa, da T01 à T12. Todas as datas são de 27/12/2026, no horário de Brasília.

| Tarefa | Início | Fim | Commits | Testes (app / servidor) | Reprovações | Motivo de cada uma |
|---|---|---|---|---|---|---|
| T01 Fundação do app | 03:23 | 03:31 | 7 | 27 / não existia | 0 | Nenhuma registrada. Revisão de PR: não medido (não foi feita antes do merge) |
| T02 Servidor base | 03:31 | 03:36 | 9 | 27 / 23 | 5 | **Arquitetura:** parâmetro inválido virava exceção, não `Result`. **PR:** nenhum teste provava que o limite de pedidos é por IP. **QA:** coordenada no caminho ia para o log em resposta 404. **Commits:** o commit que corrigia o log não cobria a resposta 429. **QA, 2ª rodada:** o mesmo vazamento na resposta 429 |
| T03 Domínio das bolhas | 03:38 | 03:44 | 6 | 52 / 23 | 1 | **PR:** um lugar distante podia aparecer mais perto da pessoa que um lugar próximo |
| T04 Mapa e localização | 03:48 | 03:57 | 8 | 92 / 23 | 2 | **Arquitetura:** falha do sistema ao obter a posição escapava como exceção; widgets chamavam contratos de dados sem passar pelo ViewModel. **PR:** ligar o GPS no primeiro uso não liberava a localização; a mesma exceção deixava a tela procurando para sempre |
| T05 Bolhas no mapa | 03:59 | 04:12 | 10 | 124 / 23 | 3 | **Arquitetura:** dado fictício do servidor sem o selo "Demonstração"; falha de certificado escapava do `Result`; widget abria a rede direto. **PR:** "reduzir movimento" não funcionava no iOS; falta do selo; falha de certificado; nenhum teste provava o ícone sobre a foto. **QA, 2ª rodada:** nenhuma bolha com a tela deitada e texto a 200%; ícone duplicado quando a foto falha |
| T06 Painel do lugar | 04:15 | 04:29 | 9 | 150 / 23 | 2 | **PR:** título da lista ilegível ao trocar de tema; "Aberto até" sem o dia em prazos longos. **Commits:** `129b692` não compila sozinho (ficou assim: o histórico não é reescrito, e `152d4e0` resolve) |
| T07 Tempo real | 04:32 | 04:43 | 6 | 182 / 34 | 2 | **Arquitetura:** falha de localização durante o uso era engolida. **PR:** resposta depois de 10 s deixava a conexão aberta |
| T08 Pesquisa | 04:47 | 07:16 | 7 | 224 / 34 | 1 | **PR:** resultado antigo aparecia com o texto novo; tela deitada ignorava o recorte da câmera |
| T09 Explorar e viagens | 07:18 | 07:44 | 17 | 270 / 34 | 5 | **Arquitetura:** widget chamava o repositório direto; lugar guardado sem o selo "Demonstração". **PR:** falta do selo; botão de voltar estourava a tela deitada com texto grande; o botão sumia com busca ativa. **Arquitetura, 2ª rodada:** regra de negócio dentro das rotas. **PR, 2ª rodada:** lugar aberto pela viagem mostrava "A 0 m"; teclado cortava o campo de busca em tela pequena. **QA:** com a tela deitada e o teclado aberto, data, destino e resultado da busca não cabiam (corrigido na branch da T10) |
| T10 Assistente | 07:47 | 08:01 | 11 | 306 / 68 | 3 | **Arquitetura:** falha de TLS com a IA virava erro 500. **PR:** selo "Demonstração" sumia após a primeira pergunta; "começa em breve" para programação a muitas horas. **Interface:** o selo sumia; a resposta abria pelo fim; o leitor de tela separava os motivos dos lugares |
| T11 Fontes reais | 08:05 | 08:11 | 7 | 310 / 136 | 1 | **PR:** cidades sem fuso ficavam sem horário (ex.: Amsterdã); juntar as fontes era lento com muitos lugares; nenhum teste provava que o Ticketmaster só liga com chave |
| T12 Acabamento | 08:16 | 09:31 | 14 | 327 / 140 | 2 | **Interface:** abertura clara no iPhone em tema escuro. **PR:** `CONFERENCIA.md` dizia que lugares do Ticketmaster têm foto |
| **Total** | 03:23 | 09:31 | **111** | 327 / 140 | **27** | |

## Como cada número foi obtido

- **Início e fim:** data do primeiro e do último commit da tarefa no `git log`. O início é o primeiro commit, não o
  começo do trabalho: parte do código foi escrita antes dele.
- **Commits:** contados entre a branch da tarefa e a anterior na pilha. A T01 soma `feat/T01-fundacao-app` (4) e
  `fix/T01-ajustes-do-qa` (3). Ficam fora os 7 commits de preparação do projeto e do harness.
- **Testes:** total acumulado no último commit de cada tarefa, não os testes criados nela. Medido ao escrever este
  documento, com `flutter test` e `dart test` sobre uma cópia de cada branch; todos passaram. O teste do percurso no
  emulador (`integration_test`) não entra na conta.
- **Reprovações:** pareceres dos subagents gravados na sessão. Conta 1 cada parecer com veredito "reprovado" ou "não
  aprovo", com item "falhou" no QA, ou de validação de commits que apontou problema sem dar OK. Um parecer pode ter
  mais de um motivo, e o mesmo defeito pode aparecer em mais de um parecer.

## O que a tabela não conta

- **Pausa na T08:** não há commits entre 04:50 e 07:16. O limite de uso da sessão foi atingido às 04:50 e liberado às
  07:10. O intervalo da T08 não é tempo de trabalho.
- **Correções pedidas sem veredito:** as revisões de interface da T04, T05, T06, T08 e T09 listaram correções, mas não
  disseram "reprovado". O QA da T01 aprovou os critérios e apontou um título cortado, corrigido na própria T01.
- **`verify.sh full`:** reprovou uma vez na T12, porque os testes do percurso não tinham asserção própria. Cinco
  commits do histórico (`7922b88` a `432c61e`) falham na checagem de arquitetura por isso; `cae023b` corrige.

## Não medido

- Tempo de trabalho por tarefa e hora em que cada uma começou de fato.
- Custo e tokens por tarefa.
- Revisão de PR da T01: o `pr-reviewer` não rodou nela antes do merge na `main`.
- Resultado da verificação no GitHub, inclusive a compilação do iOS.
- Construção da imagem Docker e uso com chaves reais da IA e do Ticketmaster.
