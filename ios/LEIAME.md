# App do iPhone (TyBenson)

App nativo pequeno que abre o site `pibaswerdne.me` em tela cheia, igual ao
APK do Android. **Mudança no site não exige app novo**: só nome, ícone, cores
ou domínio (`TyBensonURL` no `project.yml`).

O que ele faz além de mostrar o site (ver `TyBenson/WebView.swift`):

- marca o User-Agent com `TyBensonApp-iOS/<versão>`; o servidor
  (`app/app_ios.py`) esconde o login com Google e os botões "Instalar app"
  dentro do app;
- caixas de confirmação do site (excluir etc.) funcionam;
- links de fora (WhatsApp, Mapas, Cifra Club, e-mail, telefone) abrem no app
  certo do iPhone;
- downloads (Word, .zip, agenda) abrem a folha de compartilhar (Salvar em
  Arquivos, Calendário, WhatsApp…);
- GPS do check-in, microfone (gravar áudio) e câmera pedem permissão do iPhone;
- arrastar da borda volta, puxar pra baixo recarrega, sem internet mostra
  "Tentar de novo".

## Duas formas de colocar no iPhone

| | Conta Apple **gratuita** | **Apple Developer Program** |
|---|---|---|
| Custo | R$ 0 | US$ 99 por ano (cobrado em reais na loja da Apple) |
| Precisa de Mac com Xcode | Sim | Sim (ou um Mac na nuvem) |
| Quem consegue instalar | Só aparelhos ligados por cabo no seu Mac (até 3) | Qualquer pessoa, pela App Store ou TestFlight |
| Validade | **7 dias**: depois disso o app não abre até você instalar de novo pelo Xcode | Enquanto a assinatura estiver paga |
| App Store / TestFlight | Não | Sim |
| Notificação push nativa, Entrar com a Apple | Não | Sim |
| Compras dentro do app | Não | Sim (o TyBenson não tem nenhuma hoje) |

A gratuita serve para **testar no seu próprio iPhone**. Para os membros das
igrejas baixarem, só com o programa pago.

## Passo a passo no Mac

1. Instale o **Xcode** (App Store do Mac) e o **XcodeGen**:
   `brew install xcodegen`.
2. Na pasta `ios/` do projeto: `xcodegen` e depois `open TyBenson.xcodeproj`.
3. Xcode › Settings › Accounts › **+** › entre com a sua conta Apple.
4. Clique no projeto **TyBenson** › aba **Signing & Capabilities** › em
   **Team**, escolha a sua conta ("Personal Team" se for a gratuita).
   - Na gratuita, se aparecer que o id `com.tybenson.app` não está disponível,
     troque o `PRODUCT_BUNDLE_IDENTIFIER` no `project.yml` (ex.:
     `com.seunome.tybenson`) e rode `xcodegen` de novo.
5. Ligue o iPhone no cabo, desbloqueie e toque em **Confiar**. No iPhone, ative
   **Ajustes › Privacidade e Segurança › Modo de Desenvolvedor** (pede para
   reiniciar).
6. No Xcode, escolha o seu iPhone no topo e aperte ▶︎ (Run).
7. Só na conta gratuita, na primeira vez: no iPhone, **Ajustes › Geral › VPN e
   Gerenciamento de Dispositivos** › seu e-mail › **Confiar**.

Sem Mac: dá para alugar um Mac na nuvem por hora (ex.: MacinCloud) só para
gerar e enviar o app. O GitHub também compila o app num Mac a cada mudança na
pasta `ios/` (`.github/workflows/ios.yml`), só para conferir que não quebrou;
ele não assina nem publica.

## Para publicar na App Store (programa pago)

1. Inscreva-se em developer.apple.com/programs (como pessoa física serve; o
   nome que aparece na loja é o seu).
2. Em App Store Connect › Apps › **+**: nome "TyBenson", idioma Português
   (Brasil), bundle id `com.tybenson.app`.
3. No Xcode: Product › **Archive** › Distribute App › App Store Connect.
4. Teste com o **TestFlight** (até 10 mil pessoas, sem passar pela revisão
   completa para testes internos).
5. Preencha a ficha da loja:
   - capturas de tela do iPhone 6,9" (ex.: iPhone 16 Pro Max no simulador);
   - política de privacidade: `https://pibaswerdne.me/privacidade`;
   - "Privacidade do app": declarar nome, e-mail, telefone, foto, localização
     aproximada (check-in), áudio gravado — todos ligados à conta, nenhum
     usado para rastreamento;
   - **conta de teste** para o revisor (e-mail e senha, com uma comunidade e
     uma escala de exemplo), senão a Apple recusa por não conseguir entrar.
6. Envie para revisão.

### Pontos que a Apple costuma cobrar

- **Regra 4.2 (funcionalidade mínima)**: app que é "só um site embrulhado"
  pode ser recusado. A favor do TyBenson: conta própria, check-in por GPS,
  gravar áudio, downloads. O que mais ajuda se for recusado: **notificação
  push nativa** dos lembretes de escala (hoje o aviso no celular é Web Push,
  que não funciona dentro de app) e, depois, widget da próxima escala.
- **Regra 4.8 (login)**: se o app oferecer "Entrar com o Google", tem que
  oferecer também "Entrar com a Apple". Por isso o login com Google fica
  escondido no app; quem criou a conta pelo Google entra uma vez no site,
  cria uma senha no Perfil e usa e-mail e senha no app. Colocar "Entrar com a
  Apple" no futuro resolve isso de vez.
- **Excluir conta dentro do app**: já existe (Perfil › Excluir conta).
- **Ícone**: `AppIcon-1024.png` foi ampliado do ícone de 512 px do site. Para
  a loja, troque por uma arte original em 1024×1024 (sem transparência).
