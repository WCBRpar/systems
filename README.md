# WCBRpar Systems — configuração NixOS

Repositório de configuração da infraestrutura WCBRpar, baseada em **Nix Flakes**. Os servidores e a workstation NixOS usam Comin para acompanhar a configuração; o dispositivo Android é gerenciado separadamente com Nix-on-Droid.

> Este README descreve o que está declarado no repositório em 1º de dezembro de 2026. A presença de uma configuração não comprova que um serviço esteja saudável ou acessível na rede.

## Estrutura do repositório

```text
systems/
├── flake.nix                 # Inputs, builders e outputs declarados
├── configuration.nix         # Base comum dos sistemas NixOS
├── hosts/default.nix         # Identidade, IP ZeroTier e chave pública dos servidores
├── workstations/             # Configurações t800, t101 e redpad002
├── modules/default.nix       # Composição dos módulos NixOS carregados
├── modules/                  # Módulos de serviços reutilizáveis
├── networking/default.nix    # Rede, ZeroTier, firewall e SSH dos servidores
├── storage/default.nix       # Mount NFS em /nas-data
├── users/                    # Usuários e IDs de identidade
├── secrets/                  # Secrets age criptografadas e configuração de rekey
├── npins/                    # Fontes pinadas para npins
└── rekey.sh                  # Utilitário de re-encriptação com agenix-rekey
```

## Sistemas e outputs declarados

Os endereços da tabela são os IPs internos registrados em `hosts/default.nix`; identificadores externos, endereços públicos e inventário da VPS devem ser confirmados nos registros operacionais do provedor.

| Sistema | Tipo/output da flake | IP ZeroTier | Funções configuradas no código |
|---|---|---:|---|
| `galactica` | NixOS (`nixosConfigurations`) | `192.168.13.10` | Kanidm/IAM, Traefik, e-mail e proxy de serviços |
| `pegasus` | NixOS (`nixosConfigurations`) | `192.168.13.20` | Odoo/CRM, Nextcloud, OnlyOffice e serviços web |
| `yashuman` | NixOS (`nixosConfigurations`) | `192.168.13.130` | Servidor NFS; exportações definidas no módulo de compartilhamento |
| `t800` | NixOS workstation (`nixosConfigurations`) | — | Configuração de workstation declarada na flake |
| `redpad002` | Nix-on-Droid (`nixOnDroidConfigurations`) | — | Ambiente Android/Termux com ferramentas de administração |

`workstations/t101.nix` existe, mas `t101` **não** está declarado como output nesta flake; portanto, não use `.#t101` até que o output seja adicionado e validado. `redpad002` não é uma configuração NixOS e não deve ser implantado com `nixos-rebuild`.

## Módulos carregados

A composição base em `modules/default.nix` importa ACME, agenix, DNS, CRM, editor, compartilhamento de arquivos, Home Manager, IAM, mail, office, reverse proxy, terminal, webserving e websites. As definições de serviços podem ser condicionadas ao hostname; consulte cada módulo para saber em qual host são ativadas.

Os módulos `gitsync`, `llm`, `meeting`, `monitoring`, `n8n` e `social` estão presentes no repositório, mas **não** são importados pela composição base atual. O arquivo `modules/mail/agenda.nix` existe, porém não é importado por `modules/mail/default.nix`; não o trate como parte ativa da configuração sem confirmar uma mudança de imports.

## Dependências locais da flake

Clonar apenas este repositório não garante uma avaliação reproduzível. No `flake.nix`, os inputs `nixpkgs` e `nixos-home-manager` apontam para caminhos locais sob `/nas-data/shared/DEV/nixOS/`. O `nixpkgs` local corresponde ao checkout indicado pelo projeto como espelho de `WCBRpar/nixpkgs`.

Antes de avaliar ou construir, confirme que esses caminhos existem e contêm as versões pretendidas. Em outra máquina, prepare os checkouts nos caminhos esperados ou altere os inputs para fontes acessíveis nessa máquina e atualize/teste o `flake.lock` em uma alteração separada.

## Avaliação e implantação

Exemplo de preparação e validação num ambiente com os inputs locais disponíveis:

```bash
git clone git@github.com:WCBRpar/systems.git
cd systems
nix flake show
nix flake check
```

Para compilar um output NixOS sem ativá-lo:

```bash
nix build .#nixosConfigurations.galactica.config.system.build.toplevel --no-link
```

Para ativar uma configuração NixOS localmente, substitua o hostname pelo output adequado:

```bash
sudo nixos-rebuild switch --flake .#galactica
```

O SSH da configuração de servidor limita os usuários permitidos a `wjjunyor` e escuta no IP configurado da interface ZeroTier. Um exemplo de implantação remota — somente quando a máquina de administração tiver rota e acesso SSH válidos — é:

```bash
sudo nixos-rebuild switch \
  --target-host wjjunyor@<host-ou-ip-alcançável> \
  --flake .#pegasus
```

Não use `root@...` como padrão: isso não corresponde ao `AllowUsers` atualmente configurado. Confirme também o estado do acesso e da chave `known_hosts` antes de aplicar uma mudança de rede ou de chave SSH.

Para o dispositivo Android, use a ferramenta Nix-on-Droid e o output próprio, não `nixos-rebuild`:

```bash
nix-on-droid switch --flake .#redpad002
```

Os comandos acima documentam os outputs e opções no código, mas não foram executados neste ambiente; a avaliação requer os inputs locais da flake e as ferramentas correspondentes instaladas.

## Comin

A configuração da flake habilita Comin para os três servidores e para `t800`, com período de polling de 60 segundos. Os servidores usam o remoto Git SSH; a workstation usa HTTPS. O output Android `redpad002` não é configurado com Comin.

Comandos de observação no sistema que executa Comin:

```bash
systemctl status comin
journalctl -u comin -f
```

## Secrets e chaves de host

As secrets da aplicação e chaves de host são armazenadas criptografadas com age/agenix. Não coloque valores descriptografados, chaves privadas ou conteúdo de secrets em commits, logs ou documentação. Consulte [o guia de chaves SSH e rekey](docs/SSH_HOST_KEYS_SETUP.md) antes de alterar recipients ou chaves.

O utilitário do repositório aceita um hostname opcional:

```bash
./rekey.sh pegasus
```

Revise cuidadosamente os nomes dos arquivos criptografados que mudaram antes de adicioná-los ao Git. O script chama `nix run github:oddlama/agenix-rekey`; confirme a origem/versão da ferramenta e a configuração de recipients antes de executar uma operação de rekey.

## Documentação relacionada

- [Integração Kanidm + Traefik](docs/KANIDM_TRAEFIK_INTEGRATION.md)
- [Chaves SSH de host e rekey](docs/SSH_HOST_KEYS_SETUP.md)

## Referências

- [Repositório de sistemas](https://github.com/WCBRpar/systems)
- [Espelho nixpkgs do projeto](https://github.com/WCBRpar/nixpkgs)
- [Manual NixOS](https://nixos.org/manual/nixos/stable/)
- [agenix](https://github.com/ryantm/agenix)
- [agenix-rekey](https://github.com/oddlama/agenix-rekey)
- [Comin](https://github.com/nlewo/comin)
- [Nix-on-Droid](https://github.com/nix-community/nix-on-droid)
