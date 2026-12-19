import SwiftUI

/// App do iPhone do TyBenson: abre o proprio site (o mesmo do Android e do
/// navegador) em tela cheia. Mudanca no site nao exige app novo -- so nome,
/// icone, cores ou dominio (TyBensonURL no project.yml).
@main
struct TyBensonApp: App {
    var body: some Scene {
        WindowGroup {
            WebView(endereco: Configuracao.enderecoInicial)
                .ignoresSafeArea()
                .background(Color("FundoAbertura").ignoresSafeArea())
        }
    }
}

enum Configuracao {
    /// Endereco do site, lido do Info.plist (chave TyBensonURL do project.yml).
    static let site: URL = {
        let texto = Bundle.main.object(forInfoDictionaryKey: "TyBensonURL") as? String ?? "https://pibaswerdne.me"
        return URL(string: texto) ?? URL(string: "https://pibaswerdne.me")!
    }()

    static var enderecoInicial: URL { site.appendingPathComponent("dashboard") }

    /// O que abre dentro do app; o resto (WhatsApp, mapas, Cifra Club,
    /// e-mail, telefone...) vai pro app certo do iPhone.
    static func ehDoSite(_ url: URL) -> Bool {
        let esquema = url.scheme?.lowercased() ?? ""
        return (esquema == "https" || esquema == "http") && ehDoHost(url.host)
    }

    static func ehDoHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased(), let base = site.host?.lowercased() else { return false }
        return host == base || host == "www." + base || "www." + host == base
    }
}
