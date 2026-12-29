# Contributing

Thanks for considering a contribution to DataGuard!

## Development setup

1. Install the MoonBit toolchain and the native build tools required by your platform.
2. Clone the repository.
3. From the repository root, run:

```bash
moon check
moon test
moon build --target native
```

## Making changes

- Keep the reusable validation core separate from CLI and filesystem concerns.
- Add or update tests when changing validation behavior.
- Keep rule names, issue codes, and report fields consistent with the existing public API.
- Update the README or documentation when user-visible behavior changes.
- Avoid claiming support for features that are not implemented.

## Pull requests

Please include:

- A concise description of the problem and proposed change.
- Tests or reproduction steps.
- Any relevant documentation updates.
- Notes about compatibility changes to rule syntax or report structure.

For larger changes, open an issue first so the scope can be discussed.

## License

By contributing, you agree that your contributions are provided under the project's Apache-2.0 license.
