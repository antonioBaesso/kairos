import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:server/application/planejar.dart';
import 'package:server/core/log.dart';
import 'package:server/data/busca_openstreetmap.dart';
import 'package:server/data/planejador_groq.dart';
import 'package:server/data/trajetos_estimados.dart';
import 'package:server/data/trajetos_tomtom.dart';
import 'package:server/data/trajetos_transitous.dart';
import 'package:server/domain/planejador.dart';

/// Nulo sem a chave ou na demonstração: o app monta o roteiro pelas regras
/// dele.
Planejar? criarPlanejar(
  Map<String, String> ambiente,
  http.Client cliente,
  Registrar registrar, {
  String pastaDasSkills = 'skills',
}) {
  String ler(String nome) => ambiente[nome]?.trim() ?? '';
  final chave = ler('GROQ_API_KEY');
  if (chave.isEmpty || ambiente['DEMO'] == 'true') return null;
  String skill(String nome) =>
      File('$pastaDasSkills/$nome.md').readAsStringSync();
  final modelo = ler('GROQ_MODEL');
  final tomtom = ler('TOMTOM_API_KEY');
  return Planejar(
    planejador: PlanejadorGroq(
      cliente: cliente,
      chave: chave,
      modelo: modelo.isEmpty ? 'openai/gpt-oss-120b' : modelo,
      skills: (
        entender: skill('entender-pedido'),
        ajustar: skill('ajustar-roteiro'),
        montar: skill('montar-roteiro'),
      ),
      registrar: registrar,
    ),
    busca: BuscaOpenStreetMap(cliente: cliente, registrar: registrar),
    trajetos: {
      Transporte.aPe: const TrajetosEstimados(Transporte.aPe),
      Transporte.publico: TrajetosTransitous(
        cliente: cliente,
        registrar: registrar,
      ),
      Transporte.carro: tomtom.isEmpty
          ? const TrajetosEstimados(Transporte.carro)
          : TrajetosTomTom(
              cliente: cliente,
              chave: tomtom,
              registrar: registrar,
            ),
    },
  );
}
