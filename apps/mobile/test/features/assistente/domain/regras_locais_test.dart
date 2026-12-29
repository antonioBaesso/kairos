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
      '"Filme" começa hoje às 16:00.',
      'Está aberto agora.',
    ]);
  });

  test('programação distante diz a hora e não passa na frente', () {
    final cinema = lugar(
      'Cine',
      norte: 0.002,
      horario: aberto(9, 23, tarde),
      programacao: [
        Programacao(
          titulo: 'Sessão',
          descricao: '',
          inicio: DateTime(2026, 12, 27, 21),
          fim: DateTime(2026, 12, 27, 23),
        ),
      ],
    );
    final mirante = lugar('Mirante', horario: aberto(9, 22, tarde));
    final agora = sugerir('O que fazer agora?', [cinema, mirante]);
    expect(nomes(agora), ['Mirante', 'Cine']);
    expect(agora.sugestoes.last.motivo, '"Sessão" começa hoje às 21:00.');

    // De manhã, sobre a noite: vem antes, e a hora continua certa
    final manha = DateTime(2026, 12, 27, 9);
    final noite = sugerir('O que fazer hoje à noite?', [
      mirante,
      cinema,
    ], manha);
    expect(nomes(noite), ['Cine', 'Mirante']);
    expect(noite.sugestoes.first.motivo, '"Sessão" começa hoje às 21:00.');

    // Às 22h, o de amanhã não parece ser hoje
    final amanha = sugerir('', [
      lugar(
        'Teatro',
        programacao: [
          Programacao(
            titulo: 'Peça',
            descricao: '',
            inicio: DateTime(2026, 12, 28, 20),
            fim: DateTime(2026, 12, 28, 22),
          ),
        ],
      ),
    ], DateTime(2026, 12, 27, 22));
    expect(amanha.sugestoes.single.motivo, '"Peça" começa amanhã às 20:00.');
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

  test('não troca sauna nem lugar LGBT por outra coisa', () {
    final lugares = [
      lugar('Balada', categoria: Categoria.balada),
      lugar('Cantina', categoria: Categoria.restaurante),
    ];
    for (final pedido in [
      'Tem sauna?',
      'clubes gays',
      'Bar LGBTQIA+',
      'bar gls',
    ]) {
      final r = sugerir(pedido, lugares);
      expect(r.sugestoes, isEmpty, reason: pedido);
      expect(r.basica, isTrue);
      expect(r.texto, contains('modo básico'));
    }
    expect(nomes(sugerir('Tem balada?', lugares)), ['Balada']);
  });

  test('se está tudo fechado, diz quando abre, do mais cedo ao mais tarde', () {
    final manha = DateTime(2026, 12, 27, 8);
    const cinema = Categoria.cinema;
    final r = sugerir('Tem cinema por perto?', [
      lugar('às 16', categoria: cinema, horario: aberto(16, 23, manha)),
      lugar('às 14', categoria: cinema, horario: aberto(14, 23, manha)),
      lugar('bar', horario: aberto(9, 23, manha)),
    ], manha);
    expect(
      r.texto,
      'Não encontrei cinema aberto agora por aqui. Veja quando abre:',
    );
    expect(nomes(r), ['às 14', 'às 16']);
    expect(r.sugestoes.first.motivo, 'Abre hoje às 14:00.');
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
