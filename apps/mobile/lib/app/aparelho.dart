import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/data/assistente_servidor.dart';
import 'package:kairos/features/assistente/data/memoria_no_aparelho.dart';
import 'package:kairos/features/assistente/data/planejador_servidor.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/app/conta_nos_comentarios.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/data/comentarios_demonstracao.dart';
import 'package:kairos/features/comentarios/data/comentarios_no_aparelho.dart';
import 'package:kairos/features/comentarios/data/comentarios_servidor.dart';
import 'package:kairos/features/comentarios/data/credencial.dart';
import 'package:kairos/features/conta/application/convite.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_desligada.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/data/autenticacao_firebase.dart';
import 'package:kairos/features/conta/data/convite_no_aparelho.dart';
import 'package:kairos/features/conta/data/ligar_firebase.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/configuracoes/data/preferencias_no_aparelho.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/favoritos/data/favoritos_no_aparelho.dart';
import 'package:kairos/features/lembretes/application/lembretes.dart';
import 'package:kairos/features/lembretes/data/lembretes_no_aparelho.dart';
import 'package:kairos/features/lembretes/data/notificador_do_sistema.dart';
import 'package:kairos/features/mapa/application/como_chegar.dart';
import 'package:kairos/features/mapa/application/pagina_externa.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/data/app_de_mapas_aparelho.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/data/localizacao_aparelho.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/data/lugares_dto.dart';
import 'package:kairos/features/mapa/data/lugares_servidor.dart';
import 'package:kairos/features/mapa/data/navegador_aparelho.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/roteiros/application/enviar_ao_calendario.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/roteiros/data/calendario_do_sistema.dart';
import 'package:kairos/features/roteiros/data/roteiros_no_aparelho.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/data/viagens_no_aparelho.dart';
import 'package:kairos/features/visitados/application/meus_visitados.dart';
import 'package:kairos/features/visitados/data/visitados_no_aparelho.dart';
import 'package:kairos/features/widget_inicial/application/manter_widget.dart';
import 'package:kairos/features/widget_inicial/data/tela_inicial_do_sistema.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kairos/features/voz/application/ditado.dart';
import 'package:kairos/features/voz/data/voz_do_aparelho.dart';

/// Liga os contratos ao aparelho e à rede.
List<Override> aparelhoReal(Configuracao configuracao) => [
  servicoLocalizacaoProvider.overrideWith(
    (ref) => LocalizacaoAparelho(ref.watch(relogioProvider)),
  ),
  appDeMapasProvider.overrideWithValue(const AppDeMapasAparelho()),
  navegadorProvider.overrideWithValue(const NavegadorAparelho()),
  fotosProvider.overrideWithValue(abrirFoto),
  repositorioViagensProvider.overrideWith(
    (ref) => ViagensNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioFavoritosProvider.overrideWith(
    (ref) => FavoritosNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioVisitadosProvider.overrideWith(
    (ref) => VisitadosNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioRoteirosProvider.overrideWith(
    (ref) => RoteirosNoAparelho(SharedPreferencesAsync()),
  ),
  comentariosGuardadosProvider.overrideWith(
    (ref) => ComentariosNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioComentariosProvider.overrideWith(
    (ref, ficticio) => switch (configuracao.apiUrl) {
      // Na demonstração nada vai ao servidor, nem por engano
      final api? when !ficticio && !configuracao.demo => ComentariosServidor(
        _cliente(ref),
        api,
        const CofreDoAparelho(),
        ref.watch(relogioProvider),
        ContaNosComentarios(ref),
      ),
      _ => ComentariosDemonstracao(
        SharedPreferencesAsync(),
        ref.watch(relogioProvider),
      ),
    },
  ),
  autenticacaoProvider.overrideWith(
    (ref) => switch (configuracao) {
      // Na demonstração o Firebase nem é ligado
      Configuracao(demo: true) => AutenticacaoFalsa(confirmaSozinha: true),
      Configuracao(:final conta?) => AutenticacaoFirebase(
        () => ligarFirebase(conta),
      ),
      _ => const AutenticacaoDesligada(),
    },
  ),
  repositorioConviteProvider.overrideWith(
    (ref) => ConviteNoAparelho(SharedPreferencesAsync()),
  ),
  telaInicialProvider.overrideWith((ref) => TelaInicialDoSistema()),
  notificadorProvider.overrideWith((ref) => NotificadorDoSistema()),
  repositorioLembretesProvider.overrideWith(
    (ref) => LembretesNoAparelho(SharedPreferencesAsync()),
  ),
  servicoDeVozProvider.overrideWith((ref) => VozDoAparelho()),
  calendarioDoAparelhoProvider.overrideWith((ref) => CalendarioDoSistema()),
  repositorioPreferenciasProvider.overrideWith(
    (ref) => PreferenciasNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioMemoriaProvider.overrideWith(
    (ref) => MemoriaNoAparelho(SharedPreferencesAsync()),
  ),
  if (configuracao.demo) ...[
    repositorioLugaresProvider.overrideWith(
      (ref) => LugaresDemonstracao(ref.watch(relogioProvider)),
    ),
    assistenteProvider.overrideWithValue(const RegrasLocais()),
    planejadorProvider.overrideWithValue(const SemPlanejador()),
  ] else if (configuracao.apiUrl case final api?) ...[
    repositorioLugaresProvider.overrideWith(
      (ref) => LugaresServidor(_cliente(ref), api),
    ),
    assistenteProvider.overrideWith(
      (ref) => AssistenteServidor(_cliente(ref), api),
    ),
    planejadorProvider.overrideWith(
      (ref) => PlanejadorServidor(_cliente(ref), api, lerLugar),
    ),
  ],
];

http.Client _cliente(Ref ref) {
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  return cliente;
}
