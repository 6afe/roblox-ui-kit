--!strict
--[[
	Scale.luau — responsive UI scaling math for roblox-ui-kit.

	Core functions are pure and use plain { x = number, y = number } tables
	instead of Vector2, so they can be unit-tested outside Roblox (Lune/Luau
	CLI). Thin adapters convert to/from Roblox types when available.

	Design your UI at a base resolution (default 1280x720), parent it under a
	Frame with a UIScale, and set UIScale.Scale = Scale.scaleForViewport(...).
]]

export type Vec2 = { x: number, y: number }
export type Insets = { top: number, bottom: number, left: number, right: number }
export type DeviceClass = "phone" | "tablet" | "desktop"
export type ScaleMode = "fit" | "fill" | "width" | "height"

export type ScaleOptions = {
	mode: ScaleMode?,
	min: number?,
	max: number?,
}

local Scale = {}

Scale.DEFAULT_BASE: Vec2 = { x = 1280, y = 720 }

local function assertVec2(value: Vec2, name: string)
	assert(type(value) == "table", `{name} must be a table with x and y`)
	assert(type(value.x) == "number" and value.x > 0, `{name}.x must be a positive number`)
	assert(type(value.y) == "number" and value.y > 0, `{name}.y must be a positive number`)
end

function Scale.clamp(value: number, min: number, max: number): number
	return math.max(min, math.min(max, value))
end

--[[
	Scale factor that maps a UI designed at `base` onto `viewport`.

	mode "fit"    (default) whole UI visible, letterboxed on odd aspect ratios
	mode "fill"   UI covers the viewport, edges may crop
	mode "width"  scale by width only
	mode "height" scale by height only

	Options min/max clamp the result (defaults 0.5 / 2) so text never becomes
	unreadably small on phones or comically large on ultrawide monitors.
]]
function Scale.scaleForViewport(viewport: Vec2, base: Vec2?, options: ScaleOptions?): number
	assertVec2(viewport, "viewport")
	local design = base or Scale.DEFAULT_BASE
	assertVec2(design, "base")
	local opts: ScaleOptions = options or {}
	local mode = opts.mode or "fit"
	local scaleX = viewport.x / design.x
	local scaleY = viewport.y / design.y
	local scale: number
	if mode == "fill" then
		scale = math.max(scaleX, scaleY)
	elseif mode == "width" then
		scale = scaleX
	elseif mode == "height" then
		scale = scaleY
	else
		scale = math.min(scaleX, scaleY)
	end
	return Scale.clamp(scale, opts.min or 0.5, opts.max or 2)
end

--- Classify a viewport. Based on the shorter side, so orientation does not
--- flip a phone into a "tablet" when rotated.
function Scale.deviceClass(viewport: Vec2): DeviceClass
	assertVec2(viewport, "viewport")
	local shortSide = math.min(viewport.x, viewport.y)
	local longSide = math.max(viewport.x, viewport.y)
	if shortSide < 600 then
		return "phone"
	end
	if shortSide < 900 and longSide < 1400 then
		return "tablet"
	end
	return "desktop"
end

--- Pick a value per device class, falling back to desktop, then tablet.
function Scale.responsiveValue<T>(viewport: Vec2, values: { phone: T?, tablet: T?, desktop: T? }): T?
	local class = Scale.deviceClass(viewport)
	if class == "phone" and values.phone ~= nil then
		return values.phone
	end
	if class == "tablet" and values.tablet ~= nil then
		return values.tablet
	end
	if values.desktop ~= nil then
		return values.desktop
	end
	return values.tablet or values.phone
end

--- Usable size after removing safe-area insets (notch, home indicator, topbar).
function Scale.safeAreaSize(viewport: Vec2, insets: Insets): Vec2
	assertVec2(viewport, "viewport")
	return {
		x = math.max(0, viewport.x - (insets.left or 0) - (insets.right or 0)),
		y = math.max(0, viewport.y - (insets.top or 0) - (insets.bottom or 0)),
	}
end

--- Largest size with `aspect` (width / height) that fits inside `bounds`.
function Scale.aspectFit(bounds: Vec2, aspect: number): Vec2
	assertVec2(bounds, "bounds")
	assert(aspect > 0, "aspect must be positive")
	local width = math.min(bounds.x, bounds.y * aspect)
	return { x = width, y = width / aspect }
end

--- Convert a font size designed at `base` to the size for `viewport`,
--- clamped so body text stays readable.
function Scale.scaledTextSize(designSize: number, viewport: Vec2, base: Vec2?): number
	local scale = Scale.scaleForViewport(viewport, base, { min = 0.75, max = 1.5 })
	return math.round(designSize * scale)
end

-- Roblox adapters -----------------------------------------------------------

--- { x, y } -> Vector2 inside Roblox; returns the table outside Roblox.
function Scale.toVector2(value: Vec2): any
	if Vector2 ~= nil then
		return Vector2.new(value.x, value.y)
	end
	return value
end

--- Vector2 (or { x, y }) -> plain { x, y } table.
function Scale.fromVector2(value: any): Vec2
	return { x = value.X or value.x, y = value.Y or value.y }
end

--- Set a UIScale's Scale from the current viewport. Returns the scale used.
--- Accepts a UIScale instance or any table with a writable `Scale` field.
function Scale.applyUIScale(uiScale: any, viewport: Vec2, base: Vec2?, options: ScaleOptions?): number
	local scale = Scale.scaleForViewport(viewport, base, options)
	uiScale.Scale = scale
	return scale
end

--[[
	Keep a UIScale in sync with the camera viewport inside Roblox.
	Returns a disconnect function. Outside Roblox this is a no-op that
	still returns a callable disconnect.
]]
function Scale.bindToViewport(uiScale: any, base: Vec2?, options: ScaleOptions?): () -> ()
	if workspace == nil or workspace.CurrentCamera == nil then
		return function() end
	end
	local camera = workspace.CurrentCamera
	local function update()
		Scale.applyUIScale(uiScale, Scale.fromVector2(camera.ViewportSize), base, options)
	end
	update()
	local connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	return function()
		connection:Disconnect()
	end
end

return Scale
