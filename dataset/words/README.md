# Palavras por tema

Um CSV por tema, `<id-do-tema>.csv`, separado por `;`, com cabeçalho:

```
palavra;dica;dificuldade;fonte
RECIFE;Capital de Pernambuco;1;autoral
```

- `palavra`: como se escreve (com acentos); o gerador normaliza (maiúsculas, sem acentos, Ç→C).
- `dica`: texto da dica. Nunca copiar de revistas ou apps concorrentes.
- `dificuldade`: 1 (fácil) a 3 (difícil).
- `fonte`: `autoral`, `llm-revisada` ou a fonte aberta (ex.: `wiktionary-pt`). Fontes abertas também vão em `../ATTRIBUTION.md`.

Dicas geradas com auxílio de LLM só entram depois de revisão humana.
