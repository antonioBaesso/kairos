<div align="center">

# Kairos

**O que vale a pena fazer perto de mim, agora?**

Um mapa vivo dos lugares ao seu redor e um assistente que transforma poucas palavras em um roteiro que funciona de verdade.

**[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/)** · [Read in English](README.md)

<img src="docs/media/kairos.gif" width="300" alt="Gravação da tela: bolhas flutuando no mapa, um lugar aberto e a IA montando jantar e bar a partir de uma frase">

<sub>Gravado em um emulador Android no centro de São Paulo, com lugares reais. Sem montagem.<br>
O roteiro vem da IA de verdade, no servidor hospedado. Só a espera pela resposta, de uns 15 segundos, foi cortada.</sub>

</div>

## De onde veio a ideia

Eu estava viajando em São Paulo e queria um jeito mais simples de descobrir o que fazer e onde, sem uma busca no Google para cada dúvida. O Kairos junta isso em um só lugar: o que há por perto, o que está aberto e como chegar.

## O que ele faz

- **Bolhas vivas.** Bares, restaurantes, cinemas, baladas e pontos turísticos reais flutuam ao seu redor. Quanto mais perto, maior a bolha. Elas param quando o aparelho pede menos movimento.
- **Só fatos.** Horário, endereço, site e fotos vêm de dados abertos. Quando algo não é conhecido, o app diz isso em vez de adivinhar.
- **Busca por intenção.** "bar aberto agora" funciona, em português e em inglês.
- **Roteiro a partir de uma frase.** "Hoje quero fazer algo diferente" vira paradas com horário, trajeto entre elas e a volta.
- **Viagens.** Explore outra cidade e guarde lugares. Tudo fica no celular.
- **Inglês e português.** O app segue a língua do aparelho, e o assistente também.

| Mapa | Lugar | Busca | Roteiro | Tema escuro |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/media/map.webp" width="160" alt="Mapa com bolhas de lugares"> | <img src="docs/media/place.webp" width="160" alt="Detalhes de um teatro"> | <img src="docs/media/search.webp" width="160" alt="Resultados da busca por cinema"> | <img src="docs/media/itinerary.webp" width="160" alt="Roteiro com duas paradas"> | <img src="docs/media/map-dark.webp" width="160" alt="Mapa no tema escuro"> |

## Uma IA que não consegue inventar um lugar

O modelo entende o pedido e escolhe entre opções reais. O código busca os lugares, confere os horários, calcula os trajetos e descarta o que não estava na lista.

- **A memória é da pessoa.** Os gostos ficam no celular e podem ser apagados um a um. Os sensíveis, como religião, saúde ou orientação sexual, só são guardados depois de um sim.
- **A posição nunca chega ao modelo.** Os serviços de transporte a recebem arredondada a cerca de 100 m.
- **Sem IA, continua funcionando.** Sem chave ou sem cota, o app responde pelas próprias regras e avisa na tela.

## Arquitetura

App em Flutter e servidor em Dart no mesmo repositório, os dois em Clean Architecture. Um script reprova qualquer import entre camadas fora da regra. Os diagramas e as decisões estão no [README em inglês](README.md#architecture), e os detalhes em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

**Tecnologias:** Flutter, Riverpod, go_router, flutter_map, shelf, Docker e GitHub Actions.

## Segurança e qualidade

- As chaves ficam só no servidor, e um gancho de commit procura segredos antes de cada registro.
- Limite de pedidos por pessoa, validação de toda entrada e coordenadas fora dos logs.
- **605 testes automáticos:** 406 no app e 199 no servidor. Cobertura mínima de 80% nas regras de negócio.
- Acessibilidade testada: texto a 200% em tela pequena, leitor de tela, contraste e menos movimento.

## Como foi feito, e a minha parte

Fiz o Kairos como prova de conceito, com o [Claude Code](https://claude.com/claude-code) como par de programação. A maior parte do código foi escrita pela IA, sob a minha direção. Digo isso abertamente porque dirigi-la bem era o objetivo.

**Minhas contribuições**

- O produto: a ideia, o mapa de bolhas, as funções e o que ficou de fora
- O design original no Figma e, depois, as cores e o ícone
- As regras de trabalho da IA: especificação, limites de arquitetura, ganchos que bloqueiam ações inseguras e agentes de revisão separados ([`.claude`](.claude), [`CLAUDE.md`](CLAUDE.md))
- As decisões: dados abertos reais em vez de conteúdo inventado, IA gratuita, memória pessoal no aparelho, hospedagem
- Os testes no emulador, apontando o que não estava bom até ficar certo

## Como rodar

Demonstração, sem servidor nem chave (lugares fictícios, com selo na tela):

```bash
cd apps/mobile
flutter pub get
flutter run
```

Lugares reais, IA, Render, APK e iOS: [docs/COMO_RODAR.md](docs/COMO_RODAR.md).

## Limites

- O iOS usa o mesmo código, mas ainda não rodou em um iPhone: o desenvolvimento foi em Linux.
- Horários e fotos dependem do que os voluntários puseram no OpenStreetMap; muitos lugares não têm nenhum dos dois.
- Depende de serviços gratuitos com cota. É uma prova de conceito, não está pronto para muita gente.

O código está sob a [licença MIT](LICENSE). Os créditos dos dados, das fotos e da fonte estão no [README em inglês](README.md#license-and-credits).

---

<div align="center">

**Quer contratar, ou saber como foi feito?** Vamos conversar.

[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/) · [GitHub](https://github.com/antonioBaesso)

</div>
