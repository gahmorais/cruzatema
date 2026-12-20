# Rascunhos para revisão

Dicas escritas com auxílio de LLM ficam aqui, com a fonte `llm-rascunho`, até
uma pessoa revisar. O gerador não lê esta pasta, e o validador recusa
`llm-rascunho` em `words/`.

## Como revisar

1. Abra `drafts/<tema>.csv` e confira cada linha:
   - a dica está **correta** (fato, grafia, acentos)?
   - é **original** (nada copiado de revistas ou apps de cruzadas)?
   - não usa **marca** de terceiros?
   - a **dificuldade** (1 fácil, 2 médio, 3 difícil) faz sentido?
2. Para aprovar, troque a última coluna para `llm-revisada`. Se reescreveu a
   dica, use `autoral`. Para descartar, apague a linha.
3. Rode `tool/promote_reviewed.sh <tema>`: as linhas aprovadas vão para
   `words/<tema>.csv`, e as que ainda estão como `llm-rascunho` continuam aqui.
4. Valide e gere os puzzles (comandos no `CLAUDE.md`).

Dá para revisar aos poucos: o script só move o que já foi aprovado.
