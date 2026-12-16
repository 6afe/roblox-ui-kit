--!strict
--[[
	Animate.luau — small tween helpers wrapping TweenService.

	Every function is safe to call outside Roblox: when TweenService is not
	available they return nil instead of erroring, so shared code and tests
	do not need environment checks at every call site.
]]

local Animate = {}

export type TweenOptions = {
	duration: number?,
	easingStyle: any?,
	easingDirection: any?,
	onComplete: (() -> ())?,
}

local function tweenService(): any
	if game == nil then
		return nil
	end
	local ok, service = pcall(function()
		return game:GetService("TweenService")
	end)
	if ok then
		return service
	end
	return nil
end

--- True when running inside Roblox with TweenService available.
function Animate.isAvailable(): boolean
	return tweenService() ~= nil
end

local function makeTween(instance: any, goals: { [string]: any }, options: TweenOptions?): any
	local service = tweenService()
	if service == nil or instance == nil then
		return nil
	end
	local opts: TweenOptions = options or {}
	local info = TweenInfo.new(
		opts.duration or 0.25,
		opts.easingStyle or Enum.EasingStyle.Quad,
		opts.easingDirection or Enum.EasingDirection.Out
	)
	local tween = service:Create(instance, info, goals)
	if opts.onComplete ~= nil then
		tween.Completed:Connect(function()
			(opts.onComplete :: () -> ())()
		end)
	end
	tween:Play()
	return tween
end

-- Transparency properties that exist on common GuiObject classes.
local TRANSPARENCY_PROPS = { "BackgroundTransparency", "TextTransparency", "ImageTransparency" }

local function transparencyGoals(instance: any, target: number): { [string]: number }
	local goals = {}
	for _, prop in ipairs(TRANSPARENCY_PROPS) do
		local ok = pcall(function()
			return instance[prop]
		end)
		if ok and type(instance[prop]) == "number" then
			goals[prop] = target
		end
	end
	return goals
end

--- Fade a GuiObject (and its text/image) in. Sets Visible = true first.
function Animate.fadeIn(instance: any, options: TweenOptions?): any
	if instance == nil then
		return nil
	end
	instance.Visible = true
	return makeTween(instance, transparencyGoals(instance, 0), options)
end

--- Fade out, then hide. onComplete runs after the instance is hidden.
function Animate.fadeOut(instance: any, options: TweenOptions?): any
	if instance == nil then
		return nil
	end
	local opts: TweenOptions = options or {}
	local userComplete = opts.onComplete
	local merged: TweenOptions = {
		duration = opts.duration,
		easingStyle = opts.easingStyle,
		easingDirection = opts.easingDirection,
		onComplete = function()
			instance.Visible = false
			if userComplete ~= nil then
				userComplete()
			end
		end,
	}
	local tween = makeTween(instance, transparencyGoals(instance, 1), merged)
	if tween == nil then
		instance.Visible = false
	end
	return tween
end

local function ensureUIScale(instance: any): any
	local existing = instance:FindFirstChildOfClass("UIScale")
	if existing ~= nil then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Parent = instance
	return scale
end

--- Pop in with a slight overshoot (Back easing). Great for panels/toasts.
function Animate.popIn(instance: any, options: TweenOptions?): any
	if instance == nil or Instance == nil then
		return nil
	end
	instance.Visible = true
	local scale = ensureUIScale(instance)
	scale.Scale = 0.8
	local opts: TweenOptions = options or {}
	return makeTween(scale, { Scale = 1 }, {
		duration = opts.duration or 0.3,
		easingStyle = opts.easingStyle or Enum.EasingStyle.Back,
		easingDirection = opts.easingDirection or Enum.EasingDirection.Out,
		onComplete = opts.onComplete,
	})
end

export type SlideDirection = "up" | "down" | "left" | "right"

--- Slide in from an offset direction (in pixels) to the current Position.
function Animate.slideIn(instance: any, direction: SlideDirection?, options: TweenOptions?): any
	if instance == nil or UDim2 == nil then
		return nil
	end
	instance.Visible = true
	local target = instance.Position
	local offset = 48
	local dx, dy = 0, 0
	if direction == "down" then
		dy = -offset
	elseif direction == "left" then
		dx = offset
	elseif direction == "right" then
		dx = -offset
	else
		dy = offset
	end
	instance.Position = UDim2.new(
		target.X.Scale,
		target.X.Offset + dx,
		target.Y.Scale,
		target.Y.Offset + dy
	)
	return makeTween(instance, { Position = target }, options)
end

--- Easing presets, resolved lazily so the module loads outside Roblox.
function Animate.easing(name: string): any
	if Enum == nil then
		return nil
	end
	local presets: { [string]: any } = {
		smooth = Enum.EasingStyle.Quad,
		snappy = Enum.EasingStyle.Quint,
		bouncy = Enum.EasingStyle.Back,
		elastic = Enum.EasingStyle.Elastic,
		linear = Enum.EasingStyle.Linear,
	}
	return presets[name]
end

return Animate
