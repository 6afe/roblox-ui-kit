--!strict
--[[
	Theme.luau — design tokens and theme switching for roblox-ui-kit.

	Colors are stored as plain { r = 0-255, g = 0-255, b = 0-255 } tables so
	the module works (and can be unit-tested) outside Roblox. Inside Roblox,
	`theme:Color("primary")` converts a token to a Color3 for you.

	Usage:
		local Theme = require(ReplicatedStorage["roblox-ui-kit"].Theme)
		local theme = Theme.new()            -- dark theme by default
		local light = Theme.new(nil, "light")
		local custom = Theme.new({ colors = { primary = { r = 255, g = 120, b = 40 } } })
		theme:SetTheme("light")              -- fires OnChanged listeners
		local disconnect = theme:OnChanged(function(newTheme) ... end)
]]

export type ColorToken = { r: number, g: number, b: number }

export type ThemeTokens = {
	name: string,
	colors: { [string]: ColorToken },
	fonts: { [string]: string },
	radius: { [string]: number },
	spacing: { [string]: number },
	textSize: { [string]: number },
}

local function rgb(r: number, g: number, b: number): ColorToken
	return { r = r, g = g, b = b }
end

local DARK: ThemeTokens = {
	name = "dark",
	colors = {
		background = rgb(18, 18, 24),
		surface = rgb(30, 30, 40),
		surfaceElevated = rgb(42, 42, 56),
		primary = rgb(88, 101, 242),
		primaryHover = rgb(108, 120, 255),
		primaryPressed = rgb(70, 82, 210),
		text = rgb(242, 243, 247),
		textMuted = rgb(160, 163, 178),
		border = rgb(58, 58, 74),
		success = rgb(46, 204, 113),
		warning = rgb(241, 196, 15),
		danger = rgb(231, 76, 60),
		overlay = rgb(0, 0, 0),
	},
	fonts = {
		family = "Gotham",
		medium = "GothamMedium",
		bold = "GothamBold",
		mono = "Code",
	},
	radius = { none = 0, sm = 6, md = 10, lg = 16, pill = 999 },
	spacing = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32 },
	textSize = { sm = 13, md = 15, lg = 18, xl = 22, title = 28 },
}

local LIGHT: ThemeTokens = {
	name = "light",
	colors = {
		background = rgb(244, 245, 248),
		surface = rgb(255, 255, 255),
		surfaceElevated = rgb(255, 255, 255),
		primary = rgb(88, 101, 242),
		primaryHover = rgb(108, 120, 255),
		primaryPressed = rgb(70, 82, 210),
		text = rgb(24, 25, 32),
		textMuted = rgb(96, 99, 112),
		border = rgb(214, 216, 224),
		success = rgb(34, 168, 92),
		warning = rgb(214, 164, 10),
		danger = rgb(214, 58, 44),
		overlay = rgb(0, 0, 0),
	},
	fonts = DARK.fonts,
	radius = DARK.radius,
	spacing = DARK.spacing,
	textSize = DARK.textSize,
}

local PRESETS: { [string]: ThemeTokens } = {
	dark = DARK,
	light = LIGHT,
}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deepCopy(item)
	end
	return copy
end

local function deepMerge(base: any, overrides: any): any
	local result = deepCopy(base)
	if type(overrides) ~= "table" then
		return result
	end
	for key, value in pairs(overrides) do
		if type(value) == "table" and type(result[key]) == "table" then
			result[key] = deepMerge(result[key], value)
		else
			result[key] = deepCopy(value)
		end
	end
	return result
end

local Theme = {}
Theme.__index = Theme
Theme.Presets = PRESETS

export type Theme = typeof(setmetatable(
	{} :: {
		Tokens: ThemeTokens,
		_listeners: { (Theme) -> () },
		_overrides: { [string]: any }?,
	},
	Theme
))

--- Create a theme. `presetName` is "dark" (default) or "light".
--- `overrides` is deep-merged over the preset, e.g. { colors = { primary = {...} } }.
function Theme.new(overrides: { [string]: any }?, presetName: string?): Theme
	local preset = PRESETS[presetName or "dark"]
	assert(preset ~= nil, `Unknown theme preset: {tostring(presetName)}`)
	local self = setmetatable({}, Theme)
	self.Tokens = deepMerge(preset, overrides)
	self._listeners = {}
	self._overrides = overrides
	return self
end

function Theme.dark(overrides: { [string]: any }?): Theme
	return Theme.new(overrides, "dark")
end

function Theme.light(overrides: { [string]: any }?): Theme
	return Theme.new(overrides, "light")
end

--- Current preset name ("dark" / "light" / custom name from overrides).
function Theme.GetName(self: Theme): string
	return self.Tokens.name
end

--- Read a token by dotted path, e.g. theme:Get("spacing.md").
function Theme.Get(self: Theme, path: string): any
	local current: any = self.Tokens
	for part in string.gmatch(path, "[^%.]+") do
		if type(current) ~= "table" then
			return nil
		end
		current = current[part]
	end
	return current
end

--- Resolve a color token. Returns a Color3 inside Roblox, or the raw
--- { r, g, b } table outside Roblox (tests, tooling).
function Theme.Color(self: Theme, name: string): any
	local token = self.Tokens.colors[name]
	assert(token ~= nil, `Unknown color token: {name}`)
	if Color3 ~= nil then
		return Color3.fromRGB(token.r, token.g, token.b)
	end
	return token
end

--- Resolve a font token to an Enum.Font inside Roblox, or its name outside.
function Theme.Font(self: Theme, name: string): any
	local fontName = self.Tokens.fonts[name] or name
	if Enum ~= nil then
		local ok, font = pcall(function()
			return Enum.Font[fontName]
		end)
		if ok and font ~= nil then
			return font
		end
	end
	return fontName
end

--- Subscribe to theme changes. Returns a disconnect function.
function Theme.OnChanged(self: Theme, callback: (Theme) -> ()): () -> ()
	table.insert(self._listeners, callback)
	return function()
		local index = table.find(self._listeners, callback)
		if index ~= nil then
			table.remove(self._listeners, index)
		end
	end
end

function Theme._fireChanged(self: Theme)
	-- Copy first: listeners may disconnect themselves while running.
	local listeners = table.clone(self._listeners)
	for _, callback in ipairs(listeners) do
		callback(self)
	end
end

--- Switch preset, keeping any overrides passed to Theme.new.
function Theme.SetTheme(self: Theme, presetName: string)
	local preset = PRESETS[presetName]
	assert(preset ~= nil, `Unknown theme preset: {presetName}`)
	self.Tokens = deepMerge(preset, self._overrides)
	self:_fireChanged()
end

--- Toggle between dark and light.
function Theme.Toggle(self: Theme)
	if self.Tokens.name == "dark" then
		self:SetTheme("light")
	else
		self:SetTheme("dark")
	end
end

--- Merge new overrides into the live theme and notify listeners.
function Theme.ApplyOverrides(self: Theme, overrides: { [string]: any })
	self._overrides = deepMerge(self._overrides or {}, overrides)
	self.Tokens = deepMerge(self.Tokens, overrides)
	self:_fireChanged()
end

return Theme
