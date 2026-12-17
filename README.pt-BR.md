# architecture-review

[![CI](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml)

[English](README.md) · [Español](README.es.md) · **Português (Brasil)**

Uma skill de agente que revisa a arquitetura do seu código, propõe refatorações do tamanho do projeto e executa a que você escolher.

Baseada na skill [`improve-codebase-architecture`](https://github.com/mattpocock/skills) de Matt Pocock.

<p align="center"><img src="docs/how-it-works.pt-BR.svg" alt="Modo review: perfil, escopo, encaixe, lentes e relatório leem o código; sabatina, refatoração e fixação mudam o código com a sua aprovação. O modo map desenha a arquitetura atual; uma oportunidade escolhida nele passa pelas lentes só para esse ponto e depois continua no passo de sabatina." width="100%"></p>

## Início rápido

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh
```

Reinicie o agente e peça a skill pelo nome. No Claude Code:

```text
/architecture-review        review: encontra o que melhorar e faz
/architecture-review map    map: desenha a arquitetura como ela é, sem mudar nada; cada item traz um prompt para sessão limpa
/architecture-review plan   plan: ordena todas as refatorações, de arquitetura e segurança, em ondas; não muda nada; cada item traz um prompt
```

Você pode pedir em português: o relatório sai no idioma da conversa.

## O que a torna diferente

- **Ajusta a arquitetura ao tamanho do projeto.** Ela identifica o estilo que você já usa e dimensiona o alvo: um app de cinco telas mantém o padrão do framework, e uma camada só fica se fizer por merecer.
- **Mostra antes de perguntar.** Você recebe um relatório HTML offline com diagramas de antes e depois, o custo de cada mudança e o cenário que ela melhora.
- **Não muda nada sozinha.** Você escolhe um candidato, responde às perguntas e aprova o plano. A refatoração roda em passos pequenos, cada um com o build verde.
- **Fixa a decisão.** Cada refatoração termina com um teste de fitness na sua própria suíte e um ADR, para a arquitetura não regredir sem ninguém perceber.

## Stacks

| Perfil | Detectado por | Cobre |
|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` | Swift em iOS, iPadOS, macOS, watchOS, visionOS |
| `android` | `settings.gradle(.kts)` + um plugin Android | Kotlin e Java, Compose e Views, módulos Gradle, KMP |
| `generic` | qualquer outra coisa | qualquer repositório, com as lentes neutras de stack |

Para adicionar uma stack, crie uma pasta em `skills/architecture-review/profiles/`. O contrato está em [PROFILES.md](skills/architecture-review/PROFILES.md). Adicione casos para os probes dela em `tests/fixture/` e `tests/run.sh`, que o CI roda em Linux e macOS.

## Instalação

O início rápido instala em todos os agentes suportados que encontrar. `./install.sh --list` mostra o que ele vê.

<details>
<summary>Outras formas de instalar</summary>

Só nos agentes escolhidos:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --agent claude,codex
```

A partir de um clone; `--link` cria um symlink para a skill, então um `git pull` atualiza todos os agentes:

```sh
git clone https://github.com/sciasxp/architecture-review-skill.git
cd architecture-review-skill
./install.sh --link
```

Com o [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/architecture-review-skill
```

</details>

<details>
<summary>Agentes suportados</summary>

| Agente | `--agent` | Pasta de skills |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, senão `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, senão `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (ative a configuração experimental de Agent Skills) |
| Hermes | `hermes` | `~/.hermes/skills` |
| compartilhada | `agents` | `~/.agents/skills`, a pasta do Codex, para outros agentes que a leem (nunca escolhida automaticamente) |
| qualquer outro | `--dir PATH` | `PATH/architecture-review` |

Um agente conta como encontrado quando a pasta de configuração dele existe (`$CODEX_HOME`, senão `~/.codex`, para o Codex) ou o comando dele está no `PATH`. O Hermes conta só pela pasta.

</details>

<details>
<summary>Opções e desinstalação</summary>

| Opção | Efeito |
|---|---|
| `-a, --agent LIST` | Agentes separados por vírgula (veja a tabela acima). |
| `--all` | Todos os agentes, exceto `agents`. |
| `-d, --dir PATH` | Instala também em `PATH/architecture-review`. Pode repetir. |
| `--link` | Cria um symlink para o checkout em vez de copiar. |
| `--auto-update` | Com `--link`: faz pull do checkout todo dia. Removido pelo `--uninstall`. |
| `-f, --force` | Substitui uma pasta `architecture-review` que este instalador não criou. |
| `--uninstall` | Remove a skill dos agentes selecionados. |
| `-n, --dry-run` | Mostra o que faria. |
| `--ref REF` | Branch ou tag a baixar (forma de uma linha). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --uninstall
```

O instalador só substitui o que ele mesmo criou. Ele reconhece uma cópia por um arquivo marcador e um link pelo alvo que registrou ao lado. Qualquer outra coisa, como um link de um gerenciador de skills, fica intocada, a menos que você passe `--force`. Selecionar `codex` também remove uma cópia que versões antigas deixaram em `~/.codex/skills`.

Ele precisa de um `sh` POSIX. A forma de uma linha também precisa de `curl` e `tar`. No Windows, rode pelo WSL ou pelo Git Bash.

A skill define `disable-model-invocation: true`, então os agentes que respeitam essa opção só a rodam quando você pede.

</details>

## Atualização

| Instalada com | Para atualizar |
|---|---|
| o comando de uma linha (uma cópia) | rode o comando de novo |
| `--link` (um clone) | `git pull` no clone |
| `--link --auto-update` | nada: o clone faz pull todo dia às 09:00 (launchd no macOS, cron nos outros) |

```sh
./install.sh --link --auto-update   # a partir do clone; --list mostra o estado, --uninstall desliga
```

Depois, reinicie o agente: as skills são carregadas na inicialização.

## Por dentro da skill

```
skills/architecture-review/
  SKILL.md        ponto de entrada: os passos do review
  MAP.md          modo map
  PLAN.md         modo plan
  PROFILES.md     como as stacks são detectadas, e o contrato de perfil
  profiles/       apple, android: probes, estilos, lente de plataforma, templates de teste de fitness
  lenses/         lentes neutras de stack: depth, domain, dependencies, change, security, ...
  assets/ scripts/ references/   template do relatório, verificador de página, catálogo de componentes
```

As instruções da skill ficam em inglês, porque são lidas pelo agente. Os relatórios e os mapas saem no idioma da conversa.

## Desenvolvimento

```sh
tests/run.sh          # probes em tests/fixture, depois o instalador num HOME descartável
tests/check-pages.sh  # verificador do relatório; rode de uma pasta onde o pacote playwright seja encontrado
```

O CI roda os dois, o `shellcheck` e os testes unitários dos templates de fitness (`tests/templates/`, com Swift Testing e JUnit) em Linux e macOS.

## Créditos

Esta skill parte da [`improve-codebase-architecture`](https://github.com/mattpocock/skills) de Matt Pocock: módulos profundos, o teste de remoção, a sabatina do candidato escolhido e o relatório HTML vêm de lá. Sobre essa base, ela adiciona perfis de stack, o dimensionamento da arquitetura ao projeto, o modo map e a fixação de cada decisão com funções de fitness.

Quando estão instaladas, ela também carrega as skills `codebase-design`, `grilling`, `domain-modeling` e `tdd` dele. O vocabulário que ela toma emprestado de livros de arquitetura, e como resolve os conflitos entre eles, está em [VOCABULARY.md](skills/architecture-review/VOCABULARY.md).

## Licença

[MIT](LICENSE)
