# CruzaTema

App de **palavras cruzadas temáticas** em PT-BR para Android e iOS.
- 100% offline, sem conta, sem backend.
- Monetização: anúncios (AdMob) + compra única não consumível `remove_ads` + pacotes temáticos pagos (futuro).
- Publisher: GeA Software LTDA. Bundle/package ID: `br.com.geasoftware.cruzatema`.

O diferencial é o **conteúdo temático e curado**. Já existem vários apps de cruzadas diretas em PT-BR; qualidade das dicas e organização por tema são o produto.

## Estrutura do monorepo

```
apps/
  cruzatema/            # app Flutter (composition root + UI)
packages/
  crossword_domain/     # Dart puro: entidades, value objects, casos de uso, portas
  monetization/         # portas AdsGateway/Entitlements + adapters AdMob e in_app_purchase
  consent/              # UMP (LGPD/GDPR) + ATT (iOS)
  ui_kit/               # tema, componentes, teclado customizado, sons
tools/
  crossword-gen/        # CLI em Go: gera e valida puzzles a partir do dataset
dataset/
  words/<tema>.csv      # palavra;dica;dificuldade;fonte
  themes.yaml           # metadados dos temas
```

- Workspace Dart via **pub workspaces** (Dart ≥ 3.6). Melos só se surgir necessidade real de scripts.
- Repo isolado por enquanto. `monetization`, `consent` e `ui_kit` podem ser extraídos depois para um repo comum com o Retro 99, então mantenha esses pacotes **sem dependência de nada específico do CruzaTema**.

## Arquitetura (Clean Architecture / Ports & Adapters)

Regra de dependência: `apps/cruzatema` → `packages/*`; `crossword_domain` não depende de Flutter nem de nenhum outro pacote do repo.

### `crossword_domain` (Dart puro)
- **Entidades**: `Puzzle`, `Grid`, `Cell` (letra, bloqueada ou célula de dica no formato diretas), `Entry` (direção, dica, resposta, posição inicial), `PuzzleTheme` (não `Theme`, para não colidir com o `Theme` do Flutter), `PuzzleProgress`.
- **Value objects**: `Position`, `Direction`, `NormalizedAnswer` (maiúsculas, sem acentos: Ç→C, Ã→A).
- **Casos de uso**: `FillCell`, `ClearCell`, `CheckEntry`, `RevealLetter`, `RevealEntry`, `ComputeProgress`, `GetDailyPuzzle`.
- **Portas**: `PuzzleRepository`, `ProgressRepository`, `HintPolicy`, `Clock`, `RandomSource` (semente injetável; não `Random`, para não colidir com `dart:math`).
- Imutável (`freezed` ou classes `final` com `copyWith`), sem I/O e 100% coberto por testes unitários.

### App (`apps/cruzatema`)
Organização **feature-first**, cada feature com `presentation/`, `application/` (providers e controllers Riverpod) e `infrastructure/` (adapters):
- `features/play` – grade, teclado, barra de dica, direção ativa
- `features/catalog` – temas, pacotes, lista de puzzles
- `features/daily` – desafio diário
- `features/store` – remover anúncios, restaurar compras
- `features/settings`
- `bootstrap/` – composition root: monta os adapters e faz override dos providers das portas.

### Monetização como política, não como detalhe de UI
- A UI nunca chama AdMob diretamente. Ela emite eventos de domínio (`PuzzleCompleted`, `HintRequested`) e uma `AdPolicy` decide o que fazer: frequency capping, nada de intersticial no primeiro minuto de sessão e **nunca no meio de um puzzle**.
- `HintPolicy`: sem `remove_ads`, dica via anúncio recompensado; com `remove_ads`, dica com cota diária grátis.
- Entitlement guardado localmente e reconciliado com a loja ao abrir o app. **Botão "Restaurar compras" é obrigatório** (exigência da Apple).

## Stack

- **Estado**: Riverpod (com `riverpod_generator`). Providers de portas declarados como `throw UnimplementedError()` e sobrescritos no bootstrap. Sem `setState` para estado de negócio.
- **Persistência**: Drift (SQLite) para progresso, estatísticas e entitlements. Schema versionado com migrations testadas.
- **Conteúdo**: puzzles em JSON em `apps/cruzatema/assets/puzzles/<tema>/`, lidos por `AssetPuzzleRepository`.
- **Ads/IAP**: `google_mobile_ads`, `in_app_purchase`, UMP via `google_mobile_ads`, `app_tracking_transparency`.
- **Navegação**: `go_router`.
- **Lint**: `very_good_analysis` (ou `flutter_lints` estrito). Zero warnings.

## Conteúdo e gerador (`tools/crossword-gen`, Go)

- Gera puzzles **em build time**, nunca em runtime. O app só consome JSON validado.
- Pipeline: `dataset/words/*.csv` → normalização → montagem da grade por backtracking (CSP) → validação → `assets/puzzles/**.json`.
- Suporta dois formatos: **diretas** (dica dentro da grade) e **americanas** (grade numerada + lista de dicas).
- Saída determinística dada uma semente, para builds reproduzíveis.
- Validações obrigatórias: toda célula de letra pertence a pelo menos uma entrada, nenhuma palavra repetida no puzzle, toda entrada tem dica, respostas normalizadas.
- Go idiomático: `cmd/crossword-gen`, `internal/...`, sem frameworks, testes table-driven, `golangci-lint`.

### Formato do JSON (contrato entre gerador e app)
```json
{
  "schemaVersion": 1,
  "id": "brasil-capitais-001",
  "theme": "brasil-capitais",
  "format": "diretas",
  "difficulty": 2,
  "width": 11,
  "height": 13,
  "cells": [ ... ],
  "entries": [
    { "id": "a1", "direction": "across", "row": 0, "col": 1, "answer": "RECIFE", "clue": "Capital de Pernambuco" }
  ]
}
```
Qualquer mudança no formato **incrementa `schemaVersion`**, e o app precisa continuar lendo as versões anteriores ou migrá-las.

### Desafio diário
Offline: `pool[hash(dataLocal YYYY-MM-DD) % pool.length]`, com o pool sendo um conjunto fixo empacotado no app. Usar a porta `Clock` para permitir testes.

### Regras do dataset
- Nunca copiar dicas de revistas ou apps concorrentes (copyright).
- Fontes abertas (Wiktionary PT, CC BY-SA; Dicionário Aberto) exigem atribuição. Registre a fonte em cada linha e mantenha `dataset/ATTRIBUTION.md` atualizado.
- Dicas geradas com auxílio de LLM passam por revisão humana antes de entrar no dataset: nascem em `dataset/drafts/<tema>.csv` com fonte `llm-rascunho`, e só as linhas marcadas `llm-revisada` (ou `autoral`) vão para `dataset/words/` com `tool/promote_reviewed.sh <tema>`. O gerador recusa `llm-rascunho` e fontes fora do `ATTRIBUTION.md`.
- Temas não usam marcas, escudos ou imagens de terceiros.

## Convenções

- Código, identificadores e commits em **inglês**. Textos de UI em **PT-BR** via `flutter_localizations`/ARB (nada hardcoded).
- Commits no padrão **Conventional Commits** (`feat(play): ...`, `fix(gen): ...`).
- Testes:
  - `crossword_domain`: unitários puros, cobertura alta.
  - App: testes de widget para a grade e o teclado. Adapters de ads/IAP testados com fakes das portas.
  - Gerador: table-driven + golden files dos JSON gerados.
- Nenhum SDK de terceiros fora dos adapters de `infrastructure/`.
- Nada de rede no caminho principal do app; ele precisa funcionar em modo avião.

## Comandos

```bash
# Dart/Flutter
dart pub get                       # na raiz (workspace)
dart run build_runner build -d     # dentro do pacote/app que usa codegen
flutter test                       # em cada pacote/app
flutter analyze

# Gerador
cd tools/crossword-gen
go test ./...
go run ./cmd/crossword-gen --dataset ../../dataset --out ../../apps/cruzatema/assets/puzzles --seed 42
```

## Roadmap inicial

1. Scaffold do monorepo (workspace, pacotes vazios, lint, CI com analyze + test).
2. `crossword_domain` com casos de uso e testes.
3. Gerador em Go: formato americano primeiro, depois diretas.
4. Tela de jogo (grade + teclado customizado + barra de dica) com `AssetPuzzleRepository`.
5. Persistência de progresso (Drift).
6. Catálogo de temas e desafio diário.
7. Consentimento, anúncios, `remove_ads` e restaurar compras.
8. Primeiros temas: Brasil (capitais e estados), Culinária brasileira, Fauna e flora.
