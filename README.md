# roblox-ui-kit

Themed, responsive UI components for Roblox, written in Luau — buttons, panels,
toggles, sliders, text boxes and toast notifications, driven by design tokens
with dark/light themes, plus viewport scaling math so one UI works on phones,
tablets and desktops.

- **Zero dependencies**, `--!strict` Luau with typed public APIs
- **Design-token themes** — colors, fonts, radius, spacing; switch dark/light
  at runtime and every component re-colors itself
- **Responsive by default** — design at 1280×720, scale to any viewport with
  safe-area and device-class helpers
- **Wally + Rojo friendly**, and the pure parts (theme/scale) are unit-testable
  outside Roblox with Lune

## Install

### Wally

Add to your `wally.toml`:

```toml
[dependencies]
roblox-ui-kit = "6afe/roblox-ui-kit@1.0.0"
```

Then `wally install` and require it from `ReplicatedStorage.Packages`.

### Rojo

Clone this repo and run `rojo serve` — `default.project.json` syncs the
library to `ReplicatedStorage/roblox-ui-kit` and the demo to
`StarterPlayerScripts`, so pressing Play in Studio shows the example GUI.
To vendor it into your own project, copy `src/` and map it the same way.

## Quick start

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIKit = require(ReplicatedStorage["roblox-ui-kit"])

local theme = UIKit.Theme.new() -- dark; Theme.new(nil, "light") for light
local ui = UIKit.Components.create(theme)

local screenGui = Instance.new("ScreenGui")
screenGui.Parent = playerGui

-- Responsive root: design at 1280x720, scale to the device.
local root = Instance.new("Frame")
root.BackgroundTransparency = 1
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(1280, 720)
root.Parent = screenGui

local uiScale = Instance.new("UIScale")
uiScale.Parent = root
UIKit.Scale.bindToViewport(uiScale)

local toasts = ui:ToastQueue(screenGui)

local panel = ui:Panel({
	Title = "Settings",
	Size = UDim2.fromOffset(420, 460),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	ListLayout = true,
	Parent = root,
})

ui:Button({
	Text = "Play",
	LayoutOrder = 1,
	Parent = panel.Instance,
	OnActivated = function()
		toasts:Show("Starting game…", { Kind = "success" })
	end,
})

ui:Toggle({
	Label = "Music",
	Value = true,
	LayoutOrder = 2,
	Parent = panel.Instance,
	OnChanged = function(enabled)
		print("music", enabled)
	end,
})

ui:Slider({
	Label = "Volume",
	Min = 0, Max = 100, Value = 70, Step = 5,
	LayoutOrder = 3,
	Parent = panel.Instance,
})

ui:Button({
	Text = "Toggle theme",
	Variant = "surface",
	LayoutOrder = 4,
	Parent = panel.Instance,
	OnActivated = function()
		theme:Toggle() -- every component re-colors automatically
	end,
})
```

See [`examples/Example.client.luau`](examples/Example.client.luau) for the
complete demo.

## Components

Every component returns a handle: `{ Instance = <GuiObject>, Destroy = ... }`.
Call `handle:Destroy()` to disconnect listeners and destroy the instance.

| Component | Highlights |
| --- | --- |
| `ui:Button(props)` | `primary` / `surface` / `danger` variants, hover + pressed states, `OnActivated` |
| `ui:Panel(props)` | Optional title, padding, optional `UIListLayout` for stacked children |
| `ui:Label(props)` | Wrapped text, `Muted` variant |
| `ui:TextBox(props)` | Focus ring, `OnChanged`, `OnSubmitted` (Enter) |
| `ui:Toggle(props)` | Animated-style switch with label; `GetValue` / `SetValue`, `OnChanged` |
| `ui:Slider(props)` | Mouse + touch dragging, `Min`/`Max`/`Step`, `GetValue` / `SetValue`, `OnChanged` |
| `ui:ToastQueue(parent)` | Stacked auto-dismissing toasts: `Show(message, { Kind, Duration })` |

Common props: `Name`, `Size`, `Position`, `AnchorPoint`, `LayoutOrder`, `Parent`.

## Theming

Themes are design tokens, deep-merged over the dark/light presets:

```lua
local theme = UIKit.Theme.new({
	colors = { primary = { r = 255, g = 120, b = 40 } }, -- brand orange
	radius = { md = 14 },
})

theme:SetTheme("light")  -- overrides survive preset switches
theme:Toggle()           -- dark <-> light
theme:ApplyOverrides({ colors = { danger = { r = 200, g = 30, b = 30 } } })

local disconnect = theme:OnChanged(function(t)
	print("theme is now", t:GetName())
end)

theme:Get("spacing.md")  --> 12
theme:Color("primary")   --> Color3 in Roblox, {r,g,b} table outside
theme:Font("bold")       --> Enum.Font.GothamBold
```

Token groups: `colors` (background, surface, surfaceElevated, primary,
primaryHover, primaryPressed, text, textMuted, border, success, warning,
danger, overlay), `fonts`, `radius`, `spacing`, `textSize`.

## Responsive scaling

`Scale` is pure math over plain `{ x, y }` tables, so it is testable outside
Roblox and reusable in tooling:

```lua
local Scale = UIKit.Scale

Scale.scaleForViewport({ x = 390, y = 844 })                    --> 0.5 (clamped)
Scale.scaleForViewport({ x = 2560, y = 720 }, nil, { mode = "fill" }) --> 2
Scale.deviceClass({ x = 390, y = 844 })                         --> "phone"
Scale.responsiveValue({ x = 390, y = 844 }, { phone = 12, desktop = 20 }) --> 12
Scale.safeAreaSize({ x = 390, y = 844 }, { top = 47, bottom = 34, left = 0, right = 0 })
Scale.aspectFit({ x = 1000, y = 1000 }, 16 / 9)
Scale.scaledTextSize(16, { x = 1280, y = 720 })                 --> 16
Scale.bindToViewport(uiScale) -- keep a UIScale synced with the camera
```

Modes: `fit` (default, letterbox), `fill` (cover/crop), `width`, `height`.
Scale is clamped (default 0.5–2) so text stays readable on small phones.

## Animation

```lua
local Animate = UIKit.Animate
Animate.popIn(panel.Instance)                 -- scale pop with Back easing
Animate.fadeIn(frame, { duration = 0.4 })
Animate.fadeOut(frame, { onComplete = cleanup })
Animate.slideIn(frame, "up")                  -- up / down / left / right
Animate.easing("bouncy")                      --> Enum.EasingStyle.Back
```

All animation helpers return `nil` instead of erroring outside Roblox.

## Development

```bash
node scripts/validate.mjs   # structure, manifests, Luau block balance
lune run tests/run.luau     # pure-Luau tests for Scale + Theme (optional)
rojo serve                  # demo GUI in Studio
```

## License

[MIT](LICENSE) © Mohammed Alshehri
