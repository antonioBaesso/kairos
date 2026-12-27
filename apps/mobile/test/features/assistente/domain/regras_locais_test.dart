import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

/// Horário no fuso do aparelho que roda o teste, todos os dias.
Horario aberto(int abre, int fecha, DateTime agora) => Horario(
  fusoMinutos: agora.toLocal().timeZoneOffset.inMinutes,
  periodos: [
    for (var dia = 1; dia <= 7; dia++)
      Periodo(dia: dia, abre: abre * 60, fecha: fecha * 60),
  ],
);

PontoInteresse lugar(
  String nome, {
  Categoria categoria = Categoria.bar,
  double norte = 0,
  Horario? horario,
  List<Programacao> programacao = const [],
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: categoria,
  local: Coordenada(ondeEstou.lat + norte, ondeEstou.lng),
  horario: horario,
  programacao: programacao,
);

void main() {
  final tarde = DateTime(2026, 12, 27, 15);

  Resposta sugerir(
    String mensagem,
    List<PontoInteresse> lugares, [
    DateTime? agora,
  ]) => RegrasLocais.sugerir(
    mensagem,
    Contexto(centro: ondeEstou, agora: agora ?? tarde, lugares: lugares),
  );
  List<String> nomes(Resposta r) => [for (final s in r.sugestoes) s.lugar.nome];

  test('identifica-se como básica, mesmo sem lugares', () {
    final r = sugerir('oi', const []);
    expect(r.basica, isTrue);
    expect(r.sugestoes, isEmpty);
    expect(r.texto, contains('não há lugares'));
  });

  test('programação antes de aberto, aberto antes de sem horário', () {
    Programacao p(String titulo, int de, int ate) => Programacao(
      titulo: titulo,
      descricao: '',
      inicio: tarde.add(Duration(hours: de)),
      fim: tarde.add(Duration(hours: ate)),
    );
    final r = sugerir('O que tem para fazer?', [
      lugar('sem horário', norte: 0.001),
      lugar('fechado', norte: 0.001, horario: aberto(20, 23, tarde)),
      lugar('aberto', norte: 0.002, horario: aberto(9, 22, tarde)),
      lugar('em breve', norte: 0.003, programacao: [p('Filme', 1, 3)]),
      lugar('agora', norte: 0.004, programacao: [p('Jazz', -1, 1)]),
    ]);
    expect(nomes(r), ['agora', 'em breve', 'aberto']);
    expect(r.sugestoes.map((s) => s.motivo), [
      '"Jazz" acontece agora.',
      '"Filme" começa em breve.',
      'Está aberto agora.',
    ]);
  });

  test('com a mesma nota, o mais perto vem primeiro', () {
    final r = sugerir('', [
      lugar('longe', norte: 0.02),
      lugar('perto', norte: 0.001),
    ]);
    expect(nomes(r), ['perto', 'longe']);
    expect(r.sugestoes.first.motivo, contains('não foi informado'));
  });

  test('respeita a categoria pedida e diz quando não há', () {
    final bar = lugar('Bar', horario: aberto(9, 22, tarde));
    final cinema = lugar('Cine', categoria: Categoria.cinema);
    expect(nomes(sugerir('Tem cinema por perto?', [bar, cinema])), ['Cine']);
    final r = sugerir('Onde comer agora?', [bar, cinema]);
    expect(r.sugestoes, isEmpty);
    expect(r.texto, 'Não encontrei restaurante aberto agora por aqui.');
  });

  test('de tarde, perguntar da noite considera as 20h', () {
    final lugares = [
      lugar('noturno', horario: aberto(19, 23, tarde)),
      lugar('diurno', horario: aberto(9, 17, tarde)),
    ];
    final r = sugerir('O que fazer hoje à noite?', lugares);
    expect(nomes(r), ['noturno']);
    expect(r.sugestoes.single.motivo, 'Está aberto hoje à noite.');
    expect(nomes(sugerir('O que fazer agora?', lugares)), ['diurno']);
    // Às 22h, "hoje à noite" já é agora
    final tardeDaNoite = DateTime(2026, 12, 27, 22);
    expect(
      sugerir('e hoje à noite?', lugares, tardeDaNoite).sugestoes.single.motivo,
      'Está aberto agora.',
    );
  });
}
