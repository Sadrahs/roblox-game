--!strict
-- Small helpers for building UI in code with one consistent style.

local UiKit = {}

UiKit.Font = Enum.Font.FredokaOne
UiKit.PanelColor = Color3.fromRGB(25, 25, 35)
UiKit.GoodColor = Color3.fromRGB(60, 180, 90)
UiKit.BadColor = Color3.fromRGB(255, 110, 110)
UiKit.DisabledColor = Color3.fromRGB(90, 90, 100)
UiKit.AccentColor = Color3.fromRGB(255, 210, 60)
UiKit.MutedTextColor = Color3.fromRGB(180, 180, 190)

function UiKit.corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function UiKit.text(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = UiKit.Font
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

function UiKit.button(parent: Instance, props: { [string]: any }): TextButton
	local button = Instance.new("TextButton")
	button.Font = UiKit.Font
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.AutoButtonColor = true
	button.BackgroundColor3 = UiKit.GoodColor
	for key, value in props do
		(button :: any)[key] = value
	end
	button.Parent = parent
	UiKit.corner(button, 8)
	return button
end

-- A centered panel that scales down on small screens.
function UiKit.panel(parent: Instance, name: string, maxSize: Vector2): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.92, 0.85)
	panel.BackgroundColor3 = UiKit.PanelColor
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	panel.Parent = parent
	UiKit.corner(panel, 14)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = maxSize
	constraint.Parent = panel
	return panel
end

-- Calls a RemoteFunction that answers (ok, message), never throwing.
function UiKit.invoke(remote: RemoteFunction, ...: any): (boolean, string)
	local args = table.pack(...)
	local ok, result, message = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok then
		return false, "Couldn't reach the server, try again."
	end
	return result == true, if typeof(message) == "string" then message else ""
end

return UiKit
