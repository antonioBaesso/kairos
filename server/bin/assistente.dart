import 'package:http/http.dart' as http;
import 'package:server/core/log.dart';
import 'package:server/data/assistente_anthropic.dart';

/// Nulo sem a chave: o app responde pelas regras dele.
AssistenteAnthropic? criarAssistente(
  Map<String, String> ambiente,
  http.Client cliente,
  Registrar registrar,
) {
  final chave = ambiente['ANTHROPIC_API_KEY']?.trim() ?? '';
  if (chave.isEmpty) return null;
  final modelo = ambiente['CHAT_MODEL']?.trim() ?? '';
  return AssistenteAnthropic(
    cliente: cliente,
    chave: chave,
    modelo: modelo.isEmpty ? 'claude-haiku-5-5' : modelo,
    registrar: registrar,
  );
}
