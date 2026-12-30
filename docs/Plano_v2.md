# Plano de novas funcionalidades do Kairos

Organização em **5 sprints e 12 tarefas verticais (T13–T24)**. Cada tarefa gera uma entrega utilizável, em branch e PR próprios. O chat por texto já existe; a tarefa de voz acrescenta ditado a ele, sem reconstruir o assistente.

## Premissas confirmadas

- **Comentários públicos**, sem tela de login agora, mas com identidade desacoplada para receber login no futuro.
- **Widget para Android e iOS na mesma entrega**, ainda que a validação iOS dependa de macOS/Xcode.
- **Calendário**: agendamento dentro do app + opção de enviar ao calendário do aparelho.
- **Voz**: busca por voz no mapa e ditado no campo de mensagem do assistente.
- **Comentários em todos os lugares**, não só na categoria ponto turístico.
- O widget mostra o próximo roteiro agendado e atalhos para mapa e favoritos.

## Regras que valem para todas as tarefas

1. **Proibição de +18 é global.** Com “Mostrar lugares adultos” desligado, lugar adulto não aparece no mapa, busca, favoritos, roteiro, surpresa, comentários, widget ou calendário. O favorito continua guardado, apenas oculto. Se um roteiro salvo contiver lugar adulto que passou a estar oculto, ele fica indisponível até ser replanejado; nada do lugar vaza no título ou na descrição.
2. **Nada inventado.** Lugar, horário e sugestão vêm dos dados carregados. Sem opção adequada, a tela diz isso. `DEMO=true` continua com selo “Demonstração”; dados de demonstração nunca se misturam aos reais.
3. **Privacidade e segundo plano.** Nada de localização em segundo plano. Widget e voz não fazem chamadas novas ao servidor. Áudio não é guardado nem enviado ao servidor do Kairos. Comentários não entram no prompt do assistente.
4. **Arquitetura e acessibilidade.** Clean Architecture por funcionalidade, contratos no `domain`, adaptadores falsos nos testes. Texto a 200%, leitor de tela, contraste, tema claro/escuro, português e inglês.
5. **Falha esperada é estado visível.** Carregando, vazio, erro, tentar de novo e offline onde fizer sentido. Nenhuma falha apaga dado já salvo sem confirmação.

---

## Sprint 1 — Favoritos e roteiro marcado

### T13 — Favoritar lugares e abrir favoritos pela pesquisa

**Depende:** nada.

**Regras:** favorito é local, sem login e sem servidor. Guarda uma cópia mínima do lugar para listar e abrir detalhes offline: fonte, id, nome, categoria, endereço, coordenadas, foto e marca adulto. O identificador é `(fonte, id)`, não só `id`. A lista abre por um atalho “Favoritos” ao tocar na barra de pesquisa; é ordenada por distância quando há localização, senão por nome.

**Aceite:**

- Coração no painel alterna favorito, persiste após reiniciar, não duplica e desfaz a mudança com mensagem se a gravação falhar.
- O atalho mostra a contagem; a lista abre o painel, remove favorito e tem estado vazio explicativo.
- Favorito de outra cidade continua acessível offline; “Ver no mapa” leva até ele.
- Lugar adulto oculto não aparece nem entra na contagem; volta quando a opção é religada.
- Testes de reabertura do armazenamento, ViewModel e widget com acessibilidade e texto a 200%.

### T14 — Agendar roteiro para outro dia, com calendário interno

**Depende:** T13 para o fluxo completo.

**Regras:** roteiro gerado pode ser agendado de hoje até 90 dias à frente, com data e hora de início escolhidas. O roteiro é **recalculado para o dia da semana e a hora escolhidos**; não basta copiar as paradas de hoje. Mostra o ponto de partida usado e não usa “minha localização atual” como se fosse garantida no futuro. Planos salvos ficam no aparelho com cópia das paradas e a data em que foram calculados. Não se agenda no passado. Dois roteiros não podem se sobrepor no horário. O calendário interno mostra marcações por dia e lista, com abrir, reagendar e apagar.

**Aceite:**

- Data fora do intervalo, horário inválido ou choque de horário são recusados com mensagem.
- Lugar fechado no novo dia é substituído no replanejamento; sem roteiro possível, mostra o motivo e não salva nada.
- Mês com marcação abre a lista do dia; reagendar refaz a verificação; apagar pede confirmação; tudo persiste após reiniciar.
- Roteiro salvo não muda sozinho quando os dados do lugar mudam: mostra a data do cálculo e permite replanejar.
- Testes com relógio falso cobrindo virada de dia, horário que passa da meia-noite, ano bissexto e lugar adulto ocultado.

### T15 — Enviar roteiro para o calendário do aparelho

**Depende:** T14.

**Regras:** ação explícita em roteiro salvo e ainda futuro. Envia **um evento por parada**, com início, fim, nome do lugar e endereço; a descrição leva o nome do roteiro. O app abre a interface do calendário do sistema e não lê a agenda, não pede permissão de leitura e não sincroniza alterações. Se o roteiro for editado depois, os eventos antigos não são atualizados. Reexportar pode duplicar, então há aviso. Como o app não sabe se a pessoa confirmou, a mensagem é “Enviado ao calendário”, nunca “Adicionado”.

**Aceite:**

- Cancelar na tela do sistema não altera nada; concluir gera os eventos com horários e locais corretos.
- Nenhuma permissão de leitura de calendário é pedida; não há sincronização em segundo plano.
- Roteiro com lugar adulto oculto não exporta nem revela o nome.
- Avisos de reexportação e de roteiro alterado aparecem antes de continuar.
- Envio testado com adaptador falso; interface nativa validada no Android e no iOS antes de encerrar a tarefa.

---

## Sprint 2 — Roteiro com a sua cara

### T16 — Perguntar se o roteiro deve usar favoritos

**Depende:** T13 e T14.

**Regras:** antes de montar um roteiro novo, se existir pelo menos um favorito compatível com destino, raio, categoria, horário escolhido e filtro +18, o app pergunta “Quer usar seus favoritos neste roteiro?” com duas ações claras. Não há opção marcada por padrão. Fechar a pergunta cancela a geração. A resposta vale só para aquele roteiro; não vira preferência. Pedido explícito na mensagem (“use meus favoritos” ou “sem favoritos”) dispensa a pergunta. Reagendar um roteiro existente preserva a resposta original; criar outro pergunta de novo.

- **Usar favoritos:** favoritos compatíveis ganham prioridade e, se houver paradas, pelo menos uma é favorita. Se nenhum couber, o app diz o motivo e oferece gerar sem favoritos; não troca silenciosamente.
- **Não usar:** favoritos ficam fora das paradas desse roteiro.
- O modo surpresa nunca pergunta e nunca usa favoritos.

**Aceite:**

- Sem favorito compatível, nenhuma pergunta aparece.
- “Usar” garante ao menos um favorito quando existe plano possível; “não usar” não produz parada favorita.
- Favorito adulto oculto não conta, não é oferecido e não é escolhido.
- O assistente só escolhe favoritos entre os ids enviados pelo servidor; regra local e caminho com IA têm o mesmo resultado.
- Testes cobrem cancelar, resposta explícita, compatibilidade por horário e replanejamento.

### T17 — “Me surpreenda”

**Depende:** T14; não depende de T16.

**Regras:** botão visível e comando no chat. Monta um roteiro fora do costume usando só lugares reais: exclui favoritos, lugares guardados em viagens, categorias que a pessoa mais escolheu — as que atingiram o limite de costume já usado pela memória — e sugestões anteriores da sessão. Sem histórico suficiente, exclui favoritos e lugares salvos e não finge personalização. Não usa favoritos nem pergunta sobre eles.

Padrão: 2 paradas, até 3 horas e 3 km. Se não houver opção, pode ampliar uma vez até 5 km, mostrando a distância usada. Se ainda assim não houver, mostra “Não encontrei nada diferente por perto” e oferece mudar horário/distância; não volta para categoria costumeira. “Outra surpresa” exclui a anterior da sessão. Só salvar/agendar conta como escolha na memória; apenas visualizar não altera nada. O motivo da surpresa é factual: “você costuma escolher bares; este é um ponto turístico”.

**Aceite:**

- Sem histórico, nenhum favorito ou lugar de viagem é escolhido.
- Com histórico, o roteiro evita as categorias costumeiras e explica isso sem inventar traços de personalidade.
- Com +18 proibido, nenhum lugar adulto entra; permitido, pode entrar com marcação, sem ser obrigatório.
- Sem opção após a ampliação, nenhum lugar conhecido ou favorito é usado como consolo.
- “Outra surpresa” muda o lugar quando existe alternativa; salvar reutiliza o agendamento de T14.
- Testes com memória fixa, relógio falso e semente fixa; caminho sem IA continua funcionando.

---

## Sprint 3 — Voz

### T18 — Busca por voz no mapa

**Depende:** nada.

**Regras:** microfone na barra de pesquisa. Antes do diálogo do sistema, explica que o microfone só é usado enquanto a pessoa fala, que o Kairos não guarda o áudio e que o reconhecimento usa o serviço de voz do aparelho, que pode enviar áudio ao provedor do sistema. “Parar” aceita o texto reconhecido e faz a busca normal; “Cancelar” restaura a pesquisa anterior. Ao iniciar, a gravação é única; para ao sair da tela, bloquear o aparelho ou mandar o app para segundo plano. Idioma acompanha o app.

**Aceite:**

- Texto final substitui a consulta e filtra bolhas e lista como a busca digitada.
- Cancelar não altera a pesquisa; permissão negada mantém o teclado e não repete o pedido a cada toque; permissão negada para sempre oferece caminho para ajustes.
- Microfone indisponível, sem fala, sem rede ou erro mostram mensagem e preservam a digitação.
- Nenhum áudio é gravado, registrado em log ou enviado ao servidor do Kairos.
- Testes com adaptador de voz falso cobrem permissões, cancelamento, ciclo de vida, idioma e falhas.

### T19 — Ditar mensagem para o assistente

**Depende:** T18 pelo serviço de voz.

**Regras:** mesmo microfone dentro do campo de mensagem. O texto reconhecido entra no campo editável e **não é enviado sozinho**; a pessoa revisa e toca em enviar. Cancelar restaura o rascunho anterior; erro mantém o que já estava escrito. Permissões, transparência, limite de uma captura por vez e parada ao sair da tela são iguais aos de T18. O envio continua pelo caminho atual do chat, incluindo as restrições de ids e o modo básico sem IA.

**Aceite:**

- Ditado preenche o campo, pode ser corrigido e só sai ao tocar em enviar.
- Cancelar preserva o rascunho; falha de envio não perde o texto e permite tentar de novo.
- Sem permissão ou sem serviço de voz, o chat por texto continua normal.
- Mensagem ditada obedece às mesmas regras do chat digitado, inclusive não citar lugar fora da lista.
- Testes de ViewModel e widget com adaptador falso e leitor de tela.

---

## Sprint 4 — Comentários públicos

### T20 — Servidor de comentários, identidade e moderação

**Depende:** banco relacional persistente configurado por `DATABASE_URL`. Sem banco, a API responde indisponível e o app não finge ter comentários.

**Regras:** comentário público ligado ao lugar `(fonte, id)`, sem estrelas, curtidas, respostas ou fotos. Texto puro de 1 a 500 caracteres; HTML e URLs são recusados. Apelido de 2 a 30 caracteres. Uma pessoa mantém um comentário ativo por lugar, podendo editar ou apagar o próprio. Envio repetido por falha de rede usa chave de idempotência e não duplica.

**Sem login nesta entrega:** a primeira publicação cria uma identidade opaca de aparelho, com segredo guardado no armazenamento seguro do celular. O servidor guarda só o hash, nunca o segredo. O domínio conhece um contrato de autor, não “token de instalação”; no futuro o login troca esse adaptador e associa comentários à conta sem reescrever regras nem tela. Não há e-mail, senha, recuperação de conta nem promessa de manter autoria após reinstalar.

Moderação: qualquer pessoa denuncia com motivo; uma denúncia por autor e comentário; três autores distintos ocultam o comentário. Endpoint administrativo protegido por segredo permite ocultar, restaurar ou apagar, sem painel visual nesta fase. Limites por autor e IP devolvem 429. Não guardar coordenadas, IP ou texto de comentário em log.

**Aceite:**

- Ler, publicar, editar, apagar, denunciar e listar com paginação funcionam; só o autor edita ou apaga.
- Validação, idempotência, limite de denúncias, ocultação, restauração administrativa e 429 estão cobertos por teste.
- Reiniciar o servidor preserva comentários e denúncias; indisponibilidade do banco vira erro tratado, não comentário perdido.
- Teste com adaptador de identidade trocado por uma identidade de login comprova que o domínio não muda.
- Em demonstração, nada é enviado ao servidor nem misturado com comentários reais.

### T21 — Comentários no painel do lugar

**Depende:** T20.

**Regras:** seção “Comentários” em todos os lugares, com contagem. Leitura não exige apelido; escrever explica que o texto será público e pede apelido e aceite das regras uma vez. Seus comentários têm editar e apagar; os alheios, denunciar. Erro de envio mantém o rascunho e a nova tentativa não duplica. Lista carrega por partes e guarda a última leitura para consulta offline com hora da atualização; publicar exige conexão. Lugar adulto oculto não abre a seção. Em demonstração, comentários ficam só no aparelho e levam o selo.

**Aceite:**

- Estados vazio, carregando, erro, offline, fim da lista e tentar de novo existem e são testados.
- Criar, editar, apagar e denunciar refletem a lista sem recarregar a tela inteira; cancelar edição não salva.
- Falha ao publicar preserva o texto; repetir não cria comentário duplicado.
- Contagem e lista não incluem ocultos; lugar adulto bloqueado não consulta nem mostra comentários.
- Textos longos, 200%, leitor de tela, tema escuro e troca de idioma testados.

---

## Sprint 5 — Widget e fechamento

### T22 — Widget de tela inicial no Android

**Depende:** T13, T14 e T17.

**Regras:** widget somente na tela inicial. Com roteiro futuro ou em andamento, mostra nome do roteiro, data/hora absolutas e primeira parada; tocar abre o roteiro. Sem roteiro válido, mostra atalhos “Mapa” e “Favoritos”, sem sugestão inventada. Roteiro com lugar adulto oculto é pulado. O widget lê uma cópia local dos dados: não acessa rede, localização, comentários nem servidor. Em demonstração, leva o selo. Atualiza quando o app muda dados, ao voltar ao app e pela atualização periódica do sistema; usa data absoluta, sem depender de “hoje” para continuar correto se a atualização atrasar.

**Aceite:**

- Estados com roteiro, sem roteiro, demonstração e roteiro inválido renderizam corretamente.
- Tocar no roteiro e nos atalhos abre a tela certa; excluir ou alterar roteiro atualiza o widget.
- Ligar a proibição de +18 remove nomes e títulos de roteiros com lugar adulto.
- Nenhuma chamada de rede, localização ou permissão nova em segundo plano.
- Testes do contrato do snapshot, do mapeamento de estado e validação no emulador Android com tema claro/escuro e acessibilidade.

### T23 — Widget de tela inicial no iOS

**Depende:** T22 pelo contrato de dados e deep links.

**Regras:** mesma apresentação e mesmas regras de privacidade, em extensão WidgetKit com dados compartilhados por App Group. O app grava o snapshot e pede atualização das linhas do tempo; o sistema decide quando atualizar. Sem dados compartilhados, mostra o estado vazio, nunca conteúdo falso. Somente tela inicial, não tela bloqueada.

**Aceite:**

- Build em macOS/Xcode, extensão assinada, App Group e deep links funcionando em simulador ou aparelho.
- Estados, +18, demonstração, tema escuro e atualização após mudança no app validados no iOS.
- Sem Mac/Xcode disponível, a tarefa permanece aberta; não se declara concluída só com o código escrito.

### T24 — Regressão, documentação e fechamento

**Depende:** todas as anteriores.

**Regras:** percorrer os fluxos completos: favoritar → achar pela pesquisa → usar no roteiro → agendar → exportar → aparecer no widget; surpresa com +18 proibido; busca por voz e ditado; comentar, editar, denunciar. Atualizar `docs/API.md`, `docs/DECISOES.md`, `docs/CONFERENCIA.md` e README. Mudanças que contrariam `docs/SPEC.md` precisam de atualização da spec pelo responsável, pois o agente não pode editá-la.

**Aceite:** matriz de cada regra de negócio ligada ao teste que a comprova; `./scripts/verify.sh full` verde; fluxo de ponta a ponta no Android e validação iOS onde houver ambiente; nenhum teste pulado, nenhum item sem dono.

---

## Quando uma tarefa termina

Uma tarefa **só está pronta depois de mesclada na branch principal**, não quando os testes passam localmente. Para cada uma:

1. Branch `feat/Txx-slug` criada a partir da principal atualizada, uma tarefa por sessão.
2. Testes que provam os critérios escritos primeiro; depois implementação e refatoração.
3. Commits pequenos em Conventional Commits, assunto em português.
4. `./scripts/verify.sh quick` verde; `full` nas tarefas de integração e no fechamento. `qa-runtime` e `commit-validator` executados, apontamentos corrigidos.
5. Revisão aprovada, `git status` limpo, sem segredo nem arquivo proibido alterado.
6. O executor faz push, abre o PR, espera CI verde e faz o merge. O agente não faz push nem merge por conta própria.
7. Só então a tarefa é marcada como pronta e a dependente começa. Correção de revisão volta para a mesma branch e para o mesmo PR.

## Pontos de atenção

- **Comentários públicos mudam a natureza do produto:** exigem banco persistente, moderação e política de conteúdo. Sem `DATABASE_URL`, a função fica desligada e informa isso; não pode cair para memória ou para comentário privado escondido.
- **iOS:** widget e calendário nativo exigem Mac com Xcode. Isso precisa estar disponível no sprint 5 e na validação de T15; caso contrário, essas tarefas ficam bloqueadas, não “quase prontas”.
- **Ordem sugerida:** T13–T15 primeiro porque alimentam favoritos no roteiro, surpresa e widget. Voz e comentários são independentes e podem andar em paralelo se houver mais de uma pessoa, desde que cada tarefa continue em branch e PR próprios.
