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
| 2026-12-27 | T04 | A lista de cidades vem no app, com busca local | Funciona sem rede e sem chave, e o que a pessoa digita não sai do aparelho |
| 2026-12-27 | T04 | As imagens do OpenStreetMap são recoloridas no app, no claro e no escuro | O Figma usa um mapa lilás, e o tema escuro precisa de mapa escuro; assim basta uma fonte de imagens |
| 2026-12-27 | T04 | O mapa não gira | As bolhas usam a direção geográfica, com o norte para cima |
| 2026-12-27 | T04 | No Android, a posição vem do serviço do sistema, não do Google Play | O do Google abre um segundo diálogo depois da permissão, e recusá-lo parece GPS desligado |
| 2026-12-27 | T04 | Se o sinal demorar mais de 12 s, vale a última posição conhecida de até 10 minutos | Em lugar fechado o GPS pode não responder; uma posição mais velha poderia estar errada |
| 2026-12-27 | T04 | As imagens do mapa vêm do servidor público do OpenStreetMap só nesta fase | A política de uso dele não cobre um app publicado com muitos usuários; antes de publicar, troque `TILE_URL` |
| 2026-12-27 | T05 | Se a pessoa sai da tela ao arrastar o mapa, as bolhas se posicionam a partir do meio da tela; tamanho e distância escrita continuam sendo até a pessoa | Sem o usuário à vista não há de onde partir a reta de cada bolha, e tudo cairia no grupo |
| 2026-12-27 | T05 | Bolha com aro branco e etiquetas do Figma, mais o reflexo e a borda iridescente do DESIGN.md | O Figma manda, mas o aceite pede a película e o ícone |
| 2026-12-27 | T05 | O nome sob a bolha encolhe até 80% e depois é abreviado; o nome inteiro está no painel e no leitor de tela | Encolher sem limite deixaria nomes longos ilegíveis |
| 2026-12-27 | T05 | Na demonstração, os lugares vêm do app; longe de São Paulo e do Rio, os exemplos aparecem em volta da pessoa com "Endereço de exemplo" | A demonstração precisa funcionar sem servidor e em qualquer cidade |
| 2026-12-27 | T05 | O logotipo "Kairos" cresce no máximo 30% com o texto do aparelho | Ele já é grande; a 200% o cabeçalho tomaria mais de um terço da tela |
| 2026-12-27 | T05 | Os anéis de distância e a seta de norte do Figma não entram | O mapa real já mostra escala e ruas, não gira, e os anéis competiriam com as bolhas |
| 2026-12-27 | T05 | As fotos de exemplo vieram do arquivo do Figma | A origem e a licença não estão registradas lá; confirmar antes de tornar o repositório público |
| 2026-12-27 | T05 | Em tela deitada com texto a 200% os lugares podem ir todos para o grupo "+N" | Não há altura para bolha e rótulo; o grupo lê os nomes e, na T06, abre a lista |
| 2026-12-27 | T05 | Um lugar malformado ainda recusa a resposta inteira do servidor | Só há dados do nosso servidor por enquanto; rever na T11, com fontes reais |
| 2026-12-27 | T06 | "O que fazer agora" mostra também o que começa nas próximas 24 horas, sempre com "Começa…" e a hora | É programação informada pela fonte; ajuda quem planeja a noite sem fingir que já está acontecendo |
| 2026-12-27 | T06 | "Como chegar" tenta o app de mapas do aparelho e, se não houver, o Google Maps no navegador | Funciona sem chave e sem prender a pessoa a um app |
| 2026-12-27 | T06 | Tocar em "+N" abre a lista dos lugares que não couberam | Sem isso eles seriam inalcançáveis em telas pequenas |
| 2026-12-27 | T06 | O detalhe do lugar é uma folha que sobe, não a tela cheia do Figma; "5 min a pé" não entra | docs/DESIGN.md pede que o painel suba; o tempo a pé seria estimativa, e a spec só aceita fatos |
| 2026-12-27 | T06 | No escuro, os cartões dentro do painel usam a cor de fundo | O painel já usa a cor de superfície; com a mesma cor eles sumiriam |
| 2026-12-27 | T06 | O nome do lugar no painel cresce no máximo 50% com o texto do aparelho | Já parte de 32; crescendo mais, partiria palavras ao meio em telas estreitas |
| 2026-12-27 | T07 | O servidor confere a fonte a cada 15 s por conexão e limita a 500 transmissões | Mostra que a conexão está viva e impede que alguém esgote o servidor abrindo muitas |
| 2026-12-27 | T07 | `aberto` vai no JSON, mas o app recalcula pelo horário | A mudança é visível para quem lê a API, e a tela continua certa sem conexão |
| 2026-12-27 | T07 | A consulta periódica, a cada 30 s, começa na terceira queda seguida, ou já na primeira se não há dados | Uma oscilação curta se resolve só reconectando |
| 2026-12-27 | T07 | Com o app fora da tela, conexão e localização são desligadas | A spec proíbe localização em segundo plano; também poupa bateria |
| 2026-12-27 | T07 | Os lugares são buscados de novo quando a pessoa anda 300 m; o mapa a segue, menos se ela o arrastou | As bolhas mudam a cada passo sem repetir a busca nem tirar o mapa de onde a pessoa está olhando |
| 2026-12-27 | T07 | Os testes carregam a fonte Inter | A fonte padrão dos testes é mais larga e fazia as medidas não valerem para a tela real |
| 2026-12-27 | T07 | Se a localização falha durante o uso, o mapa fica na última posição, avisa e tenta de novo a cada 15 s | No Android, religar o GPS não retoma o acompanhamento; sair do mapa por isso perderia o que a pessoa estava vendo |
| 2026-12-27 | T08 | A busca roda no aparelho, sobre os lugares já carregados | Responde na hora, funciona sem conexão e não envia o que a pessoa digita |
| 2026-12-27 | T08 | "Aberto agora" deixa de fora quem não informa o horário | Dizer que está aberto sem saber seria inventar |
| 2026-12-27 | T08 | Com a tela deitada, a pesquisa fica à esquerda e o mapa usa o resto | Embaixo, não sobraria altura para as bolhas |
| 2026-12-27 | T08 | O cartão de destaque some em tela baixa ou com texto grande | O mapa é o principal; o mesmo conteúdo está no painel do lugar |
| 2026-12-27 | T08 | Deitada com o teclado aberto, os resultados ficam ao lado do campo | Entre o cabeçalho e o teclado cabe uma linha só; empilhado, nenhum resultado aparecia inteiro |
| 2026-12-27 | T08 | Cantos do campo e do painel seguem o `DESIGN.md` (16 e 24), não os 26 e 28 do Figma | São medidas usadas no app inteiro; mudar só aqui destoaria do resto |
| 2026-12-27 | T08 | O cartão "Agora" embaixo do mapa vem do Figma, não dos critérios da tarefa | Usa só programação informada pela fonte e some quando não há nenhuma |
| 2026-12-27 | T09 | As viagens ficam nas preferências do app, atrás de um contrato, e fora da cópia do Android na nuvem | São poucas e pequenas; a spec pede dados locais, e a cópia as levaria para fora do aparelho |
| 2026-12-27 | T09 | O lugar guardado não leva horário nem programação | Envelheceriam; ao abrir pelo mapa, vêm atualizados |
| 2026-12-27 | T09 | A tela só muda depois que a viagem foi gravada | Mostrar como salvo o que não foi salvo enganaria a pessoa |
| 2026-12-27 | T09 | "Explorar" é uma pílula no alto do mapa, onde o Figma a põe; com texto grande vira só o ícone | A palavra ajuda a entender, mas com texto grande empurraria o nome do local |
| 2026-12-27 | T09 | A busca de cidade usa a lista que já vem no app | Funciona sem conexão e não envia a terceiros para onde a pessoa pensa em ir |
| 2026-12-27 | T09 | Ida e volta são escolhidas em calendários separados | Assim o app explica por que recusa a volta antes da ida, em vez de só impedir o toque |
| 2026-12-27 | T09 | Cada lugar guardado leva a marca de demonstração | A viagem pode ser aberta depois com outra fonte, e um lugar de exemplo não pode passar por real |
| 2026-12-27 | T09 | Um lugar guardado longe do destino abre com o mapa em volta dele, sem mostrar distância | Só os arredores do centro são carregados; sem isso, o lugar viria sem horário |
| 2026-12-27 | T09 | No iOS, as viagens entram na cópia de segurança do aparelho; no Android, não | As preferências do iOS não aceitam exclusão, e a cópia é da conta da própria pessoa |
| 2026-12-27 | T09 | Viagens estragadas no aparelho mostram erro e não são apagadas sozinhas | Apagar sem perguntar perderia dados; oferecer recomeço fica para depois |
| 2026-12-27 | T09 | Explorar não tem os cartões "Destino sugerido" e "Sua cidade atual" do Figma | A SPEC não pede sugestão de destino, e o nome da cidade atual exigiria um serviço que traduz a coordenada |
| 2026-12-27 | T09 | Em outra cidade, a busca continua na tela e a volta fica acima dela ou no cabeçalho | No Figma a volta ocupa o lugar da busca, mas ela também serve na cidade escolhida |
| 2026-12-27 | T09 | Com texto acima de 130%, a data é digitada em vez de escolhida no calendário | Os números do calendário ficam cortados |
| 2026-12-27 | T10 | As regras do modo básico ficam só no app; sem chave, o servidor responde `"modo": "basico"` | O app já precisa delas na demonstração, sem servidor; duas cópias acabariam diferentes |
| 2026-12-27 | T10 | Cada pergunta é independente, sem mandar a conversa anterior | É o que o contrato da tarefa pede; custa menos e envia menos dados da pessoa |
| 2026-12-27 | T10 | A coordenada não vai para a API da Anthropic, só a distância até cada lugar | O modelo não precisa dela |
| 2026-12-27 | T10 | Até 10 perguntas por minuto de cada IP | Cada pergunta com IA custa dinheiro |
| 2026-12-27 | T10 | A API da Anthropic é chamada por HTTP | Não há biblioteca oficial para Dart |
| 2026-12-27 | T10 | A conversa é uma tela, e não uma folha sobre o mapa como no Figma | Com teclado e texto grande, a folha não deixaria ver as respostas |
| 2026-12-27 | T10 | O botão do assistente some enquanto há pesquisa ou teclado | O mapa que sobra é pequeno, e ele taparia as bolhas encontradas |
| 2026-12-27 | T10 | Diferenças do Figma na conversa: título "Assistente", cartão de abertura na cor dos balões e só antes da primeira pergunta, botão quadrado de 56 com ícone e ícone de enviar do Material | O nome segue a SPEC, o espaço fica para as respostas e o Figma não traz ícone de enviar |
| 2026-12-27 | T11 | Feriados, meses e textos livres no `opening_hours` valem como "horário não informado" | Traduzir pela metade mostraria um lugar aberto quando está fechado |
| 2026-12-27 | T11 | O fuso sai da posição do lugar, com `lat_lng_to_timezone` e `timezone` | O OpenStreetMap não informa o fuso, e sem ele não dá para saber se está aberto |
| 2026-12-27 | T11 | As fontes recebem um ponto arredondado para um quadrado de 1 km, guardado em memória por 1 h | Pessoas próximas usam a mesma resposta, e a posição exata não sai do servidor |
| 2026-12-27 | T11 | Com o OpenStreetMap fora do ar, vale a lista das últimas 24 h; a hora mostrada continua sendo a da conferência | Lugares mudam pouco, e aberto ou fechado é calculado na hora |
| 2026-12-27 | T11 | Evento sem hora de término sai da lista quando começa | Dizer que ainda acontece seria inventar |
| 2026-12-27 | T11 | Evento em local que não está no OpenStreetMap vira lugar: música é balada, filme é cinema, o resto é ponto turístico | São as categorias da SPEC |
| 2026-12-27 | T11 | `ticketmaster.json` dos testes foi escrito a partir da documentação; `overpass.json` é uma resposta real, sem telefones e e-mails | Não há chave do Ticketmaster para gravar uma resposta |
| 2026-12-27 | T11 | Lugares do OpenStreetMap aparecem sem foto | A licença de cada foto precisaria de crédito próprio |
| 2026-12-27 | T11 | O servidor usa fontes reais; `DEMO=true` no ambiente dele liga os lugares fictícios | Dado fictício só quando pedido |
| 2026-12-27 | T11 | Fernando de Noronha tem o fuso escrito no código | O pacote de fusos devolve o de Conacri, na África, para a ilha |
| 2026-12-27 | T11 | Os eventos vão só até 24 horas à frente | É até onde o painel mostra programação; mais longe, o lugar apareceria sem ela |
| 2026-12-27 | T12 | O ícone é uma bolha com o brilho do assistente, no roxo do Figma | O Figma não tem ícone, e a bolha é a ideia central do app |
| 2026-12-27 | T12 | O percurso usa localização, imagens do mapa e viagens falsas, no emulador e nos testes comuns | Não depende de internet nem mexe nos dados do aparelho |
| 2026-12-27 | T12 | O APK de `--release` usa a assinatura de desenvolvimento | Publicar nas lojas está fora desta versão |
| 2026-12-27 | T12 | Lugares do Ticketmaster também aparecem sem foto | Sem chave não deu para conferir as imagens nem as regras de uso delas |
| 2026-12-27 | T12 | Problema no harness: em `verify.sh full`, o percurso no emulador substitui o `app-debug.apk` da demonstração pelo do teste | O percurso roda depois do APK; trocar a ordem dos dois passos em `scripts/verify.sh` resolve |
| 2026-12-27 | T01 | `DEMO` diferente de `true` ou `false`, porta impossível, `API_URL` com `?` ou `#` e marcador desconhecido em `TILE_URL` abrem a tela que diz o que corrigir | Antes eram aceitos, e o app ignorava o valor ou falhava depois |
| 2026-12-27 | T01 | A leitura de `--dart-define` é testada em outro processo Dart (`test/apoio/ler_ambiente.dart`) | Os valores são fixados na compilação; assim o teste roda no `verify.sh` sem mudar o harness |
| 2026-12-27 | T01 | As cores do Material saem todas do design; mensagem de erro usa a cor do texto | O design não define cor de erro, e o Material gerava um vermelho próprio |
| 2026-12-27 | fotos | Os lugares continuam vindo do OpenStreetMap, e não do Google Maps | O Google só permite mostrar os lugares dele sobre um mapa do Google, cobra acima da cota e proíbe guardar nomes, horários e fotos; escolha do dono do projeto |
| 2026-12-27 | fotos | Fotos do Wikimedia Commons para os lugares que o OpenStreetMap liga ao Wikidata ou a um arquivo; muda a decisão da T11 | São livres e trazem autor e licença, que o painel mostra com o link da página |
| 2026-12-27 | fotos | Foto sem licença ou, fora do domínio público, sem autor não é usada; lugar sem foto fica com a cor e o ícone | Sem esses dados não dá para dar o crédito, e outra foto passaria por real |
| 2026-12-27 | fotos | O endereço em `image` do OpenStreetMap é ignorado | Aponta para sites de terceiros, sem licença informada |
| 2026-12-27 | bolhas | O tamanho da bolha junta distância e situação: aberto usa a escala inteira, sem horário informado 80% dela e fechado 40%, sempre entre 56 e 112 dp; amplia o item 4 da spec, que só fala da distância | Pedido do dono do projeto; 56 dp mantém a bolha legível e fácil de tocar, e quem não informa horário pode estar aberto |
| 2026-12-27 | bolhas | "Disponível" é estar aberto agora, e não ter vaga ou lotação | Horário é o único fato que as fontes dão; a spec proíbe inventar lotação |
| 2026-12-27 | bolhas | Movimento: a bolha brota, muda de tamanho aos poucos e dá uma volta lenta; onda na posição da pessoa; o painel aparece em sequência. Tudo para com "reduzir movimento" | Alegre sem distrair: curto, sem cor piscando e sem atrasar o toque |
| 2026-12-27 | fotos | Sem ligação no mapa, vale a foto do lugar de mesmo nome a menos de 200 m no Wikidata | Conferido em três cidades: os pares eram o mesmo lugar ou o prédio dele |
| 2026-12-27 | fotos | A imagem dos sites oficiais e a busca por nome no Commons não são usadas | Das 50 páginas testadas só 16 tinham imagem, algumas eram logotipo, links do Instagram vencem e nada indica licença; a busca por nome passa do limite de uso do Commons |
| 2026-12-27 | painel | O site vem do OpenStreetMap, aparece só com o domínio e abre no navegador; sem site, a linha não aparece | O endereço completo pode ser longo, e o domínio diz para onde a pessoa vai |
| 2026-12-27 | fotos | Lugar sem foto livre usa a imagem de compartilhamento do site oficial, com crédito e link; muda a decisão anterior de não usá-la | Pedido do dono do projeto. A imagem não traz licença: é o uso de uma prévia de link, e `FOTOS_DOS_SITES=false` desliga. Rever antes de publicar o app |
| 2026-12-27 | fotos | A imagem do site só vale se a página citar o nome do lugar e ela for JPEG ou WebP, de 600x400 ou mais, nem quadrada nem faixa, sem "logo" no endereço | Em 105 sites de três cidades, a regra tirou todos os logotipos e deixou fotos do lugar |
| 2026-12-27 | fotos | Mapillary, KartaView, Panoramax e a busca por nome no Commons e no Openverse ficam de fora | Foto de rua prova que foi tirada perto, não que mostra o lugar; as outras não responderam, não cobrem São Paulo ou trouxeram foto de outra coisa |
| 2026-12-27 | fotos | O servidor só abre sites em endereço público, nas portas 80 e 443, com limite de tempo e de tamanho | O endereço vem do OpenStreetMap, que qualquer pessoa edita |
| 2026-12-27 | roteiro | O roteiro é montado no aparelho, por regras, e não por inteligência artificial | Pedido do dono do projeto por algo gratuito; sem chave nem limite de uso, e só com lugares, horários e distâncias reais |
| 2026-12-27 | roteiro | A folha de escolhas gera um pedido por escrito, que a conversa entende do mesmo jeito quando digitado | Um caminho só para os dois, e "tentar de novo" continua valendo |
| 2026-12-27 | roteiro | Só entra lugar aberto durante toda a visita; sem horário informado, só na hora comum do tipo, com o aviso para conferir | A maioria dos lugares não informa horário, e o app não pode afirmar que está aberto |
| 2026-12-27 | roteiro | Tempo de visita fixo por tipo, vezes o ritmo; caminhada pela linha reta com 30% a mais, a 75 m por minuto | Não há fonte gratuita para isso; a tela diz que os tempos são estimados |
| 2026-12-27 | bolhas | Na falta de espaço, lugar com foto disputa a vaga como se estivesse quatro vezes mais perto; tamanho, direção e ordem seguem a distância real. Amplia o item 4 da spec | Pedido do dono do projeto: a maioria dos vizinhos não tem foto, e o mapa ficava só com ícones |
| 2026-12-27 | fotos | Vizinhos do mesmo tipo, a menos de 150 m e com a mesma foto, viram um lugar só | O OpenStreetMap tem o MASP duas vezes, como museu e como prédio, e as duas bolhas apareciam lado a lado |
| 2026-12-27 | configurações | Tela própria, aberta pela engrenagem no cabeçalho; a data e o local passaram para uma linha inteira embaixo | Pedido do dono do projeto; o Figma não tem essa tela |
| 2026-12-27 | configurações | Lugares adultos começam escondidos em todo o app, inclusive na pesquisa, e ligar pede confirmação de 18 anos | O padrão precisa servir a qualquer idade; a confirmação é declarada, sem conferir documento |
| 2026-12-27 | configurações | Adulto é casa de strip, casa de swing, cinema com idade mínima de 18 anos ou nome explícito; motéis e prostíbulos não entram nem com a opção ligada | Idade mínima sozinha marcaria bares comuns. Sem marcação no OpenStreetMap, resta o nome, que pode errar |
| 2026-12-27 | configurações | Lugar adulto aparece sem foto | A imagem do site ou do Commons pode ser explícita |
| 2026-12-27 | configurações | Sem "lugares sem foto", eles somem do mapa, do destaque, do assistente e do roteiro, mas a pesquisa ainda os encontra | A opção é sobre o que o app sugere; quem pesquisa já sabe o que quer |
| 2026-12-27 | chatbot | Modelo aberto na Groq, e não o Gemini gratuito | O Google usa as conversas do plano gratuito e pede para não enviar dado pessoal; a memória da pessoa é dado pessoal |
| 2026-12-27 | chatbot | O modelo entende e escolhe; busca, horários, trajetos e conferência ficam no código | O modelo inventaria lugar e hora; assim cada pedido gasta só 2 idas à cota |
| 2026-12-27 | chatbot | Memória só no aparelho; dado sensível (orientação sexual, religião, saúde, política) só é guardado com o sim da pessoa | LGPD; o código confere por palavras o que o modelo não marcar |
| 2026-12-27 | chatbot | Transitous e TomTom recebem a posição arredondada a cerca de 100 m; a Groq não a recebe | O trajeto não precisa da porta de casa |
| 2026-12-27 | chatbot | Avaliações só por um link para o Google Maps | Não há fonte aberta, e o Google restringe guardar as dele |
| 2026-12-27 | chatbot | `scripts/check_commits.py` não reconhece chaves da Groq (`gsk` + `_`); um teste do servidor procura por elas | O executor não pode mudar `scripts/`; fica o pedido |
| 2026-12-27 | hospedagem | Servidor no plano gratuito do Render, descrito em `render.yaml` | Escolha de quem dirige o projeto; usa o `Dockerfile` que já existia e as chaves ficam no painel |
| 2026-12-27 | hospedagem | O IP da pessoa vem de um cabeçalho só quando `CABECALHO_IP` diz qual | Atrás do Render todos teriam o mesmo IP; sem intermediário, qualquer um forjaria o cabeçalho |
| 2026-12-27 | hospedagem | Até 20 pedidos de roteiro por IP em 24 h; depois, modo básico | A cota gratuita da Groq é uma só para todos |
| 2026-12-27 | hospedagem | O app espera 75 s pela primeira resposta e avisa depois de 8 s | O servidor gratuito dorme e leva cerca de um minuto para acordar |
| 2026-12-27 | paleta | Paleta de quatro azuis no lugar das cores do Figma; as categorias mantêm as cores próprias | Pedido do dono do projeto; em tons de azul, as categorias não se distinguiriam no mapa |
| 2026-12-27 | paleta | O ícone do app e o do assistente são uma flecha com bolhas em volta, no lugar da estrela | Pedido do dono do projeto |
| 2026-12-27 | inglês | O inglês é a língua principal; o português vale para aparelhos em português | Pedido do dono do projeto, para alcançar recrutadores de fora |
| 2026-12-27 | inglês | `tr(inglês, português)` no lugar do `gen-l10n` do Flutter | Só duas línguas, e os textos do `domain`, que não pode importar Flutter, também precisam delas |
| 2026-12-27 | inglês | No servidor, a língua fica na `Zone` do pedido | Pessoas de línguas diferentes são atendidas ao mesmo tempo |
| 2026-12-27 | inglês | Código, erros da API e documentos internos continuam em português | Quem usa o app não os vê, e trocar tudo quebraria o contrato entre app e servidor |
| 2026-12-27 | README | As capturas usam `FOTOS_DOS_SITES=false` | Só fotos de licença livre podem ir para o repositório |
| 2026-12-27 | hospedagem | Sem resposta do `overpass-api.de`, os lugares vêm do `overpass.private.coffee`, em até seis tentativas | O principal recusa a conexão vinda do Render; o outro aceita qualquer projeto, mas às vezes responde que está ocupado |
| 2026-12-27 | licença | Código em MIT; fotos de exemplo em CC0 ou feitas para o projeto, no lugar das do Figma | A origem das antigas não era conhecida, e o repositório será público |
| 2026-12-27 | licença | As fotos dos sites oficiais ficam desligadas por padrão; muda a decisão anterior | Elas não têm licença livre |
| 2026-12-28 | correção | Quando a pessoa pede LGBT na conversa, só entram lugares com a marca `lgbtq` do OpenStreetMap; sem nenhum, o assistente diz que não achou. Se vier só dos gostos, é preferência | Completar com lugares comuns dava a mesma resposta de um pedido qualquer |
| 2026-12-28 | correção | "Sauna" virou um tipo de etapa; a voltada ao público LGBT ou com idade mínima de 18 anos conta como lugar adulto | Sem o tipo, o modelo era obrigado a escolher outro, como restaurante |
| 2026-12-28 | correção | No modo básico, pedido de sauna ou de lugar LGBT recebe um aviso, sem sugestões | Os lugares do mapa no app não trazem essa informação |
| 2026-12-29 | correção | Sorveteria, boliche, praia, swing e strip viraram tipos de etapa; `outro` marca o que o app não procura, e a resposta diz isso | No teste com a IA real, ela trocava esses pedidos por parque ou balada e afirmava que o lugar era o que foi pedido |
| 2026-12-29 | correção | Se o lugar não combina com as palavras do pedido, o aviso é escrito pelo código, e não pelo modelo | O modelo elogiava o lugar como se fosse o pedido |
| 2026-12-29 | correção | Sem pedido nem gosto LGBT, os lugares voltados a esse público vão para o fim da lista | "Clubes" e "clubes gays" davam a mesma primeira resposta |
| 2026-12-29 | turismo | Em passeios, a ordem soma à distância a fama, medida por em quantas línguas o OpenStreetMap traz o nome | Só pela distância, quem visitava São Paulo recebia prédios comerciais como pontos famosos; a fonte não tem notas nem visitas |
| 2026-12-29 | turismo | Zoológico e aquário, parque de diversões e mercado viraram tipos; museus e pontos turísticos são buscados até 12 km | Eram pedidos comuns de família e turista sem tipo próprio; de Copacabana, o Museu do Amanhã ficava fora |
| 2026-12-29 | turismo | O código confere o que o modelo errou no teste: "amanhã" nunca é hoje, com chuva não há parque nem praia, e um texto que cita outro lugar é trocado | Com a IA real, os três aconteceram |
| 2026-12-29 | turismo | Comida no meio do roteiro é procurada de novo perto da parada anterior, se a opção ficar a mais de 2 km | As opções vinham de perto do hotel: o almoço ficava a uma hora do parque |
| 2026-12-29 | avaliações | O link do Google Maps busca nome, tipo e cidade; a cidade é a da lista do app a até 15 km; fora disso, vai o endereço com o mapa centrado no lugar | Nome com coordenadas não achava nada, e o nome sozinho trazia outro lugar |
| 2026-12-30 | perfil | A sugestão do mapa é escolhida no aparelho, por regras, e não pela IA | Aparece a cada abertura e troca de cidade: gastaria a cota da Groq, demoraria e mandaria dados sem a pessoa pedir |
| 2026-12-30 | perfil | O app lembra o tipo do que a pessoa abre (1 ponto), pergunta (2), guarda ou vai visitar (3); com 3 pontos vira costume. O que ela conta vale mais, e o que ela recusa nunca é sugerido | Um toque por curiosidade não é gosto |
| 2026-12-30 | perfil | Sem nada do perfil por perto, a barra diz isso; ela não completa com outra coisa | Pedido do dono do projeto: só sugerir o que combina com a pessoa |
| 2026-12-30 | perfil | Lugar adulto não conta como escolha, e a barra não repete a frase que a pessoa contou | São dados íntimos, e o mapa fica à vista de outros |
| 2026-12-30 | perfil | Teatros e centros de arte entram no mapa como ponto turístico, com limite próprio; `temas` diz o tipo fino de cada lugar | A SPEC fixa cinco categorias, e sem isso não havia teatro para sugerir |
| 2026-12-30 | perfil | Sauna, swing e strip só entram num roteiro se a pessoa falou deles | O modelo poderia usá-los para completar um pedido aberto |
| 2026-12-30 | perfil | Entre os lugares do perfil, os famosos vêm antes, pela Wikipédia e pelas línguas do nome; no roteiro, isso passa a valer também para teatros | Pedido do dono do projeto: a barra trazia a Arena B3 antes do Teatro Municipal |
| 2026-12-30 | perfil | No modo básico, contar gostos não é pedir: as sugestões vêm do perfil, um tipo por vez | "I love theater and movies" trazia só cinemas |
| 2026-12-30 | perfil | A barra tem um botão "Outra sugestão", que some quando não há outro lugar do perfil; o motivo ficou mais curto ("Gosta de…") | Pedido do dono do projeto; o botão tira largura do texto |
| 2026-12-30 | chatbot | O modelo só recebe que um lugar é voltado ao público LGBT, ou que o recebe bem, se a pessoa falou disso no pedido, na conversa ou nos gostos | Num pedido de "jantar e um bar", ele disse que o bar combinava com o "inclusive vibe" da pessoa |
| 2026-12-30 | perfil | A borda de destaque usa a mesma medida da barra de sugestão, e só aparece quando a pessoa contou ou mostrou gostos | Pedido do dono do projeto; duas medidas diferentes confundiriam |
| 2026-12-30 | detalhes | Site, telefone, Instagram, comodidades e resumo vêm do OpenStreetMap, do Wikidata e da Wikipédia | Pedido do dono do projeto; não pedem chave nem pagamento, ao contrário do Google Places e do Foursquare |
| 2026-12-30 | detalhes | Resumo só para até 40 lugares por língua, e `CONTATO` opcional no `user-agent` | A Wikimedia passou a aceitar 10 pedidos por minuto de quem não se identifica, e 200 de quem se identifica; o contato é dado de quem mantém o servidor, e só ele decide mostrá-lo |
| 2026-12-30 | perfil | A borda de destaque é um zigue-zague, com pontas do mesmo tamanho em toda bolha | Pedido do dono do projeto: quem é daltônico distingue pela forma |
| 2026-12-30 | chatbot | A Groq é a única IA do app; saem `ANTHROPIC_API_KEY`, `CHAT_MODEL` e o código que chamava a Anthropic (T10) | Pedido do dono do projeto: `/v1/roteiro` já responde a tudo, e `/v1/assistente` só é usada sem chave ou sem cota, no modo básico |
| 2026-12-30 | readme | O selo de CI sai dos READMEs até o GitHub voltar a entregar máquinas; os workflows não mudam | O job fica em "Waiting for a runner", e o selo mostrava falha sem nenhum teste ter falhado |
| 2026-12-30 | T13 | A fonte do lugar sai do começo do id (`osm-`, `tm-`); lugar de demonstração é sempre da fonte `demo` | O servidor não manda a fonte num campo próprio, e assim o contrato da API não muda |
| 2026-12-30 | T13 | Em demonstração a lista só mostra favoritos de demonstração; fora dela, só os reais. Os outros continuam guardados | Dados de demonstração nunca se misturam aos reais |
| 2026-12-30 | T13 | O favorito guarda também o crédito da foto; horário, programação e contatos ficam de fora | A licença da foto exige o crédito; o resto envelheceria |
| 2026-12-30 | T13 | A distância é medida do centro do mapa, que é a pessoa ou a cidade escolhida | É a mesma distância do resto do app |
| 2026-12-30 | T13 | Favorito guardado sem a marca adulto não é lido, e a lista mostra erro | Ele poderia aparecer para quem escondeu esses lugares |
| 2026-12-30 | T13 | Onde os atalhos da pesquisa não cabem, o de favoritos vira um coração no lugar da lupa | Com texto a 200% e teclado aberto, a lista ficaria sem acesso |
| 2026-12-30 | T13 | Favoritar não conta como escolha na memória do assistente | O plano não pede, e a memória mudaria as sugestões sem aviso |
| 2026-12-30 | T13 | Ao levar o mapa a um favorito adulto, o cabeçalho diz "Lugar guardado", e não o nome | O nome continuaria na tela depois de a pessoa esconder os lugares adultos |
| 2026-12-30 | T13 | O atalho de favoritos aparece também na escolha de cidade | Sem localização não há barra de pesquisa, e a lista ficaria sem acesso |
| 2026-12-30 | T13 | App com `DEMO=false` ligado a um servidor em demonstração só mostra esses favoritos depois de carregar os lugares | Só a resposta diz que o servidor está em demonstração; na dúvida, valem os reais |
| 2027-01-01 | T14 | Montado de onde a pessoa está, o roteiro começa na primeira parada; montado numa cidade escolhida, parte do centro dela | O plano proíbe contar com a localização de hoje, e o app promete não guardá-la |
| 2027-01-01 | T14 | O cálculo mantém as paradas que estarão abertas durante a visita, espera até 1 hora e só então troca: primeiro pelo mesmo tipo, depois por outro tipo do pedido | É o mesmo roteiro em outro dia, e não um novo |
| 2027-01-01 | T14 | Parada sem substituta sai, e a tela diz quantas saíram; só sem nenhuma parada é que nada é guardado | Um roteiro menor ainda serve, desde que isso fique claro |
| 2027-01-01 | T14 | O roteiro guarda também as paradas do pedido original, e todo recálculo parte delas | A parada que não serviu num dia volta quando o novo dia permitir |
| 2027-01-01 | T14 | O período mostrado começa na hora escolhida, mesmo que a primeira parada abra depois | É a hora que a pessoa reservou; a de cada parada aparece logo abaixo |
| 2027-01-01 | T14 | Ao reagendar, sem conexão não há cálculo | Com o horário antigo, o app poderia marcar um lugar fechado |
| 2027-01-01 | T14 | O caminho entre paradas é estimado pela distância, também nos roteiros da IA | As linhas e os horários de ônibus de hoje não valem para outro dia |
| 2027-01-01 | T14 | A hora escolhida usa o fuso que o lugar tem hoje; recalcular usa o novo, se ele mudar | O servidor só informa o fuso atual; perto do horário de verão pode haver 1 hora de diferença |
| 2027-01-01 | T14 | Roteiro com lugar adulto escondido aparece como "Roteiro indisponível", com dia e hora, e pode ser recalculado ou apagado | Ele ocupa o horário, e sumir faria o aviso de choque parecer defeito |
| 2027-01-01 | T14 | Roteiros de demonstração e reais não aparecem juntos nem se chocam | Dados de demonstração nunca se misturam aos reais |
| 2027-01-01 | T14 | "Meus roteiros" fica em Explorar, ao lado de "Minhas viagens" | É onde já está o que a pessoa planejou |
| 2027-01-01 | T15 | A folha de envio lista as paradas, e cada toque abre uma no calendário | O Android só abre o editor com um evento de cada vez |
| 2027-01-01 | T15 | No iOS 16 ou anterior, o app diz que não dá para enviar | Ali a tela do sistema só abre com acesso de leitura à agenda, que o plano proíbe pedir |
| 2027-01-01 | T15 | O roteiro guarda quais paradas foram abertas no calendário, com a hora | É o que permite avisar de repetição e de evento antigo depois de reagendar |
| 2027-01-01 | T15 | Evento de demonstração leva "Demonstração:" no nome | Fora do app não há selo, e o lugar pareceria real |
| 2027-01-01 | T15 | Pacote `add_2_calendar`, sem nenhuma permissão | Abre a tela do sistema nos dois aparelhos; um canal próprio no iOS não poderia ser compilado aqui |
| 2027-01-01 | T15 | Se o app não consegue anotar o envio, manda conferir o calendário, e não tentar de novo | O evento já foi aberto, e repetir criaria outro |
| 2027-01-01 | T16 | O servidor responde que há um favorito que cabe, e o app repete o pedido com a resposta | Só ele sabe as etapas, o horário e o raio do pedido em texto livre; custa uma ida a mais ao modelo |
| 2027-01-01 | T16 | O app manda ao servidor do Kairos os ids de até 200 favoritos visíveis; a IA não sabe que são favoritos | Só assim dá para garantir ou excluir um; os escondidos não saem do aparelho |
| 2027-01-01 | T16 | Ajustar um roteiro da conversa mantém a resposta dele, sem perguntar | O plano só pede a pergunta em roteiro novo |
| 2027-01-01 | T16 | No ajuste, os favoritos vêm antes, mas não são obrigatórios | A pessoa pode estar pedindo para trocar justo o favorito |
| 2027-01-01 | T16 | Ao reagendar, se nenhum favorito abre no dia, o app avisa e oferece seguir sem eles, só naquele cálculo | O plano proíbe trocar em silêncio, e a resposta original não muda |
| 2027-01-01 | T16 | Um lugar do roteiro "sem favoritos" que virou favorito depois continua nele ao reagendar | A pessoa gostou dele ali: tirá-lo seria o contrário do que ela quer |
| 2027-01-01 | T17 | A surpresa é sempre montada pelas regras do app, com ou sem IA | O que fica de fora não pode depender do modelo, e o resultado é o mesmo sem internet para a IA |
| 2027-01-01 | T17 | Sem dois lugares em 3 km, procura dois em 5 km; só depois aceita um | O padrão são duas paradas, e o plano permite ampliar uma vez |
| 2027-01-01 | T17 | 10 km só quando a pessoa toca em "até 10 km" | O plano limita a 5 km a ampliação automática e pede que se ofereça mudar a distância |
| 2027-01-01 | T17 | Pela surpresa, abrir o lugar ou tocar em "Como chegar" não conta na memória; agendar vale 3 pontos | O plano diz que só salvar ou agendar conta |
| 2027-01-01 | T17 | Se favoritos ou viagens não abrem, a surpresa não é montada | Um lugar conhecido poderia aparecer como novidade |
| 2027-01-01 | T17 | Favoritos adultos escondidos também ficam de fora da surpresa, sem ser citados | Só servem para excluir, e nada sobre eles aparece |
| 2027-01-01 | T17 | O que a pessoa disse não gostar também fica de fora | Surpresa não é ignorar o que ela já recusou |
| 2027-01-01 | T17 | O app manda `raio` e `alemDe` só na surpresa; `alemDe` é novo no servidor | O limite de 40 por categoria acabava antes dos 3 km num centro denso, e ampliar não trazia nada novo |
| 2027-01-01 | T17 | Agendar ou reagendar uma surpresa só troca uma parada por outra novidade; sem nenhuma, a parada sai | Um lugar de viagem ou de costume entraria como consolo |
| 2027-01-01 | T17 | Com os adultos desligados, toda resposta da conversa que tem um deles some e dá lugar a um aviso | Ela foi montada quando a opção estava ligada; vale para roteiros e sugestões também |
| 2027-01-01 | T17 | Quem costuma ir a pontos turísticos não recebe nenhum lugar dessa categoria, menos teatro | A tela chama todos de ponto turístico, e o motivo se contradiria |
| 2027-01-01 | T17 | Sem rede para ir mais longe, mostra o único lugar de perto, sem aviso | O lugar serve, e "Outra surpresa" tenta a rede de novo |
| 2027-01-01 | T18 | Pacote `speech_to_text`, com o registro de depuração desligado e sem Bluetooth | Usa o serviço de voz do próprio aparelho, sem chave nem servidor; o Bluetooth pediria mais uma permissão |
| 2027-01-01 | T18 | A voz é uma funcionalidade própria (`features/voz`), ligada ao campo de busca em `app/` | A T19 usa a mesma, e uma funcionalidade só pode importar o `domain` de outra |
| 2027-01-01 | T18 | O texto parcial aparece só na folha; o campo muda quando a fala termina | Cancelar não precisa desfazer nada |
| 2027-01-01 | T18 | Recusada a permissão, o app não a pede de novo até ser reaberto, e mostra sempre o caminho dos ajustes | O Android não diz com segurança se a recusa é para sempre, e o caminho serve para os dois casos |
| 2027-01-01 | T18 | A gravação para sozinha com 4 s de silêncio ou 30 s no total | O iOS não avisa que a pessoa parou de falar |
| 2027-01-01 | T18 | O texto que está sendo reconhecido não é lido pelo leitor de tela | O microfone ouviria a voz do leitor |
| 2027-01-01 | T18 | As ligações ao aparelho saíram de `app.dart` para `aparelho.dart` | O arquivo ia passar de 400 linhas |
| 2027-01-01 | T18 | Falou, parou e nada foi reconhecido: o app espera 4 s pelo texto; com texto parcial, 2,5 s | O pacote não diz de qual captura é um resultado; esperar reduz a chance de ele cair na seguinte |
| 2027-01-01 | T18 | Deitado em 640x360 com o teclado aberto, a lupa, o microfone e o botão de limpar deixam pouco espaço, e o texto rola no campo | Todos são necessários ou ajudam, e é uma tela rara |
| 2027-01-01 | T18 | "Quero uma surpresa para hoje" e "para mim" passam a ser pedidos (correção da T17) | O "para" só indica outra pessoa quando não vem seguido de tempo ou de "mim" |
| 2027-01-01 | T19 | O ditado entra depois do que já estava escrito, em vez de substituir | Permite ditar em partes, e nada digitado se perde |
| 2027-01-01 | T19 | O que passa de 500 caracteres é cortado na última palavra que cabe | O servidor recusa mais que isso, e um aviso sob o campo diz que parte ficou de fora |
| 2027-01-01 | T19 | O microfone só abre de novo depois que a folha anterior termina de fechar | A captura cancelada ainda existe durante a animação, e a folha nova a herdaria |
| 2027-01-01 | T19 | "Surpresa para amanhã" começa às 14:00 e "à noite" às 19:00 (correção da T17) | São os mesmos horários que o app já oferece quando não acha nada |
| 2027-01-01 | T20 | Postgres, pelo pacote `postgres` | É relacional, tem oferta gratuita e o pacote é Dart puro: o servidor continua num só executável |
| 2027-01-01 | T20 | Os testes do Postgres ficam em `server/test_banco`, fora do `verify.sh` | A verificação roda sem banco, e um teste pulado esconderia a falta dele; as mesmas regras rodam na memória em `test/` |
| 2027-01-01 | T20 | As regras ficam em `Comentar`, e o banco só guarda | As mesmas regras valem nos testes e no Postgres, e trocar de banco não as muda |
| 2027-01-01 | T20 | Três denúncias ocultam, e restaurar encerra as anteriores | Senão a primeira denúncia depois da revisão ocultaria o comentário de novo |
| 2027-01-01 | T20 | `GET /v1/moderacao/comentarios` lista os ocultos | Sem isso, quem modera não teria como achar os comentários a revisar |
| 2027-01-01 | T20 | Apagar limpa o apelido e o texto e mantém a linha | Um envio repetido por falha de rede traria de volta o que a pessoa apagou |
| 2027-01-01 | T20 | Quem teve o comentário ocultado pode apagá-lo e publicar outro | Apagar é direito da pessoa, e o novo também pode ser denunciado |
| 2027-01-01 | T20 | 20 identidades novas por dia por IP | Três identidades ocultam um comentário; mais que isso atrapalharia quem divide a mesma rede |
| 2027-01-01 | T20 | O servidor não confere se o lugar existe, só o formato do id | Exigiria uma consulta ao OpenStreetMap por comentário |
| 2027-01-01 | T20 | A `docs/SPEC.md` ainda deixa avaliações de usuários fora da versão | Só o responsável pode mudá-la; o plano v2 pede os comentários |
| 2027-01-01 | T20 | O filtro de endereços deixa passar "exemplo . com" e "Exemplo.Com" | Fechar tudo recusaria frases comuns sem espaço depois do ponto; o app não abre endereços de comentários, e há denúncia |
| 2027-01-01 | T20 | Os limites ficam na memória e recomeçam com o servidor | Há uma cópia só do servidor, e guardá-los exigiria gravar o IP |
| 2027-01-01 | T20 | "Surpresa para mais tarde" usa o próximo horário oferecido, 14:00 ou 19:00 (correção da T17) | São os mesmos horários que o app já oferece quando não acha nada |
| 2027-01-01 | T21 | A identidade dos comentários só nasce quando a pessoa publica ou denuncia, e fica no cofre do sistema (`flutter_secure_storage`) | Ler não deve criar nada no servidor, e o segredo é o que prova de quem é o comentário |
| 2027-01-01 | T21 | Se o cofre não abrir, o envio falha em vez de criar outra identidade | Trocar a identidade tiraria da pessoa os comentários dela |
| 2027-01-01 | T21 | O rascunho de um comentário novo dura enquanto o app está aberto; o de uma edição, enquanto a folha está aberta | Cancelar uma edição não pode guardar nada, e ninguém pediu rascunho entre sessões |
| 2027-01-01 | T21 | Sem conexão, mostra até 20 comentários dos últimos 30 lugares abertos | Basta para consultar, e o aparelho não acumula sem fim |
| 2027-01-01 | T21 | O próprio comentário aparece primeiro, fora da ordem da lista | A pessoa o encontra sem percorrer as páginas |
| 2027-01-01 | T21 | O app não lembra, ao reabrir o lugar, o que a pessoa já denunciou | O servidor aceita a repetição sem contar duas vezes |
| 2027-01-01 | T21 | Dois comentários de exemplo no Bar do Pátio, com o selo | Mostra a lista na demonstração; os outros lugares mostram o estado vazio |
| 2027-01-01 | T21 | Editar e apagar nunca criam outra identidade: sem a de quem escreveu, o app diz que o comentário continua público | Uma identidade nova não é a da pessoa, e o app diria que apagou o que ainda está no ar |
| 2027-01-01 | T21 | No Android, o cofre não se apaga quando falha (`resetOnError: false`); se quebrar de vez, só reinstalar volta a deixar comentar | O padrão do pacote trocaria a identidade sem avisar |
| 2027-01-01 | T22 | O widget fala com o app por um canal próprio, sem o pacote `home_widget` | O pacote traz o WorkManager, que acrescenta permissões, e a T22 não aceita nenhuma nova |
| 2027-01-01 | T22 | O app guarda até 20 roteiros permitidos, já escritos; o widget escolhe o primeiro que não terminou | Ele troca de roteiro sozinho, sem acordar o app, e um lugar escondido nem chega aos dados dele |
| 2027-01-01 | T22 | Se os roteiros não abrirem, o widget mostra os atalhos | Manter o antigo poderia mostrar um roteiro apagado ou escondido |
| 2027-01-01 | T22 | Ao trocar a língua do aparelho com o app fechado, o roteiro no widget só muda quando ele abrir; até lá, pode haver as duas línguas | O texto vem pronto do app, e a alternativa repetiria as regras em Kotlin |
| 2027-01-01 | T22 | Com letra muito grande e título longo, o widget corta a primeira parada | A data e o selo importam mais, o leitor de tela recebe tudo e dá para aumentar o widget |
| 2027-01-01 | T22 | Tocar no widget fecha o que outro app tiver aberto por cima do Kairos na mesma tarefa | Sem isso poderia haver duas cópias do Kairos, e a antiga regravaria roteiros já apagados |
| 2027-01-01 | T23 | Os fontes do widget do iOS ficam fora do `Runner.xcodeproj` até alguém ligá-los num Mac | Sem Xcode não dá para conferir; um alvo escrito à mão poderia quebrar a compilação do app de iOS |
| 2027-01-01 | T23 | A linha do tempo do widget do iOS tem uma entrada no fim de cada roteiro | O próximo assume na hora, sem acordar o app nem gastar atualizações do sistema |
| 2027-01-01 | T23 | A tarefa continua em aberto | O plano exige build, assinatura, App Group e toques vistos no iOS, e não há Mac |
| 2027-01-01 | T23 | No iOS, o roteiro é marcado como privado e a extensão pede proteção de dados | A Visão Hoje mostra widgets da tela inicial com o aparelho bloqueado, e a T23 não quer o roteiro ali |
| 2027-01-01 | T24 | As correções do QA da T23 estão na branch da T24 | O projeto não permite mover branches, e a T24 já estava aberta |
| 2027-01-01 | T24 | O percurso completo usa serviços falsos também no emulador | Calendário, voz e servidor reais pedem conta, fala e banco; cada um foi visto à parte, como diz a conferência |
| 2027-01-01 | T24 | Com +18 proibido, as viagens também escondem o lugar adulto, sem tirá-lo da viagem | O filtro vale em todo o app; a cópia guardada perdia a marca adulto, e agora a mantém |
| 2027-01-01 | T24 | Lugar adulto guardado em viagem antes desta correção continua visível até ser guardado de novo | A marca não foi gravada na época, e adivinhar pelo nome ou pela categoria seria inventar |
| 2027-01-01 | T24 | Recalcular um roteiro "sem favoritos" mantém uma parada que virou favorita depois | A resposta vale para a escolha das paradas; trocar uma que a pessoa já aceitou seria surpresa |
| 2027-01-01 | README | A imagem dos comentários vem da demonstração, com o selo na tela; as outras usam lugares reais | Comentário de exemplo num lugar real pareceria opinião de alguém |
| 2027-01-01 | T25 | Login opcional entra no escopo, embora `docs/SPEC.md` o liste como fora | O plano em `docs/autentificacao.md` pede; a spec só pode ser mudada à mão |
| 2027-01-01 | T25 | Contas no Firebase Authentication, plano Spark, só com e-mail e senha | É gratuito, não pede meio de pagamento e cuida de senha, sessão e e-mails |
| 2027-01-01 | T25 | Cotas do Spark lidas em 2027-01-01: 3.000 usuários ativos por dia, 100 contas novas por hora por IP, 1.000 e-mails de confirmação e 150 de recuperação de senha por dia | De firebase.google.com/docs/auth/limits, que não traz data e avisa que pode mudar; a de usuários por dia é citada para o Identity Platform |
| 2027-01-01 | T25 | A configuração do Firebase vem por `--dart-define`, sem `google-services.json` | Nada do projeto de ninguém fica no repositório; o app compila sem ela |
| 2027-01-01 | T25 | `AUTH_PROVEDOR=firebase` com valores faltando mostra erro de configuração; vazio, o app segue sem contas | Quem pediu contas precisa saber que errou; quem não pediu não perde nada |
| 2027-01-01 | T25 | Na demonstração, as contas ficam na memória e somem ao fechar o app | Guardar uma senha, mesmo de mentira, não vale o risco |
| 2027-01-01 | T26 | A senha nova precisa de 8 caracteres, sem exigir símbolos | Tamanho protege mais que regra de símbolo; o Firebase aceitaria 6 |
| 2027-01-01 | T26 | Sair da tela no meio do envio não desfaz o cadastro ou o login, só não mexe na tela seguinte | O pedido já saiu do aparelho, e a tela Conta mostra como ficou |
| 2027-01-01 | T26 | O rótulo dos campos da conta fica em cima, e não dentro | Com letra a 200%, dentro do campo ele era cortado |
| 2027-01-01 | T27 | 60 s entre e-mails do mesmo tipo, contados só na memória do app | Protege a cota gratuita (150 de senha e 1.000 de confirmação por dia); o Firebase tem o próprio limite para quem reabre o app |
| 2027-01-01 | T27 | Sem confirmar o e-mail, quem entrou lê, mas não publica, edita, apaga nem denuncia | Mesma regra para toda escrita; o app confere com o provedor antes de recusar |
| 2027-01-01 | T27 | Recuperar a senha responde sempre a mesma frase | Não revela quem tem conta |
| 2027-01-01 | T27 | O e-mail digitado passa para a recuperação fora do endereço da rota | Endereços podem ir para registros |
| 2027-01-01 | T27 | Na demonstração, tocar em "Já abri o link" confirma o e-mail | Nenhum e-mail é enviado, e o aviso da tela diz isso |
| 2027-01-01 | T28 | Quem está na conta escreve sempre por ela; sem token, o envio falha em vez de sair pelo aparelho | Publicar sob outra identidade sem avisar deixaria o comentário fora da conta |
| 2027-01-01 | T28 | Um 401 renova o token uma vez; no segundo, o app sai da conta e avisa, sem apagar o rascunho | Evita laço de pedidos e perda de texto |
| 2027-01-01 | T28 | Trocar de conta apaga do aparelho as leituras de comentários e o apelido, mas não a identidade anônima | O apelido repetido ligaria uma pessoa à outra; a identidade é a única prova dos comentários anônimos |
| 2027-01-01 | T28 | As telas com senha usam `FLAG_SECURE` no Android; no iOS não há equivalente, e o campo escondido basta | Aceite pede a senha fora de capturas |
| 2027-01-01 | T28 | Com a sessão recusada ou as contas desligadas no servidor, a leitura segue sem identificação | Ler não depende de conta |
| 2027-01-01 | T29 | O token do Firebase é conferido com `pointycastle` e um leitor próprio de JWT, com RS256 fixo | Evita o SDK de administração, que pede chave de serviço; aceitar o algoritmo do token permitiria forjar um |
| 2027-01-01 | T29 | A conta vira um HMAC do id do Firebase com `SEGREDO_DE_CONTA` | Quem ler o banco não descobre de quem é; trocar o segredo separa as contas dos comentários |
| 2027-01-01 | T29 | Token de conta que não vale responde 401 também na leitura; credencial de aparelho que não vale segue como nenhuma | O app precisa saber que deve renovar o token |
| 2027-01-01 | T29 | Com o Google fora do ar, chaves já guardadas continuam valendo depois do prazo | Uma queda do Google não derruba quem já usava; sem chave guardada, 503 |
| 2027-01-01 | T29 | Chave desconhecida busca de novo no máximo uma vez por minuto | Ids inventados não fazem o servidor pedir sem parar |
| 2027-01-01 | T30 | O vínculo é uma tabela de aparelho para conta; os comentários guardam quem os escreveu | Nada é reescrito: dois no mesmo lugar não brigam com a regra de um por pessoa, e repetir é inofensivo |
| 2027-01-01 | T30 | Levar os comentários para a conta não tem volta | Devolver exigiria outra credencial; a tela avisa antes |
| 2027-01-01 | T30 | A pergunta aparece na tela Conta, e não num aviso sobre o mapa; "Agora não" deixa só o botão | É onde a pessoa está ao entrar ou confirmar o e-mail, e não interrompe o uso |
| 2027-01-01 | T30 | A conta e os aparelhos dela valem uma denúncia, mesmo as feitas antes do vínculo | Senão a mesma pessoa contaria duas ou três vezes para ocultar |
| 2027-01-01 | T31 | Excluir apaga primeiro no servidor e por fim o login | Ao contrário, uma falha no meio deixaria comentários que ninguém mais poderia apagar |
| 2027-01-01 | T31 | O servidor só exclui com a senha digitada há menos de 5 minutos, pelo `auth_time` do token | Um token roubado não basta para apagar tudo |
| 2027-01-01 | T31 | A conta excluída é lembrada por 30 dias, pelo pseudônimo | O token vale até uma hora depois; guardar para sempre seria dado sem uso |
| 2027-01-01 | T31 | As denúncias da conta excluída ficam, com autoria sorteada | Não desfaz a moderação nem identifica a pessoa |
| 2027-01-01 | T31 | Com o servidor fora do ar ou sem comentários ligados, a conta não é excluída | O app não tem como saber se há comentários dela guardados; melhor tentar de novo do que deixá-los para trás |
| 2027-01-01 | T32 | Contas só no Firebase Authentication, plano Spark, com e-mail e senha | Não pede meio de pagamento; SMS, SMTP, domínio e outros provedores custam ou trazem configuração a mais |
| 2027-01-01 | T32 | O login é opcional: só os comentários mudam com ele | O app já funcionava sem conta, e favoritos, viagens e memória continuam só no aparelho |
| 2027-01-01 | T32 | Cota esgotada é mostrada como erro, sem fila nem reenvio automático | No Spark não há cobrança; insistir gastaria a cota das outras pessoas |
| 2027-01-01 | T32 | O "próximo" do teclado pula o botão de mostrar a senha | No emulador ele parava nele, e a tecla seguinte mostrava a senha |
| 2027-01-01 | T32 | A versão final do Android não escreve mensagens de informação no registro | A biblioteca do Firebase punha ali o e-mail de quem entra; a de depuração continua a pôr |
| 2027-01-01 | T32 | Com conta, o app manda também a credencial do aparelho, em `x-aparelho` | Quem tocou "Agora não" seguia dono do que escreveu antes, mas o servidor o tratava como outra pessoa |
| 2027-01-01 | T32 | Exclusão pela metade responde `conta_excluida`, e o app não sai da conta | Sair e entrar de novo virava um ciclo; agora a mensagem manda repetir a exclusão |
| 2027-01-01 | T32 | O rascunho de quem teve a sessão vencida some se outra conta entrar | O texto de uma pessoa aparecia para a outra |
| 2027-01-01 | T32 | Fica aceito: um envio anônimo simultâneo à exclusão pode deixar um comentário sem dono | Exige vincular, excluir e enviar no mesmo instante; travar todo envio anônimo custaria mais, e a moderação pode apagá-lo |
| 2027-01-01 | assistente | Quem responde à pergunta do transporte recebe o roteiro que tinha pedido: o servidor retoma a mensagem anterior | Sozinha, "Transporte público" parecia assunto novo ao modelo, que dizia "entendido" e parava |
| 2027-01-01 | assistente | Resposta vazia do modelo vira "Não entendi" | O app mostrava um balão sem texto |
| 2027-01-01 | mapa | Durante o gesto as bolhas ficam presas ao mapa, e a arrumação só é refeita a cada 72 dp, a cada 0,3 de zoom ou quando ele para | Refeita a cada quadro, elas saltavam até 184 dp e piscavam; por instantes, duas podem se encostar |
| 2027-01-01 | conta | Sem conta, o app convida a entrar uma vez por abertura, só depois do mapa, com "Agora não" e "Não mostrar de novo" | Pedido de quem dirige o projeto; a conta segue opcional, e quem acabou de sair dela não é convidado |
| 2027-01-01 | conta | O convite que chega com a pessoa digitando não aparece nessa abertura | Com a sessão lenta, ele fechava o teclado no meio da pesquisa |
| 2027-01-01 | README | A gravação encurta a espera pela IA, e a legenda diz isso | A resposta levou uns 20 s; sem corte, ela seria quase só espera |
| 2027-01-01 | README | A gravação da tela virou WebP animado em vez de GIF | Com o movimento novo, o GIF tinha 6,5 MB, e o limite por arquivo é 2 MB |
| 2027-01-01 | lembretes | Os roteiros agendados avisam por notificação local, um dia e duas horas antes | Pedido de quem dirige o projeto; a SPEC exclui notificação push, e esta não usa servidor nem push |
| 2027-01-01 | lembretes | O aviso não tem hora exata, e o Android pode atrasá-lo até cerca de 1 h; por isso são duas horas antes, e não uma | A hora exata pede outra permissão, que o Android reserva a alarmes e agendas |
| 2027-01-01 | lembretes | A permissão é pedida ao agendar um roteiro ou ao ligar a opção, nunca ao abrir o app | É quando a pessoa entende para que serve |
| 2027-01-01 | lembretes | Roteiro com lugar adulto escondido não avisa | A notificação aparece para quem olhar a tela, como o widget |
| 2027-01-01 | lembretes | O `compileSdk` passou a 37 e as datas do Java 8 são convertidas para aparelhos antigos | O `flutter_local_notifications` exige as duas coisas |
| 2027-01-01 | conta | O app diz ao Firebase o idioma da pessoa antes de cada e-mail | Sem isso, ele sai no idioma do projeto |
| 2027-01-01 | conta | Nome do remetente, SMTP e domínio dos e-mails ficam no console do Firebase, com os passos em COMO_RODAR | O app não controla o remetente; SMTP por um Gmail próprio é grátis, e nenhuma opção garante a caixa de entrada |
| 2027-01-01 | README | As telas com senha foram capturadas numa versão temporária sem o bloqueio de capturas, que não entrou no repositório | No app instalado, elas saem pretas |
| 2027-01-01 | lembretes | Ao abrir o app, o aviso vencido há menos de 1 h que ainda não apareceu é mostrado na hora | Remarcar tudo apagava o que o Android estava atrasando |
