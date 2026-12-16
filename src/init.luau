--!strict
--[[
	roblox-ui-kit — themed, responsive UI components for Roblox, in Luau.

		local UIKit = require(ReplicatedStorage["roblox-ui-kit"])
		local theme = UIKit.Theme.new()
		local ui = UIKit.Components.create(theme)
		local button = ui:Button({ Text = "Play", Parent = screenGui })

	Version 1.0.0 — MIT licensed. https://github.com/6afe/roblox-ui-kit
]]

local Theme = require(script.Theme)
local Scale = require(script.Scale)
local Components = require(script.Components)
local Animate = require(script.Animate)

local UIKit = {
	Theme = Theme,
	Scale = Scale,
	Components = Components,
	Animate = Animate,
	version = "1.0.0",
}

return UIKit
