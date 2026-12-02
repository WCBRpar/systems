# Chaves SSH de host: bootstrap e rekey

Este guia descreve o mecanismo que está no repositório. Ele não substitui um procedimento aprovado de recuperação de servidor nem cria chaves SSH novas automaticamente.

## Configuração presente

- `networking/default.nix` desabilita a geração automática de chaves pelo NixOS (`services.openssh.generateHostKeys = false`) e configura o SSH para escutar no IP ZeroTier do host. `AllowUsers` está limitado a `wjjunyor`.
- `modules/agenix/default.nix` mapeia a secret `host-<hostname>-key.age` para `/etc/ssh/ssh_host_ed25519_key`.
- `age.identityPaths` inclui `/home/wjjunyor/.ssh/id_nixos_deploy` e `/etc/ssh/ssh_host_ed25519_key`.
- O serviço oneshot `ssh-host-key-bootstrap` roda depois de `agenix.service` e antes de `sshd.service`.
- As chaves públicas estáticas de host ficam em `hosts/default.nix`; `networking/default.nix` as usa para gerar entradas `known_hosts`. Essa lista não é atualizada por descoberta automática.

## O que o bootstrap faz — e o que não faz

O serviço deriva o arquivo `.pub` a partir da chave privada instalada somente se o arquivo público não existir. Se o `.pub` já existir, o script registra que vai ignorar o passo; ele **não compara** a chave pública existente com a privada nem corrige uma divergência. O script também não gera ou substitui a chave privada.

Para conferir apenas a impressão digital pública sem imprimir a chave privada:

```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Não use `cat` ou comandos equivalentes para exibir uma chave privada ou o conteúdo de uma secret descriptografada.

## Rekey de secrets

`./rekey.sh [hostname]` chama `agenix-rekey` usando `secrets/secrets.nix`, `secrets/rekey.nix` e `secrets/` como diretório das secrets age. Com um hostname, o script passa `--host <hostname>`; sem argumento, solicita rekey para todos os hosts.

**Rekey não gera uma nova chave SSH.** Antes de re-encriptar secrets para uma chave alterada, estabeleça e aprove de forma segura a origem da chave pública correta, atualize as declarações de chave/recipients aplicáveis e garanta que exista um caminho de recuperação. Um erro nesta etapa pode tornar uma secret indisponível para o host.

O script usa `nix run github:oddlama/agenix-rekey`, que não é uma referência fixada explicitamente ao input correspondente da flake. Antes de uma operação real, confira a versão/resolução da ferramenta e os arquivos de recipients; não assuma que o comando está usando a mesma versão do `flake.lock`.

Exemplo de invocação após a chave e os recipients terem sido atualizados e revisados:

```bash
./rekey.sh pegasus
```

Em seguida, revise o diff e adicione somente os arquivos pretendidos, sem imprimir os conteúdos age:

```bash
git status --short
git diff --name-only -- secrets/
# Adicione explicitamente apenas os arquivos revisados:
git add secrets/host-pegasus-key.age
```

O arquivo a adicionar depende dos arquivos que realmente mudaram; não use staging indiscriminado de `secrets/*.age`. Não faça commit ou push antes da revisão operacional e da confirmação de que os recipients e o procedimento de recuperação estão corretos.

## Diagnóstico do serviço de bootstrap

```bash
systemctl status ssh-host-key-bootstrap
journalctl -u ssh-host-key-bootstrap
ls -l /etc/ssh/ssh_host_ed25519_key /etc/ssh/ssh_host_ed25519_key.pub
```

O `ls -l` mostra presença e permissões, não o conteúdo da chave. Se a chave pública já existir mas a impressão digital não corresponder à chave aprovada, interrompa o deploy e corrija a origem de confiança e a configuração estática em `hosts/default.nix` pelo processo de recuperação autorizado. Não apague chaves remotamente como tentativa genérica de reparo.

## Deploy e acesso remoto

O acesso SSH de servidor está configurado para o usuário `wjjunyor`; o host-alvo deve ser alcançável pelo caminho de rede esperado, normalmente a rede privada. Não use `root@host` como exemplo padrão nem execute `--upgrade` durante um procedimento de rotação de chave: ambas as escolhas podem divergir da configuração ou ampliar o escopo da mudança.

Uma avaliação/construção local não ativa a configuração:

```bash
nix flake check
nix build .#nixosConfigurations.pegasus.config.system.build.toplevel --no-link
```

Só aplique uma alteração de SSH/agenix com acesso de recuperação validado e de acordo com o procedimento operacional aprovado. As instruções de build dependem dos inputs locais em `/nas-data/shared/DEV/nixOS/` definidos no `flake.nix`.

## Referências

- [agenix](https://github.com/ryantm/agenix)
- [agenix-rekey](https://github.com/oddlama/agenix-rekey)
- `modules/agenix/default.nix`
- `networking/default.nix`
- `hosts/default.nix`
- `secrets/rekey.nix`
- `rekey.sh`
