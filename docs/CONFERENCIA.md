# Requirements check

Each item of [SPEC.md](SPEC.md) ([in English](english/SPEC.md)) and the test that proves it. Paths are from
`apps/mobile/test/`, or from `server/test/` when they start with `server:`. Test names are quoted in Portuguese, as they are
in the code. The main walkthrough runs on the emulator (`integration_test/percurso_test.dart`) and in the ordinary tests
(`app/percurso_test.dart`), along with a second one with only the Plan v2 features: favorite, search, itinerary,
scheduling, calendar, widget, surprise with 18+ banned, dictation, voice search and comments.

| # | Item | Test |
|---|---|---|
| 1 | Full-screen map, person at the centre | `mapa/presentation/tela_mapa_test.dart`: "mapa em tela cheia, pessoa no centro e crédito visível" |
| 2 | Bubbles with photo and film | `mapa/presentation/bolhas_test.dart`: "demonstração mostra os lugares com foto e selo", "película e ícone; sem foto, cor e ícone grande" (caveat below) |
| 3 | Five categories | `mapa/domain/consulta_lugares_test.dart`; `app/tema_test.dart`: "as cores de categoria valem nos dois temas"; `server: fontes_externas_test.dart`: "lê a resposta gravada" |
| 4 | Size by distance, real direction, no overlap, "+N" group | `mapa/domain/layout_bolhas_test.dart`: "mais perto é maior, entre 56 e 112", "200 conjuntos: sem sobreposição, na direção certa, determinístico", "o que não cabe vira um grupo com todos os excedentes" |
| 5 | They float; they stop with "reduce motion" | `mapa/presentation/bolhas_test.dart`: "as bolhas balançam até 4 dp, sem reconstruir o mapa", `com "reduzir movimento" do $sistema, ficam paradas` |
| 6 | Place panel and "Directions" | `mapa/presentation/painel_test.dart`: "tocar na bolha abre o painel com todos os campos"; `mapa/data/app_de_mapas_aparelho_test.dart` |
| 7 | Updates without reloading | `mapa/application/tempo_real_test.dart`: "aplica as mudanças sem voltar a carregar"; `mapa/presentation/tempo_real_test.dart`: "em demonstração, o relógio abre e fecha os lugares", "o mapa segue quem anda, menos se a pessoa o arrastou"; `server: pontos_ao_vivo_test.dart` |
| 8 | "What to do now" only with facts | `mapa/domain/agenda_test.dart`: "sem hora de término, só vale até começar"; `mapa/presentation/painel_test.dart`: "sem dados, diz o que não foi informado"; `server: horario_osm_test.dart` |
| 9 | Update time; offline, keeps the data and says so | `mapa/presentation/tempo_real_test.dart`: "sem conexão: mantém as bolhas, avisa e mostra a hora" (caveat below) |
| 10 | Search by name, category or intention | `mapa/domain/consulta_lugares_test.dart`; `mapa/presentation/pesquisa_test.dart`: "filtra as bolhas e mostra a lista; limpar restaura tudo" |
| 11 | Explore another city | `mapa/presentation/explorar_test.dart`: "explorar: escolher a cidade leva o mapa e as bolhas para lá" (caveat below) |
| 12 | Trips stored on the device | `viagens/presentation/viagens_test.dart`: "guarda um lugar pelo painel, e a viagem leva de volta a ele"; `viagens/data/viagens_no_aparelho_test.dart`: "ao reabrir o app, as viagens e os lugares continuam lá" |
| 13 | Back to "where I am" | `mapa/presentation/explorar_test.dart`: "explorar: escolher a cidade leva o mapa e as bolhas para lá" |
| 14 | Button and conversation with the assistant | `assistente/presentation/assistente_test.dart`: "na demonstração, sugere pelas regras e abre o lugar", "digitando, erro e tentar de novo" |
| 15 | Only mentions places from the list, with a shortcut | `server: assistente_test.dart`: "descarta sugestão desconhecida, repetida ou fora do pedido"; `assistente/data/assistente_servidor_test.dart`: "sugestão de lugar que não está no mapa é descartada" |
| 16 | Key only on the server; without it, basic mode | `server: roteiro_ligado_test.dart`: "só GROQ_API_KEY liga a IA"; `assistente/domain/regras_locais_test.dart`: "identifica-se como básica, mesmo sem lugares" |
| 17 | Explains before asking for location; works without it | `mapa/presentation/tela_mapa_test.dart`: "explica e só depois pede a permissão", "permissão negada: escolhe a cidade e o mapa vai para lá" |
| 18 | Only while the app is in use; coordinates out of the log and not stored | `plataforma_test.dart`: "Android pede localização só com o app em uso"; `server: api_test.dart`: "coordenadas não aparecem no log, nem quando há erro"; `server: juntar_e_guardar_test.dart`: "a posição exata não sai do servidor, e a área toda é coberta" |
| | `DEMO=true` with a badge | `app/app_test.dart`: "mostra o selo só na demonstração"; `core/configuracao_test.dart`: "sem --dart-define usa demonstração e o mapa padrão" |
| | `DEMO=false`, sources turned on by their key | `server: fontes_ligadas_test.dart`: "com a chave, liga também os eventos" |
| | Design states in both themes | `app/estados_test.dart` |
| | Own icon and name | `plataforma_test.dart`: "nome próprio nos dois sistemas", "ícone próprio: azul do app, e no iOS sem transparência" |

## Plan v2

| Task | Criterion | Test |
|---|---|---|
| T13 | The heart toggles, persists, doesn't duplicate and undoes itself if it can't save | `favoritos/presentation/favoritos_test.dart`: "coração marca, continua ao reabrir o app, e desmarca", "se não gravar, o coração volta e o motivo aparece"; `favoritos/application/meus_favoritos_test.dart`: "adiciona sem duplicar, tira, e grava as duas coisas"; `favoritos/data/favoritos_no_aparelho_test.dart`: "ao reabrir o app, os favoritos continuam lá, inteiros" |
| T13 | Shortcut with a count; the list opens the panel, removes and explains the empty state | `favoritos/presentation/favoritos_test.dart`: "a pesquisa leva à lista, que abre o painel e remove" |
| T13 | By distance or, without location, by name | `favoritos/domain/favorito_test.dart`: "por distância com localização; sem ela, por nome sem acento"; `favoritos/presentation/favoritos_test.dart`: "sem localização, a lista abre, por nome e sem distância" |
| T13 | A favorite from another city opens offline, and the map goes to it | `favoritos/presentation/favoritos_test.dart`: "sem conexão, o de outra cidade abre, e o mapa vai até ele" |
| T13 | A hidden adult place doesn't appear or count, and comes back when turned on again | `favoritos/presentation/favoritos_test.dart`: "adulto escondido não aparece nem conta; volta ao religar", "o nome do adulto não fica no mapa depois de escondido" |
| T13 | Screen reader, contrast in both themes and text at 200% | `favoritos/presentation/favoritos_test.dart`: "o leitor de tela sabe de qual lugar é cada botão", "dá para ler no tema …", "… a 200%, com teclado: acha, abre e lê tudo" |
| T14 | Date out of range, invalid time or clash are refused with a message | `roteiros/domain/roteiro_agendado_test.dart`: "de hoje até 90 dias à frente", "horário que não existe é recusado"; `roteiros/application/meus_roteiros_test.dart`: "dois não se sobrepõem, mas um pode começar quando outro acaba"; `roteiros/presentation/roteiros_test.dart`: "hora que já passou é recusada, com o motivo" |
| T14 | A place closed on the new day is swapped; with no possible itinerary, says why and doesn't save | `roteiros/domain/calcular_test.dart`: "fechado no novo dia dá lugar a outro do mesmo tipo", "se a primeira sai, as outras começam na hora, sem atraso"; `roteiros/presentation/roteiros_test.dart`: "roteiro da IA também se agenda; fechado no dia é trocado", "sem nada aberto no dia, diz o motivo e não guarda" |
| T14 | The booked day opens the list; rescheduling checks again; deleting confirms; everything persists | `roteiros/presentation/roteiros_test.dart`: "o dia marcado abre a lista dele; outro mês também", "apagar pede confirmação, e falha ao gravar aparece", "da conversa ao calendário, e continua ao reabrir o app"; `roteiros/application/meus_roteiros_test.dart`: "reagendar confere de novo, em volta da primeira parada"; `roteiros/data/roteiros_no_aparelho_test.dart`: "ao reabrir o app, os roteiros continuam lá, inteiros" |
| T14 | Doesn't change by itself; shows the calculation date and allows recalculating | `roteiros/application/meus_roteiros_test.dart`: "o roteiro não muda sozinho quando o lugar muda"; `roteiros/presentation/roteiros_test.dart`: "recalcular atualiza a data; sem conexão, fica como estava" |
| T14 | Day change, midnight, leap year and hidden adult place | `roteiros/domain/calcular_test.dart`: "passa da meia-noite e vira o ano", "o adulto escondido sai, e outro escondido não entra"; `roteiros/domain/roteiro_agendado_test.dart`: "29 de fevereiro só em ano bissexto", "hoje é o dia do lugar, mesmo que no aparelho já seja amanhã"; `roteiros/presentation/roteiros_test.dart`: "lugar adulto escondido: nem nome nem tipo aparecem" |
| T15 | Cancelling changes nothing; finishing creates events with the right time and place | `roteiros/presentation/enviar_test.dart`: "cada parada vira um evento, e a tela diz "Enviado"", "cancelar ou falhar não altera nada"; `roteiros/data/calendario_do_sistema_test.dart`: "leva horário, nome, endereço e o nome do roteiro" |
| T15 | No calendar read permission | `plataforma_test.dart`: "nenhum dos dois pede acesso à agenda"; `roteiros/data/calendario_do_sistema_test.dart`: "no iOS antigo, recusa em vez de pedir acesso à agenda" |
| T15 | An itinerary with a hidden adult place isn't sent | `roteiros/presentation/enviar_test.dart`: "com lugar escondido, não dá para enviar" |
| T15 | Warnings about repeating and about a changed itinerary | `roteiros/presentation/enviar_test.dart`: "enviar de novo avisa que pode duplicar", "recalcular depois do envio avisa dos eventos antigos" |
| T16 | With no compatible favorite, no question appears | `assistente/application/favoritos_na_conversa_test.dart`: "sem favorito que caiba, não pergunta"; `server/test/favoritos_no_plano_test.dart`: "pergunta só quando um favorito cabe, antes de escolher" |
| T16 | "Use" guarantees at least one; "don't use" brings none | `assistente/domain/favoritos_no_roteiro_test.dart`: "usar: garante o único favorito que fecha cedo", "não usar: o favorito fica de fora, mesmo sendo o único"; `server/test/favoritos_no_plano_test.dart`: "usar: o favorito vem primeiro, e o modelo só vê favoritos", "não usar: nenhum favorito entra, nem perto da anterior" |
| T16 | A hidden adult favorite doesn't count, isn't offered or chosen | `assistente/presentation/favoritos_test.dart`: "favorito adulto escondido não é contado nem oferecido"; `server/test/favoritos_no_plano_test.dart`: "fechado, adulto escondido ou fora do pedido não conta" |
| T16 | With and without AI, the same result | `assistente/application/favoritos_na_conversa_test.dart`: groups "pelas regras do app" and "com inteligência artificial" |
| T16 | Cancelling, explicit answer, time and replanning | `assistente/application/favoritos_na_conversa_test.dart`: "cancelar não monta nem conta como escolha", "o pedido explícito dispensa a pergunta"; `roteiros/application/meus_roteiros_test.dart`: "reagendar mantém a resposta sobre os favoritos"; `assistente/presentation/favoritos_test.dart`: "no dia em que o favorito fecha, pergunta antes de trocar" |
| T17 | With no history, no favorite or trip place | `assistente/application/surpresa_na_conversa_test.dart`: "sem histórico, deixa de fora favoritos e lugares de viagens"; `assistente/presentation/surpresa_test.dart`: "o botão monta a surpresa sem favorito nem lugar de viagem" |
| T17 | With history, avoids the usual and explains with facts | `assistente/application/surpresa_na_conversa_test.dart`: "com histórico, evita o costume; abaixo do limite, não"; `assistente/domain/surpresa_test.dart`: "o motivo é um fato, e sem costume nada se diz da pessoa" |
| T17 | A banned adult place never comes in; when allowed, it comes marked | `assistente/presentation/surpresa_test.dart`: "adulto escondido nunca entra; liberado, vem marcado" (turning it off later also hides what was already in the conversation) |
| T17 | Nothing after widening: no known place as a consolation | `assistente/application/surpresa_na_conversa_test.dart`: "sem nada perto, procura uma vez até 5 km e diz isso", "nada nem mais longe: não usa um conhecido como consolo" |
| T17 | "Another surprise" changes the place; only scheduling counts in the memory | `assistente/application/surpresa_na_conversa_test.dart`: ""outra surpresa" muda os lugares enquanto houver", "ver uma surpresa não muda a memória, nem pedir no chat"; `assistente/presentation/surpresa_test.dart`: "só agendar conta como escolha; ver e abrir, não" |
| T17 | Scheduling doesn't bring a known place back | `assistente/presentation/surpresa_test.dart`: "agendar não troca uma parada por um lugar conhecido"; `roteiros/application/meus_roteiros_test.dart`: "reagendar uma surpresa só troca por novidade" |
| T17 | Fixed seed and path without AI | `assistente/domain/surpresa_test.dart`: "a mesma semente dá a mesma surpresa; outras variam"; `assistente/application/surpresa_na_conversa_test.dart`: "não passa pela inteligência artificial nem pelos favoritos" |
| T18 | Speech replaces the query and filters like typed text | `voz/presentation/busca_por_voz_test.dart`: "o que foi dito busca como se fosse digitado" |
| T18 | Cancelling doesn't change the search | `voz/presentation/busca_por_voz_test.dart`: "o fim que chega com a folha fechando não muda nada", "cancelar deixa a pesquisa como estava e para de gravar" |
| T18 | Permission: explains first, doesn't repeat the request, offers the settings | `voz/application/ditado_test.dart`: "explica antes do pedido do sistema, e só então grava", "negada, não pede de novo a cada toque; liberada, volta"; `voz/presentation/busca_por_voz_test.dart`: "explica antes de pedir; negada, oferece os ajustes" |
| T18 | Unavailable, no speech, no network or error: a message, and the typed text stays | `voz/application/ditado_test.dart`: "cada problema vira uma mensagem, e dá para tentar de novo"; `voz/presentation/busca_por_voz_test.dart`: "falha explica e preserva o que estava digitado" |
| T18 | Stops on closing, leaving the app or locking; one capture at a time | `voz/application/ditado_test.dart`: "sair do app para de gravar e descarta", "fechar ou sair durante o preparo não liga o microfone"; `voz/presentation/busca_por_voz_test.dart`: "bloquear o aparelho ou trocar de app fecha e para" |
| T18 | No audio in the app, the log or the server | the `voz/domain/servico_de_voz.dart` contract only delivers text; `voz/data/voz_do_aparelho_test.dart`: "prepara sem registro no log e sem pedir Bluetooth" |
| T18 | The language follows the app | `voz/data/voz_do_aparelho_test.dart`: "a língua da fala acompanha o app"; `app/ingles_test.dart`: "a busca por voz também sai em inglês" |
| T19 | Dictation goes into the field, can be corrected and is only sent on tapping send | `assistente/presentation/ditado_test.dart`: "o ditado entra no campo, dá para corrigir e só sai ao enviar"; `assistente/domain/rascunho_test.dart` |
| T19 | Cancelling and failing keep the draft; a failed submission can be repeated | `assistente/presentation/ditado_test.dart`: "cancelar ou falhar mantém o rascunho", "se o envio falha, a mensagem ditada fica e pode ser repetida" |
| T19 | Without permission or a service, text chat goes on | `assistente/presentation/ditado_test.dart`: "sem permissão ou sem serviço, o chat por texto continua" |
| T19 | Same rules as typed chat | dictation only fills in the field, and sending is the same `Conversa.perguntar`; `assistente/presentation/ditado_test.dart`: "o ditado respeita o limite da mensagem" |
| T19 | Screen reader | `assistente/presentation/ditado_test.dart`: "o leitor de tela encontra o microfone e lê o ditado" |
| T20 | Read, publish, edit, delete, report and paginate; only the author changes | `test/apoio/contrato_comentarios.dart` (server, in memory and on Postgres): "publica e lê, com acento, emoji, aspas e quebra de linha", "lista por partes, do mais novo ao mais antigo, sem repetir", "só quem escreveu edita ou apaga" |
| T20 | Validation of text and nickname | `test/comentar_test.dart` (server): group "o texto público" |
| T20 | Idempotency | `test/apoio/contrato_comentarios.dart`: "envio repetido não duplica, nem ao mesmo tempo"; `test/comentarios_api_test.dart`: "envio repetido devolve o mesmo; sem a chave, recusa" |
| T20 | Reports, hiding and restoring | `test/apoio/contrato_comentarios.dart`: "três pessoas ocultam; a mesma três vezes, não", "a moderação oculta, restaura e apaga"; `test/comentarios_api_test.dart`: "três denúncias ocultam, e a moderação restaura" |
| T20 | 429 per author and per IP | `test/comentarios_api_test.dart`: "limites por autor, por IP e de novas identidades" |
| T20 | Restarting preserves; database down is a handled error | `test_banco/comentarios_postgres_test.dart`: "reiniciar o servidor preserva tudo", "banco fora do ar vira falha tratada, sem vazar o endereço"; `test/comentarios_api_test.dart`: "sem banco ou com ele fora do ar, 503 em tudo" |
| T20 | Swapping the identity for a login doesn't change the rules | `test/comentarios_api_test.dart`: "com outra identidade, as regras são as mesmas" |
| T20 | Nothing in the demo, nor in the log | `test/comentarios_api_test.dart`: "a demonstração e a falta de banco desligam os comentários", "o log não traz texto, apelido, lugar, IP nem credencial" |
| T21 | Empty, loading, error, offline, end of list and try again states | `comentarios/presentation/comentarios_test.dart`: "carregando, vazio, e o convite para ser o primeiro", "erro sem nada guardado, e tentar de novo", "sem conexão mostra o que foi lido, e quando", "mostra por partes até o fim da lista" |
| T21 | Creating, editing, deleting and reporting change only the list; cancelling doesn't save | `comentarios/presentation/comentarios_test.dart`: "editar muda a lista; cancelar não salva", "apagar confirma antes; a falha aparece no comentário", "denunciar pergunta o motivo e agradece"; `comentarios/application/comentarios_do_lugar_test.dart`: "editar, apagar e denunciar mudam só a lista" |
| T21 | A failure preserves the text, and repeating doesn't duplicate | `comentarios/presentation/comentarios_test.dart`: "a primeira vez pede apelido e regras; a falha mantém o texto"; `comentarios/application/comentarios_do_lugar_test.dart`: "o resultado de um envio perdido não duplica", "reaberto o painel, o envio que já chegou conta como feito" |
| T21 | Hidden ones out of the count; a hidden adult place doesn't query | `comentarios/presentation/comentarios_test.dart`: "o meu, oculto, aparece só para mim e fora da contagem", "lugar adulto escondido não mostra nem consulta" |
| T21 | Long text, 200%, screen reader, dark theme and language | `comentarios/presentation/comentarios_test.dart`: "texto longo a 200% cabe", "leitor de tela: título, comentário inteiro e quem denunciar", "trocar o idioma do sistema troca tudo, até o erro"; `app/ingles_test.dart` |
| T21 | Deleting and editing only say it worked if it did; the demo never goes to the server | `comentarios/data/comentarios_servidor_test.dart`: "sem a identidade de quem escreveu, não edita nem apaga"; `comentarios/application/comentarios_do_lugar_test.dart`: "sem direito de apagar, o comentário continua na tela"; `app/comentarios_ligados_test.dart` |
| T22 | States with an itinerary, without one, demo and invalid itinerary | `android/app/src/test/…/ResumoTest.kt`: the 3 tests, with the same `resumo.json` as `widget_inicial/domain/resumo_test.dart`: "escreve o formato que o Android lê"; seen on the emulator |
| T22 | Tapping opens the right screen; deleting or changing updates it | `app/widget_inicial_test.dart`: "o widget abre o roteiro, e voltar leva ao mapa", "com o app aberto, fecha o que estiver na frente", "apagar o roteiro tira do widget", "reagendar muda a data no widget", "voltar ao app e trocar a língua atualizam o widget" |
| T22 | Banning 18+ removes the itinerary with an adult place | `app/widget_inicial_test.dart`: "proibir +18 tira do widget o roteiro com lugar adulto"; `widget_inicial/domain/resumo_test.dart`: "roteiro com lugar adulto escondido não deixa rastro" |
| T22 | No new permission; home screen only; colours of both themes | `plataforma_test.dart`: "o widget não pede permissão, não aparece bloqueado e usa o tema" |
| T23 | **Open:** the iOS widget code matches the Android one | `widget_ios_test.dart` only compares texts: fields, group, colours, languages. It proves no acceptance criterion |
| T24 | Complete flows, end to end | `app/percurso_test.dart` and, on the emulator, `integration_test/percurso_test.dart`: "favorito, roteiro, calendário, widget, surpresa, voz e comentários" |

### Business rules that aren't a task's criterion

| Rule | Test |
|---|---|
| 18+ banned: map and search | `configuracoes/tela_configuracoes_test.dart`: "lugar adulto só aparece depois de confirmar a idade", "sem foto: some do mapa e do assistente, não da pesquisa" (the end looks for the adult place) |
| 18+ banned: favorites, which stay saved | `favoritos/application/meus_favoritos_test.dart`: "o adulto escondido continua guardado e volta ao religar" |
| 18+ banned: a saved itinerary doesn't reveal name or kind | `roteiros/domain/roteiro_agendado_test.dart`: "o título não revela o lugar escondido"; `roteiros/presentation/roteiros_test.dart`: "lugar adulto escondido: nem nome nem tipo aparecem" |
| 18+ banned: calendar, surprise, comments and widget | `roteiros/presentation/enviar_test.dart`: "com lugar escondido, não dá para enviar"; `assistente/presentation/surpresa_test.dart`: "adulto escondido nunca entra; liberado, vem marcado"; `app/comentarios_ligados_test.dart`: "o filtro de adultos do app vale para os comentários"; `widget_inicial/domain/resumo_test.dart`: "roteiro com lugar adulto escondido não deixa rastro" |
| 18+ banned: trips hide the place, without removing it | `viagens/presentation/viagem_adulto_test.dart`: "com +18 proibido, o lugar adulto some, mas continua guardado" |
| Demo and real are never mixed | `favoritos/domain/favorito_test.dart`: "a fonte faz parte da identidade, e o de demonstração não é o real"; `roteiros/application/meus_roteiros_test.dart`: "demonstração e real não se misturam nem se chocam"; `comentarios/data/comentarios_no_aparelho_test.dart`: "a demonstração guarda só no aparelho, e faz tudo" |
| With no option, the screen says so; nothing is invented | `roteiros/presentation/roteiros_test.dart`: "sem nada aberto no dia, diz o motivo e não guarda"; `assistente/presentation/roteiro_test.dart`: "sem nada que sirva, diz o que tentar" |
| Comments don't reach the assistant; voice and widget don't talk to the server | `app/limites_test.dart`: "o assistente não conhece os comentários", "voz, widget, favoritos e roteiros não abrem conexão própria" |
| No failure deletes what was saved | `favoritos/application/meus_favoritos_test.dart` and `roteiros/application/meus_roteiros_test.dart`: "sem conseguir ler, não grava por cima; tentar de novo lê"; `comentarios/data/comentarios_servidor_test.dart`: "cofre que não abre ou não guarda não troca a identidade" |
| T14: shows the starting point and doesn't promise today's location | `roteiros/presentation/roteiros_test.dart`: "de uma cidade, mostra o ponto de partida"; `roteiros/domain/calcular_test.dart`: "da cidade conta o caminho; de onde a pessoa estava, não" |
| T15: only an itinerary that hasn't started yet | `roteiros/presentation/enviar_test.dart`: "só o que ainda vai começar" |
| T16: the answer applies only to that itinerary; if none fits, it doesn't swap silently | `assistente/application/favoritos_na_conversa_test.dart`: "pergunta antes; a resposta vale só para aquele roteiro", "quer usar e nenhum cabe: diz o motivo e oferece sem eles" |
| T17: two stops, up to 3 hours and 3 km, or 5 km saying so | `assistente/domain/surpresa_test.dart`: "são duas paradas em até 3 horas, abertas durante a visita"; `assistente/application/surpresa_na_conversa_test.dart`: "sem nada perto, procura uma vez até 5 km e diz isso" |
| T17: with nothing, offers to change the time or distance | `assistente/presentation/surpresa_test.dart`: "sem nada, oferece mudar e mostra até onde procurou" |
| T18: "Stop" accepts the text and searches | `voz/application/ditado_test.dart`: "parar aceita o que foi dito, com o fim que ainda chega"; `voz/presentation/busca_por_voz_test.dart`: "o que foi dito busca como se fosse digitado" |
| T20: moderation requires the secret | `server: comentarios_api_test.dart`: "três denúncias ocultam, e a moderação restaura" |
| T20: text of 1 to 500, nickname of 2 to 30, no HTML or address | `server: comentar_test.dart`: "recusa vazio, longo, HTML e endereços, também no apelido" |
| T20: one comment per person and place | `test/apoio/contrato_comentarios.dart`: "um por pessoa e lugar; apagado, dá para publicar outro" |
| T20: the server stores only the hash of the secret | `server: comentarios_api_test.dart`: "o servidor guarda só o hash do segredo" |
| T21: nickname and rules asked for once | `comentarios/presentation/comentarios_test.dart`: "da segunda vez não pede de novo; tocar duas vezes envia uma" |
| T21: warns that the text will be public; publishing requires a connection | `comentarios/presentation/comentarios_test.dart`: "a primeira vez pede apelido e regras; a falha mantém o texto" |
| T21: in the demo, badge and only on the device | `comentarios/presentation/comentarios_test.dart`: "na demonstração leva o selo e diz que fica no aparelho" |
| T22: no network or location; periodic update requested from the system | `plataforma_test.dart`: "o widget não pede permissão, não aparece bloqueado e usa o tema" (the update itself was not seen) |
| T22: the last write is always the newest | `widget_inicial/application/manter_widget_test.dart`: "uma gravação espera a anterior, e a última é a mais nova" |
| T22: an ongoing itinerary appears, a finished one leaves | `widget_inicial/domain/resumo_test.dart`: "entra o que está em andamento, sai o que terminou" |
| Language and layers | `app/ingles_test.dart`; `scripts/check_arch.py`, in `verify.sh` |

**Open:** only T23, the iOS widget. It depends on someone with a Mac and Xcode, with the list in
`apps/mobile/ios/WidgetKairos/LEIA-ME.md`.

Screen tests live in `features/`: `mapa/…` above is `features/mapa/…`, and the same goes for `viagens`,
`assistente`, `favoritos` and `roteiros`.

## Optional account

Criteria from [autentificacao.md](autentificacao.md). What is still to be seen for real is at the end of this page.

| Task | Item | Test |
|---|---|---|
| T25 | Provider behind a contract; without configuration, the app works | `conta/data/`, `conta/presentation/tela_conta_test.dart` |
| T26 | Create and sign in, with clear errors and at 200% | `conta/presentation/entrar_test.dart` |
| T27 | Recover the password and confirm the email, with a wait between emails | `conta/presentation/emails_test.dart` |
| T28 | Session remembered, sign out, switch accounts, expired session | `conta/presentation/sessao_test.dart` |
| T29 | Server checks the token; account and device can comment | `server: contas_test.dart`, `server: comentarios_com_conta_api_test.dart`; `comentarios/data/comentarios_com_conta_test.dart` |
| T30 | Bring the device's comments, only once | `server: vincular_test.dart` |
| T31 | Deleting removes everything on the server and then the login | `server: excluir_conta_test.dart`; `conta/presentation/excluir_test.dart` |
| T32 | Account using only the keyboard; quotas become a notice | `conta/presentation/entrar_test.dart`: "dá para criar a conta só pelo teclado", `muitasTentativas em $lingua: avisa e guarda o que foi escrito` |

## Itinerary reminders

| Rule | Test |
|---|---|
| Notifies a day and two hours before, only what is yet to happen | `lembretes/domain/lembrete_test.dart`: "avisa um dia e duas horas antes, com a hora do lugar", "o aviso vencido só fica enquanto o aparelho pode atrasá-lo" |
| Opening the app doesn't lose a late reminder, and a failure is retried | `lembretes/data/notificador_do_sistema_test.dart`: "o vencido que o aparelho ainda não mostrou aparece agora"; `app/lembretes_test.dart`: "se não deu para marcar, tenta de novo ao voltar ao app" |
| The text stays correct if the device is late | `lembretes/domain/lembrete_test.dart`: "perto da meia-noite, diz o dia da semana: o aviso pode atrasar" |
| A hidden adult place doesn't notify | `lembretes/domain/lembrete_test.dart`: "roteiro com lugar escondido não avisa; o de exemplo diz que é" |
| Deleting the itinerary or turning the option off removes the reminders | `app/lembretes_test.dart`: "ao abrir, marca os avisos; apagar o roteiro tira os dele", "nas configurações, desligar tira os avisos; ligar os marca" |
| Permission is only requested when scheduling or turning the option on | `app/lembretes_test.dart`: "agendar pede a permissão; recusada, o roteiro fica e diz" |
| Tapping opens the itinerary | `app/lembretes_test.dart`: "com o app aberto, o toque leva ao roteiro, e só a ele" |

On 2027-01-01, on the Android emulator and with the clock moved forward, both reminders appeared, tapping opened the
itinerary with the app closed, and the reminders remained scheduled after a restart. On iOS, it is written but not built.

## Surprise without some kinds, and visited places

| Rule | Test |
|---|---|
| "Surprise me" is always in sight in the conversation | `assistente/presentation/surpresa_test.dart`: "o botão fica à vista no começo, na conversa e digitando" |
| A refused kind stays out, by kind and by name | `assistente/domain/surpresa_test.dart`: "lê o que a pessoa não quer, e só isso", "entende outras formas de recusar", "a recusa vale pelo tipo e pelo nome, e aparece por escrito" |
| The refusal lasts until the person asks for that kind, and can come before or after the surprise | `assistente/domain/surpresa_test.dart`: "só um pedido desfaz a recusa; citar a palavra, não"; `assistente/application/surpresa_na_conversa_test.dart`: "sem restaurante é sem restaurante, e continua valendo", "a recusa vale mesmo dita antes, ou no meio da conversa", "\"sem restaurante\" depois da surpresa a refaz" |
| Marking, unmarking, and failing to save | `visitados/visitados_test.dart`: "marcar no painel põe no histórico; tocar de novo tira" |
| The list opens the place, removes, and clears after confirming | `visitados/visitados_test.dart`: "a lista abre o lugar, remove e apaga tudo depois de confirmar" |
| A hidden adult place doesn't appear; demo and real aren't mixed | `visitados/visitados_test.dart`: "do marcado por último ao primeiro, sem adulto nem demonstração" |
| A visited place is never a surprise | `visitados/visitados_test.dart`: "lugar visitado não é surpresa" |

## Clearing the chat, and transport by city

Tests in `assistente/presentation/limpar_e_transporte_test.dart`.

| Rule | Test |
|---|---|
| Clearing deletes the messages, refusals, suggestions and tastes from that chat, and keeps the earlier memory | "limpar apaga a conversa e o que foi dito nela" |
| Older tastes and habits that the chat pushed out come back | "limpar devolve o antigo que a conversa descartou" |
| Personal data kept with "Lembrar" in that chat is deleted too | "limpar apaga também o dado pessoal lembrado na conversa" |
| What was changed in the Memory screen during the chat stays | "o que muda na Memória no meio da conversa sobrevive" |
| With nothing learned, clearing works even if saving fails | "sem nada aprendido, limpar não depende de gravar" |
| It also undoes the itinerary choices | "limpar desfaz as escolhas do roteiro" |
| If the memory can't be saved, it says so and keeps the chat | "sem conseguir apagar da memória, avisa e mantém a conversa" |
| Each chosen city is asked about once | "ao trocar de cidade pergunta o transporte, uma vez em cada" |
| With the option off, the same transport applies everywhere | "a opção desligada usa o mesmo em toda parte" |
| A favorite seen on the map counts as its city | "favorito visto no mapa pergunta pela cidade, não pelo lugar" |
| A place far from every city does not change the transport used at home | "lugar longe de toda cidade não muda o transporte de casa" |
| With the option off, nothing is asked about the city | "desligada e sem transporte, não pergunta pela cidade" |
| The memory shows and deletes each city's transport | "a memória mostra e apaga o de cada cidade" |

## Done with caveats

- **Item 2.** Real places only have a photo when OpenStreetMap points to one on Wikimedia Commons or Wikidata
  has the same place. They are almost always
  tourist attractions and cinemas: in the test of 2026-12-27, 28 of 153 places in São Paulo and 14 of 130 in Rio. **Bars,
  restaurants and nightclubs, and Ticketmaster venues, appear with the category's colour and icon.**
- **Item 9.** If OpenStreetMap goes down, the server uses the list from the last 24 hours. The time on screen is that of the
  last query to the server, not that of the list.
- **Item 11.** The city search uses a list of 57 cities that ships with the app, not any city in the world.

## Not proven

- **iOS:** never built or opened. Development was on Linux, and GitHub Actions hasn't run yet.
- **Assistant with AI and Ticketmaster:** never answered for real, for lack of a key. The tests use simulated
  responses, written from the documentation.
- **Calendar (T15):** on the Android emulator Kairos opens Google Calendar, but without a Google account it asks for a login
  before showing the event. Still to do: see the event filled in on a device with an account, and everything on iOS.
- **Voice (T18):** on the Android emulator, the explanation, the system request, the refusal, the settings, the start of the
  recording and stopping on leaving or locking worked with the real service, but nobody spoke: the recognised text of real
  speech was never seen. Nothing was tested on iOS. The package used writes the recognised text, never the audio, to the iOS
  debug log.
- **Comments (T20):** on 2027-01-01, the `test_banco` tests and the compiled server ran on a local Postgres 17, with a
  server restart and a database outage. They aren't part of `verify.sh` or GitHub Actions, which have no database. Still to
  do: see it on a hosted database, with an encrypted connection.
- **Comments in the app (T21):** on 2027-01-01, on the Android emulator with the server and Postgres local, publishing,
  failing to edit without a server, reading offline, restarting the app and deleting worked. They weren't seen on iOS,
  between two devices or with a real screen reader.
- **Android widget (T22):** on 2027-01-01, on the emulator with Android 17, with an itinerary, without one, light, dark, text
  at 200%, taps with the app open and closed, and deletion worked. The Kotlin tests aren't part of `verify.sh` or
  GitHub Actions. The 30-minute periodic update, TalkBack and other launchers weren't seen.
  All checks were at the 4x2 size; the smallest size wasn't seen. Drawing and taps were only seen on the emulator,
  with no automated test.
- **iOS widget (T23): open task.** The code is in `apps/mobile/ios/WidgetKairos/`, but it was never built, isn't
  in the Xcode project and doesn't appear to anyone. Still to do: connect, sign and check it on a Mac, with the list in `LEIA-ME.md`.
- **Plan v2 walkthrough (T24):** on 2027-01-01, `./scripts/verify.sh full` passed, with both walkthroughs on the Android
  emulator. In them, calendar, voice, comment server and home screen are fakes; what was seen with the real ones is
  in the items above.
- **Accounts (T25 to T32): only part was checked with the real Firebase project.** The confirmation email arrived, but in
  spam and with the project's name; the fix is in the console, in [COMO_RODAR](COMO_RODAR.md). The tests use
  an imitation of the provider and tokens signed by a test key. On 2027-01-01, on the Android emulator and in
  the demo, creating an account with the keyboard, confirming, getting the password wrong and deleting worked; password
  screens come out black in screenshots. With the real Firebase library and an invalid key, signing in showed a clear
  notice, with and without internet. The compiled server, with a local Postgres, downloaded Google's public keys and refused
  forged tokens. Still to do, on a real Android with a Spark project: create, confirm through the received email, sign in,
  kill and reopen, publish, bring the anonymous comments, see them on another device, sign out, recover the password and
  delete. Everything is still to do on iOS, where password screens aren't protected against capture.
- **Docker:** the image wasn't built, because the development machine has no Docker. The commands in the
  `Dockerfile` were run outside it, and the server compiled.
- **Use by many people:** there was no load test.
