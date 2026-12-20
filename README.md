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

## Emulador Android

```bash
tool/emulator.sh            # inicia um AVD (ou oferece criar um) e espera o boot
tool/emulator.sh --list     # AVDs, emuladores rodando e imagens instaladas
tool/emulator.sh --check    # confere SDK e aceleração KVM
(cd apps/cruzatema && flutter run)
```

O AVD do projeto é `CruzaTema_pixel_7_API36`. No Linux o emulador precisa de KVM
(`/dev/kvm`); o script explica o que fazer quando ele não está disponível.
