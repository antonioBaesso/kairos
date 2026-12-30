import 'package:collection/collection.dart';

import '../core/texto.dart';
import 'coordenada.dart';
import 'detalhes.dart';

enum Categoria { balada, bar, restaurante, cinema, turismo }

/// Trecho em que o lugar abre, na hora local dele.
/// [dia] vai de 1 (segunda) a 7 (domingo). Se [fecha] não for maior que
/// [abre], o trecho termina no dia seguinte.
final class Periodo {
  const Periodo({required this.dia, required this.abre, required this.fecha});

  final int dia;

  /// Minutos desde a meia-noite.
  final int abre;
  final int fecha;

  @override
  bool operator ==(Object other) =>
      other is Periodo &&
      other.dia == dia &&
      other.abre == abre &&
      other.fecha == fecha;

  @override
  int get hashCode => Object.hash(dia, abre, fecha);
}

final class Horario {
  const Horario({required this.fusoMinutos, required this.periodos});

  /// Diferença para UTC no lugar, em minutos.
  final int fusoMinutos;
  final List<Periodo> periodos;

  bool abertoEm(DateTime agora) {
    final local = agora.toUtc().add(Duration(minutes: fusoMinutos));
    final minuto = local.hour * 60 + local.minute;
    final ontem = local.weekday == 1 ? 7 : local.weekday - 1;
    return periodos.any((p) {
      final vira = p.fecha <= p.abre;
      return p.dia == local.weekday &&
              minuto >= p.abre &&
              (vira || minuto < p.fecha) ||
          vira && p.dia == ontem && minuto < p.fecha;
    });
  }

  @override
  bool operator ==(Object other) =>
      other is Horario &&
      other.fusoMinutos == fusoMinutos &&
      const ListEquality<Periodo>().equals(other.periodos, periodos);

  @override
  int get hashCode => Object.hash(fusoMinutos, Object.hashAll(periodos));
}

final class Programacao {
  const Programacao({
    required this.titulo,
    required this.descricao,
    required this.inicio,
    this.fim,
  });

  final String titulo;

  /// Pode ser vazia.
  final String descricao;
  final DateTime inicio;

  /// Nulo quando a fonte não informa.
  final DateTime? fim;

  /// Sem saber quando termina, só dá para falar dela até começar.
  bool aindaValeEm(DateTime agora) => (fim ?? inicio).isAfter(agora);

  @override
  bool operator ==(Object other) =>
      other is Programacao &&
      other.titulo == titulo &&
      other.descricao == descricao &&
      other.inicio == inicio &&
      other.fim == fim;

  @override
  int get hashCode => Object.hash(titulo, descricao, inicio, fim);
}

/// O que a licença da foto pede para mostrar junto dela.
final class CreditoFoto {
  const CreditoFoto({
    required this.autor,
    required this.licenca,
    required this.pagina,
  });

  /// Nulo só em foto de domínio público.
  final String? autor;
  final String licenca;

  /// Onde a foto foi publicada.
  final String pagina;

  @override
  bool operator ==(Object other) =>
      other is CreditoFoto &&
      other.autor == autor &&
      other.licenca == licenca &&
      other.pagina == pagina;

  @override
  int get hashCode => Object.hash(autor, licenca, pagina);
}

final class Ponto {
  const Ponto({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.local,
    this.endereco,
    this.foto,
    this.creditoFoto,
    this.site,
    this.horario,
    this.fusoMinutos,
    this.programacao = const [],
    this.temas = const [],
    this.fama = 0,
    this.detalhes = const Detalhes(),
    this.adulto = false,
  });

  final String id;
  final String nome;
  final Categoria categoria;
  final Coordenada local;
  final String? endereco;

  /// Endereço web ou `demo:<nome>`, imagem de exemplo que o app já traz.
  final String? foto;

  /// Nulo quando a foto não pede crédito, como as de exemplo.
  final CreditoFoto? creditoFoto;

  /// Endereço web do próprio lugar.
  final String? site;

  /// Nulo quando a fonte não informa.
  final Horario? horario;

  /// Diferença para UTC no lugar, em minutos. Nulo quando não é conhecida.
  final int? fusoMinutos;
  final List<Programacao> programacao;

  /// Mais fino que a categoria: "teatro" ou "japanese". Vazio se a fonte não
  /// informa.
  final List<String> temas;

  /// De 0, pouco conhecido, a 5, famoso no mundo todo.
  final int fama;
  final Detalhes detalhes;

  /// Lugar de conteúdo sexual, que o app só mostra a quem pedir.
  final bool adulto;

  /// O mesmo lugar, sem a programação que já terminou.
  Ponto aPartirDe(DateTime agora) => comProgramacao([
    for (final p in programacao)
      if (p.aindaValeEm(agora)) p,
  ]);

  Ponto comProgramacao(List<Programacao> programacao) =>
      _com(programacao: programacao);

  Ponto comFoto(String foto, CreditoFoto credito) =>
      _com(foto: foto, creditoFoto: credito);

  /// O que a própria fonte do lugar já disse vale mais.
  Ponto completadoPor(String? site, Detalhes outros) =>
      _com(site: this.site ?? site, detalhes: detalhes.completadosPor(outros));

  Ponto _com({
    String? foto,
    CreditoFoto? creditoFoto,
    List<Programacao>? programacao,
    String? site,
    Detalhes? detalhes,
  }) => Ponto(
    id: id,
    nome: nome,
    categoria: categoria,
    local: local,
    endereco: endereco,
    foto: foto ?? this.foto,
    creditoFoto: creditoFoto ?? this.creditoFoto,
    site: site ?? this.site,
    horario: horario,
    fusoMinutos: fusoMinutos,
    programacao: programacao ?? this.programacao,
    temas: temas,
    fama: fama,
    detalhes: detalhes ?? this.detalhes,
    adulto: adulto,
  );

  /// O nome é igual, a menos de acentos e pontuação, e fica a uma quadra.
  bool mesmoLugarQue(Ponto outro) =>
      local.distanciaAte(outro.local) < 150 &&
      simplificar(nome) == simplificar(outro.nome);

  @override
  bool operator ==(Object other) =>
      other is Ponto &&
      other.id == id &&
      other.nome == nome &&
      other.categoria == categoria &&
      other.local == local &&
      other.endereco == endereco &&
      other.foto == foto &&
      other.creditoFoto == creditoFoto &&
      other.site == site &&
      other.horario == horario &&
      other.fusoMinutos == fusoMinutos &&
      other.adulto == adulto &&
      other.fama == fama &&
      other.detalhes == detalhes &&
      const ListEquality<String>().equals(other.temas, temas) &&
      const ListEquality<Programacao>().equals(other.programacao, programacao);

  @override
  int get hashCode => Object.hash(
    id,
    nome,
    categoria,
    local,
    endereco,
    foto,
    creditoFoto,
    site,
    horario,
    fusoMinutos,
    adulto,
    fama,
    detalhes,
    Object.hashAll(temas),
    Object.hashAll(programacao),
  );
}
