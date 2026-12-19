# Contrato de conteúdo (gerador ↔ app)

Formato dos arquivos que o `tools/crossword-gen` gera e o app lê. Os dois lados
testam contra os mesmos arquivos desta pasta.

| Arquivo | Conteúdo |
|---|---|
| `puzzle.v1.schema.json` | Um puzzle (`assets/puzzles/<tema>/<id>.json`) |
| `index.v1.schema.json` | O manifesto `assets/puzzles/index.json` (temas, puzzles e pool diário) |
| `normalization-vectors.tsv` | Entrada → resposta normalizada (vazio = inválida) |
| `fixtures/` | Exemplos válidos e inválidos |

## Puzzle v1

- `cells`: linha por linha, `width * height` itens. `{"t":"L"}` letra,
  `{"t":"B"}` bloqueada, `{"t":"C","clues":[{"entry":"a1","arrow":"right"}]}`
  dica (só nas diretas, 1 ou 2 dicas).
- A letra certa **não** fica em `cells`: vem das `entries`.
- Setas: `right` (começa à direita, horizontal), `down` (começa abaixo,
  vertical), `downThenRight` ↳ (começa abaixo, horizontal), `rightThenDown` ↴
  (começa à direita, vertical).
- Nas americanas, a numeração das casas não vai no arquivo: o app numera, linha
  por linha, toda casa onde começa uma entrada.
- `answer` já normalizada (`^[A-Z]{2,}$`).

### Regras que o JSON Schema não expressa

Gerador e app aplicam todas:

1. `cells` tem exatamente `width * height` itens.
2. Toda entrada fica dentro da grade e só sobre casas `L`.
3. Cruzamentos concordam na letra.
4. Duas entradas da mesma direção não dividem casa.
5. Toda casa `L` pertence a pelo menos uma entrada.
6. Ids de entrada únicos; nenhuma resposta repetida no puzzle.
7. Nas diretas, cada entrada é apontada por exatamente uma dica, com a seta
   coerente com o início e a direção da entrada. Nas americanas não há casas `C`.
8. Toda sequência de 2 ou mais casas `L` seguidas numa linha ou coluna é
   exatamente uma entrada daquela direção, e toda entrada ocupa uma sequência
   inteira. Assim não aparece "palavra" sem dica e a numeração não é ambígua.

No índice: ids de tema e de puzzle únicos; todo id do `dailyPool` está listado.

## Fixtures

- `fixtures/valid/`: os dois lados aceitam.
- `fixtures/invalid/<motivo>.json`: os dois lados rejeitam, **cada um só pelo
  motivo do nome**. Os estruturais falham no JSON Schema; os semânticos
  (`cells-count-mismatch`, `entry-outside-grid`, `entry-over-block`,
  `crossing-mismatch`, `uncovered-letter-cell`, `duplicate-entry-id`,
  `duplicate-answer`, `clue-cell-in-americanas`, `clue-to-unknown-entry`,
  `arrow-mismatch`, `diretas-entry-without-clue`, `run-without-entry`,
  `entry-not-whole-run`) passam no schema e falham nas
  regras acima.
- `fixtures/index/`: o mesmo para o manifesto.

Ao criar uma fixture inválida, registre o motivo esperado no teste do app
(`apps/cruzatema/test/features/play/infrastructure/contract_fixtures_test.dart`)
e no teste do gerador.

## Mudanças no formato

Qualquer mudança incrementa `schemaVersion` com um novo
`puzzle.v<N>.schema.json`. O app continua lendo as versões anteriores (o
leitor despacha por `schemaVersion`).
