<div align="center">

# Kairos

**O que vale a pena fazer perto de mim, agora?**

Um mapa vivo dos lugares ao seu redor e um assistente que transforma poucas palavras em um roteiro que funciona de verdade.

![Flutter](https://img.shields.io/badge/Flutter-3.50-2D6B98?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-app_e_servidor-2D6B98?logo=dart&logoColor=white)
![Testes](https://img.shields.io/badge/testes_automatizados-1209-2D6B98)
![Arquitetura](https://img.shields.io/badge/Clean_Architecture-verificada_por_script-262C37)

A Groq roda a IA dentro do app. O Claude Code foi a ferramenta usada para construir o app, sob minha direção — não é dependência em tempo de execução. [Veja a minha parte](#como-foi-feito-e-a-minha-parte).

**[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/)** · [Read in English](README.md)

<img src="docs/media/kairos.webp" width="300" alt="Gravação da tela: bolhas flutuando no mapa, um teatro favoritado cuja bolha ganha um coração, as bolhas acompanhando o mapa no zoom e ao arrastar, e a IA montando jantar e bar a partir de uma frase">

<sub>Gravado em um emulador Android no centro de São Paulo, com lugares reais. Sem telas simuladas.<br>
O roteiro vem da IA de verdade, no servidor hospedado. A espera pela resposta, de uns 20 segundos, foi encurtada.</sub>

</div>

## De onde veio a ideia

Eu estava viajando em São Paulo e queria um jeito mais simples de descobrir o que fazer e onde, sem uma busca no Google para cada dúvida. O Kairos junta isso em um só lugar: o que há por perto, o que está aberto e como chegar.

## O que ele faz

- **Bolhas vivas.** Bares, restaurantes, cinemas, baladas e pontos turísticos reais flutuam ao seu redor. Quanto mais perto, maior a bolha. Elas acompanham o mapa no zoom e ao arrastar, e depois deslizam até o lugar. Elas param quando o aparelho pede menos movimento.
- **Só fatos.** Horário, endereço, site e fotos vêm de dados abertos. Quando algo não é conhecido, o app diz isso em vez de adivinhar.
- **Busca por intenção.** "bar aberto agora" funciona, em português e em inglês.
- **Roteiro a partir de uma frase.** "Hoje quero fazer algo diferente" vira paradas com horário, trajeto entre elas e a volta.
- **Sugestões com a sua cara.** Uma barra no mapa sugere um lugar cada vez que você abre o app ou troca de cidade, pelo que você contou ao assistente e pelos lugares que costuma escolher. Se você gosta de teatro, ela procura teatros, os mais conhecidos primeiro. Um toque traz outra.
- **Favoritos.** Toque no coração de um lugar: a bolha dele também ganha um coração, e você o reencontra pela barra de pesquisa, mesmo sem conexão.
- **Roteiros agendados.** Escolha outro dia para um roteiro: o Kairos confere os horários desse dia, troca o que estiver fechado e guarda no calendário do app. Antes de montar, pergunta se deve usar seus favoritos. Cada parada também pode ir para o calendário do celular.
- **Lembretes.** Uma notificação um dia e duas horas antes de cada roteiro agendado; tocar nela abre o roteiro. Quem avisa é o próprio aparelho, sem servidor, e dá para desligar nas configurações.
- **Me surpreenda.** Dois lugares fora do seu costume: sem favoritos, sem lugares guardados em viagens ou já visitados e sem os tipos que você mais escolhe. Diga "sem restaurante" e eles ficam de fora pelo resto da conversa. O motivo é dito em fatos.
- **Lugares visitados.** Toque em "Já fui aqui" num lugar e ele entra no seu histórico, em Explorar. O app nunca deduz isso da sua localização, e o histórico fica só no celular.
- **Transporte por cidade.** Escolha outra cidade e o assistente pergunta como você se desloca nela, e depois lembra. Uma opção nas configurações desliga isso.
- **Limpar a conversa.** Um toque recomeça, e também esquece os gostos, as recusas e as escolhas do roteiro daquela conversa.
- **Comentários.** Leia o que dizem de um lugar e deixe o seu, só com um apelido. Edite ou apague quando quiser, denuncie o de outra pessoa e releia os últimos sem conexão.
- **Conta opcional.** Tudo funciona sem ela: o app convida a entrar ao abrir, e dá para desligar o convite. Com e-mail e senha, os seus comentários valem em qualquer celular, e dá para levar os que você já tinha escrito. Excluir a conta apaga todos eles.
- **Widget na tela inicial (Android).** O próximo roteiro à vista, ou atalhos para o mapa e os favoritos. Não usa rede nem precisa de permissão. A versão de iOS está escrita, mas ainda não foi compilada nem testada.
- **Busca por voz.** Toque no microfone e diga o que quer. Quem transforma em texto é o serviço de voz do próprio aparelho; o Kairos nunca guarda o áudio. No assistente, o mesmo microfone preenche a mensagem, e você confere antes de enviar.
- **Viagens.** Explore outra cidade e guarde lugares. Tudo fica no celular.
- **Inglês e português.** O app segue a língua do aparelho, e o assistente também.

| Mapa, com um favorito | Lugar e favorito | Busca |
|:---:|:---:|:---:|
| <img src="docs/media/map.webp" width="200" alt="Mapa com bolhas de lugares, uma delas com o coração de favorito, e uma barra de sugestão"> | <img src="docs/media/place.webp" width="200" alt="Detalhes de um teatro favoritado"> | <img src="docs/media/search.webp" width="200" alt="Resultados da busca por cinema, com o filtro de favoritos e o microfone"> |

| Roteiro | Agendado para outro dia | Comentários (demonstração) |
|:---:|:---:|:---:|
| <img src="docs/media/itinerary.webp" width="200" alt="Roteiro com um restaurante e um bar"> | <img src="docs/media/scheduled.webp" width="200" alt="Roteiro agendado para o dia seguinte, com uma parada trocada"> | <img src="docs/media/comments.webp" width="200" alt="Comentário em um lugar fictício da demonstração"> |

| Lembrete | Tema escuro | Widget do Android |
|:---:|:---:|:---:|
| <img src="docs/media/reminder.webp" width="200" alt="Notificação do Android sobre um roteiro agendado para o dia seguinte"> | <img src="docs/media/map-dark.webp" width="200" alt="Mapa no tema escuro"> | <img src="docs/media/widget.webp" width="200" alt="Widget com o próximo roteiro"> |

<sub>Lugares reais, menos na imagem dos comentários: ela vem da demonstração, com um cinema fictício e um comentário de exemplo, ambos com selo. No roteiro agendado, o bar foi trocado por outro quando o novo dia foi conferido.</sub>

## Uma IA que não consegue inventar um lugar

Modelos de linguagem são bons em entender pessoas e ruins em saber se um bar está aberto. Por isso, cada lado faz só o que sabe fazer bem:

```mermaid
flowchart LR
    U["'Algo diferente hoje à noite'"] --> M1["O modelo entende<br>o pedido"]
    M1 --> C["O código busca<br>lugares reais"]
    C --> H1{{"Gancho: tira os fechados<br>e os adultos"}}
    H1 --> M2["O modelo escolhe entre<br>as opções reais"]
    M2 --> H2{{"Gancho: descarta o que<br>não está na lista"}}
    H2 --> P["O código põe horários,<br>trajetos e a volta"]
    M1 -.-> S{{"Gancho: gosto sensível?<br>Pergunta antes de guardar"}}
    S -.-> D[("Memória, só<br>no celular")]
```

- O modelo responde em um esquema JSON estrito e só pode escolher entre os IDs que recebe. Horários e trajetos são calculados pelo código.
- **A memória é da pessoa.** Os gostos ficam no celular e podem ser apagados um a um. A sugestão do mapa também é calculada ali, por regras, sem IA. Os sensíveis, como religião, saúde ou orientação sexual, só são guardados depois de um sim.
- **A posição exata nunca chega ao modelo.** Os serviços de transporte a recebem arredondada a cerca de 100 m.
- **Sem IA, continua funcionando.** Sem chave, sem cota ou sem IA, o app responde pelas próprias regras e avisa na tela.

## Arquitetura

Um repositório com o app em Flutter e o servidor em Dart. Os dois seguem Clean Architecture, organizada por funcionalidade no app.

```mermaid
flowchart TB
    subgraph App["App Flutter (Android e iOS)"]
        P["presentation<br>telas, widgets, view models"] --> A["application<br>casos de uso"]
        A --> DO["domain<br>regras puras e contratos"]
        DA["data<br>HTTP, armazenamento, sensores"] --> DO
    end
    subgraph Server["Servidor Dart (shelf)"]
        HT["http<br>validação, limites, tempo real"] --> SA["application"]
        SA --> SD["domain"]
        SDA["data<br>um adaptador por fonte"] --> SD
    end
    DA <-->|"JSON e server-sent events"| HT
    SDA --> OSM["OpenStreetMap<br>Wikimedia Commons<br>Wikidata · Wikipédia"]
    SDA --> TR["Transitous<br>TomTom"]
    SDA --> AI["Groq<br>modelo de pesos abertos"]
    SDA --> PG[("Postgres<br>só os comentários")]
```

| Decisão | Por quê |
|---|---|
| Regras de camada conferidas por script | Um import na direção errada reprova o build, e a arquitetura não se desgasta |
| Chaves só no servidor | Nada secreto pode ser extraído do app |
| Server-sent events, com consulta periódica de reserva | O mapa se atualiza sozinho, mesmo em redes ruins |
| Fontes atrás de um contrato | Trocar o OpenStreetMap ou o provedor de IA não mexe em nenhuma tela |
| Falhas esperadas são valores (`Result`) | Todo erro tem tela e teste, e exceção significa defeito |
| Relógio, localização e rede injetados | Os testes não usam a internet nem esperam o tempo real |

**Tecnologias:** Flutter, Riverpod, go_router, flutter_map, shelf, Postgres, Docker e GitHub Actions.

## Contas e login

A conta é opcional: serve só para os seus comentários valerem em outro celular. A senha nunca passa pelo servidor do Kairos.

| Convite | Criar conta | Entrar |
|:---:|:---:|:---:|
| <img src="docs/media/sign-in.webp" width="200" alt="Convite para criar conta ou entrar, com as opções agora não e não mostrar de novo"> | <img src="docs/media/create-account.webp" width="200" alt="Tela de criar conta, com e-mail, senha e confirmação da senha"> | <img src="docs/media/login.webp" width="200" alt="Tela de entrar, com e-mail, senha e a opção de recuperar a senha"> |

<sub>O app instalado bloqueia capturas nas telas com senha. Estas vieram de uma versão temporária, com a proteção desligada.</sub>

```mermaid
sequenceDiagram
    actor P as Pessoa
    participant A as App Kairos
    participant F as Firebase Auth (Google)
    participant S as Servidor Kairos
    participant B as Postgres
    P->>A: e-mail e senha
    A->>F: criar conta ou entrar
    F-->>A: sessão e token assinado
    F-->>P: e-mail de confirmação
    P->>F: abre o link
    A->>S: comentário + token
    S->>F: busca as chaves públicas do Google (em cache)
    S->>S: confere assinatura, projeto e validade
    S->>B: comentário + pseudônimo
    Note over S,B: Senha, e-mail e id do Firebase não são guardados
```

- **Quem faz o quê.** O Firebase guarda o e-mail e a senha e envia os e-mails. O servidor só confere o token, sozinho, e transforma o id da conta em um pseudônimo, com HMAC-SHA256 e uma chave secreta.
- **Atrás de um contrato.** A funcionalidade `conta` só conhece a interface `Autenticacao`. O Firebase é um adaptador; a demonstração e os testes usam outro, em memória, e os dois passam nos mesmos testes de contrato.
- **E-mail confirmado para comentar.** Sem isso, dá para ler, mas não publicar pela conta.
- **Nenhuma pista ao entrar.** Senha errada e e-mail desconhecido recebem a mesma mensagem, e a recuperação de senha responde igual nos dois casos. Só ao criar a conta o app diz que o e-mail já está em uso.
- **Ação delicada pede a senha de novo.** É assim ao excluir a conta, e o servidor só aceita a exclusão até 5 minutos depois da entrada.

## Segurança e privacidade

- As chaves ficam em variáveis de ambiente do servidor. Um gancho de commit procura segredos antes de cada registro.
- Limite de pedidos por pessoa, limite de tamanho e validação estrita de toda entrada.
- Texto vindo de fontes externas é tratado como dado, nunca como instrução para o modelo.
- O microfone fica ligado só enquanto você fala e para se você sair do app. O serviço de voz do aparelho pode enviar o áudio ao provedor dele, e o app diz isso antes de pedir a permissão.
- Os comentários não exigem conta: o servidor guarda só o hash do segredo de cada aparelho, e nunca o IP nem a localização.
- Com conta, o e-mail e a senha vão direto do celular ao Firebase, do Google. O servidor do Kairos nunca recebe a senha nem guarda o e-mail: fica só com um pseudônimo. Entrar não envia favoritos, viagens, roteiros, lugares visitados nem a memória.
- No Android, as telas com senha não aparecem em capturas nem gravações.
- As coordenadas não vão para os logs nem ficam guardadas no servidor.
- A busca de fotos em sites é protegida contra acesso a redes internas.

## Qualidade

- **1.242 testes automatizados:** 940 no app e 302 no servidor.
- Cobertura mínima de 80% nas regras de negócio, exigida pelo build.
- Cada regra de negócio das funções novas está [ligada ao teste que a comprova](docs/CONFERENCIA.md).
- Acessibilidade testada: texto a 200% em tela pequena, leitor de tela, contraste e menos movimento.
- Um só comando, `./scripts/verify.sh full`, confere formato, análise, arquitetura, testes e cobertura, gera o APK, percorre o app no emulador e liga o servidor.

## Como foi feito, e a minha parte

Fiz o Kairos como prova de conceito, com o [Claude Code](https://claude.com/claude-code) como par de programação. A maior parte do código foi escrita pela IA, sob a minha direção. Digo isso abertamente porque dirigi-la bem era o objetivo.

**Minhas contribuições**

- O produto: a ideia, o mapa de bolhas, as funções e o que ficou de fora
- O design original no Figma e, depois, as cores e o ícone
- As regras de trabalho da IA: especificação, limites de arquitetura, ganchos que bloqueiam ações inseguras e agentes de revisão separados ([`.claude`](.claude), [`CLAUDE.md`](CLAUDE.md))
- As decisões: dados abertos reais em vez de conteúdo inventado, IA gratuita, memória pessoal no aparelho, hospedagem
- Os testes no emulador, apontando o que não estava bom até ficar certo

**O que este projeto mostra sobre como eu trabalho**

- Levo uma ideia do esboço a um app testado, com servidor próprio.
- Trato a IA como uma ferramenta que precisa de limites, testes e revisão, tanto na construção quanto dentro do produto.
- Registro as decisões: [mais de duzentas](docs/DECISOES.md), cada uma com o motivo.

## Como rodar

Você precisa do [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou mais novo.

**Demonstração, sem servidor nem chave** (lugares fictícios, com selo na tela):

```bash
cd apps/mobile
flutter pub get
flutter run
```

**Com lugares reais**, ainda sem chave:

```bash
# terminal 1
cd server
dart pub get
dart run bin/server.dart

# terminal 2, emulador Android
cd apps/mobile
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080
```

**Com IA:** crie uma chave gratuita em [console.groq.com](https://console.groq.com/) e defina `GROQ_API_KEY` no servidor. O [`.env.example`](.env.example) lista todas as opções.

**Com comentários:** defina no servidor a `DATABASE_URL` de um banco Postgres. Sem ela, o app avisa que os comentários não estão disponíveis, e o resto funciona. `SEGREDO_DA_MODERACAO` liga a moderação.

**Com contas:** crie um projeto gratuito no Firebase (plano Spark, sem meio de pagamento) e informe os quatro valores públicos dele ao app, e `FIREBASE_PROJECT_ID` e `SEGREDO_DE_CONTA` ao servidor. Veja o [passo a passo](docs/COMO_RODAR.md#accounts-for-free) (em inglês).

**Na internet:** o [`render.yaml`](render.yaml) descreve uma publicação gratuita no Render.

Guias detalhados, em inglês, menos a arquitetura e a especificação: [como rodar](docs/COMO_RODAR.md), [API](docs/API.md), [arquitetura](docs/ARQUITETURA.md), [especificação](docs/SPEC.md), [requisitos e seus testes](docs/CONFERENCIA.md).

## Limites

- O iOS usa o mesmo código, mas ainda não rodou em um iPhone: o desenvolvimento foi em Linux.
- O Android pode atrasar um lembrete em até cerca de uma hora, porque o Kairos não pede a permissão de alarme exato.
- A busca por voz foi testada no emulador só até o início da gravação, sem uma fala de verdade. O envio de uma parada ao Google Calendar ainda precisa ser conferido num celular com conta.
- Os comentários e as contas foram testados no servidor hospedado, com banco e projeto do Firebase reais, mas ainda não entre dois celulares.
- Horários e fotos dependem do que os voluntários puseram no OpenStreetMap; muitos lugares não têm nenhum dos dois.
- Depende de serviços gratuitos com cota. É uma prova de conceito, não está pronto para muita gente.

## Licença e créditos

O código está sob a [licença MIT](LICENSE). As [fotos de demonstração](apps/mobile/assets/exemplos/LICENSE.md) são CC0 ou feitas para este projeto, e a fonte Inter usa a [SIL Open Font License](apps/mobile/assets/fontes/LICENSE.txt).

Mapa e lugares © [colaboradores do OpenStreetMap](https://www.openstreetmap.org/copyright). Consultas pelos servidores públicos Overpass da FOSSGIS e do [Private.coffee](https://overpass.private.coffee/). Transporte público pelo [Transitous](https://transitous.org/sources). Tempos de carro pela [TomTom](https://developer.tomtom.com/).

Fotos das imagens acima, do Wikimedia Commons: [Theatro Municipal](https://commons.wikimedia.org/wiki/File:Teatro_Municipal_de_S%C3%A3o_Paulo_8.jpg) e [Catedral da Sé](https://commons.wikimedia.org/wiki/File:Catedral_da_S%C3%A9,_S%C3%A3o_Paulo.jpg) por Wilfredo Rodríguez (CC0), [Teatro Augusta](https://commons.wikimedia.org/wiki/File:S%C3%A3o_Paulo_Teatro_Augusta-20110503-RM-121939.jpg) por Ermell (CC BY-SA 4.0), [Shopping Light](https://commons.wikimedia.org/wiki/File:Edif%C3%ADcio_Alexandre_Mackenzie_34.jpg) por Felixrm (CC BY-SA 4.0), [Mirante do Vale](https://commons.wikimedia.org/wiki/File:Mirante_do_vale_Building(by_felipe_mostarda).JPG) por Felipe Mostarda (CC BY 3.0), [Espaço Itaú](https://commons.wikimedia.org/wiki/File:Espa%C3%A7o_Ita%C3%BA_Augusta_-_Decora%C3%A7%C3%A3o_do_teto.jpg) por Ajmcbarreto (CC BY-SA 4.0), [Catedral da Sé, outro ângulo](https://commons.wikimedia.org/wiki/File:Catedral_da_S%C3%A9_13.Nov.2022.jpg) por Geovana li malike (CC BY-SA 4.0), [Museu Judaico](https://commons.wikimedia.org/wiki/File:Museu_Judaico.jpg) por Lucas Landin (CC BY-SA 4.0), [Reserva Cultural](https://commons.wikimedia.org/wiki/File:Entrada_do_Reserva_Cultural_(3389172409).jpg) por CPFL Cultura (CC BY 2.0), [SESC 24 de Maio](https://commons.wikimedia.org/wiki/File:Inaugura%C3%A7%C3%A3o_do_Sesc_(35905520983).jpg) por Governo do Estado de São Paulo (CC BY 2.0), [Teatro Brasileiro de Comédia](https://commons.wikimedia.org/wiki/File:Teatro_Brasileiro_de_Com%C3%A9dia_01.jpg) por Guilherme Afarelli Venaglia (CC BY-SA 4.0), [Conservatório Dramático](https://commons.wikimedia.org/wiki/File:Conservat%C3%B3rio_Dram%C3%A1tico_e_Musical_de_S%C3%A3o_Paulo_01.jpg) por Giulia Gamba (CC BY-SA 4.0), [Teatro Cultura Artística](https://commons.wikimedia.org/wiki/File:Teatro_Cultura_Art%C3%ADstica_01.jpg) por Marilane Borges (CC BY 2.0), [Teatro Maria Della Costa](https://commons.wikimedia.org/wiki/File:S%C3%A3o_Paulo_-_Teatro_Maria_della_Costa_02.jpg) por Sintegrity (CC BY-SA 4.0), [Theatro São Pedro](https://commons.wikimedia.org/wiki/File:Teatro_S%C3%A3o_Pedro,_SP,_01.jpg) por Dornicke (domínio público), [Paribar](https://commons.wikimedia.org/wiki/File:Paribar_and_S%C3%A3o_Paulo_city_downtown_area_10.jpg) (domínio público). Também nos vídeos de apresentação: [Cinesystem Botafogo](https://commons.wikimedia.org/wiki/File:Cine_Unibanco_Arteplex.jpg) por Boaventuravinicius (CC BY-SA 4.0) e [Kinoplex Rio Sul](https://commons.wikimedia.org/wiki/File:Kinoplex_Rio_Sul_05_Captura_de_tela_2026-07-28_161459.png) por Canal Cris e Panda (CC BY 4.0). Recortadas em círculos pelo app. Essas fotos mantêm as próprias licenças; a licença MIT não as cobre.

---

<div align="center">

**Quer contratar, ou saber como foi feito?** Vamos conversar.

[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/) · [GitHub](https://github.com/antonioBaesso)

</div>
