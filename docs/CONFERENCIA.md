# Conferência

Cada item de [SPEC.md](SPEC.md) e o teste que o comprova. Os caminhos são de `apps/mobile/test/`, ou de `server/test/`
quando começam com `servidor:`. O percurso principal roda no emulador (`integration_test/percurso_test.dart`) e nos
testes comuns (`app/percurso_test.dart`), junto com um segundo, só com as funções do Plano v2: favorito, pesquisa, roteiro,
agendamento, calendário, widget, surpresa com +18 proibido, ditado, busca por voz e comentários.

| # | Item | Teste |
|---|---|---|
| 1 | Mapa em tela cheia, pessoa no centro | `mapa/presentation/tela_mapa_test.dart`: "mapa em tela cheia, pessoa no centro e crédito visível" |
| 2 | Bolhas com foto e película | `mapa/presentation/bolhas_test.dart`: "demonstração mostra os lugares com foto e selo", "película e ícone; sem foto, cor e ícone grande" (ressalva abaixo) |
| 3 | Cinco categorias | `mapa/domain/consulta_lugares_test.dart`; `app/tema_test.dart`: "as cores de categoria valem nos dois temas"; `servidor: fontes_externas_test.dart`: "lê a resposta gravada" |
| 4 | Tamanho pela distância, direção real, sem sobrepor, grupo "+N" | `mapa/domain/layout_bolhas_test.dart`: "mais perto é maior, entre 56 e 112", "200 conjuntos: sem sobreposição, na direção certa, determinístico", "o que não cabe vira um grupo com todos os excedentes" |
| 5 | Flutuam; param com "reduzir movimento" | `mapa/presentation/bolhas_test.dart`: "as bolhas balançam até 4 dp, sem reconstruir o mapa", `com "reduzir movimento" do $sistema, ficam paradas` |
| 6 | Painel do lugar e "Como chegar" | `mapa/presentation/painel_test.dart`: "tocar na bolha abre o painel com todos os campos"; `mapa/data/app_de_mapas_aparelho_test.dart` |
| 7 | Atualiza sem recarregar | `mapa/application/tempo_real_test.dart`: "aplica as mudanças sem voltar a carregar"; `mapa/presentation/tempo_real_test.dart`: "em demonstração, o relógio abre e fecha os lugares", "o mapa segue quem anda, menos se a pessoa o arrastou"; `servidor: pontos_ao_vivo_test.dart` |
| 8 | "O que fazer agora" só com fatos | `mapa/domain/agenda_test.dart`: "sem hora de término, só vale até começar"; `mapa/presentation/painel_test.dart`: "sem dados, diz o que não foi informado"; `servidor: horario_osm_test.dart` |
| 9 | Hora da atualização; sem conexão, mantém e avisa | `mapa/presentation/tempo_real_test.dart`: "sem conexão: mantém as bolhas, avisa e mostra a hora" (ressalva abaixo) |
| 10 | Pesquisa por nome, categoria ou intenção | `mapa/domain/consulta_lugares_test.dart`; `mapa/presentation/pesquisa_test.dart`: "filtra as bolhas e mostra a lista; limpar restaura tudo" |
| 11 | Explorar outra cidade | `mapa/presentation/explorar_test.dart`: "explorar: escolher a cidade leva o mapa e as bolhas para lá" (ressalva abaixo) |
| 12 | Viagens guardadas no aparelho | `viagens/presentation/viagens_test.dart`: "guarda um lugar pelo painel, e a viagem leva de volta a ele"; `viagens/data/viagens_no_aparelho_test.dart`: "ao reabrir o app, as viagens e os lugares continuam lá" |
| 13 | Voltar para "onde estou" | `mapa/presentation/explorar_test.dart`: "explorar: escolher a cidade leva o mapa e as bolhas para lá" |
| 14 | Botão e conversa com o assistente | `assistente/presentation/assistente_test.dart`: "na demonstração, sugere pelas regras e abre o lugar", "digitando, erro e tentar de novo" |
| 15 | Só cita lugares da lista, com atalho | `servidor: assistente_test.dart`: "descarta sugestão desconhecida, repetida ou fora do pedido"; `assistente/data/assistente_servidor_test.dart`: "sugestão de lugar que não está no mapa é descartada" |
| 16 | Chave só no servidor; sem ela, modo básico | `servidor: roteiro_ligado_test.dart`: "só GROQ_API_KEY liga a IA"; `assistente/domain/regras_locais_test.dart`: "identifica-se como básica, mesmo sem lugares" |
| 17 | Explica antes de pedir a localização; sem ela, funciona | `mapa/presentation/tela_mapa_test.dart`: "explica e só depois pede a permissão", "permissão negada: escolhe a cidade e o mapa vai para lá" |
| 18 | Só com o app em uso; coordenada fora do log e não guardada | `plataforma_test.dart`: "Android pede localização só com o app em uso"; `servidor: api_test.dart`: "coordenadas não aparecem no log, nem quando há erro"; `servidor: juntar_e_guardar_test.dart`: "a posição exata não sai do servidor, e a área toda é coberta" |
| | `DEMO=true` com selo | `app/app_test.dart`: "mostra o selo só na demonstração"; `core/configuracao_test.dart`: "sem --dart-define usa demonstração e o mapa padrão" |
| | `DEMO=false`, fontes ligadas pela chave | `servidor: fontes_ligadas_test.dart`: "com a chave, liga também os eventos" |
| | Estados do design nos dois temas | `app/estados_test.dart` |
| | Ícone e nome próprios | `plataforma_test.dart`: "nome próprio nos dois sistemas", "ícone próprio: azul do app, e no iOS sem transparência" |

## Plano v2

| Tarefa | Critério | Teste |
|---|---|---|
| T13 | O coração alterna, persiste, não duplica e desfaz se não gravar | `favoritos/presentation/favoritos_test.dart`: "coração marca, continua ao reabrir o app, e desmarca", "se não gravar, o coração volta e o motivo aparece"; `favoritos/application/meus_favoritos_test.dart`: "adiciona sem duplicar, tira, e grava as duas coisas"; `favoritos/data/favoritos_no_aparelho_test.dart`: "ao reabrir o app, os favoritos continuam lá, inteiros" |
| T13 | Atalho com contagem; a lista abre o painel, remove e explica o vazio | `favoritos/presentation/favoritos_test.dart`: "a pesquisa leva à lista, que abre o painel e remove" |
| T13 | Por distância ou, sem localização, por nome | `favoritos/domain/favorito_test.dart`: "por distância com localização; sem ela, por nome sem acento"; `favoritos/presentation/favoritos_test.dart`: "sem localização, a lista abre, por nome e sem distância" |
| T13 | Favorito de outra cidade abre sem conexão, e o mapa vai até ele | `favoritos/presentation/favoritos_test.dart`: "sem conexão, o de outra cidade abre, e o mapa vai até ele" |
| T13 | Adulto escondido não aparece nem conta, e volta ao religar | `favoritos/presentation/favoritos_test.dart`: "adulto escondido não aparece nem conta; volta ao religar", "o nome do adulto não fica no mapa depois de escondido" |
| T13 | Leitor de tela, contraste nos dois temas e texto a 200% | `favoritos/presentation/favoritos_test.dart`: "o leitor de tela sabe de qual lugar é cada botão", "dá para ler no tema …", "… a 200%, com teclado: acha, abre e lê tudo" |
| T14 | Data fora do intervalo, horário inválido ou choque são recusados com mensagem | `roteiros/domain/roteiro_agendado_test.dart`: "de hoje até 90 dias à frente", "horário que não existe é recusado"; `roteiros/application/meus_roteiros_test.dart`: "dois não se sobrepõem, mas um pode começar quando outro acaba"; `roteiros/presentation/roteiros_test.dart`: "hora que já passou é recusada, com o motivo" |
| T14 | Lugar fechado no novo dia é trocado; sem roteiro possível, diz o motivo e não salva | `roteiros/domain/calcular_test.dart`: "fechado no novo dia dá lugar a outro do mesmo tipo", "se a primeira sai, as outras começam na hora, sem atraso"; `roteiros/presentation/roteiros_test.dart`: "roteiro da IA também se agenda; fechado no dia é trocado", "sem nada aberto no dia, diz o motivo e não guarda" |
| T14 | O dia marcado abre a lista; reagendar confere de novo; apagar confirma; tudo persiste | `roteiros/presentation/roteiros_test.dart`: "o dia marcado abre a lista dele; outro mês também", "apagar pede confirmação, e falha ao gravar aparece", "da conversa ao calendário, e continua ao reabrir o app"; `roteiros/application/meus_roteiros_test.dart`: "reagendar confere de novo, em volta da primeira parada"; `roteiros/data/roteiros_no_aparelho_test.dart`: "ao reabrir o app, os roteiros continuam lá, inteiros" |
| T14 | Não muda sozinho; mostra a data do cálculo e permite recalcular | `roteiros/application/meus_roteiros_test.dart`: "o roteiro não muda sozinho quando o lugar muda"; `roteiros/presentation/roteiros_test.dart`: "recalcular atualiza a data; sem conexão, fica como estava" |
| T14 | Virada de dia, meia-noite, ano bissexto e adulto escondido | `roteiros/domain/calcular_test.dart`: "passa da meia-noite e vira o ano", "o adulto escondido sai, e outro escondido não entra"; `roteiros/domain/roteiro_agendado_test.dart`: "29 de fevereiro só em ano bissexto", "hoje é o dia do lugar, mesmo que no aparelho já seja amanhã"; `roteiros/presentation/roteiros_test.dart`: "lugar adulto escondido: nem nome nem tipo aparecem" |
| T15 | Cancelar não altera nada; concluir gera eventos com horário e local certos | `roteiros/presentation/enviar_test.dart`: "cada parada vira um evento, e a tela diz "Enviado"", "cancelar ou falhar não altera nada"; `roteiros/data/calendario_do_sistema_test.dart`: "leva horário, nome, endereço e o nome do roteiro" |
| T15 | Nenhuma permissão de leitura da agenda | `plataforma_test.dart`: "nenhum dos dois pede acesso à agenda"; `roteiros/data/calendario_do_sistema_test.dart`: "no iOS antigo, recusa em vez de pedir acesso à agenda" |
| T15 | Roteiro com lugar adulto escondido não é enviado | `roteiros/presentation/enviar_test.dart`: "com lugar escondido, não dá para enviar" |
| T15 | Avisos de repetição e de roteiro alterado | `roteiros/presentation/enviar_test.dart`: "enviar de novo avisa que pode duplicar", "recalcular depois do envio avisa dos eventos antigos" |
| T16 | Sem favorito compatível, nenhuma pergunta aparece | `assistente/application/favoritos_na_conversa_test.dart`: "sem favorito que caiba, não pergunta"; `server/test/favoritos_no_plano_test.dart`: "pergunta só quando um favorito cabe, antes de escolher" |
| T16 | "Usar" garante ao menos um; "não usar" não traz nenhum | `assistente/domain/favoritos_no_roteiro_test.dart`: "usar: garante o único favorito que fecha cedo", "não usar: o favorito fica de fora, mesmo sendo o único"; `server/test/favoritos_no_plano_test.dart`: "usar: o favorito vem primeiro, e o modelo só vê favoritos", "não usar: nenhum favorito entra, nem perto da anterior" |
| T16 | Favorito adulto oculto não conta, não é oferecido nem escolhido | `assistente/presentation/favoritos_test.dart`: "favorito adulto escondido não é contado nem oferecido"; `server/test/favoritos_no_plano_test.dart`: "fechado, adulto escondido ou fora do pedido não conta" |
| T16 | Com e sem IA, o mesmo resultado | `assistente/application/favoritos_na_conversa_test.dart`: grupos "pelas regras do app" e "com inteligência artificial" |
| T16 | Cancelar, resposta explícita, horário e replanejamento | `assistente/application/favoritos_na_conversa_test.dart`: "cancelar não monta nem conta como escolha", "o pedido explícito dispensa a pergunta"; `roteiros/application/meus_roteiros_test.dart`: "reagendar mantém a resposta sobre os favoritos"; `assistente/presentation/favoritos_test.dart`: "no dia em que o favorito fecha, pergunta antes de trocar" |
| T17 | Sem histórico, nenhum favorito ou lugar de viagem | `assistente/application/surpresa_na_conversa_test.dart`: "sem histórico, deixa de fora favoritos e lugares de viagens"; `assistente/presentation/surpresa_test.dart`: "o botão monta a surpresa sem favorito nem lugar de viagem" |
| T17 | Com histórico, evita o costume e explica com fatos | `assistente/application/surpresa_na_conversa_test.dart`: "com histórico, evita o costume; abaixo do limite, não"; `assistente/domain/surpresa_test.dart`: "o motivo é um fato, e sem costume nada se diz da pessoa" |
| T17 | Adulto proibido nunca entra; permitido, vem marcado | `assistente/presentation/surpresa_test.dart`: "adulto escondido nunca entra; liberado, vem marcado" (desligar depois também esconde o que já estava na conversa) |
| T17 | Nada após ampliar: nenhum conhecido como consolo | `assistente/application/surpresa_na_conversa_test.dart`: "sem nada perto, procura uma vez até 5 km e diz isso", "nada nem mais longe: não usa um conhecido como consolo" |
| T17 | "Outra surpresa" muda o lugar; só agendar conta na memória | `assistente/application/surpresa_na_conversa_test.dart`: ""outra surpresa" muda os lugares enquanto houver", "ver uma surpresa não muda a memória, nem pedir no chat"; `assistente/presentation/surpresa_test.dart`: "só agendar conta como escolha; ver e abrir, não" |
| T17 | Agendar não traz um conhecido de volta | `assistente/presentation/surpresa_test.dart`: "agendar não troca uma parada por um lugar conhecido"; `roteiros/application/meus_roteiros_test.dart`: "reagendar uma surpresa só troca por novidade" |
| T17 | Semente fixa e caminho sem IA | `assistente/domain/surpresa_test.dart`: "a mesma semente dá a mesma surpresa; outras variam"; `assistente/application/surpresa_na_conversa_test.dart`: "não passa pela inteligência artificial nem pelos favoritos" |
| T18 | A fala substitui a consulta e filtra como a digitada | `voz/presentation/busca_por_voz_test.dart`: "o que foi dito busca como se fosse digitado" |
| T18 | Cancelar não altera a pesquisa | `voz/presentation/busca_por_voz_test.dart`: "o fim que chega com a folha fechando não muda nada", "cancelar deixa a pesquisa como estava e para de gravar" |
| T18 | Permissão: explica antes, não repete o pedido, oferece os ajustes | `voz/application/ditado_test.dart`: "explica antes do pedido do sistema, e só então grava", "negada, não pede de novo a cada toque; liberada, volta"; `voz/presentation/busca_por_voz_test.dart`: "explica antes de pedir; negada, oferece os ajustes" |
| T18 | Indisponível, sem fala, sem rede ou erro: mensagem, e a digitação fica | `voz/application/ditado_test.dart`: "cada problema vira uma mensagem, e dá para tentar de novo"; `voz/presentation/busca_por_voz_test.dart`: "falha explica e preserva o que estava digitado" |
| T18 | Para ao fechar, sair do app ou bloquear; uma captura por vez | `voz/application/ditado_test.dart`: "sair do app para de gravar e descarta", "fechar ou sair durante o preparo não liga o microfone"; `voz/presentation/busca_por_voz_test.dart`: "bloquear o aparelho ou trocar de app fecha e para" |
| T18 | Nenhum áudio no app, no log ou no servidor | o contrato `voz/domain/servico_de_voz.dart` só entrega texto; `voz/data/voz_do_aparelho_test.dart`: "prepara sem registro no log e sem pedir Bluetooth" |
| T18 | Idioma acompanha o app | `voz/data/voz_do_aparelho_test.dart`: "a língua da fala acompanha o app"; `app/ingles_test.dart`: "a busca por voz também sai em inglês" |
| T19 | O ditado entra no campo, dá para corrigir e só sai ao enviar | `assistente/presentation/ditado_test.dart`: "o ditado entra no campo, dá para corrigir e só sai ao enviar"; `assistente/domain/rascunho_test.dart` |
| T19 | Cancelar e falhar mantêm o rascunho; envio que falha pode ser repetido | `assistente/presentation/ditado_test.dart`: "cancelar ou falhar mantém o rascunho", "se o envio falha, a mensagem ditada fica e pode ser repetida" |
| T19 | Sem permissão ou sem serviço, o chat por texto continua | `assistente/presentation/ditado_test.dart`: "sem permissão ou sem serviço, o chat por texto continua" |
| T19 | Mesmas regras do chat digitado | o ditado só preenche o campo, e o envio é o mesmo `Conversa.perguntar`; `assistente/presentation/ditado_test.dart`: "o ditado respeita o limite da mensagem" |
| T19 | Leitor de tela | `assistente/presentation/ditado_test.dart`: "o leitor de tela encontra o microfone e lê o ditado" |
| T20 | Ler, publicar, editar, apagar, denunciar e paginar; só o autor muda | `test/apoio/contrato_comentarios.dart` (servidor, na memória e no Postgres): "publica e lê, com acento, emoji, aspas e quebra de linha", "lista por partes, do mais novo ao mais antigo, sem repetir", "só quem escreveu edita ou apaga" |
| T20 | Validação do texto e do apelido | `test/comentar_test.dart` (servidor): grupo "o texto público" |
| T20 | Idempotência | `test/apoio/contrato_comentarios.dart`: "envio repetido não duplica, nem ao mesmo tempo"; `test/comentarios_api_test.dart`: "envio repetido devolve o mesmo; sem a chave, recusa" |
| T20 | Denúncias, ocultação e restauração | `test/apoio/contrato_comentarios.dart`: "três pessoas ocultam; a mesma três vezes, não", "a moderação oculta, restaura e apaga"; `test/comentarios_api_test.dart`: "três denúncias ocultam, e a moderação restaura" |
| T20 | 429 por autor e por IP | `test/comentarios_api_test.dart`: "limites por autor, por IP e de novas identidades" |
| T20 | Reiniciar preserva; banco fora do ar é erro tratado | `test_banco/comentarios_postgres_test.dart`: "reiniciar o servidor preserva tudo", "banco fora do ar vira falha tratada, sem vazar o endereço"; `test/comentarios_api_test.dart`: "sem banco ou com ele fora do ar, 503 em tudo" |
| T20 | Trocar a identidade por um login não muda as regras | `test/comentarios_api_test.dart`: "com outra identidade, as regras são as mesmas" |
| T20 | Nada na demonstração, nem no log | `test/comentarios_api_test.dart`: "a demonstração e a falta de banco desligam os comentários", "o log não traz texto, apelido, lugar, IP nem credencial" |
| T21 | Estados vazio, carregando, erro, offline, fim da lista e tentar de novo | `comentarios/presentation/comentarios_test.dart`: "carregando, vazio, e o convite para ser o primeiro", "erro sem nada guardado, e tentar de novo", "sem conexão mostra o que foi lido, e quando", "mostra por partes até o fim da lista" |
| T21 | Criar, editar, apagar e denunciar mudam só a lista; cancelar não salva | `comentarios/presentation/comentarios_test.dart`: "editar muda a lista; cancelar não salva", "apagar confirma antes; a falha aparece no comentário", "denunciar pergunta o motivo e agradece"; `comentarios/application/comentarios_do_lugar_test.dart`: "editar, apagar e denunciar mudam só a lista" |
| T21 | A falha preserva o texto, e repetir não duplica | `comentarios/presentation/comentarios_test.dart`: "a primeira vez pede apelido e regras; a falha mantém o texto"; `comentarios/application/comentarios_do_lugar_test.dart`: "o resultado de um envio perdido não duplica", "reaberto o painel, o envio que já chegou conta como feito" |
| T21 | Ocultos fora da contagem; adulto escondido não consulta | `comentarios/presentation/comentarios_test.dart`: "o meu, oculto, aparece só para mim e fora da contagem", "lugar adulto escondido não mostra nem consulta" |
| T21 | Texto longo, 200%, leitor de tela, tema escuro e idioma | `comentarios/presentation/comentarios_test.dart`: "texto longo a 200% cabe", "leitor de tela: título, comentário inteiro e quem denunciar", "trocar o idioma do sistema troca tudo, até o erro"; `app/ingles_test.dart` |
| T21 | Apagar e editar só dizem que deu certo se deu; a demonstração nunca vai ao servidor | `comentarios/data/comentarios_servidor_test.dart`: "sem a identidade de quem escreveu, não edita nem apaga"; `comentarios/application/comentarios_do_lugar_test.dart`: "sem direito de apagar, o comentário continua na tela"; `app/comentarios_ligados_test.dart` |
| T22 | Estados com roteiro, sem roteiro, demonstração e roteiro inválido | `android/app/src/test/…/ResumoTest.kt`: os 3 testes, com o mesmo `resumo.json` de `widget_inicial/domain/resumo_test.dart`: "escreve o formato que o Android lê"; visto no emulador |
| T22 | Tocar abre a tela certa; excluir ou alterar atualiza | `app/widget_inicial_test.dart`: "o widget abre o roteiro, e voltar leva ao mapa", "com o app aberto, fecha o que estiver na frente", "apagar o roteiro tira do widget", "reagendar muda a data no widget", "voltar ao app e trocar a língua atualizam o widget" |
| T22 | Proibir +18 tira o roteiro com lugar adulto | `app/widget_inicial_test.dart`: "proibir +18 tira do widget o roteiro com lugar adulto"; `widget_inicial/domain/resumo_test.dart`: "roteiro com lugar adulto escondido não deixa rastro" |
| T22 | Sem permissão nova; só na tela inicial; cores dos dois temas | `plataforma_test.dart`: "o widget não pede permissão, não aparece bloqueado e usa o tema" |
| T23 | **Em aberto:** o código do widget do iOS combina com o do Android | `widget_ios_test.dart` só compara textos: campos, grupo, cores, línguas. Não prova nenhum critério de aceite |
| T24 | Fluxos completos, de ponta a ponta | `app/percurso_test.dart` e, no emulador, `integration_test/percurso_test.dart`: "favorito, roteiro, calendário, widget, surpresa, voz e comentários" |

### Regras de negócio que não são critério de uma tarefa

| Regra | Teste |
|---|---|
| +18 proibido: mapa e pesquisa | `configuracoes/tela_configuracoes_test.dart`: "lugar adulto só aparece depois de confirmar a idade", "sem foto: some do mapa e do assistente, não da pesquisa" (o final procura o adulto) |
| +18 proibido: favoritos, continuam guardados | `favoritos/application/meus_favoritos_test.dart`: "o adulto escondido continua guardado e volta ao religar" |
| +18 proibido: roteiro salvo não revela nome nem tipo | `roteiros/domain/roteiro_agendado_test.dart`: "o título não revela o lugar escondido"; `roteiros/presentation/roteiros_test.dart`: "lugar adulto escondido: nem nome nem tipo aparecem" |
| +18 proibido: calendário, surpresa, comentários e widget | `roteiros/presentation/enviar_test.dart`: "com lugar escondido, não dá para enviar"; `assistente/presentation/surpresa_test.dart`: "adulto escondido nunca entra; liberado, vem marcado"; `app/comentarios_ligados_test.dart`: "o filtro de adultos do app vale para os comentários"; `widget_inicial/domain/resumo_test.dart`: "roteiro com lugar adulto escondido não deixa rastro" |
| +18 proibido: viagens escondem o lugar, sem tirá-lo | `viagens/presentation/viagem_adulto_test.dart`: "com +18 proibido, o lugar adulto some, mas continua guardado" |
| Demonstração e real nunca se misturam | `favoritos/domain/favorito_test.dart`: "a fonte faz parte da identidade, e o de demonstração não é o real"; `roteiros/application/meus_roteiros_test.dart`: "demonstração e real não se misturam nem se chocam"; `comentarios/data/comentarios_no_aparelho_test.dart`: "a demonstração guarda só no aparelho, e faz tudo" |
| Sem opção, a tela diz; nada é inventado | `roteiros/presentation/roteiros_test.dart`: "sem nada aberto no dia, diz o motivo e não guarda"; `assistente/presentation/roteiro_test.dart`: "sem nada que sirva, diz o que tentar" |
| Comentários não chegam ao assistente; voz e widget não falam com o servidor | `app/limites_test.dart`: "o assistente não conhece os comentários", "voz, widget, favoritos e roteiros não abrem conexão própria" |
| Nenhuma falha apaga o que estava guardado | `favoritos/application/meus_favoritos_test.dart` e `roteiros/application/meus_roteiros_test.dart`: "sem conseguir ler, não grava por cima; tentar de novo lê"; `comentarios/data/comentarios_servidor_test.dart`: "cofre que não abre ou não guarda não troca a identidade" |
| T14: mostra o ponto de partida e não promete a localização de hoje | `roteiros/presentation/roteiros_test.dart`: "de uma cidade, mostra o ponto de partida"; `roteiros/domain/calcular_test.dart`: "da cidade conta o caminho; de onde a pessoa estava, não" |
| T15: só roteiro que ainda vai começar | `roteiros/presentation/enviar_test.dart`: "só o que ainda vai começar" |
| T16: a resposta vale só para aquele roteiro; se nenhum couber, não troca calado | `assistente/application/favoritos_na_conversa_test.dart`: "pergunta antes; a resposta vale só para aquele roteiro", "quer usar e nenhum cabe: diz o motivo e oferece sem eles" |
| T17: duas paradas, até 3 horas e 3 km, ou 5 km dizendo | `assistente/domain/surpresa_test.dart`: "são duas paradas em até 3 horas, abertas durante a visita"; `assistente/application/surpresa_na_conversa_test.dart`: "sem nada perto, procura uma vez até 5 km e diz isso" |
| T17: sem nada, oferece mudar horário ou distância | `assistente/presentation/surpresa_test.dart`: "sem nada, oferece mudar e mostra até onde procurou" |
| T18: "Parar" aceita o texto e busca | `voz/application/ditado_test.dart`: "parar aceita o que foi dito, com o fim que ainda chega"; `voz/presentation/busca_por_voz_test.dart`: "o que foi dito busca como se fosse digitado" |
| T20: a moderação exige o segredo | `servidor: comentarios_api_test.dart`: "três denúncias ocultam, e a moderação restaura" |
| T20: texto de 1 a 500, apelido de 2 a 30, sem HTML nem endereço | `servidor: comentar_test.dart`: "recusa vazio, longo, HTML e endereços, também no apelido" |
| T20: um comentário por pessoa e lugar | `test/apoio/contrato_comentarios.dart`: "um por pessoa e lugar; apagado, dá para publicar outro" |
| T20: o servidor guarda só o hash do segredo | `servidor: comentarios_api_test.dart`: "o servidor guarda só o hash do segredo" |
| T21: apelido e regras pedidos uma vez | `comentarios/presentation/comentarios_test.dart`: "da segunda vez não pede de novo; tocar duas vezes envia uma" |
| T21: avisa que o texto será público; publicar exige conexão | `comentarios/presentation/comentarios_test.dart`: "a primeira vez pede apelido e regras; a falha mantém o texto" |
| T21: na demonstração, selo e só no aparelho | `comentarios/presentation/comentarios_test.dart`: "na demonstração leva o selo e diz que fica no aparelho" |
| T22: sem rede nem localização; atualização periódica pedida ao sistema | `plataforma_test.dart`: "o widget não pede permissão, não aparece bloqueado e usa o tema" (a atualização em si não foi vista) |
| T22: a última gravação é sempre a mais nova | `widget_inicial/application/manter_widget_test.dart`: "uma gravação espera a anterior, e a última é a mais nova" |
| T22: roteiro em andamento aparece, terminado sai | `widget_inicial/domain/resumo_test.dart`: "entra o que está em andamento, sai o que terminou" |
| Idioma e camadas | `app/ingles_test.dart`; `scripts/check_arch.py`, no `verify.sh` |

**Em aberto:** só a T23, o widget do iOS. Depende de alguém com Mac e Xcode, com a lista em
`apps/mobile/ios/WidgetKairos/LEIA-ME.md`.

Os testes de tela ficam em `features/`: `mapa/…` acima é `features/mapa/…`, e o mesmo vale para `viagens`,
`assistente`, `favoritos` e `roteiros`.

## Conta opcional

Critérios de [autentificacao.md](autentificacao.md). O que falta ver de verdade está no fim desta página.

| Tarefa | Item | Teste |
|---|---|---|
| T25 | Provedor atrás de um contrato; sem configuração, o app funciona | `conta/data/`, `conta/presentation/tela_conta_test.dart` |
| T26 | Criar e entrar, com erros claros e a 200% | `conta/presentation/entrar_test.dart` |
| T27 | Recuperar a senha e confirmar o e-mail, com espera entre envios | `conta/presentation/emails_test.dart` |
| T28 | Sessão lembrada, sair, trocar de conta, sessão vencida | `conta/presentation/sessao_test.dart` |
| T29 | Servidor confere o token; conta e aparelho comentam | `servidor: contas_test.dart`, `servidor: comentarios_com_conta_api_test.dart`; `comentarios/data/comentarios_com_conta_test.dart` |
| T30 | Levar os comentários do aparelho, uma vez só | `servidor: vincular_test.dart` |
| T31 | Excluir apaga tudo no servidor e depois o login | `servidor: excluir_conta_test.dart`; `conta/presentation/excluir_test.dart` |
| T32 | Conta pelo teclado; cotas viram aviso | `conta/presentation/entrar_test.dart`: "dá para criar a conta só pelo teclado", `muitasTentativas em $lingua: avisa e guarda o que foi escrito` |

## Lembretes dos roteiros

| Regra | Teste |
|---|---|
| Avisa um dia e duas horas antes, só o que ainda vai acontecer | `lembretes/domain/lembrete_test.dart`: "avisa um dia e duas horas antes, com a hora do lugar", "o aviso vencido só fica enquanto o aparelho pode atrasá-lo" |
| Abrir o app não perde um aviso atrasado, e uma falha é tentada de novo | `lembretes/data/notificador_do_sistema_test.dart`: "o vencido que o aparelho ainda não mostrou aparece agora"; `app/lembretes_test.dart`: "se não deu para marcar, tenta de novo ao voltar ao app" |
| O texto continua certo se o aparelho atrasar | `lembretes/domain/lembrete_test.dart`: "perto da meia-noite, diz o dia da semana: o aviso pode atrasar" |
| Lugar adulto escondido não avisa | `lembretes/domain/lembrete_test.dart`: "roteiro com lugar escondido não avisa; o de exemplo diz que é" |
| Apagar o roteiro ou desligar a opção tira os avisos | `app/lembretes_test.dart`: "ao abrir, marca os avisos; apagar o roteiro tira os dele", "nas configurações, desligar tira os avisos; ligar os marca" |
| A permissão só é pedida ao agendar ou ao ligar | `app/lembretes_test.dart`: "agendar pede a permissão; recusada, o roteiro fica e diz" |
| O toque abre o roteiro | `app/lembretes_test.dart`: "com o app aberto, o toque leva ao roteiro, e só a ele" |

Em 01/01/2027, no emulador Android e com o relógio adiantado, os dois avisos apareceram, o toque abriu o roteiro com o
app fechado, e os avisos continuaram marcados depois de reiniciar. No iOS, está escrito, mas não foi compilado.

## Feito com ressalva

- **Item 2.** Os lugares reais só têm foto quando o OpenStreetMap aponta uma no Wikimedia Commons ou o Wikidata
  tem o mesmo lugar. São quase sempre
  pontos turísticos e cinemas: no teste de 27/12/2026, 28 de 153 lugares em São Paulo e 14 de 130 no Rio. **Bares,
  restaurantes e baladas, e os locais do Ticketmaster, aparecem com a cor e o ícone da categoria.**
- **Item 9.** Se o OpenStreetMap sair do ar, o servidor usa a lista das últimas 24 horas. A hora na tela é a da última
  consulta ao servidor, não a da lista.
- **Item 11.** A busca de cidade usa uma lista de 57 cidades que vem no app, não qualquer cidade do mundo.

## Não comprovado

- **iOS:** nunca foi compilado nem aberto. O desenvolvimento foi em Linux, e o GitHub Actions ainda não rodou.
- **Assistente com IA e Ticketmaster:** nunca responderam de verdade, por falta de chave. Os testes usam respostas
  simuladas, escritas a partir da documentação.
- **Calendário (T15):** no emulador Android o Kairos abre o Google Calendar, mas sem conta Google ele pede login antes de
  mostrar o evento. Falta ver o evento preenchido num aparelho com conta, e tudo no iOS.
- **Voz (T18):** no emulador Android, a explicação, o pedido do sistema, a recusa, os ajustes, o início da gravação e a
  parada ao sair ou bloquear funcionaram com o serviço real, mas ninguém falou: o texto reconhecido de uma fala de verdade
  nunca foi visto. No iOS nada foi testado. O pacote usado escreve o texto reconhecido, nunca o áudio, no registro de
  depuração do iOS.
- **Comentários (T20):** em 01/01/2027, os testes de `test_banco` e o servidor compilado rodaram num Postgres 17 local, com
  reinício do servidor e queda do banco. Eles não fazem parte do `verify.sh` nem do GitHub Actions, que não têm banco. Falta
  ver num banco hospedado, com conexão cifrada.
- **Comentários no app (T21):** em 01/01/2027, no emulador Android e com o servidor e o Postgres locais, publicar, falhar ao
  editar sem servidor, ler sem conexão, reiniciar o app e apagar funcionaram. Não foram vistos no iOS, nem entre dois
  aparelhos, nem com o leitor de tela de verdade.
- **Widget do Android (T22):** em 01/01/2027, no emulador com Android 17, com roteiro, sem roteiro, claro, escuro, letra a
  200%, toques com o app aberto e fechado e exclusão funcionaram. Os testes em Kotlin não fazem parte do `verify.sh` nem do
  GitHub Actions. Não foram vistos a atualização periódica de 30 minutos, o TalkBack nem outras telas iniciais.
  Todas as conferências foram no tamanho 4x2; o menor tamanho não foi visto. O desenho e os toques só foram vistos no emulador,
  sem teste automatizado.
- **Widget do iOS (T23): tarefa em aberto.** O código está em `apps/mobile/ios/WidgetKairos/`, mas nunca foi compilado, não
  está no projeto do Xcode e não aparece para ninguém. Falta ligar, assinar e conferir num Mac, com a lista do `LEIA-ME.md`.
- **Percurso do Plano v2 (T24):** em 01/01/2027, o `./scripts/verify.sh full` passou, com os dois percursos no emulador
  Android. Neles, calendário, voz, servidor de comentários e tela inicial são falsos; o que foi visto com os de verdade está
  nos itens acima.
- **Contas (T25 a T32): com o projeto real do Firebase, só parte foi conferida.** O e-mail de confirmação chegou, mas no
  spam e com o nome do projeto; o acerto é no console, em [COMO_RODAR](COMO_RODAR.md). Os testes usam
  uma imitação do provedor e tokens assinados por uma chave de teste. Em 01/01/2027, no emulador Android e em
  demonstração, funcionaram criar conta pelo teclado, confirmar, errar a senha e excluir; as telas com senha saem pretas
  na captura. Com a biblioteca real do Firebase e uma chave inválida, entrar mostrou um aviso claro, com e sem internet.
  O servidor compilado, com Postgres local, baixou as chaves públicas do Google e recusou tokens forjados.
  Falta, num Android de verdade com projeto Spark: criar, confirmar pelo e-mail recebido, entrar, matar e reabrir,
  publicar, levar os comentários anônimos, ver em outro aparelho, sair, recuperar a senha e excluir. Falta tudo no iOS,
  onde as telas com senha não são protegidas contra captura.
- **Docker:** a imagem não foi construída, porque a máquina de desenvolvimento não tem Docker. Os comandos do
  `Dockerfile` foram executados fora dele, e o servidor compilou.
- **Uso por muita gente:** não houve teste de carga.
