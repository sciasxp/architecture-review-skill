# Componentes do docsite

## Escada visual

Para cada seção, use o primeiro degrau que mostra a ideia:

1. **Diagrama** (`figure` + `svg.dia`): fluxo, arquitetura, ciclo de vida, "do X ao Y".
2. **Gráfico** (`svg.plot` + `.stats`): grandeza que muda com tempo ou parâmetro.
3. **Grade estruturada**: `.lanes` (dois modos lado a lado por etapa), `.timeline` (fases), `.gate-grid` (critérios), `.roadmap` (propostas com gate e dependência), `.compare-row` + `.pill same|adapt|gap` (origem × implementação).
4. **Anatomia** (`.split` com `.file` + `.anatomy`): estrutura de um registro ou arquivo, campo a campo.
5. **Tabela** (`.scroll` > `table`): dados para consulta.
6. **Prosa**: só o que nenhum degrau acima mostra.

## Cores por papel

| Token | Papel |
|---|---|
| `--w1` | fluxo principal, links, foco, destaque |
| `--w2` | sucesso, reforço, "igual" |
| `--w3` | controle, alternativa, segundo eixo |
| `--inv` | atenção, lacuna |
| `--danger` | limite, erro |

Use `.legend` com `.key` sempre que a figura usar mais de uma cor.

## Peças de apoio

- `.callout` com `<b>` para a conclusão de uma figura.
- `details.reference` para material de consulta que interrompe a leitura.
- `.command` com abas `.cmd-tabs` e botão copiar para comandos.
- `.tree` para estrutura de diretórios.
- `figure.editorial` para diagrama sem moldura, integrado ao texto.
