# Changelog

## 1.0.0

- Initial release.
- `Theme`: dark/light design-token presets (colors, fonts, radius, spacing,
  text sizes), deep-merge overrides, runtime preset switching with
  `OnChanged` listeners.
- `Scale`: pure responsive scaling math (`scaleForViewport`, `deviceClass`,
  `responsiveValue`, `safeAreaSize`, `aspectFit`, `scaledTextSize`) with
  Roblox adapters (`bindToViewport`, `applyUIScale`).
- `Components`: themed Button (hover/pressed states, variants), Panel,
  Label, TextBox (focus ring), Toggle, Slider (mouse + touch), and a
  stacking Toast queue. Every component returns a handle with `Destroy()`
  and re-colors on theme change.
- `Animate`: `fadeIn`/`fadeOut`, `popIn`, `slideIn`, easing presets —
  safe no-ops outside Roblox.
- Wally package (`6afe/roblox-ui-kit`) and Rojo project with a complete
  demo GUI; pure-Luau tests for Theme/Scale and a Node structural validator.
