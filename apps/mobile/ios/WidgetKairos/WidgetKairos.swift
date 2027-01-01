import SwiftUI
import WidgetKit

/// O próximo roteiro na tela inicial ou, sem nenhum, dois atalhos. Só lê o que
/// o app guardou no App Group: não usa rede nem localização.
@main
struct WidgetKairos: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "WidgetKairos", provider: LinhaDoTempo()) { momento in
      Conteudo(momento: momento)
    }
    .configurationDisplayName("Kairos")
    .description(LocalizedStringKey("widget_descricao"))
    // Só tela inicial: as famílias "accessory" são as da tela bloqueada
    .supportedFamilies([.systemMedium])
  }
}

struct Momento: TimelineEntry {
  let date: Date
  let demonstracao: Bool
  let roteiro: Resumo.Roteiro?
}

struct LinhaDoTempo: TimelineProvider {
  private func momento(_ resumo: Resumo, em data: Date) -> Momento {
    Momento(date: data, demonstracao: resumo.demonstracao, roteiro: resumo.atual(em: data))
  }

  func placeholder(in context: Context) -> Momento {
    momento(.vazio, em: Date())
  }

  func getSnapshot(in context: Context, completion: @escaping (Momento) -> Void) {
    // Na galeria de widgets, só os atalhos, como no Android
    completion(momento(context.isPreview ? .vazio : .guardado(), em: Date()))
  }

  /// Um momento agora e outro no fim de cada roteiro, quando o próximo assume.
  func getTimeline(in context: Context, completion: @escaping (Timeline<Momento>) -> Void) {
    let resumo = Resumo.guardado()
    let agora = Date()
    let trocas = Set(resumo.roteiros.map(\.termina)).filter { $0 > agora }.sorted()
    let momentos = ([agora] + trocas).map { momento(resumo, em: $0) }
    completion(Timeline(entries: momentos, policy: .never))
  }
}

struct Conteudo: View {
  let momento: Momento
  @Environment(\.colorScheme) private var esquema

  private var cores: Cores { esquema == .dark ? .escuras : .claras }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      if momento.demonstracao { selo }
      if let roteiro = momento.roteiro {
        resumo(roteiro)
      } else {
        HStack(spacing: 8) {
          atalho("widget_mapa", "/")
          atalho("widget_favoritos", "/favoritos")
        }
      }
    }
    .frame(
      maxWidth: .infinity, maxHeight: .infinity,
      alignment: momento.roteiro == nil ? .leading : .topLeading
    )
    // Maior que isto não cabe, e o widget não rola
    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    .widgetURL(momento.roteiro.flatMap { Self.endereco("/roteiros/\($0.id)") })
    .modifier(Fundo(cor: cores.fundo))
  }

  private var selo: some View {
    Text(LocalizedStringKey("widget_demonstracao"))
      .font(.caption.bold())
      .foregroundColor(cores.sobreSelo)
      .padding(.horizontal, 10)
      .padding(.vertical, 2)
      .background(Capsula(cor: cores.selo))
  }

  private func resumo(_ roteiro: Resumo.Roteiro) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(verbatim: roteiro.quando)
        .font(.subheadline.bold())
        .foregroundColor(cores.acao)
        .lineLimit(2)
        .layoutPriority(1)
      Text(verbatim: roteiro.titulo)
        .font(.headline)
        .foregroundColor(cores.texto)
        .lineLimit(2)
      Text(String(format: NSLocalizedString("widget_parada", comment: ""), roteiro.parada))
        .font(.subheadline)
        .foregroundColor(cores.secundario)
        .lineLimit(1)
    }
    .accessibilityElement(children: .combine)
    // A Visão Hoje abre com o aparelho bloqueado: ali o roteiro fica escondido
    .privacySensitive()
  }

  @ViewBuilder
  private func atalho(_ nome: String, _ caminho: String) -> some View {
    if let endereco = Self.endereco(caminho) {
      Link(destination: endereco) {
        Text(LocalizedStringKey(nome))
          .font(.callout.bold())
          .foregroundColor(cores.sobreAcao)
          .lineLimit(1)
          .minimumScaleFactor(0.6)
          .frame(maxWidth: .infinity, minHeight: 48)
          .background(Capsula(cor: cores.acao))
      }
    }
  }

  /// O sistema entrega este endereço só ao app dono do widget.
  private static func endereco(_ caminho: String) -> URL? {
    URL(string: "kairos-widget://abrir\(caminho)")
  }
}

/// Com a tela inicial tingida, tudo recebe a mesma cor: a cápsula fica clara
/// para o texto aparecer.
private struct Capsula: View {
  let cor: Color

  var body: some View {
    if #available(iOS 16.0, *) {
      CapsulaTingida(cor: cor)
    } else {
      Capsule().fill(cor)
    }
  }
}

@available(iOS 16.0, *)
private struct CapsulaTingida: View {
  let cor: Color
  @Environment(\.widgetRenderingMode) private var modo

  var body: some View {
    Capsule().fill(cor.opacity(modo == .fullColor ? 1 : 0.2))
  }
}

/// O iOS 17 exige dizer qual é o fundo; antes dele, a margem é por nossa conta.
private struct Fundo: ViewModifier {
  let cor: Color

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      content.containerBackground(cor, for: .widget)
    } else {
      content.padding(16).background(cor)
    }
  }
}

/// As mesmas de `cores.dart`.
struct Cores {
  let fundo, texto, secundario, acao, sobreAcao, selo, sobreSelo: Color

  static let claras = Cores(
    fundo: cor(0xF4F7FA), texto: cor(0x262C37), secundario: cor(0x4A5768),
    acao: cor(0x2D6B98), sobreAcao: cor(0xFFFFFF), selo: cor(0x89B7DE), sobreSelo: cor(0x262C37))
  static let escuras = Cores(
    fundo: cor(0x323B49), texto: cor(0xD1DDE9), secundario: cor(0xA3B6C9),
    acao: cor(0x89B7DE), sobreAcao: cor(0x262C37), selo: cor(0x2D6B98), sobreSelo: cor(0xFFFFFF))

  private static func cor(_ hex: UInt32) -> Color {
    Color(
      red: Double(hex >> 16 & 0xFF) / 255,
      green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}
