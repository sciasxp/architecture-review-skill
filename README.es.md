# architecture-review

[![CI](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml)

[English](README.md) · **Español** · [Português (Brasil)](README.pt-BR.md)

Una skill de agente que revisa la arquitectura de tu código, propone refactorizaciones a la medida del proyecto y ejecuta la que elijas.

Basada en la skill [`improve-codebase-architecture`](https://github.com/mattpocock/skills) de Matt Pocock.

<p align="center"><img src="docs/how-it-works.es.svg" alt="Un solo comando: perfil, alcance, encaje, mapa y lentes, y una página con el roadmap leen el código; interrogar, refactorizar y fijar cambian el código con tu aprobación. Cerrar un ítem actualiza la página, y ejecutar el comando de nuevo retoma los ítems abiertos." width="100%"></p>

## Inicio rápido

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh
```

Reinicia el agente y pide la skill por su nombre. En Claude Code:

```text
/architecture-review
```

Un comando hace lo que el proyecto necesita: dibuja la arquitectura actual, encuentra qué mejorar en arquitectura y seguridad y lo ordena todo en olas en una sola página. Elige un ítem y lo ejecuta, con tu aprobación. Ejecútalo de nuevo para retomar los ítems abiertos.

Puedes pedirlo en español: la página sale en el idioma de la conversación.

<details>
<summary>Acotar la ejecución</summary>

| Pide | Recibes |
|---|---|
| un área o un problema | la misma página, solo para ese alcance |
| `map` | solo la arquitectura tal como es hoy |
| `plan` | solo los candidatos y el roadmap |
| `review` | candidatos y roadmap solo del código que más cambia: el análisis más barato |

Las páginas se guardan en `~/.architecture-review/`, fuera de tu repositorio. Pueden citar hallazgos de seguridad: revísalas antes de compartirlas.

</details>

## Qué la hace diferente

- **Ajusta la arquitectura al tamaño del proyecto.** Identifica el estilo que ya usas y dimensiona el objetivo: una app de cinco pantallas mantiene el patrón de su framework, y una capa solo se queda si se lo gana.
- **Muestra antes de preguntar.** Recibes una página HTML offline: la arquitectura actual, diagramas de antes y después, el costo de cada cambio y un prompt por ítem para una sesión limpia.
- **No cambia nada por su cuenta.** Eliges un candidato, respondes sus preguntas y apruebas el plan. La refactorización avanza en pasos pequeños, cada uno con el build en verde.
- **Fija la decisión.** Cada refactorización termina con un test de fitness en tu propia suite y un ADR, para que la arquitectura no retroceda sin que nadie lo note.

## Stacks

| Perfil | Detectado por | Cubre |
|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` | Swift en iOS, iPadOS, macOS, watchOS, visionOS |
| `android` | `settings.gradle(.kts)` + un plugin de Android | Kotlin y Java, Compose y Views, módulos Gradle, KMP |
| `generic` | cualquier otra cosa | cualquier repositorio, con las lentes neutrales al stack |

Para añadir un stack, crea una carpeta en `skills/architecture-review/profiles/`. El contrato está en [PROFILES.md](skills/architecture-review/PROFILES.md). Añade casos para sus probes en `tests/fixture/` y `tests/run.sh`, que el CI ejecuta en Linux y tú en macOS.

## Instalación

El inicio rápido instala en todos los agentes compatibles que encuentre. `./install.sh --list` muestra lo que ve.

<details>
<summary>Otras formas de instalar</summary>

Solo en los agentes elegidos:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --agent claude,codex
```

Desde un clon; `--link` crea un symlink a la skill, así que un `git pull` actualiza todos los agentes:

```sh
git clone https://github.com/sciasxp/architecture-review-skill.git
cd architecture-review-skill
./install.sh --link
```

Con [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/architecture-review-skill
```

</details>

<details>
<summary>Agentes compatibles</summary>

| Agente | `--agent` | Carpeta de skills |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, si no `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, si no `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (activa su ajuste experimental de Agent Skills) |
| Hermes | `hermes` | `~/.hermes/skills` |
| compartida | `agents` | `~/.agents/skills`, la carpeta de Codex, para otros agentes que la leen (nunca se elige automáticamente) |
| cualquier otro | `--dir PATH` | `PATH/architecture-review` |

Un agente cuenta como encontrado cuando existe su carpeta de configuración (`$CODEX_HOME`, si no `~/.codex`, para Codex) o su comando está en el `PATH`. Hermes cuenta solo por su carpeta.

</details>

<details>
<summary>Opciones y desinstalación</summary>

| Opción | Efecto |
|---|---|
| `-a, --agent LIST` | Agentes separados por comas (mira la tabla de arriba). |
| `--all` | Todos los agentes excepto `agents`. |
| `-d, --dir PATH` | Instala también en `PATH/architecture-review`. Se puede repetir. |
| `--link` | Crea un symlink al checkout en lugar de copiar. |
| `--auto-update` | Con `--link`: hace pull del checkout cada día. Lo quita `--uninstall`. |
| `-f, --force` | Reemplaza una carpeta `architecture-review` que este instalador no creó. |
| `--uninstall` | Quita la skill de los agentes seleccionados. |
| `-n, --dry-run` | Muestra lo que haría. |
| `--ref REF` | Rama o tag a descargar (forma de una línea). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --uninstall
```

El instalador solo reemplaza lo que él mismo creó. Reconoce una copia por un archivo marcador y un enlace por el destino que registró a su lado. Cualquier otra cosa, como un enlace de un gestor de skills, queda intacta a menos que pases `--force`. Elegir `codex` también quita una copia que versiones antiguas dejaron en `~/.codex/skills`.

Necesita un `sh` POSIX. La forma de una línea también necesita `curl` y `tar`. En Windows, ejecútalo desde WSL o Git Bash.

La skill define `disable-model-invocation: true`, así que los agentes que respetan esa opción solo la ejecutan cuando la pides.

</details>

## Actualización

| Instalada con | Para actualizar |
|---|---|
| el comando de una línea (una copia) | vuelve a ejecutarlo |
| `--link` (un clon) | `git pull` en el clon |
| `--link --auto-update` | nada: el clon hace pull cada día a las 09:00 (launchd en macOS, cron en los demás) |

```sh
./install.sh --link --auto-update   # desde el clon; --list muestra el estado, --uninstall lo apaga
```

Después, reinicia el agente: las skills se cargan al iniciar.

## Por dentro de la skill

```
skills/architecture-review/
  SKILL.md        punto de entrada: los pasos, de retomar a fijar
  MAP.md          cómo se registra la arquitectura actual
  PLAN.md         cómo se ordenan los ítems en olas
  REPORT.md       la página, sus prompts y cómo se cierran los ítems
  PROFILES.md     cómo se detectan los stacks, y el contrato de perfil
  profiles/       apple, android: probes, estilos, lente de plataforma, plantillas de tests de fitness
  lenses/         lentes neutrales al stack: depth, domain, dependencies, change, security, ...
  assets/ scripts/ references/   plantilla del informe, verificador de páginas, catálogo de componentes
```

Las instrucciones de la skill están en inglés, porque las lee el agente. Las páginas salen en el idioma de la conversación.

## Desarrollo

```sh
tests/run.sh          # probes sobre tests/fixture, luego el instalador en un HOME desechable
tests/check-pages.sh  # verificador del informe; ejecútalo desde una carpeta donde se encuentre el paquete playwright
PROBE_SHELL=zsh tests/run.sh   # los probes en zsh, el shell predeterminado de macOS
tests/swift-templates.sh       # tests unitarios de las plantillas de fitness en Swift
```

El CI ejecuta los dos primeros en Linux, además de `shellcheck` y los tests unitarios de las plantillas de fitness en Kotlin (JUnit). En macOS, ejecuta los cuatro a mano antes del push: las plantillas Swift y las herramientas BSD solo se prueban ahí.

## Créditos

Esta skill parte de [`improve-codebase-architecture`](https://github.com/mattpocock/skills) de Matt Pocock: los módulos profundos, el test de borrado, interrogar al candidato elegido y el informe HTML vienen de allí. Sobre esa base añade perfiles de stack, dimensionar la arquitectura al proyecto, un mapa de la arquitectura actual, un roadmap en olas y fijar cada decisión con funciones de fitness.

Cuando están instaladas, también carga sus skills `codebase-design`, `grilling`, `domain-modeling` y `tdd`. El vocabulario que toma de libros de arquitectura, y cómo resuelve sus conflictos, está en [VOCABULARY.md](skills/architecture-review/VOCABULARY.md).

## Licencia

[MIT](LICENSE)
