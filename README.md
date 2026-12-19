# CruzaTema

Palavras cruzadas temáticas em português para Android e iOS. 100% offline.

Visão, arquitetura e convenções: [CLAUDE.md](CLAUDE.md).

## Começando

```bash
flutter pub get                      # na raiz: resolve o workspace e gera o l10n
flutter analyze
(cd apps/cruzatema && flutter test)

cd tools/crossword-gen               # gerador (Go 1.27, ver mise.toml)
go test ./...
```
