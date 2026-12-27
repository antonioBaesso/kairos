# Kairos

Aplicativo para descobrir bares, restaurantes, cinemas, baladas e pontos turísticos por perto. Você fica no centro do
mapa e os lugares aparecem em volta, em bolhas: quanto mais perto, maior a bolha.

Feito em Flutter para Android e iOS, com servidor em Dart, a partir de um design no Figma.

## O que faz

- **Mapa de bolhas** com distância, foto e situação de cada lugar, atualizado ao vivo
- **Painel do lugar** com horário, endereço, o que fazer agora e como chegar
- **Pesquisa** por nome, categoria ou pedidos como "bar aberto agora"
- **Outras cidades** e **viagens** guardadas no aparelho
- **Assistente** que sugere só lugares que estão no mapa, com IA ou por regras

Quando a fonte não informa um horário ou uma programação, o app diz isso em vez de inventar.

## Como rodar

```bash
cd apps/mobile
flutter pub get
flutter run
```

Abre em modo demonstração, com lugares fictícios, sem servidor nem chave. Para usar lugares de verdade, ligar a IA ou
gerar o APK, veja [docs/COMO_RODAR.md](docs/COMO_RODAR.md).

## Por dentro

| Parte | Com o quê |
|---|---|
| `apps/mobile` | Flutter, Riverpod, go_router, flutter_map |
| `server` | Dart, shelf; dados do OpenStreetMap e, com chave, Ticketmaster e Claude |

- [Arquitetura](docs/ARQUITETURA.md): camadas e regras, conferidas por script
- [Conferência](docs/CONFERENCIA.md): cada requisito e o teste que o comprova, com o que falta comprovar
- [API do servidor](docs/API.md) e [decisões](docs/DECISOES.md)

## Créditos

Mapa e lugares: © colaboradores do [OpenStreetMap](https://www.openstreetmap.org/copyright). Fotos dos lugares reais:
[Wikimedia Commons](https://commons.wikimedia.org), com autor e licença no painel de cada lugar. Fonte: Inter.
