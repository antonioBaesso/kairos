import Foundation

/// O que o widget mostra. Escrito por `resumo.dart`, igual ao do Android.
/// Este arquivo entra nos alvos Runner e WidgetKairos.
struct Resumo: Decodable {
  struct Roteiro: Decodable {
    let id: String
    let titulo: String
    let quando: String
    let parada: String
    /// Em milissegundos desde 1970.
    let fim: Int64

    var termina: Date { Date(timeIntervalSince1970: Double(fim) / 1000) }
  }

  let versao: Int
  let demonstracao: Bool
  let roteiros: [Roteiro]

  static let grupo = "group.br.com.baesso.kairos"
  static let chave = "resumo"
  static let vazio = Resumo(versao: 1, demonstracao: false, roteiros: [])

  /// Sem dado, com dado estragado ou de outra versão, vira o estado sem roteiro.
  static func ler(_ json: String?) -> Resumo {
    guard let dados = json?.data(using: .utf8),
      let resumo = try? JSONDecoder().decode(Resumo.self, from: dados),
      resumo.versao == vazio.versao
    else { return vazio }
    return resumo
  }

  static func guardado() -> Resumo {
    ler(UserDefaults(suiteName: grupo)?.string(forKey: chave))
  }

  /// O primeiro roteiro que não terminou até `agora`.
  func atual(em agora: Date) -> Roteiro? {
    roteiros.first { $0.termina > agora }
  }
}
