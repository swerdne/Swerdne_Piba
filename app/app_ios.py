"""App do iPhone (pasta ios/ do repositorio): um app nativo pequeno que abre
este site dentro de um WKWebView. Ele se identifica acrescentando
MARCA_APP_IOS ao User-Agent, e o site usa isso pra esconder o que nao
funciona (ou a Apple nao aceita) dentro dele:

- Login com o Google: o Google bloqueia login dentro de WebView
  ("disallowed_useragent") e a regra 4.8 da App Store exige "Entrar com a
  Apple" quando o app oferece login de terceiros. No app fica so e-mail e
  senha; conta criada so pelo Google cria a senha no Perfil, pelo site
  (o "Esqueci a senha" de conta so-Google continua so explicando, de
  proposito -- ver auth/routes.py::esqueci_senha).
- Botoes "Instalar app"/"Baixar .apk" (ja esta no app; a Apple recusa app
  que manda instalar outro).
"""
from flask import request

MARCA_APP_IOS = "TyBensonApp-iOS"


def eh_app_ios():
    """True quando a requisicao veio do app do iPhone (User-Agent marcado)."""
    try:
        return MARCA_APP_IOS in (request.user_agent.string or "")
    except RuntimeError:  # fora de requisicao (e-mail em segundo plano etc.)
        return False
