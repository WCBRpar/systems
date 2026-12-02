# Integração Kanidm + Traefik para o dashboard

Este documento descreve a configuração declarada no repositório para proteger o dashboard do Traefik com Kanidm. Não é uma verificação de disponibilidade dos endpoints públicos.

## Onde a configuração está

- Kanidm e proxy de entrada: `modules/iam/default.nix`.
- Traefik, plugin OIDC e cliente OAuth2: `modules/reverse-proxy/default.nix`.
- Os serviços e routers principais são condicionados ao host `galactica`.

A composição base importa os módulos IAM e reverse proxy. O Kanidm está configurado com `bindaddress = "0.0.0.0:8443"` e `ldapbindaddress = "0.0.0.0:636"`, certificados indicados por `tls_chain`/`tls_key` e origem `https://iam.wcbrpar.com`. Não o descreva como bind apenas em localhost.

O router do Traefik envia o tráfego IAM para `https://galactica.wcbrpar.com:8443`. O transporte `kanidm-backend` configura `insecureSkipVerify = true`; isto desativa a verificação do certificado TLS do backend. Trate essa opção como decisão de confiança interna e reveja-a se mudar a topologia ou os certificados. As regras no módulo IAM permitem as portas TCP 8443 e 636 em `galactica`; Traefik abre 80 e 443.

## OIDC do dashboard Traefik

O router `traefik.wcbrpar.com` aponta para `api@internal` e aplica os middlewares de redirecionamento do dashboard e `oidc-auth`. A configuração atual declara:

| Item | Valor configurado |
|---|---|
| Cliente Kanidm | `traefik-dashboard` |
| Tipo de cliente | Público (`public = true`) |
| PKCE | Habilitado (`UsePkce = true`) |
| Provider URL | `https://iam.wcbrpar.com/oauth2/openid/traefik-dashboard/` |
| Escopos | `openid`, `profile`, `email`, `groups` |
| Callback no cliente | `https://traefik.wcbrpar.com/oauth2/callback` e `https://traefik.wcbrpar.com/oidc/callback` |
| Claims de grupos aceitas | `admins@wcbrpar.com` ou `admin-tools@wcbrpar.com` |

O plugin usa os mapeamentos de claims `mail_primary`, `displayname` e `groups`, além de encaminhar os cabeçalhos de usuário, grupos e e-mail. A autorização não usa o grupo antigo `traefik_dashboard_access` indicado por versões anteriores deste guia.

Como o cliente está declarado como **público com PKCE**, este fluxo não depende de um client secret confidencial. Não crie nem procure `secrets/kanidmTraefikSecret.age`: esse arquivo não está referenciado pelas configurações atuais do IAM/Traefik.

## Fluxo de acesso

1. O usuário abre `https://traefik.wcbrpar.com` e o router redireciona a raiz para `/dashboard/`.
2. O middleware OIDC inicia a autenticação pelo Kanidm se não houver sessão.
3. O Kanidm autentica o usuário e devolve o callback configurado.
4. O plugin verifica a resposta OIDC e os grupos autorizados.
5. A autorização exige uma das claims/grupos listados acima.

## Verificação e diagnóstico

Antes de implantar uma alteração, verifique a configuração Nix e construa o output afetado num ambiente que possua os inputs locais:

```bash
nix flake check
nix build .#nixosConfigurations.galactica.config.system.build.toplevel --no-link
```

No host, os serviços podem ser observados com:

```bash
systemctl status traefik
systemctl status kanidm
journalctl -u traefik -f
journalctl -u kanidm -f
```

Se o login concluir, mas houver recusa de acesso, confirme que a claim `groups` recebida pelo middleware contém uma das entradas aceitas e que a configuração do cliente Kanidm ainda fornece o escopo `groups`. Para problemas de callback, compare os URI de origem registrados em `modules/reverse-proxy/default.nix` com `OauthCallbackPath` no middleware. Para falhas no certificado ACME, valide DNS, credenciais Cloudflare e logs do Traefik sem imprimir o conteúdo de secrets.

Não use comandos que exibam senhas, tokens ou secrets descriptografados como procedimento de troubleshooting. Os nomes dos serviços, opções e grupos neste guia refletem o código versionado e podem mudar junto com os módulos.

## Referências

- [Kanidm — documentação](https://kanidm.github.io/kanidm/stable/)
- [Plugin traefik-oidc-auth](https://github.com/sevensolutions/traefik-oidc-auth)
- [Traefik — middlewares HTTP](https://doc.traefik.io/traefik/middlewares/http/overview/)
- [OpenID Connect Core](https://openid.net/specs/openid-connect-core-1_0.html)
