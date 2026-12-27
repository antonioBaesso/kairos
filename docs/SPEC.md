# Especificação do produto

Nome provisório: **Kairos**. Idioma: português do Brasil. Plataformas: Android e iOS.

## Tela principal: mapa de bolhas
1. O mapa ocupa a tela toda e o usuário fica no centro.
2. Em volta dele aparecem bolhas circulares, com aparência de bolha de sabão. Dentro de cada uma, a foto do lugar.
3. Categorias: balada, bar, restaurante, cinema e ponto turístico.
4. A distância define a bolha: quanto mais perto, maior (de 56 a 112 dp). Cada bolha fica na direção geográfica
   real do lugar. Bolhas não se sobrepõem; se faltar espaço, a mais distante se afasta ou entra num grupo "+N".
5. As bolhas flutuam de leve. Com "reduzir movimento" ligado no aparelho, ficam paradas.
6. Tocar numa bolha abre o painel do lugar: foto, nome, categoria, distância, aberto/fechado, horário,
   endereço, **o que fazer agora** e botão "Como chegar" (abre o app de mapas).

## Tempo real
7. As bolhas se atualizam sem o usuário recarregar: lugar abre ou fecha, evento começa ou termina, usuário se move.
8. "O que fazer agora" sai de fatos: horário de funcionamento, eventos e sessões com hora. Quando não houver
   informação, a tela diz "Sem programação informada". **Nunca** mostrar lotação ou evento inventado.
9. Toda informação mostra a hora da última atualização. Sem conexão: mantém os últimos dados e avisa.

## Barra de pesquisa (parte de baixo)
10. Busca por nome, categoria ou intenção simples ("bar aberto agora"). O resultado filtra as bolhas e aparece em lista.

## Explorar outro lugar (ícone na parte de cima)
11. Abre a busca de cidade. Ao escolher, o mapa vai para lá e mostra as bolhas daquele local.
12. O usuário cria uma viagem (nome, destino, datas) e salva lugares nela. As viagens ficam no aparelho.
13. Um botão visível volta para "onde estou".

## Assistente (outro canto da tela)
14. Botão flutuante abre um chat que sugere o que fazer com base no local, na hora e nos lugares carregados.
15. O assistente só cita lugares da lista enviada pelo servidor. Cada sugestão traz um atalho que abre a bolha.
16. A chave da IA fica só no servidor. Sem chave, o assistente usa regras locais e se identifica como modo básico.

## Permissão de localização
17. Pedida com explicação antes do diálogo do sistema. Se negada, o app funciona: a pessoa escolhe uma cidade.
18. Só com o app em uso. Nada de localização em segundo plano. A coordenada não vai para log nem fica guardada no servidor.

## Modos
- `DEMO=true` (padrão): roda sem nenhuma chave, com dados de exemplo e o selo "Demonstração".
- `DEMO=false`: usa o servidor. OpenStreetMap funciona sem chave; as demais fontes ligam quando a chave existir.

## Fora desta versão
Login, pagamentos, reserva, avaliações de usuários, publicação nas lojas, notificações push.
