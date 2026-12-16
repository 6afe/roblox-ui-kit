--!strict
--[[
	Example.client.luau — roblox-ui-kit demo GUI.

	With Rojo (`rojo serve`) this syncs to StarterPlayerScripts and the
	library to ReplicatedStorage, so pressing Play in Studio shows the demo:
	a settings panel with buttons, a toggle, a slider, a text box, toast
	notifications, dark/light theme switching, and responsive scaling.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage:WaitForChild("roblox-ui-kit"))
local Theme, Scale, Components, Animate = UIKit.Theme, UIKit.Scale, UIKit.Components, UIKit.Animate

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local theme = Theme.new() -- dark by default
local ui = Components.create(theme)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RobloxUIKitDemo"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

-- Design at 1280x720; UIScale adapts to phones, tablets and desktops.
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(1280, 720)
root.Parent = screenGui

local uiScale = Instance.new("UIScale")
uiScale.Parent = root
Scale.bindToViewport(uiScale)

local toasts = ui:ToastQueue(screenGui)

local panel = ui:Panel({
	Title = "Settings",
	Size = UDim2.fromOffset(420, 460),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	ListLayout = true,
	Parent = root,
})

ui:Label({
	Text = "A themed, responsive UI kit for Roblox — try the controls, then flip the theme.",
	Muted = true,
	Size = UDim2.new(1, 0, 0, 40),
	LayoutOrder = 1,
	Parent = panel.Instance,
})

ui:Button({
	Text = "Play",
	LayoutOrder = 2,
	Parent = panel.Instance,
	OnActivated = function()
		toasts:Show("Starting game…", { Kind = "success" })
	end,
})

ui:Button({
	Text = "Show a warning toast",
	Variant = "surface",
	LayoutOrder = 3,
	Parent = panel.Instance,
	OnActivated = function()
		toasts:Show("This is a warning toast.", { Kind = "warning" })
	end,
})

local musicToggle = ui:Toggle({
	Label = "Music",
	Value = true,
	LayoutOrder = 4,
	Parent = panel.Instance,
	OnChanged = function(enabled)
		toasts:Show(if enabled then "Music on" else "Music off")
	end,
})

local volume = ui:Slider({
	Label = "Volume",
	Min = 0,
	Max = 100,
	Value = 70,
	Step = 5,
	LayoutOrder = 5,
	Parent = panel.Instance,
})

ui:TextBox({
	Placeholder = "Display name",
	LayoutOrder = 6,
	Parent = panel.Instance,
	OnSubmitted = function(text)
		toasts:Show(`Name set to "{text}"`, { Kind = "success" })
	end,
})

ui:Button({
	Text = "Toggle dark / light theme",
	Variant = "surface",
	LayoutOrder = 7,
	Parent = panel.Instance,
	OnActivated = function()
		theme:Toggle()
		toasts:Show(`Theme: {theme:GetName()}`)
	end,
})

ui:Button({
	Text = "Reset demo",
	Variant = "danger",
	LayoutOrder = 8,
	Parent = panel.Instance,
	OnActivated = function()
		musicToggle:SetValue(true, false)
		volume:SetValue(70, false)
		toasts:Show("Demo reset.", { Kind = "danger" })
	end,
})

Animate.popIn(panel.Instance)
toasts:Show("roblox-ui-kit demo loaded", { Kind = "success" })
