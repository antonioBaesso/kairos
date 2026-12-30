import 'ponto_interesse.dart';

/// O que identifica um lugar. Só o id não basta: duas fontes podem usar o
/// mesmo, e um lugar de demonstração não é o real.
typedef ChaveLugar = ({String fonte, String id});

const fonteDemonstracao = 'demo';

/// A fonte vem no começo do id, como em `osm-n123` e `tm-abc`.
ChaveLugar chaveDoLugar(PontoInteresse lugar, {required bool ficticio}) {
  final traco = lugar.id.indexOf('-');
  return (
    fonte: ficticio
        ? fonteDemonstracao
        : traco > 0
        ? lugar.id.substring(0, traco)
        : 'outra',
    id: lugar.id,
  );
}
