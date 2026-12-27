import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';

const rio = Cidade('Rio de Janeiro', 'RJ', Coordenada(-22.9511, -43.1809));

final enseada = PontoInteresse(
  id: 'demo-rio-bar',
  nome: 'Bar da Enseada',
  categoria: Categoria.bar,
  local: const Coordenada(-22.9475, -43.1809),
  endereco: 'Praia de Botafogo',
  foto: Uri.parse('demo:enseada'),
  horario: const Horario(fusoMinutos: -180, periodos: []),
);

final LugarGuardado enseadaGuardada = (ponto: enseada, ficticio: true);

Viagem criarViagem(
  String id, {
  String? nome,
  Dia inicio = (ano: 2027, mes: 1, dia: 10),
  Dia fim = (ano: 2027, mes: 1, dia: 15),
  List<LugarGuardado> lugares = const [],
}) => (Viagem.criar(
  id: id,
  nome: nome ?? id,
  destino: rio,
  inicio: inicio,
  fim: fim,
  lugares: lugares,
) as Ok<Viagem>).valor;
