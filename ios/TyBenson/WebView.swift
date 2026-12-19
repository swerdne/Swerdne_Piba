import SwiftUI
import UIKit
import WebKit

/// Ponte SwiftUI -> UIKit: a tela do app e so o navegador abaixo.
struct WebView: UIViewControllerRepresentable {
    let endereco: URL

    func makeUIViewController(context: Context) -> NavegadorViewController {
        NavegadorViewController(endereco: endereco)
    }

    func updateUIViewController(_ controlador: NavegadorViewController, context: Context) {}
}

/// WKWebView com o que o site precisa pra funcionar como app:
/// - marca no User-Agent (o servidor esconde login com Google e "Instalar
///   app" -- ver app/app_ios.py; o teste tests/test_pwa.py confere a marca);
/// - alert/confirm/prompt do JavaScript (sem isso o WKWebView responde
///   "Cancelar" sozinho e os botoes de excluir com confirmacao param);
/// - links de fora do site abrem no app certo (WhatsApp, Mapas, Safari...);
/// - downloads (Word, .zip, agenda .ics) abrem a folha de compartilhar;
/// - microfone/camera so pro proprio site; GPS pede a permissao do iPhone;
/// - puxar pra baixo recarrega; sem internet mostra uma tela com "Tentar de novo".
final class NavegadorViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    /// Tem que bater com MARCA_APP_IOS em app/app_ios.py.
    static let marcaUserAgent = "TyBensonApp-iOS/" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")

    private static let esquemaInterno = "tybenson-app"

    private let endereco: URL
    private var webView: WKWebView!
    private let atualizar = UIRefreshControl()
    private var destinoDownload: URL?
    private var enderecoQueFalhou: URL?

    init(endereco: URL) {
        self.endereco = endereco
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) nao e usado") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let fundo = UIColor(named: "FundoAbertura") ?? .black
        view.backgroundColor = fundo

        let configuracao = WKWebViewConfiguration()
        configuracao.websiteDataStore = .default() // login continua salvo entre aberturas
        configuracao.allowsInlineMediaPlayback = true
        configuracao.applicationNameForUserAgent = "Mobile/15E148 Safari/604.1 " + Self.marcaUserAgent

        webView = WKWebView(frame: .zero, configuration: configuracao)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true // arrastar da borda = voltar
        webView.isOpaque = false
        webView.backgroundColor = fundo
        webView.scrollView.backgroundColor = fundo
        // O site ja cuida da area do relogio e da barra de baixo
        // (viewport-fit=cover + env(safe-area-inset-*) no base.html).
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true } // Safari do Mac > Desenvolvedor
        #endif

        atualizar.tintColor = .white
        atualizar.addTarget(self, action: #selector(recarregar), for: .valueChanged)
        webView.scrollView.refreshControl = atualizar

        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        webView.load(URLRequest(url: endereco))
    }

    @objc private func recarregar() {
        if let url = webView.url, url.scheme != "about" {
            webView.reload()
        } else {
            webView.load(URLRequest(url: enderecoQueFalhou ?? endereco))
        }
    }

    // MARK: - Navegacao

    func webView(_ webView: WKWebView, decidePolicyFor acao: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = acao.request.url else { return decisionHandler(.cancel) }
        let esquema = url.scheme?.lowercased() ?? ""

        if esquema == Self.esquemaInterno { // botao "Tentar de novo" da tela sem internet
            decisionHandler(.cancel)
            recarregar()
            return
        }
        if esquema == "about" || esquema == "blob" || esquema == "data" {
            return decisionHandler(.allow)
        }
        if acao.shouldPerformDownload {
            return decisionHandler(.download)
        }
        if Configuracao.ehDoSite(url) {
            // O Google bloqueia login dentro de app ("disallowed_useragent");
            // o servidor ja esconde o botao, isto e so a rede de seguranca.
            if url.path.hasPrefix("/auth/google") {
                UIApplication.shared.open(url)
                return decisionHandler(.cancel)
            }
            return decisionHandler(.allow)
        }
        // Conteudo embutido de outro site (ex.: video do YouTube na pagina).
        if let quadro = acao.targetFrame, !quadro.isMainFrame {
            return decisionHandler(.allow)
        }
        UIApplication.shared.open(url) // WhatsApp, Mapas, Cifra Club, e-mail, telefone...
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, decidePolicyFor resposta: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if let http = resposta.response as? HTTPURLResponse,
           let disposicao = http.value(forHTTPHeaderField: "Content-Disposition")?.lowercased(),
           disposicao.hasPrefix("attachment") {
            return decisionHandler(.download)
        }
        decisionHandler(resposta.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        atualizar.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError erro: Error) {
        tratarFalha(erro)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError erro: Error) {
        tratarFalha(erro)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload() // o iOS matou a pagina por memoria: volta sozinha
    }

    private func tratarFalha(_ erro: Error) {
        atualizar.endRefreshing()
        let e = erro as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        if e.domain == "WebKitErrorDomain" && e.code == 102 { return } // virou download
        enderecoQueFalhou = (e.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? webView.url ?? endereco
        webView.loadHTMLString(Self.paginaSemInternet, baseURL: nil)
    }

    // MARK: - Janelas e caixas do JavaScript

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for acao: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // target="_blank": do site abre aqui mesmo; de fora, no app certo.
        if let url = acao.request.url {
            if Configuracao.ehDoSite(url) { webView.load(acao.request) } else { UIApplication.shared.open(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage mensagem: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alerta = UIAlertController(title: nil, message: mensagem, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        apresentar(alerta, senaoDer: completionHandler)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage mensagem: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alerta = UIAlertController(title: nil, message: mensagem, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(false) })
        alerta.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        apresentar(alerta, senaoDer: { completionHandler(false) })
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt pergunta: String,
                 defaultText textoInicial: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        let alerta = UIAlertController(title: nil, message: pergunta, preferredStyle: .alert)
        alerta.addTextField { campo in campo.text = textoInicial }
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(nil) })
        alerta.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alerta.textFields?.first?.text)
        })
        apresentar(alerta, senaoDer: { completionHandler(nil) })
    }

    /// Mostra a caixa; se ja houver outra na tela, responde "cancelar" na hora
    /// (o WKWebView exige que a resposta venha sempre, exatamente uma vez).
    private func apresentar(_ alerta: UIAlertController, senaoDer resposta: @escaping () -> Void) {
        guard presentedViewController == nil, view.window != nil else { return resposta() }
        present(alerta, animated: true)
    }

    /// Microfone (gravar audio) e camera so pro proprio site.
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origem: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(Configuracao.ehDoHost(origem.host) ? .prompt : .deny)
    }

    // MARK: - Downloads (Word, .zip, agenda .ics...)

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func download(_ download: WKDownload, decideDestinationUsing resposta: URLResponse,
                  suggestedFilename nome: String, completionHandler: @escaping (URL?) -> Void) {
        let pasta = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        let destino = pasta.appendingPathComponent(nome.isEmpty ? "arquivo" : nome)
        destinoDownload = destino
        completionHandler(destino)
    }

    func downloadDidFinish(_ download: WKDownload) {
        atualizar.endRefreshing()
        guard let arquivo = destinoDownload else { return }
        let compartilhar = UIActivityViewController(activityItems: [arquivo], applicationActivities: nil)
        compartilhar.popoverPresentationController?.sourceView = view
        present(compartilhar, animated: true)
    }

    func download(_ download: WKDownload, didFailWithError erro: Error, resumeData: Data?) {
        let alerta = UIAlertController(title: nil, message: "Não foi possível baixar o arquivo. Tente de novo.", preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "OK", style: .default))
        apresentar(alerta, senaoDer: {})
    }

    // MARK: - Tela sem internet

    private static let paginaSemInternet = """
    <!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
    <style>
      body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;
           background:#02030F;color:#E5E7EB;font:16px -apple-system,system-ui,sans-serif;text-align:center}
      main{padding:32px}
      h1{font-size:20px;margin:0 0 8px}
      p{color:#9CA3AF;margin:0 0 24px}
      a{display:inline-block;background:#4F46E5;color:#fff;text-decoration:none;font-weight:600;
        padding:12px 24px;border-radius:999px}
    </style></head><body><main>
      <h1>Sem conexão com a internet</h1>
      <p>Confira o Wi-Fi ou os dados móveis e tente de novo.</p>
      <a href="\(esquemaInterno)://tentar">Tentar de novo</a>
    </main></body></html>
    """
}
