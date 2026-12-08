# Contributing

Bug reports, fixes, docs and translations are welcome.

## Before you start

- For a new feature or a new dependency, open an issue first. This boilerplate stays small: it holds
  what most subscription apps need, without visual styling.
- For a vulnerability, follow [SECURITY.md](SECURITY.md) instead of opening an issue.

## Workflow

1. Fork the repository and clone your fork.
2. Create a branch: `git checkout -b fix/short-description`.
3. `make setup`, then make your change. No account or key is needed for most work.
4. Run the checks:

   ```sh
   make test
   make doctor
   make test-backend       # changes in supabase/ (needs Docker)
   ```

5. Push and open a pull request. Fill in the template.

Keep each pull request to one change.

## Review

Nothing reaches `main` without the maintainer's approval. Do not push to `main` directly.

## Rules

- Write everything in English: code, comments, docs, commit messages.
- UI text goes in the String Catalog, with `pt-BR` and `es` translations. If you cannot translate it,
  say so in the pull request.
- Native SwiftUI components only. No custom styling.
- Talk to external services through the protocols in `App/Sources/Services`, with a demo implementation.
- Never commit keys, real identifiers or personal data. `.env` files stay on your machine.
- Never edit generated files (`App.xcodeproj`, `Info.plist`, entitlements, `Generated.xcconfig`).

[AGENTS.md](AGENTS.md) and the [recipes](docs/agents/recipes.md) show how to add a screen, setting,
table, notification, widget or language. They help people too.

By contributing, you agree that your work is released under the [MIT license](LICENSE).
