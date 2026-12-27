import 'ponto_interesse.dart';

/// Quais lugares a pessoa quer ver.
final class FiltroLugares {
  const FiltroLugares({this.adultos = false, this.semFoto = true});

  /// Mostra também lugares de conteúdo sexual.
  final bool adultos;

  /// Sugere também lugares sem foto.
  final bool semFoto;

  /// Vale em todo o app, inclusive na pesquisa.
  bool permite(PontoInteresse lugar) => adultos || !lugar.adulto;

  /// Vale para o que o app oferece sem a pessoa procurar.
  bool sugere(PontoInteresse lugar) =>
      permite(lugar) && (semFoto || lugar.foto != null);

  @override
  bool operator ==(Object other) =>
      other is FiltroLugares &&
      other.adultos == adultos &&
      other.semFoto == semFoto;

  @override
  int get hashCode => Object.hash(adultos, semFoto);
}
