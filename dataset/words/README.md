# Palavras por tema

Um CSV por tema, `<id-do-tema>.csv`, separado por `;`, com cabeçalho:

```
palavra;dica;dificuldade;fonte
RECIFE;Capital de Pernambuco;1;autoral
```

- `palavra`: como se escreve (com acentos); o gerador normaliza (maiúsculas, sem acentos, Ç→C, sem espaços e hífens). De 2 a 13 letras depois de normalizar (13 é o lado da maior grade americana).
- `dica`: texto da dica. Nunca copiar de revistas ou apps concorrentes. Não pode conter a resposta (o validador recusa "Estado de São Paulo" para SÃO PAULO). Sem `;` no texto.
- `dificuldade`: 1 (fácil) a 3 (difícil).
- `fonte`: `autoral`, `llm-revisada` ou o id de uma fonte aberta (ex.: `wiktionary-pt`), que precisa estar na tabela de `../ATTRIBUTION.md`.

Dicas geradas com auxílio de LLM só entram depois de revisão humana: elas nascem em `../drafts/` como `llm-rascunho` (ver `../drafts/README.md`).
