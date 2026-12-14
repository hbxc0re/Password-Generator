# Password Generator (macOS)

<img width="1002" height="843" alt="Screen Shot 2026-12-13 at 11 02 56 PM" src="https://github.com/user-attachments/assets/133139ba-8782-49bf-8c31-9d66d015a19a" />

A native macOS password generator app built with SwiftUI and powered by [`github.com/sethvargo/go-password`](https://github.com/sethvargo/go-password) compiled directly via Go `c-archive` into the application binary.

## Features

- **Cryptographically random password generation** using `sethvargo/go-password` (`crypto/rand`).
- **Configurable parameters**: length (4–128), digits count, symbols count, uppercase toggle, repeat toggle, exclude ambiguous characters (`0`, `O`, `o`, `1`, `l`, `I`), custom symbol pool, and quick presets.
- **Persistent password history**: automatically records every generated password with timestamp, optional label, strength/entropy metadata, pinning, search/filtering, masking/reveal controls, and JSON/CSV export (`~/Library/Application Support/PasswordGenerator/history.json`, saved with `0600` permissions).
- **Clipboard auto-clear**: optional countdown timer (Off, 15s, 30s, 60s) that clears copied passwords from the pasteboard.

## Build & Test

```bash
# Run Go bridge tests
go -C go-core test -v ./...

# Build the macOS .app bundle
./scripts/build_app.sh

# Run Swift unit tests
swift test --package-path .
```

The built application bundle is output at `build/Password Generator.app`.

