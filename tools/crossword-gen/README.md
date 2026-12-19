# crossword-gen

Gera os puzzles do CruzaTema a partir de `dataset/`, em build time. O app só lê
o JSON gerado (contrato em [`schema/`](../../schema/README.md)).

```bash
# Gerar (10 puzzles por tema, formato e dificuldade; pool diário de 60)
go run ./cmd/crossword-gen --dataset ../../dataset --out ../../apps/cruzatema/assets/puzzles --seed 42

# Só validar o que já está em --out
go run ./cmd/crossword-gen --out ../../apps/cruzatema/assets/puzzles --validate-only
```

Outras opções: `--count`, `--formats americanas,diretas`, `--daily-pool`, `--theme`.
A saída é a mesma para o mesmo dataset e a mesma semente.

## Como funciona

1. **`internal/dataset`** lê `themes.yaml` e `words/<tema>.csv`
   (`palavra;dica;dificuldade;fonte`) e aponta todos os erros com a linha.
2. **`internal/normalize`** normaliza as respostas com a mesma regra do app
   (vetores em `schema/normalization-vectors.tsv`).
3. **`internal/layout`** monta a grade por busca em profundidade com
   backtracking. Cada palavra cruza uma já posta; a casa antes e depois dela e
   as vizinhas de cada letra nova ficam vazias, o que garante que toda sequência
   de letras é exatamente uma palavra. A busca para ao atingir a meta de
   palavras, ao esgotar o orçamento de nós ou após 5000 nós sem melhora.
4. **`internal/generate`** escolhe o tamanho por formato e dificuldade
   (americanas 9×9, 11×11, 13×13; diretas até 11 × 13, 15, 17), prefere
   palavras ainda não usadas no tema e da dificuldade do puzzle, e nas diretas
   transforma a casa antes de cada palavra na casa de dica. Todo puzzle é
   serializado e relido pelo validador do contrato antes de sair.
5. **`internal/export`** apaga a saída anterior, grava os arquivos e confere a
   pasta como o app vai ler.

## Testes

```bash
go test ./...
go test ./internal/generate -update   # regrava os golden files em testdata/golden
```

`testdata/dataset` é um dataset só de teste (frutas); não é conteúdo do app.
