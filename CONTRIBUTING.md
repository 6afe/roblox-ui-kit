# Contributing

Thanks for helping improve roblox-ui-kit!

## Setup

- [Rojo](https://rojo.space) for syncing into Studio: `rojo serve`, then
  connect the Studio plugin and press Play to see the demo GUI.
- [Wally](https://wally.run) if you want to test the packaged install.
- Node 18+ for the structural validator; [Lune](https://lune-org.github.io/docs)
  (optional) for the pure-Luau tests.

## Checks before opening a PR

```bash
node scripts/validate.mjs   # required files, manifests, block balance
lune run tests/run.luau     # Scale + Theme unit tests
```

Also open the example in Studio and click through every component in both
themes — Components/Animate need real Instances, so the demo is their test.

## Guidelines

- Keep `--!strict` and typed public APIs; tabs for indentation.
- New components must be themed (no hard-coded colors), return a handle with
  `Destroy()`, and clean up every connection/listener they create.
- Pure logic belongs in `Scale`/`Theme`-style modules that stay testable
  outside Roblox; Instance code belongs in `Components`/`Animate`.
- Update README, CHANGELOG, and the example when adding public API.
