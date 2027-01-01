# Design

Se `FIGMA_URL` estiver em `.harness/config.env` e as ferramentas do Figma responderem, o Figma manda nesta página:
leia o arquivo, extraia tokens e siga as telas. Se não responderem, use o que está abaixo e registre em `docs/DECISOES.md`.

## Ideia
O mapa é quieto, em tons de mar; as bolhas são a única coisa viva. Nada de cartões, sombras ou brilho fora delas.

## Tokens (`app/tema/`; nenhum valor solto nas telas)
| Uso | Valor |
|---|---|
| Paleta | espuma `#D1DDE9`, mar aberto `#89B7DE`, oceano profundo `#2D6B98`, grafite naval `#262C37` |
| Fundo claro / escuro | `#F4F7FA` / `#262C37` |
| Mapa claro / escuro | `#D1DDE9` / `#262C37` |
| Superfície clara / escura | `#FFFFFF` e `#E4ECF3` / `#323B49` |
| Texto claro / escuro | `#262C37` e `#4A5768` / `#D1DDE9` e `#A3B6C9` |
| Ação clara / escura | `#2D6B98`, texto branco / `#89B7DE`, texto `#262C37` |
| Selo claro / escuro | `#89B7DE`, texto `#262C37` / `#2D6B98`, texto branco |
| Balada, bar, restaurante, cinema, turismo | `#E86AA6`, `#F2894B`, `#7CCB8B`, `#7FA8F5`, `#5CC8C2` |

Espaços: 4, 8, 12, 16, 24, 32. Cantos: painel 24, campos 16. Alvo de toque: 48 dp no mínimo.
As cores valem mais que as do Figma. A categoria nunca é indicada só pela cor (use ícone junto).

## Bolha
Foto recortada em círculo; película fina com reflexo claro no alto à esquerda e borda iridescente de 1,5 dp;
ícone da categoria embaixo. Sem foto: cor da categoria + ícone. Flutuação de até 4 dp, ciclo de 4 a 6 s,
fases diferentes. Ao tocar: encolhe para 0,94, volta com leveza e o painel sobe.
Tamanho: de 56 a 112 dp, maior quanto mais perto; aberto usa a escala inteira, sem horário 80% e fechado 40%.
Entrada: brota em 480 ms, da mais próxima à mais distante. Ao abrir ou fechar, muda de tamanho em 480 ms.
No zoom e ao arrastar, a bolha fica presa ao mapa; quando ele para, desliza até o lugar novo em cerca de 0,4 s, sem
passar do ponto. Quem perde a vaga encolhe e some em 200 ms.
Com "reduzir movimento", nada disso anima.
Lugar que combina com a memória da pessoa: borda em zigue-zague de 6,5 dp na cor de ação, por fora do aro, que
fica com 2 dp. A forma, e não só a cor, faz o destaque, por causa do daltonismo. O leitor de tela acrescenta "combina com seu gosto".
Favorito: coração de 14 dp num disco da cor de ação, no alto à direita; salta em 320 ms ao ser marcado. O leitor de
tela acrescenta "favorito".

## Tela
- Em cima à esquerda: ícone "Explorar outro lugar". Em cima no centro: nome do local e hora da atualização.
- Embaixo: barra de pesquisa. Acima dela, à direita: botão do assistente e, ao lado dele,
  a barra com uma sugestão do perfil da pessoa, em duas linhas. Em tela baixa ou com texto grande, a barra sai.
- Todo estado tem tela: carregando, vazio, erro, sem conexão, sem permissão.
- Texto do sistema a 200% não pode cortar conteúdo. Leitor de tela lê "Bar do Zé, bar, a 300 metros, aberto".
