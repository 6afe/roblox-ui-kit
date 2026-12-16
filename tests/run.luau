-- Pure-Luau tests for the environment-independent parts of roblox-ui-kit
-- (Scale math and Theme merging/switching).
--
-- Run with Lune:   lune run tests/run.luau
-- Run with Luau:   luau tests/run.luau   (require paths may need adjusting)
--
-- Components/Animate need Roblox Instances and are exercised by the
-- example GUI in Studio instead.

local Scale = require("../src/Scale")
local Theme = require("../src/Theme")

local passed, failed = 0, 0

local function check(name: string, condition: boolean)
	if condition then
		passed += 1
		print(`ok - {name}`)
	else
		failed += 1
		print(`FAIL - {name}`)
	end
end

local function approx(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Scale.scaleForViewport
check("fit at design size is 1", approx(Scale.scaleForViewport({ x = 1280, y = 720 }), 1))
check("fit letterboxes ultrawide", approx(Scale.scaleForViewport({ x = 2560, y = 720 }), 1))
check("fill covers ultrawide", approx(Scale.scaleForViewport({ x = 2560, y = 720 }, nil, { mode = "fill" }), 2))
check("width mode scales by width", approx(Scale.scaleForViewport({ x = 640, y = 720 }, nil, { mode = "width" }), 0.5))
check("height mode scales by height", approx(Scale.scaleForViewport({ x = 1280, y = 360 }, nil, { mode = "height" }), 0.5))
check("min clamp protects phones", approx(Scale.scaleForViewport({ x = 320, y = 568 }), 0.5))
check("max clamp protects huge screens", approx(Scale.scaleForViewport({ x = 5120, y = 2880 }), 2))
check("custom base size", approx(Scale.scaleForViewport({ x = 800, y = 600 }, { x = 800, y = 600 }), 1))

-- Scale.deviceClass
check("phone portrait", Scale.deviceClass({ x = 390, y = 844 }) == "phone")
check("phone landscape stays phone", Scale.deviceClass({ x = 844, y = 390 }) == "phone")
check("tablet", Scale.deviceClass({ x = 820, y = 1180 }) == "tablet")
check("desktop", Scale.deviceClass({ x = 1920, y = 1080 }) == "desktop")

-- Scale.responsiveValue
local values = { phone = 12, tablet = 16, desktop = 20 }
check("responsive phone value", Scale.responsiveValue({ x = 390, y = 844 }, values) == 12)
check("responsive desktop value", Scale.responsiveValue({ x = 1920, y = 1080 }, values) == 20)
check("responsive fallback", Scale.responsiveValue({ x = 390, y = 844 }, { desktop = 20 }) == 20)

-- Scale.safeAreaSize / aspectFit / scaledTextSize
local safe = Scale.safeAreaSize({ x = 390, y = 844 }, { top = 47, bottom = 34, left = 0, right = 0 })
check("safe area subtracts insets", safe.x == 390 and safe.y == 844 - 81)
local fitted = Scale.aspectFit({ x = 1000, y = 1000 }, 16 / 9)
check("aspectFit keeps 16:9", approx(fitted.x / fitted.y, 16 / 9) and fitted.x == 1000)
check("scaledTextSize at design size", Scale.scaledTextSize(16, { x = 1280, y = 720 }) == 16)
check("scaledTextSize clamps small screens", Scale.scaledTextSize(16, { x = 320, y = 568 }) == 12)

-- Theme defaults and merging
local theme = Theme.new()
check("default theme is dark", theme:GetName() == "dark")
check("token path lookup", theme:Get("spacing.md") == 12)
check("color token outside Roblox is a table", theme:Color("primary").r == 88)

local custom = Theme.new({ colors = { primary = { r = 255, g = 120, b = 40 } } })
check("override merges one color", custom:Color("primary").r == 255)
check("override keeps other tokens", custom:Color("surface").r == theme:Color("surface").r)
check("presets are not mutated by overrides", Theme.new():Color("primary").r == 88)

-- Theme switching + listeners
local notifications = 0
local disconnect = theme:OnChanged(function()
	notifications += 1
end)
theme:SetTheme("light")
check("SetTheme switches preset", theme:GetName() == "light")
check("listener fired once", notifications == 1)
theme:Toggle()
check("Toggle returns to dark", theme:GetName() == "dark")
disconnect()
theme:Toggle()
check("disconnected listener not fired", notifications == 2)

-- Overrides survive preset switches
custom:SetTheme("light")
check("override survives SetTheme", custom:Color("primary").r == 255)
check("light surface applied", custom:Color("surface").r == 255)

-- ApplyOverrides
local live = Theme.new()
live:ApplyOverrides({ radius = { md = 20 } })
check("ApplyOverrides merges live", live:Get("radius.md") == 20)
check("ApplyOverrides keeps siblings", live:Get("radius.sm") == 6)

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then
	error(`{failed} test(s) failed`)
end
