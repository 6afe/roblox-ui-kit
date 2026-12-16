--!strict
--[[
	Components.luau — themed UI component factories.

		local Components = require(ReplicatedStorage["roblox-ui-kit"].Components)
		local ui = Components.create(theme)
		local button = ui:Button({ Text = "Play", OnActivated = function() ... end })
		button.Instance.Parent = screenGui
		-- later: button:Destroy()

	Every component returns a handle table:
		{ Instance = <GuiObject>, Destroy = function(self) ... end, ... }
	Destroy disconnects theme listeners and input connections, then destroys
	the Instance. Components re-color themselves when the theme changes.
]]

local Components = {}

type Handle = {
	Instance: any,
	Destroy: (Handle) -> (),
	[string]: any,
}

local function newHandle(instance: any, cleanups: { () -> () }): Handle
	local handle: Handle = { Instance = instance } :: any
	function handle.Destroy(_self: Handle)
		for _, cleanup in ipairs(cleanups) do
			cleanup()
		end
		table.clear(cleanups)
		instance:Destroy()
	end
	return handle
end

local function applyCorner(parent: any, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

local function applyStroke(parent: any, theme: any, colorName: string, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = theme:Color(colorName)
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function applyPadding(parent: any, theme: any, amount: number?)
	local pad = amount or theme.Tokens.spacing.md
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, pad)
	padding.PaddingBottom = UDim.new(0, pad)
	padding.PaddingLeft = UDim.new(0, pad)
	padding.PaddingRight = UDim.new(0, pad)
	padding.Parent = parent
	return padding
end

local function baseProps(instance: any, props: { [string]: any })
	if props.Name ~= nil then
		instance.Name = props.Name
	end
	if props.Size ~= nil then
		instance.Size = props.Size
	end
	if props.Position ~= nil then
		instance.Position = props.Position
	end
	if props.AnchorPoint ~= nil then
		instance.AnchorPoint = props.AnchorPoint
	end
	if props.LayoutOrder ~= nil then
		instance.LayoutOrder = props.LayoutOrder
	end
	if props.Parent ~= nil then
		instance.Parent = props.Parent
	end
end

local Factory = {}
Factory.__index = Factory

--- Create a component factory bound to a theme.
function Components.create(theme: any): any
	assert(theme ~= nil, "Components.create requires a theme")
	return setmetatable({ Theme = theme }, Factory)
end

export type ButtonProps = {
	Text: string?,
	Variant: ("primary" | "surface" | "danger")?,
	Size: any?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
	OnActivated: (() -> ())?,
}

function Factory.Button(self: any, props: ButtonProps?): Handle
	local theme = self.Theme
	local options: ButtonProps = props or {}
	local variant = options.Variant or "primary"

	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.Text = options.Text or "Button"
	button.TextSize = theme.Tokens.textSize.md
	button.Font = theme:Font("bold")
	button.Size = UDim2.fromOffset(180, 44)
	applyCorner(button, theme.Tokens.radius.md)
	local stroke = applyStroke(button, theme, "border")
	applyPadding(button, theme, theme.Tokens.spacing.sm)
	baseProps(button, options :: any)

	local state = "normal"
	local function paint()
		if variant == "primary" then
			local token = "primary"
			if state == "hover" then
				token = "primaryHover"
			elseif state == "pressed" then
				token = "primaryPressed"
			end
			button.BackgroundColor3 = theme:Color(token)
			button.TextColor3 = theme:Color("text")
			stroke.Color = theme:Color(token)
		elseif variant == "danger" then
			button.BackgroundColor3 = theme:Color("danger")
			button.TextColor3 = theme:Color("text")
			stroke.Color = theme:Color("danger")
		else
			button.BackgroundColor3 = theme:Color(if state == "normal" then "surface" else "surfaceElevated")
			button.TextColor3 = theme:Color("text")
			stroke.Color = theme:Color("border")
		end
		button.Font = theme:Font("bold")
	end
	paint()

	local cleanups: { () -> () } = {}
	table.insert(cleanups, theme:OnChanged(paint))
	local connections = {
		button.MouseEnter:Connect(function()
			state = "hover"
			paint()
		end),
		button.MouseLeave:Connect(function()
			state = "normal"
			paint()
		end),
		button.MouseButton1Down:Connect(function()
			state = "pressed"
			paint()
		end),
		button.MouseButton1Up:Connect(function()
			state = "hover"
			paint()
		end),
	}
	if options.OnActivated ~= nil then
		table.insert(connections, button.Activated:Connect(options.OnActivated))
	end
	table.insert(cleanups, function()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end)

	return newHandle(button, cleanups)
end

export type PanelProps = {
	Title: string?,
	Size: any?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
	Padding: number?,
	ListLayout: boolean?,
}

function Factory.Panel(self: any, props: PanelProps?): Handle
	local theme = self.Theme
	local options: PanelProps = props or {}
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(360, 280)
	applyCorner(panel, theme.Tokens.radius.lg)
	local stroke = applyStroke(panel, theme, "border")
	applyPadding(panel, theme, options.Padding)
	if options.ListLayout then
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, theme.Tokens.spacing.sm)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = panel
	end

	local titleLabel = nil
	if options.Title ~= nil then
		titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "Title"
		titleLabel.BackgroundTransparency = 1
		titleLabel.Text = options.Title
		titleLabel.TextSize = theme.Tokens.textSize.xl
		titleLabel.Font = theme:Font("bold")
		titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		titleLabel.Size = UDim2.new(1, 0, 0, 32)
		titleLabel.Parent = panel
	end
	baseProps(panel, options :: any)

	local function paint()
		panel.BackgroundColor3 = theme:Color("surface")
		stroke.Color = theme:Color("border")
		if titleLabel ~= nil then
			titleLabel.TextColor3 = theme:Color("text")
			titleLabel.Font = theme:Font("bold")
		end
	end
	paint()
	return newHandle(panel, { theme:OnChanged(paint) })
end

export type LabelProps = {
	Text: string?,
	Muted: boolean?,
	TextSize: number?,
	Size: any?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
}

function Factory.Label(self: any, props: LabelProps?): Handle
	local theme = self.Theme
	local options: LabelProps = props or {}
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = options.Text or ""
	label.TextSize = options.TextSize or theme.Tokens.textSize.md
	label.Font = theme:Font("family")
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 0, 24)
	baseProps(label, options :: any)
	local function paint()
		label.TextColor3 = theme:Color(if options.Muted then "textMuted" else "text")
		label.Font = theme:Font("family")
	end
	paint()
	return newHandle(label, { theme:OnChanged(paint) })
end

export type TextBoxProps = {
	Placeholder: string?,
	Text: string?,
	Size: any?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
	OnChanged: ((string) -> ())?,
	OnSubmitted: ((string) -> ())?,
}

function Factory.TextBox(self: any, props: TextBoxProps?): Handle
	local theme = self.Theme
	local options: TextBoxProps = props or {}
	local box = Instance.new("TextBox")
	box.PlaceholderText = options.Placeholder or ""
	box.Text = options.Text or ""
	box.TextSize = theme.Tokens.textSize.md
	box.Font = theme:Font("family")
	box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Size = UDim2.fromOffset(240, 40)
	applyCorner(box, theme.Tokens.radius.md)
	local stroke = applyStroke(box, theme, "border")
	applyPadding(box, theme, theme.Tokens.spacing.sm)
	baseProps(box, options :: any)

	local focused = false
	local function paint()
		box.BackgroundColor3 = theme:Color("background")
		box.TextColor3 = theme:Color("text")
		box.PlaceholderColor3 = theme:Color("textMuted")
		box.Font = theme:Font("family")
		stroke.Color = theme:Color(if focused then "primary" else "border")
		stroke.Thickness = if focused then 2 else 1
	end
	paint()

	local connections = {
		box.Focused:Connect(function()
			focused = true
			paint()
		end),
		box.FocusLost:Connect(function(enterPressed: boolean)
			focused = false
			paint()
			if enterPressed and options.OnSubmitted ~= nil then
				options.OnSubmitted(box.Text)
			end
		end),
	}
	if options.OnChanged ~= nil then
		table.insert(connections, box:GetPropertyChangedSignal("Text"):Connect(function()
			(options.OnChanged :: (string) -> ())(box.Text)
		end))
	end
	local cleanups: { () -> () } = { theme:OnChanged(paint) }
	table.insert(cleanups, function()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end)
	return newHandle(box, cleanups)
end

export type ToggleProps = {
	Value: boolean?,
	Label: string?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
	OnChanged: ((boolean) -> ())?,
}

function Factory.Toggle(self: any, props: ToggleProps?): Handle
	local theme = self.Theme
	local options: ToggleProps = props or {}
	local value = options.Value or false

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(220, 32)

	local track = Instance.new("TextButton")
	track.Name = "Track"
	track.AutoButtonColor = false
	track.Text = ""
	track.Size = UDim2.fromOffset(52, 28)
	track.Position = UDim2.fromOffset(0, 2)
	applyCorner(track, theme.Tokens.radius.pill)
	track.Parent = root

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.fromOffset(22, 22)
	applyCorner(knob, theme.Tokens.radius.pill)
	knob.Parent = track

	local label = nil
	if options.Label ~= nil then
		label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Text = options.Label
		label.TextSize = theme.Tokens.textSize.md
		label.Font = theme:Font("family")
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.fromOffset(64, 0)
		label.Size = UDim2.new(1, -64, 1, 0)
		label.Parent = root
	end
	baseProps(root, options :: any)
	if options.Position == nil and options.Parent == nil then
		root.Size = UDim2.fromOffset(220, 32)
	end

	local function paint()
		track.BackgroundColor3 = theme:Color(if value then "primary" else "surfaceElevated")
		knob.BackgroundColor3 = theme:Color("text")
		knob.Position = UDim2.fromOffset(if value then 27 else 3, 3)
		if label ~= nil then
			label.TextColor3 = theme:Color("text")
			label.Font = theme:Font("family")
		end
	end
	paint()

	local handle = newHandle(root, { theme:OnChanged(paint) })
	function handle.SetValue(_self: Handle, newValue: boolean, fireCallback: boolean?)
		value = newValue
		paint()
		if fireCallback ~= false and options.OnChanged ~= nil then
			options.OnChanged(value)
		end
	end
	function handle.GetValue(_self: Handle): boolean
		return value
	end
	local connection = track.Activated:Connect(function()
		handle:SetValue(not value)
	end)
	local originalDestroy = handle.Destroy
	function handle.Destroy(selfHandle: Handle)
		connection:Disconnect()
		originalDestroy(selfHandle)
	end
	return handle
end

export type SliderProps = {
	Min: number?,
	Max: number?,
	Value: number?,
	Step: number?,
	Label: string?,
	Size: any?,
	Position: any?,
	AnchorPoint: any?,
	Parent: any?,
	Name: string?,
	LayoutOrder: number?,
	OnChanged: ((number) -> ())?,
}

function Factory.Slider(self: any, props: SliderProps?): Handle
	local theme = self.Theme
	local options: SliderProps = props or {}
	local min = options.Min or 0
	local max = options.Max or 100
	local step = options.Step or 1
	assert(max > min, "Slider Max must be greater than Min")
	local value = math.clamp(options.Value or min, min, max)

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(260, 44)

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.TextSize = theme.Tokens.textSize.sm
	label.Font = theme:Font("medium")
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 0, 18)
	label.Parent = root

	local track = Instance.new("TextButton")
	track.Name = "Track"
	track.AutoButtonColor = false
	track.Text = ""
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.fromOffset(0, 28)
	applyCorner(track, theme.Tokens.radius.pill)
	track.Parent = root

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	applyCorner(fill, theme.Tokens.radius.pill)
	fill.Parent = track

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.fromOffset(18, 18)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	applyCorner(knob, theme.Tokens.radius.pill)
	knob.Parent = track

	baseProps(root, options :: any)

	local function paint()
		local fraction = (value - min) / (max - min)
		label.Text = `{options.Label or "Value"}: {value}`
		label.TextColor3 = theme:Color("textMuted")
		label.Font = theme:Font("medium")
		track.BackgroundColor3 = theme:Color("surfaceElevated")
		fill.BackgroundColor3 = theme:Color("primary")
		fill.Size = UDim2.fromScale(fraction, 1)
		knob.BackgroundColor3 = theme:Color("text")
		knob.Position = UDim2.fromScale(fraction, 0.5)
	end
	paint()

	local handle = newHandle(root, { theme:OnChanged(paint) })
	function handle.SetValue(_self: Handle, newValue: number, fireCallback: boolean?)
		local snapped = math.round((math.clamp(newValue, min, max) - min) / step) * step + min
		value = math.clamp(snapped, min, max)
		paint()
		if fireCallback ~= false and options.OnChanged ~= nil then
			options.OnChanged(value)
		end
	end
	function handle.GetValue(_self: Handle): number
		return value
	end

	local dragging = false
	local function updateFromInput(input: any)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local fraction = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
		handle:SetValue(min + fraction * (max - min))
	end
	local connections = {
		track.InputBegan:Connect(function(input: any)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = true
				updateFromInput(input)
			end
		end),
		track.InputEnded:Connect(function(input: any)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = false
			end
		end),
	}
	local userInput = game:GetService("UserInputService")
	table.insert(connections, userInput.InputChanged:Connect(function(input: any)
		if dragging
			and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch)
		then
			updateFromInput(input)
		end
	end))
	local originalDestroy = handle.Destroy
	function handle.Destroy(selfHandle: Handle)
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		originalDestroy(selfHandle)
	end
	return handle
end

export type ToastOptions = {
	Duration: number?,
	Kind: ("info" | "success" | "warning" | "danger")?,
}

--[[
	Toast queue: stacks notifications in a corner container and auto-dismisses.
		local toasts = ui:ToastQueue(screenGui)
		toasts:Show("Saved!", { Kind = "success" })
]]
function Factory.ToastQueue(self: any, parent: any): any
	local theme = self.Theme
	local container = Instance.new("Frame")
	container.Name = "ToastQueue"
	container.BackgroundTransparency = 1
	container.AnchorPoint = Vector2.new(1, 1)
	container.Position = UDim2.new(1, -16, 1, -16)
	container.Size = UDim2.fromOffset(320, 400)
	container.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, theme.Tokens.spacing.sm)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local queue: any = { Instance = container }
	local order = 0
	function queue.Show(_self: any, message: string, options: ToastOptions?)
		local opts: ToastOptions = options or {}
		order += 1
		local toast = Instance.new("Frame")
		toast.Name = "Toast"
		toast.LayoutOrder = order
		toast.Size = UDim2.new(1, 0, 0, 48)
		applyCorner(toast, theme.Tokens.radius.md)
		local accentName = "primary"
		if opts.Kind == "success" then
			accentName = "success"
		elseif opts.Kind == "warning" then
			accentName = "warning"
		elseif opts.Kind == "danger" then
			accentName = "danger"
		end
		local stroke = applyStroke(toast, theme, accentName, 2)
		applyPadding(toast, theme, theme.Tokens.spacing.md)
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Text = message
		text.TextWrapped = true
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Size = UDim2.fromScale(1, 1)
		text.Parent = toast

		local function paint()
			toast.BackgroundColor3 = theme:Color("surfaceElevated")
			stroke.Color = theme:Color(accentName)
			text.TextColor3 = theme:Color("text")
			text.Font = theme:Font("medium")
			text.TextSize = theme.Tokens.textSize.md
		end
		paint()
		local disconnect = theme:OnChanged(paint)
		toast.Parent = container

		local duration = opts.Duration or 3.5
		task.delay(duration, function()
			disconnect()
			toast:Destroy()
		end)
		return toast
	end
	function queue.Destroy(_self: any)
		container:Destroy()
	end
	return queue
end

return Components
