import Flutter
import UIKit
import WidgetKit

/// Liga o widget ao app. O outro lado é `tela_inicial_do_sistema.dart`.
/// Este arquivo entra só no alvo Runner.
final class PonteDoWidget {
  static let unica = PonteDoWidget()

  private var canal: FlutterMethodChannel?
  private var abertura: String?
  private var perguntou = false

  func ligar(_ mensageiro: FlutterBinaryMessenger) {
    // Um motor novo ainda vai perguntar; um toque já recebido continua à espera
    perguntou = false
    let canal = FlutterMethodChannel(name: "kairos/widget", binaryMessenger: mensageiro)
    canal.setMethodCallHandler { [weak self] chamada, responder in
      switch chamada.method {
      case "mostrar":
        UserDefaults(suiteName: Resumo.grupo)?
          .set(chamada.arguments as? String, forKey: Resumo.chave)
        WidgetCenter.shared.reloadAllTimelines()
        responder(nil)
      case "abertura":
        responder(self?.abertura)
        self?.abertura = nil
        self?.perguntou = true
      default:
        responder(FlutterMethodNotImplemented)
      }
    }
    self.canal = canal
  }

  /// Verdadeiro se algum endereço era do widget. Antes de o app perguntar como
  /// foi aberto, o toque espera por ele.
  @discardableResult
  func receber(_ contextos: Set<UIOpenURLContext>) -> Bool {
    guard let url = contextos.map(\.url).first(where: { $0.scheme == "kairos-widget" })
    else { return false }
    if perguntou {
      canal?.invokeMethod("abrir", arguments: url.path)
    } else {
      abertura = url.path
    }
    return true
  }
}
