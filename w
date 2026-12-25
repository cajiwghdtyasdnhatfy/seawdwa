--[[
	Vareon UI Library  |  v1.0
	Luau · Instances nativas apenas · sem dependências

	Uso:
		local Vareon = loadstring(game:HttpGet("..."))()
		local Window = Vareon:CreateWindow({ Title = "Vareon", Version = "v1.0" })
]]

local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local Players           = game:GetService("Players")
local GuiService        = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

--==================================================================================
-- THEME
--==================================================================================

local Theme = {
	Window         = Color3.fromRGB(11, 11, 13),
	Sidebar        = Color3.fromRGB(16, 16, 19),
	Section        = Color3.fromRGB(20, 20, 23),
	Component      = Color3.fromRGB(23, 23, 27),
	ComponentHover = Color3.fromRGB(30, 30, 36),
	Outline        = Color3.fromRGB(38, 38, 44),
	Accent         = Color3.fromRGB(192, 38, 211),
	AccentHover    = Color3.fromRGB(224, 51, 245),
	Text           = Color3.fromRGB(232, 232, 236),
	Muted          = Color3.fromRGB(122, 122, 133),
	Disabled       = Color3.fromRGB(74, 74, 82),
	ActiveTab      = Color3.fromRGB(26, 13, 28),
	HoverText      = Color3.fromRGB(154, 154, 165),
	Input          = Color3.fromRGB(16, 16, 19),
	White          = Color3.fromRGB(255, 255, 255),
}

local Bindings = {}   -- { obj, prop, token } para re-tematização viva
local function bind(obj, prop, token)
	Bindings[#Bindings + 1] = { obj, prop, token }
end

--==================================================================================
-- UTIL
--==================================================================================

local function new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in next, props or {} do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	if children then
		for _, c in next, children do c.Parent = inst end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(obj, radius)
	local c = new("UICorner", { CornerRadius = UDim.new(0, radius) })
	c.Parent = obj
	return c
end

local function stroke(obj, transparency)
	local s = new("UIStroke", {
		Color = Theme.Outline,
		Thickness = 1,
		Transparency = transparency or 0.35,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	s.Parent = obj
	bind(s, "Color", "Outline")
	return s
end

local function pad(obj, l, r, t, b)
	local p = new("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingBottom = UDim.new(0, b or 0),
	})
	p.Parent = obj
	return p
end

local function vlist(obj, gap)
	local l = new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	l.Parent = obj
	return l
end

local function hlist(obj, gap)
	local l = new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 4),
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	l.Parent = obj
	return l
end

local function tween(obj, time, props, style, dir)
	local info = TweenInfo.new(
		time or 0.12,
		style or Enum.EasingStyle.Quad,
		dir or Enum.EasingDirection.Out
	)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local FONT_FAMILIES = {
	"rbxasset://fonts/families/GothamSSm.json",
	"rbxasset://fonts/families/BuilderSans.json",
}

local function setFont(obj, weight)
	weight = weight or Enum.FontWeight.Regular
	for _, family in next, FONT_FAMILIES do
		local ok = pcall(function()
			obj.FontFace = Font.new(family, weight)
		end)
		if ok then return end
	end
	obj.Font = Enum.Font.GothamMedium
end

local function textLabel(parent, props)
	local lbl = new("TextLabel", props)
	lbl.BackgroundTransparency = 1
	lbl.BorderSizePixel = 0
	setFont(lbl, props.FontWeight)
	lbl.Parent = parent
	return lbl
end

local function clampViewport(x, y)
	local vp = workspace.CurrentCamera.ViewportSize
	return math.clamp(x, 0, math.max(0, vp.X - 1)), math.clamp(y, 0, math.max(0, vp.Y - 1))
end

local function round(v, step)
	step = step or 1
	if step <= 0 then return v end
	return math.floor(v / step + 0.5) * step
end

local function fmtNumber(v, isFloat)
	if isFloat then return string.format("%.1f", v) end
	return tostring(math.floor(v + 0.5))
end

local function toHex(c)
	return string.format(
		"#%02X%02X%02X",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

local function fromHex(s)
	s = tostring(s):gsub("#", ""):gsub("%s", "")
	if #s == 3 then
		s = s:sub(1, 1):rep(2) .. s:sub(2, 2):rep(2) .. s:sub(3, 3):rep(2)
	end
	if #s ~= 6 or s:match("%X") then return nil end
	return Color3.fromRGB(
		tonumber(s:sub(1, 2), 16),
		tonumber(s:sub(3, 4), 16),
		tonumber(s:sub(5, 6), 16)
	)
end

--==================================================================================
-- PRIMITIVAS DE COMPONENTE
--==================================================================================

local ORDER = 0
local function nextOrder()
	ORDER += 1
	return ORDER
end

local function baseRow(parent, height)
	local row = new("Frame", {
		Name = "Component",
		Size = UDim2.new(1, 0, 0, height or 24),
		BackgroundColor3 = Theme.Component,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	corner(row, 3)
	local s = stroke(row)
	pad(row, 8, 8, 6, 6)
	bind(row, "BackgroundColor3", "Component")

	row.MouseEnter:Connect(function()
		if row:GetAttribute("Disabled") then return end
		tween(row, 0.12, { BackgroundColor3 = Theme.ComponentHover })
	end)
	row.MouseLeave:Connect(function()
		if row:GetAttribute("Disabled") then return end
		tween(row, 0.12, { BackgroundColor3 = Theme.Component })
	end)

	row.Parent = parent
	return row, s
end

local function rowLabel(row, text, widthOffset)
	local lbl = textLabel(row, {
		Name = "Label",
		Size = UDim2.new(1, -(widthOffset or 30), 1, 0),
		Position = UDim2.fromScale(0, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		Text = text or "",
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
	})
	bind(lbl, "TextColor3", "Text")
	return lbl
end

local function setRowDisabled(row, strokeObj, disabled, textObjects)
	row:SetAttribute("Disabled", disabled)
	tween(row, 0.12, { BackgroundTransparency = disabled and 0.5 or 0 })
	tween(strokeObj, 0.12, { Transparency = disabled and 0.7 or 0.35 })
	for _, t in next, textObjects or {} do
		tween(t, 0.12, { TextColor3 = disabled and Theme.Disabled or t:GetAttribute("BaseColor") or Theme.Text })
	end
end

--==================================================================================
-- COMPONENTES
--==================================================================================

local Components = {}

-- 1. Toggle ----------------------------------------------------------------------
function Components.Toggle(parent, cfg)
	local row, s = baseRow(parent, 24)
	local lbl = rowLabel(row, cfg.Name or "Toggle", 26)

	local box = new("Frame", {
		Name = "Checkbox",
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	box.Parent = row
	corner(box, 2)
	local boxStroke = stroke(box)
	boxStroke.Color = Theme.Outline

	local check = textLabel(box, {
		Name = "Check",
		Size = UDim2.fromScale(1, 1),
		Text = "✓",
		TextColor3 = Theme.White,
		TextSize = 10,
		TextTransparency = 1,
		ZIndex = 4,
		FontWeight = Enum.FontWeight.Bold,
	})

	local state = cfg.Default == true
	local disabled = false
	local api = {}

	function api:Set(v)
		state = v and true or false
		tween(box, 0.12, {
			BackgroundTransparency = state and 0 or 1,
			BackgroundColor3 = state and Theme.Accent or Theme.Component,
		})
		tween(boxStroke, 0.12, {
			Color = state and Theme.Accent or Theme.Outline,
			Transparency = state and 0.2 or 0.35,
		})
		tween(check, 0.12, { TextTransparency = state and 0 or 1 })
	end

	function api:Get() return state end
	function api:SetDisabled(v)
		disabled = v and true or false
		setRowDisabled(row, s, disabled, { lbl })
	end

	row.InputBegan:Connect(function(input)
		if disabled then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			api:Set(not state)
			if cfg.Callback then task.spawn(cfg.Callback, state) end
		end
	end)

	api:Set(state)
	return api
end

-- 2. Groupbox Toggle -------------------------------------------------------------
function Components.GroupboxToggle(parent, cfg)
	local holder = new("Frame", {
		Name = "GroupboxToggle",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	holder.Parent = parent
	vlist(holder, 4)

	local row, s = baseRow(holder, 24)
	row.Parent = holder
	local lbl = rowLabel(row, cfg.Name or "Groupbox Toggle", 26)

	local box = new("Frame", {
		Name = "Checkbox",
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	box.Parent = row
	corner(box, 2)
	local boxStroke = stroke(box)

	local check = textLabel(box, {
		Size = UDim2.fromScale(1, 1),
		Text = "✓",
		TextColor3 = Theme.White,
		TextSize = 10,
		TextTransparency = 1,
		ZIndex = 4,
		FontWeight = Enum.FontWeight.Bold,
	})

	local body = new("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	body.Parent = holder
	vlist(body, 4)
	pad(body, 10, 0, 2, 0)

	local bar = new("Frame", {
		Name = "Bar",
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	bar.Parent = body
	bind(bar, "BackgroundColor3", "Outline")

	local state = cfg.Default == true
	local api = {}

	function api:Set(v)
		state = v and true or false
		tween(box, 0.12, {
			BackgroundTransparency = state and 0 or 1,
			BackgroundColor3 = state and Theme.Accent or Theme.Component,
		})
		tween(boxStroke, 0.12, { Color = state and Theme.Accent or Theme.Outline })
		tween(check, 0.12, { TextTransparency = state and 0 or 1 })
		body.Visible = state
	end
	function api:Get() return state end
	function api:SetDisabled(v) setRowDisabled(row, s, v, { lbl }) end
	function api:GetBody() return body end

	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			api:Set(not state)
			if cfg.Callback then task.spawn(cfg.Callback, state) end
		end
	end)

	api:Set(state)
	return api
end

-- 3-7. Dropdown ------------------------------------------------------------------
function Components.Dropdown(parent, cfg, variant)
	-- variant: "single" | "multi" | "groupbox"
	local holder = new("Frame", {
		Name = "Dropdown",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	holder.Parent = parent
	vlist(holder, 4)

	local row, s = baseRow(holder, 24)
	row.Parent = holder
	row.ZIndex = 20

	local options = cfg.Options or {}
	local label = rowLabel(row, "", 22)

	local arrow = textLabel(row, {
		Name = "Arrow",
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Text = "▼",
		TextColor3 = Theme.Muted,
		TextSize = 10,
		ZIndex = 21,
	})
	bind(arrow, "TextColor3", "Muted")

	local list
	local isLarge = #options > 6

	if isLarge then
		list = new("ScrollingFrame", {
			Name = "List",
			Size = UDim2.new(1, 16, 0, 120),
			Position = UDim2.new(0, -8, 1, 4),
			BackgroundColor3 = Theme.Section,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Accent,
			ScrollBarImageTransparency = 0.4,
			Visible = false,
			ZIndex = 60,
		})
	else
		list = new("Frame", {
			Name = "List",
			Size = UDim2.new(1, 16, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.new(0, -8, 1, 4),
			BackgroundColor3 = Theme.Section,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 60,
		})
	end
	list.Parent = row
	corner(list, 3)
	stroke(list)
	pad(list, 4, 4, 4, 4)

	local listInner = list
	if isLarge then
		listInner = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 60,
		})
		listInner.Parent = list
	end
	vlist(listInner, 2)

	local multi = variant == "multi"
	local selected = multi and {} or nil
	local placeholder = cfg.Placeholder or (cfg.Default == nil and "option1" or nil)
	local open = false
	local itemWidgets = {}

	local function refreshLabel()
		if multi then
			local names = {}
			for opt in next, selected do names[#names + 1] = opt end
			table.sort(names)
			if #names == 0 then
				label.Text = placeholder or "Select..."
				label.TextColor3 = Theme.Muted
			else
				label.Text = table.concat(names, ", ")
				label.TextColor3 = Theme.Text
			end
		else
			if selected then
				label.Text = selected
				label.TextColor3 = Theme.Text
			else
				label.Text = placeholder or "Select..."
				label.TextColor3 = Theme.Muted
			end
		end
	end

	local body = nil
	local api = {}

	local function close()
		if not open then return end
		open = false
		list.Visible = false
		row.ZIndex = 20
		tween(arrow, 0.12, { Rotation = 0 })
	end

	local function openList()
		if open then return end
		open = true
		list.Visible = true
		row.ZIndex = 80
		tween(arrow, 0.12, { Rotation = 180 })
	end

	local function select(opt)
		if multi then
			selected[opt] = not selected[opt] or nil
			if not selected[opt] then selected[opt] = nil end
			refreshLabel()
			for o, w in next, itemWidgets do
				local on = selected[o] == true
				tween(w.mark, 0.1, {
					BackgroundTransparency = on and 0 or 1,
					BackgroundColor3 = on and Theme.Accent or Theme.Component,
				})
				w.label.TextColor3 = on and Theme.Accent or Theme.Text
			end
			if cfg.Callback then task.spawn(cfg.Callback, selected) end
		else
			selected = opt
			refreshLabel()
			for o, w in next, itemWidgets do
				local on = o == opt
				w.label.TextColor3 = on and Theme.Accent or Theme.Text
			end
			close()
			if cfg.Callback then task.spawn(cfg.Callback, opt) end
		end

		if variant == "groupbox" and body then
			body.Visible = selected ~= nil
		end
	end

	for i, opt in next, options do
		local item = new("Frame", {
			Name = "Item",
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundColor3 = Theme.Section,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ZIndex = 61,
		})
		item.Parent = listInner
		corner(item, 2)

		local mark
		if multi then
			mark = new("Frame", {
				Size = UDim2.fromOffset(10, 10),
				Position = UDim2.new(0, 4, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = Theme.Accent,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 62,
			})
			mark.Parent = item
			corner(mark, 2)
			local ms = stroke(mark)
			ms.Transparency = 0.2
		end

		local itemLabel = textLabel(item, {
			Size = UDim2.new(1, -(multi and 22 or 8), 1, 0),
			Position = UDim2.new(0, multi and 20 or 6, 0, 0),
			Text = tostring(opt),
			TextColor3 = Theme.Text,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 62,
		})

		itemWidgets[opt] = { label = itemLabel, mark = mark }

		item.MouseEnter:Connect(function()
			tween(item, 0.1, { BackgroundTransparency = 0, BackgroundColor3 = Theme.ComponentHover })
		end)
		item.MouseLeave:Connect(function()
			tween(item, 0.1, { BackgroundTransparency = 1 })
		end)
		item.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				select(opt)
			end
		end)
	end

	local outsideConn
	row.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if open then
			close()
		else
			openList()
			if not outsideConn then
				outsideConn = UserInputService.InputBegan:Connect(function(inp)
					if not open then return end
					if inp.UserInputType ~= Enum.UserInputType.MouseButton1
						and inp.UserInputType ~= Enum.UserInputType.Touch then return end
					local pos = UserInputService:GetMouseLocation()
					local abs, size = row.AbsolutePosition, row.AbsoluteSize
					if pos.X >= abs.X and pos.X <= abs.X + size.X
						and pos.Y >= abs.Y and pos.Y <= abs.Y + size.Y then return end
					local la, ls = list.AbsolutePosition, list.AbsoluteSize
					if pos.X >= la.X and pos.X <= la.X + ls.X
						and pos.Y >= la.Y and pos.Y <= la.Y + ls.Y then return end
					close()
				end)
			end
		end
	end)

	function api:Set(value)
		if multi then
			selected = {}
			if type(value) == "table" then
				for _, v in next, value do
					if itemWidgets[v] then selected[v] = true end
				end
			elseif value ~= nil then
				selected[tostring(value)] = true
			end
			for o, w in next, itemWidgets do
				local on = selected[o] == true
				w.mark.BackgroundTransparency = on and 0 or 1
				w.mark.BackgroundColor3 = on and Theme.Accent or Theme.Component
				w.label.TextColor3 = on and Theme.Accent or Theme.Text
			end
		else
			selected = value ~= nil and tostring(value) or nil
			for o, w in next, itemWidgets do
				w.label.TextColor3 = (o == selected) and Theme.Accent or Theme.Text
			end
		end
		refreshLabel()
		if body then body.Visible = (multi and next(selected) ~= nil) or (not multi and selected ~= nil) end
	end

	function api:Get() return multi and selected or selected end
	function api:SetDisabled(v) setRowDisabled(row, s, v, { label, arrow }) end

	if variant == "groupbox" then
		body = new("Frame", {
			Name = "Body",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Visible = false,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
		})
		body.Parent = holder
		vlist(body, 4)
		pad(body, 10, 0, 2, 0)
		new("Frame", {
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = Theme.Outline,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = body,
		})
		api.Body = body
	end

	refreshLabel()
	if cfg.Default ~= nil then api:Set(cfg.Default) end

	return api
end

-- 8-10. Sliders ------------------------------------------------------------------
function Components.Slider(parent, cfg)
	local isFloat = cfg.Step ~= nil and cfg.Step < 1
	local row, s = baseRow(parent, 32)

	local lbl = rowLabel(row, cfg.Name or "Slider", 52)

	local valueLabel = textLabel(row, {
		Name = "Value",
		Size = UDim2.new(0, 44, 0, 12),
		Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	bind(valueLabel, "TextColor3", "Text")

	local track = new("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	track.Parent = row
	corner(track, 2)
	bind(track, "BackgroundColor3", "Outline")

	local fill = new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	fill.Parent = track
	corner(fill, 2)
	bind(fill, "BackgroundColor3", "Accent")

	local hit = new("Frame", {
		Name = "Hit",
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 5,
	})
	hit.Parent = track

	local min, max = cfg.Min or 0, cfg.Max or 100
	local step = cfg.Step or 1
	local suffix = cfg.Suffix or ""
	local value = math.clamp(cfg.Default or min, min, max)
	local dragging = false
	local disabled = false
	local api = {}

	local function render()
		local alpha = (max - min > 0) and (value - min) / (max - min) or 0
		fill.Size = UDim2.fromScale(alpha, 1)
		valueLabel.Text = fmtNumber(value, isFloat) .. suffix
	end

	local function apply(v, fire)
		value = math.clamp(round(v, step), min, max)
		render()
		if fire and cfg.Callback then task.spawn(cfg.Callback, value) end
	end

	local function fromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		apply(min + alpha * (max - min), true)
	end

	hit.InputBegan:Connect(function(input)
		if disabled then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			fromInput(input)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	function api:Set(v, fire) apply(v, fire) end
	function api:Get() return value end
	function api:SetDisabled(v)
		disabled = v and true or false
		setRowDisabled(row, s, disabled, { lbl, valueLabel })
	end

	if cfg.Buttons then
		local minus = new("TextButton", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, -4, 0, -1),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Theme.Component,
			Text = "-",
			TextColor3 = Theme.Muted,
			TextSize = 12,
			AutoButtonColor = false,
			ZIndex = 3,
		})
		minus.Parent = row
		corner(minus, 2)
		stroke(minus)

		local plus = new("TextButton", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, 18, 0, -1),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Theme.Component,
			Text = "+",
			TextColor3 = Theme.Muted,
			TextSize = 12,
			AutoButtonColor = false,
			ZIndex = 3,
		})
		plus.Parent = row
		corner(plus, 2)
		stroke(plus)

		minus.Activated:Connect(function() if not disabled then apply(value - step, true) end end)
		plus.Activated:Connect(function() if not disabled then apply(value + step, true) end end)
	end

	render()
	return api
end

function Components.RangeSlider(parent, cfg)
	local isFloat = cfg.Step ~= nil and cfg.Step < 1
	local row, s = baseRow(parent, 32)
	local lbl = rowLabel(row, cfg.Name or "Range Slider", 82)

	local valueLabel = textLabel(row, {
		Size = UDim2.new(0, 74, 0, 12),
		Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})

	local track = new("Frame", {
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	track.Parent = row
	corner(track, 2)

	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	fill.Parent = track

	local min, max = cfg.Min or 0, cfg.Max or 1000
	local step = cfg.Step or 1
	local lo = math.clamp(cfg.DefaultMin or min, min, max)
	local hi = math.clamp(cfg.DefaultMax or max, min, max)
	local active, disabled = nil, false
	local api = {}

	local function render()
		local a = (lo - min) / (max - min)
		local b = (hi - min) / (max - min)
		fill.Position = UDim2.fromScale(a, 0)
		fill.Size = UDim2.fromScale(math.max(0, b - a), 1)
		valueLabel.Text = fmtNumber(lo, isFloat) .. " - " .. fmtNumber(hi, isFloat)
	end

	local function apply(which, input, fire)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local v = round(min + alpha * (max - min), step)
		if which == "lo" then lo = math.clamp(v, min, hi) else hi = math.clamp(v, lo, max) end
		render()
		if fire and cfg.Callback then task.spawn(cfg.Callback, lo, hi) end
	end

	track.InputBegan:Connect(function(input)
		if disabled then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local v = min + alpha * (max - min)
		active = (math.abs(v - lo) <= math.abs(v - hi)) and "lo" or "hi"
		apply(active, input, true)
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not active then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			apply(active, input, true)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			active = nil
		end
	end)

	function api:Set(a, b, fire)
		lo = math.clamp(a, min, hi)
		hi = math.clamp(b or hi, lo, max)
		render()
		if fire and cfg.Callback then task.spawn(cfg.Callback, lo, hi) end
	end
	function api:Get() return lo, hi end
	function api:SetDisabled(v)
		disabled = v and true or false
		setRowDisabled(row, s, disabled, { lbl, valueLabel })
	end

	render()
	return api
end

function Components.StringSlider(parent, cfg)
	local list = cfg.Values or {}
	local row, s = baseRow(parent, 32)
	local lbl = rowLabel(row, cfg.Name or "String Slider", 52)

	local valueLabel = textLabel(row, {
		Size = UDim2.new(0, 60, 0, 12),
		Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})

	local track = new("Frame", {
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	track.Parent = row
	corner(track, 2)

	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	fill.Parent = track

	local index = 1
	local dragging = false
	local api = {}

	local function render()
		local alpha = #list > 1 and (index - 1) / (#list - 1) or 0
		fill.Size = UDim2.fromScale(alpha, 1)
		valueLabel.Text = (list[index] or "") .. (cfg.Suffix or "")
	end

	local function fromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local i = math.clamp(math.floor(alpha * (#list - 1) + 0.5) + 1, 1, math.max(1, #list))
		if i ~= index then
			index = i
			render()
			if cfg.Callback then task.spawn(cfg.Callback, list[index]) end
		end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			fromInput(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	function api:Set(v)
		local i = table.find(list, v)
		if i then index = i; render() end
	end
	function api:Get() return list[index] end

	render()
	return api
end

-- 11. Label ----------------------------------------------------------------------
function Components.Label(parent, cfg)
	local lbl = textLabel(parent, {
		Name = "Label",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = cfg.Text or "",
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	bind(lbl, "TextColor3", "Text")
	return { Set = function(_, t) lbl.Text = t end, Instance = lbl }
end

-- 12. Test Notif -----------------------------------------------------------------
function Components.TestNotif(parent, cfg)
	local btn = new("TextButton", {
		Name = "TestNotif",
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Theme.Component,
		Text = cfg.Name or "Test Notif",
		TextColor3 = Theme.Muted,
		TextSize = 11,
		AutoButtonColor = false,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	btn.Parent = parent
	corner(btn, 3)
	stroke(btn)
	setFont(btn)

	btn.MouseEnter:Connect(function() tween(btn, 0.12, { BackgroundColor3 = Theme.ComponentHover, TextColor3 = Theme.Text }) end)
	btn.MouseLeave:Connect(function() tween(btn, 0.12, { BackgroundColor3 = Theme.Component, TextColor3 = Theme.Muted }) end)
	btn.Activated:Connect(function()
		if cfg.Callback then task.spawn(cfg.Callback) end
	end)
	return { Instance = btn }
end

-- 13. Botões ---------------------------------------------------------------------
function Components.Buttons(parent, cfg)
	local container = new("Frame", {
		Name = "Buttons",
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	container.Parent = parent
	hlist(container, 4)

	local items = cfg.Buttons or {}
	local apis = {}
	for i, item in next, items do
		local btn = new("TextButton", {
			Size = UDim2.new(1 / #items, -((#items - 1) * 4) / #items, 1, 0),
			BackgroundColor3 = Theme.Component,
			Text = item.Name or "Button",
			TextColor3 = Theme.Text,
			TextSize = 11,
			AutoButtonColor = false,
			LayoutOrder = i,
			ZIndex = 2,
		})
		btn.Parent = container
		corner(btn, 3)
		stroke(btn)
		setFont(btn)
		btn.MouseEnter:Connect(function() tween(btn, 0.12, { BackgroundColor3 = Theme.ComponentHover }) end)
		btn.MouseLeave:Connect(function() tween(btn, 0.12, { BackgroundColor3 = Theme.Component }) end)
		btn.Activated:Connect(function()
			if item.Callback then task.spawn(item.Callback) end
		end)
		apis[i] = btn
	end
	return { Instance = container }
end

-- 14. Input ----------------------------------------------------------------------
function Components.Input(parent, cfg)
	local wrap = new("Frame", {
		Name = "Input",
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundColor3 = Theme.Input,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
	})
	wrap.Parent = parent
	pad(wrap, 8, 8, 6, 6)

	local line = new("Frame", {
		Name = "Line",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	line.Parent = wrap

	local box = new("TextBox", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = cfg.Placeholder or "Placeholder Here...",
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 3,
	})
	box.Parent = wrap
	setFont(box)

	box.Focused:Connect(function() tween(line, 0.12, { BackgroundColor3 = Theme.Accent }) end)
	box.FocusLost:Connect(function()
		tween(line, 0.12, { BackgroundColor3 = Theme.Outline })
		if cfg.Callback then task.spawn(cfg.Callback, box.Text) end
	end)

	return {
		Instance = wrap,
		Get = function() return box.Text end,
		Set = function(_, v) box.Text = v end,
	}
end

-- 15. Colorpicker ----------------------------------------------------------------
function Components.Colorpicker(parent, cfg, screenGui)
	local row, s = baseRow(parent, 24)
	local lbl = rowLabel(row, cfg.Name or "Colorpicker", 110)

	local color = cfg.Default or Theme.Accent
	local api = {}

	local swatch = new("Frame", {
		Name = "Swatch",
		Size = UDim2.fromOffset(20, 12),
		Position = UDim2.new(1, -68, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	swatch.Parent = row
	corner(swatch, 2)
	stroke(swatch)

	local toggleBtn = new("TextButton", {
		Name = "Toggle",
		Size = UDim2.new(0, 64, 0, 14),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.Component,
		Text = "Toggle",
		TextColor3 = Theme.Text,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 3,
	})
	toggleBtn.Parent = row
	corner(toggleBtn, 2)
	stroke(toggleBtn)
	setFont(toggleBtn)

	-- popup -----------------------------------------------------------------------
	local popup
	local function closePopup()
		if popup then
			popup:Destroy()
			popup = nil
		end
	end

	local function buildPopup(anchor)
		if popup then closePopup() end

		local frame = new("Frame", {
			Name = "ColorPopup",
			Size = UDim2.fromOffset(160, 180),
			Position = UDim2.fromOffset(
				math.clamp(anchor.X, 0, workspace.CurrentCamera.ViewportSize.X - 170),
				math.clamp(anchor.Y, 0, workspace.CurrentCamera.ViewportSize.Y - 190)
			),
			BackgroundColor3 = Theme.Section,
			BorderSizePixel = 0,
			ZIndex = 500,
		})
		frame.Parent = screenGui
		corner(frame, 4)
		stroke(frame)

		local title = textLabel(frame, {
			Size = UDim2.new(1, -20, 0, 12),
			Position = UDim2.fromOffset(10, 6),
			Text = "color | settings",
			TextColor3 = Theme.Muted,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 501,
		})

		local hue, sat, val = color:ToHSV()

		local square = new("Frame", {
			Size = UDim2.fromOffset(100, 100),
			Position = UDim2.fromOffset(10, 22),
			BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 501,
		})
		square.Parent = frame
		corner(square, 2)
		stroke(square)

		local whiteGrad = new("UIGradient", {
			Color = ColorSequence.new(Theme.White, Color3.fromHSV(hue, 1, 1)),
			Parent = square,
		})

		local blackOverlay = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 502,
		})
		blackOverlay.Parent = square
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(0, 0, 0):Lerp(Color3.new(1, 1, 1), 1)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Parent = blackOverlay,
		})

		local cursor = new("Frame", {
			Size = UDim2.fromOffset(6, 6),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 503,
		})
		cursor.Parent = square
		local cs = stroke(cursor, 0)
		cs.Color = Theme.White
		cs.Thickness = 1

		local hueBar = new("Frame", {
			Size = UDim2.fromOffset(10, 100),
			Position = UDim2.fromOffset(118, 22),
			BackgroundColor3 = Theme.White,
			BorderSizePixel = 0,
			ZIndex = 501,
		})
		hueBar.Parent = frame
		corner(hueBar, 2)
		stroke(hueBar)

		local hueStops = {}
		for i = 0, 6 do
			hueStops[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
		end
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(hueStops),
			Parent = hueBar,
		})

		local hueMarker = new("Frame", {
			Size = UDim2.new(1, 4, 0, 2),
			Position = UDim2.new(0, 0, hue, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme.White,
			BorderSizePixel = 0,
			ZIndex = 502,
		})
		hueMarker.Parent = hueBar

		local hexBox = new("TextBox", {
			Size = UDim2.fromOffset(68, 16),
			Position = UDim2.fromOffset(10, 128),
			BackgroundColor3 = Theme.Input,
			Text = toHex(color),
			TextColor3 = Theme.Text,
			TextSize = 10,
			ClearTextOnFocus = false,
			ZIndex = 501,
		})
		hexBox.Parent = frame
		corner(hexBox, 2)
		stroke(hexBox)
		setFont(hexBox)

		local formatBtn = new("TextButton", {
			Size = UDim2.fromOffset(60, 16),
			Position = UDim2.fromOffset(84, 128),
			BackgroundColor3 = Theme.Component,
			Text = "Hex ▼",
			TextColor3 = Theme.Text,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 501,
		})
		formatBtn.Parent = frame
		corner(formatBtn, 2)
		stroke(formatBtn)
		setFont(formatBtn)

		local copyBtn = new("TextButton", {
			Size = UDim2.fromOffset(68, 16),
			Position = UDim2.fromOffset(10, 152),
			BackgroundColor3 = Theme.Component,
			Text = "Copy",
			TextColor3 = Theme.Text,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 501,
		})
		copyBtn.Parent = frame
		corner(copyBtn, 2)
		stroke(copyBtn)
		setFont(copyBtn)

		local pasteBtn = new("TextButton", {
			Size = UDim2.fromOffset(68, 16),
			Position = UDim2.fromOffset(84, 152),
			BackgroundColor3 = Theme.Component,
			Text = "Paste",
			TextColor3 = Theme.Text,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 501,
		})
		pasteBtn.Parent = frame
		corner(pasteBtn, 2)
		stroke(pasteBtn)
		setFont(pasteBtn)

		local format = "hex"

		local function push(fire)
			color = Color3.fromHSV(hue, sat, val)
			swatch.BackgroundColor3 = color
			square.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
			whiteGrad.Color = ColorSequence.new(Theme.White, Color3.fromHSV(hue, 1, 1))
			cursor.Position = UDim2.fromScale(sat, 1 - val)
			hueMarker.Position = UDim2.new(0, 0, hue, 0)

			if format == "hex" then
				hexBox.Text = toHex(color)
			elseif format == "rgb" then
				hexBox.Text = string.format("%d, %d, %d", color.R * 255, color.G * 255, color.B * 255)
			else
				local h, s2, v2 = color:ToHSV()
				hexBox.Text = string.format("%.0f, %.0f, %.0f", h * 360, s2 * 100, v2 * 100)
			end

			if fire and cfg.Callback then task.spawn(cfg.Callback, color) end
		end

		local svDrag = false
		local hueDrag = false

		square.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				svDrag = true
				local rel = Vector2.new(
					math.clamp((input.Position.X - square.AbsolutePosition.X) / square.AbsoluteSize.X, 0, 1),
					math.clamp((input.Position.Y - square.AbsolutePosition.Y) / square.AbsoluteSize.Y, 0, 1)
				)
				sat, val = rel.X, 1 - rel.Y
				push(true)
			end
		end)

		hueBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				hueDrag = true
				hue = math.clamp((input.Position.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 1)
				push(true)
			end
		end)

		local conn
		conn = UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			if svDrag then
				sat = math.clamp((input.Position.X - square.AbsolutePosition.X) / square.AbsoluteSize.X, 0, 1)
				val = math.clamp(1 - (input.Position.Y - square.AbsolutePosition.Y) / square.AbsoluteSize.Y, 0, 1)
				push(true)
			elseif hueDrag then
				hue = math.clamp((input.Position.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 1)
				push(true)
			end
		end)

		local endConn
		endConn = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				svDrag, hueDrag = false, false
			end
		end)

		hexBox.FocusLost:Connect(function()
			local c
			if format == "hex" then
				c = fromHex(hexBox.Text)
			else
				local a, b, d = hexBox.Text:match("(%d+)[, ]+([%d%.]+)[, ]+([%d%.]+)")
				if a and b and d then
					a, b, d = tonumber(a), tonumber(b), tonumber(d)
					if format == "rgb" then
						c = Color3.fromRGB(a, b, d)
					else
						c = Color3.fromHSV(math.clamp(a / 360, 0, 1), math.clamp(b / 100, 0, 1), math.clamp(d / 100, 0, 1))
					end
				end
			end
			if c then
				hue, sat, val = c:ToHSV()
				push(true)
			else
				push(false)
			end
		end)

		formatBtn.Activated:Connect(function()
			if format == "hex" then
				format = "rgb"
				formatBtn.Text = "Rgb ▼"
			elseif format == "rgb" then
				format = "hsv"
				formatBtn.Text = "Hsv ▼"
			else
				format = "hex"
				formatBtn.Text = "Hex ▼"
			end
			push(false)
		end)

		copyBtn.Activated:Connect(function()
			pcall(function() setclipboard(toHex(color)) end)
		end)

		pasteBtn.Activated:Connect(function()
			local ok, clip = pcall(function() return getclipboard() end)
			if ok and clip then
				local c = fromHex(clip)
				if c then
					hue, sat, val = c:ToHSV()
					push(true)
				end
			end
		end)

		local outside
		outside = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local pos = UserInputService:GetMouseLocation()
			local a, sz = frame.AbsolutePosition, frame.AbsoluteSize
			local inPopup = pos.X >= a.X and pos.X <= a.X + sz.X and pos.Y >= a.Y and pos.Y <= a.Y + sz.Y
			local ta, ts = toggleBtn.AbsolutePosition, toggleBtn.AbsoluteSize
			local inBtn = pos.X >= ta.X and pos.X <= ta.X + ts.X and pos.Y >= ta.Y and pos.Y <= ta.Y + ts.Y
			if not inPopup and not inBtn then
				outside:Disconnect()
				conn:Disconnect()
				endConn:Disconnect()
				closePopup()
			end
		end)

		push(false)
		popup = frame
	end

	toggleBtn.Activated:Connect(function()
		if popup then
			closePopup()
		else
			buildPopup(row.AbsolutePosition + Vector2.new(0, 26))
		end
	end)
	swatch.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			buildPopup(row.AbsolutePosition + Vector2.new(0, 26))
		end
	end)

	function api:Set(c, fire)
		color = c
		swatch.BackgroundColor3 = c
		if fire and cfg.Callback then task.spawn(cfg.Callback, c) end
	end
	function api:Get() return color end
	function api:SetDisabled(v) setRowDisabled(row, s, v, { lbl }) end

	return api
end

--==================================================================================
-- WINDOW
--==================================================================================

local Vareon = {}
Vareon.Theme = Theme
Vareon.Components = Components
Vareon.Version = "1.0"

local NOTIF_ORDER = 0

function Vareon:CreateWindow(config)
	config = config or {}

	local gui = new("ScreenGui", {
		Name = "VareonUI",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		Parent = PlayerGui,
	})

	local window = new("CanvasGroup", {
		Name = "Window",
		Size = UDim2.fromOffset(560, 340),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		GroupTransparency = 0,
		Parent = gui,
	})
	corner(window, 4)
	stroke(window)
	bind(window, "BackgroundColor3", "Window")

	local homePos = UDim2.fromScale(0.5, 0.5)
	local isOpen = true

	-- Título ---------------------------------------------------------------------
	local spaced = (config.Title or "Vareon"):upper():gsub(".", "%0 "):gsub(" $", "")
	local title = textLabel(window, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 6),
		Text = spaced,
		TextColor3 = Theme.Muted,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	bind(title, "TextColor3", "Muted")

	-- Sidebar --------------------------------------------------------------------
	local sidebar = new("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 84, 1, -20),
		Position = UDim2.fromOffset(0, 20),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	sidebar.Parent = window
	bind(sidebar, "BackgroundColor3", "Sidebar")

	new("Frame", {
		Name = "RightBorder",
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(1, -1, 0, 0),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = sidebar,
	})

	local sideList = new("Frame", {
		Name = "Tabs",
		Size = UDim2.new(1, 0, 1, -34),
		Position = UDim2.fromOffset(0, 34),
		BackgroundTransparency = 1,
		ZIndex = 2,
	})
	sideList.Parent = sidebar
	vlist(sideList, 0)

	-- botão de arrastar ------------------------------------------------------------
	local dragBtn = new("TextButton", {
		Name = "Drag",
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(0.5, 0, 0, 4),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Text = "⬡",
		TextColor3 = Theme.Accent,
		TextSize = 20,
		AutoButtonColor = false,
		ZIndex = 3,
	})
	dragBtn.Parent = sidebar
	bind(dragBtn, "TextColor3", "Accent")

	local dragging, dragStart, dragOrigin = false, nil, nil

	dragBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			dragOrigin = window.AbsolutePosition
			window.AnchorPoint = Vector2.new(0, 0)
			window.Position = UDim2.fromOffset(dragOrigin.X, dragOrigin.Y)
			homePos = window.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local delta = input.Position - dragStart
		local vp = workspace.CurrentCamera.ViewportSize
		local nx = math.clamp(dragOrigin.X + delta.X, 0, math.max(0, vp.X - window.AbsoluteSize.X))
		local ny = math.clamp(dragOrigin.Y + delta.Y, 0, math.max(0, vp.Y - window.AbsoluteSize.Y))
		window.Position = UDim2.fromOffset(nx, ny)
		homePos = window.Position
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	-- Content --------------------------------------------------------------------
	local content = new("Frame", {
		Name = "Content",
		Size = UDim2.new(1, -84, 1, -20),
		Position = UDim2.fromOffset(84, 20),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	})
	content.Parent = window
	corner(content, 4)

	-- Watermark ------------------------------------------------------------------
	local wm = textLabel(window, {
		Name = "Watermark",
		Size = UDim2.new(0, 120, 0, 12),
		Position = UDim2.new(0, 6, 1, -14),
		Text = string.format('<font color="#%s">%s</font> <font color="#%s">| %s</font>', toHex(Theme.Text):gsub("#", ""), config.Title or "Vareon", toHex(Theme.Accent):gsub("#", ""), config.Version or "v1.0"),
		TextColor3 = Theme.Text,
		TextSize = 10,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	})

	-- Notificações ---------------------------------------------------------------
	local notifHolder = new("Frame", {
		Name = "Notifications",
		Size = UDim2.new(0, 220, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(1, -16, 1, -16),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 400,
		Parent = gui,
	})
	local nl = new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	})
	nl.Parent = notifHolder

	local Window = {}
	local tabs = {}
	local tabButtons = {}
	local activeTab = nil

	-- Notify ---------------------------------------------------------------------
	function Window:Notify(n)
		NOTIF_ORDER += 1
		local card = new("Frame", {
			Name = "Notification",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Section,
			BorderSizePixel = 0,
			LayoutOrder = NOTIF_ORDER,
			ZIndex = 400,
		})
		card.Parent = notifHolder
		corner(card, 3)
		stroke(card)
		pad(card, 12, 8, 6, 6)

		new("Frame", {
			Size = UDim2.new(0, 3, 1, -8),
			Position = UDim2.fromOffset(-4, 0),
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			ZIndex = 401,
			Parent = card,
		})

		local inner = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 401,
		})
		inner.Parent = card
		vlist(inner, 2)

		textLabel(inner, {
			Size = UDim2.new(1, 0, 0, 12),
			Text = n.Title or "Notification",
			TextColor3 = Theme.Text,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 401,
		})

		textLabel(inner, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = n.Description or "",
			TextColor3 = Theme.Muted,
			TextSize = 10,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 401,
		})

		card.GroupTransparency = 1
		tween(card, 0.15, { GroupTransparency = 0 })

		local duration = n.Duration or 3
		task.delay(duration, function()
			if card.Parent then
				local t = tween(card, 0.18, { GroupTransparency = 1 })
				t.Completed:Wait()
				card:Destroy()
			end
		end)

		return card
	end

	-- Tabs -----------------------------------------------------------------------
	local settingsTab = nil

	local function createTabButton(name, icon)
		local btn = new("TextButton", {
			Name = "Tab_" .. name,
			Size = UDim2.fromOffset(72, 56),
			BackgroundColor3 = Theme.Sidebar,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = #tabs + 1,
			ZIndex = 3,
		})
		btn.Parent = sideList

		local bar = new("Frame", {
			Name = "Bar",
			Size = UDim2.new(0, 2, 1, 0),
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 4,
		})
		bar.Parent = btn
		bind(bar, "BackgroundColor3", "Accent")

		local ico = textLabel(btn, {
			Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.fromOffset(0, 10),
			Text = icon,
			TextColor3 = Theme.Disabled,
			TextSize = 18,
			ZIndex = 4,
		})

		local lbl = textLabel(btn, {
			Size = UDim2.new(1, 0, 0, 12),
			Position = UDim2.fromOffset(0, 32),
			Text = name,
			TextColor3 = Theme.Disabled,
			TextSize = 11,
			ZIndex = 4,
		})

		local function paint(active)
			tween(btn, 0.12, { BackgroundTransparency = active and 0 or 1, BackgroundColor3 = Theme.ActiveTab })
			tween(ico, 0.12, { TextColor3 = active and Theme.Text or Theme.Disabled })
			tween(lbl, 0.12, { TextColor3 = active and Theme.Text or Theme.Disabled })
			bar.Visible = active
		end

		btn.MouseEnter:Connect(function()
			if btn:GetAttribute("Active") then return end
			tween(lbl, 0.12, { TextColor3 = Theme.HoverText })
		end)
		btn.MouseLeave:Connect(function()
			if btn:GetAttribute("Active") then return end
			tween(lbl, 0.12, { TextColor3 = Theme.Disabled })
		end)

		btn.Activated:Connect(function()
			Window:SelectTab(name)
		end)

		tabButtons[name] = { button = btn, paint = paint }
		return btn
	end

	-- Páginas --------------------------------------------------------------------
	local pages = {}

	local function createPage(name)
		local page = new("Frame", {
			Name = "Page_" .. name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		})
		page.Parent = content
		pages[name] = page

		local scroll = new("ScrollingFrame", {
			Name = "Scroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Accent,
			ScrollBarImageTransparency = 0.4,
			ZIndex = 2,
		})
		scroll.Parent = page
		pad(scroll, 10, 10, 10, 10)

		local columns = new("Frame", {
			Name = "Columns",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2,
		})
		columns.Parent = scroll
		local hl = new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
			VerticalAlignment = Enum.VerticalAlignment.Top,
		})
		hl.Parent = columns

		local cols = {}
		for i = 1, 2 do
			local col = new("Frame", {
				Name = "Column" .. i,
				Size = UDim2.new(0.5, -4, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = i,
				ZIndex = 2,
			})
			col.Parent = columns
			vlist(col, 8)
			cols[i] = col
		end

		return page, cols
	end

	function Window:SelectTab(name)
		local page = pages[name]
		if not page then return end
		for tabName, data in next, tabButtons do
			local active = tabName == name
			data.button:SetAttribute("Active", active)
			data.paint(active)
		end
		for _, p in next, pages do p.Visible = false end
		page.Visible = true
		activeTab = name
	end

	function Window:GetActiveTab() return activeTab end

	-- CreateTab ------------------------------------------------------------------
	function Window:CreateTab(name, icon)
		if pages[name] then return tabs[name] end
		local page, cols = createPage(name)
		createTabButton(name, icon == "gear" and "⚙" or icon == "hamburger" and "☰" or icon or "⚙")

		local Tab = {}

		function Tab:CreateSection(sectionName, column)
			local col = cols[column == 2 and 2 or 1]
			local section = new("Frame", {
				Name = "Section",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Section,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
			})
			section.Parent = col
			corner(section, 4)
			stroke(section)
			pad(section, 8, 8, 8, 8)
			vlist(section, 8)
			bind(section, "BackgroundColor3", "Section")

			local header = textLabel(section, {
				Size = UDim2.new(1, 0, 0, 16),
				Text = sectionName or "Section 1",
				TextColor3 = Theme.Muted,
				TextSize = 14,
				LayoutOrder = 0,
				ZIndex = 3,
			})
			bind(header, "TextColor3", "Muted")

			local body = new("Frame", {
				Name = "Body",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				ZIndex = 2,
			})
			body.Parent = section
			vlist(body, 4)

			local Section = {}

			function Section:AddToggle(c) return Components.Toggle(body, c) end
			function Section:AddGroupboxToggle(c) return Components.GroupboxToggle(body, c) end
			function Section:AddDropdown(c)
				local variant = "single"
				if c.Multi then variant = "multi" end
				if c.Groupbox then variant = "groupbox" end
				return Components.Dropdown(body, c, variant)
			end
			function Section:AddSlider(c) return Components.Slider(body, c) end
			function Section:AddRangeSlider(c) return Components.RangeSlider(body, c) end
			function Section:AddStringSlider(c) return Components.StringSlider(body, c) end
			function Section:AddLabel(c)
				if type(c) == "string" then c = { Text = c } end
				return Components.Label(body, c)
			end
			function Section:AddButton(c) return Components.Buttons(body, { Buttons = { c } }) end
			function Section:AddButtons(c) return Components.Buttons(body, c) end
			function Section:AddInput(c) return Components.Input(body, c) end
			function Section:AddColorpicker(c) return Components.Colorpicker(body, c, gui) end
			function Section:AddTestNotif(c) return Components.TestNotif(body, { Name = c.Name, Callback = function() Window:Notify(c) end }) end

			Section.Body = body
			Section.Instance = section
			return Section
		end

		tabs[name] = Tab
		if not activeTab then Window:SelectTab(name) end
		return Tab
	end

	-- Settings (auto) ------------------------------------------------------------
	local function buildSettings()
		local tab = Window:CreateTab("Settings", "gear")
		tabButtons["Settings"].button.LayoutOrder = 1000

		local configSection = tab:CreateSection("Configuration", 1)
		configSection:AddInput({ Placeholder = "Type config name here...", Name = "Config" })
		configSection:AddButtons({
			Buttons = {
				{ Name = "Save" }, { Name = "Load" },
				{ Name = "Delete" }, { Name = "Refresh" },
			},
		})

		local menuSection = tab:CreateSection("Menu", 1)
		local styles = {}
		for _, style in next, Enum.EasingStyle:GetEnumItems() do
			if style ~= Enum.EasingStyle.Custom then styles[#styles + 1] = style.Name end
		end
		menuSection:AddDropdown({ Name = "Easing Style", Options = styles, Default = "Quad" })
		menuSection:AddDropdown({ Name = "Easing Direction", Options = { "In", "Out", "InOut" }, Default = "Out" })
		menuSection:AddSlider({
			Name = "Tweeing Speed", Min = 0.05, Max = 1, Step = 0.05, Default = 0.2, Suffix = "s", Buttons = true,
		})

		local themeSection = tab:CreateSection("Theming", 2)
		local tokens = {
			{ "Accent", "Accent" }, { "Outline", "Outline" }, { "Section Background", "Section" },
			{ "Other Backgrounds", "Component" }, { "Inline", "Input" }, { "High Contrast", "Text" },
			{ "Low Contrast", "Muted" }, { "Unselected", "Disabled" }, { "Text Color", "Text" },
		}

		for _, pair in next, tokens do
			local row = new("Frame", {
				Name = "ThemeRow",
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 3,
			})
			row.Parent = themeSection.Body

			local sw = new("Frame", {
				Size = UDim2.fromOffset(18, 10),
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = Theme[pair[2]],
				BorderSizePixel = 0,
				ZIndex = 3,
			})
			sw.Parent = row
			corner(sw, 2)
			stroke(sw)

			local lbl = textLabel(row, {
				Size = UDim2.new(1, -26, 1, 0),
				Position = UDim2.fromOffset(24, 0),
				Text = pair[1],
				TextColor3 = Theme.Text,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
			})

			local picker = Components.Colorpicker(themeSection.Body, {
				Name = pair[1],
				Default = Theme[pair[2]],
				Callback = function(c)
					Theme[pair[2]] = c
					sw.BackgroundColor3 = c
					Vareon:ApplyTheme()
				end,
			})
			picker.Instance.Parent = nil
			row.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sw.BackgroundColor3 = Theme[pair[2]]
				end
			end)
		end

		local nameInput = tab:CreateSection("Themes", 2)
		nameInput:AddInput({ Placeholder = "Type theme name here...", Name = "Theme Name" })
		nameInput:AddButtons({
			Buttons = {
				{ Name = "Save" }, { Name = "Load" },
				{ Name = "Delete" }, { Name = "Refresh" },
			},
		})

		settingsTab = tab
	end

	-- Toggle janela --------------------------------------------------------------
	function Window:Toggle(force)
		local target = force ~= nil and force or not isOpen
		if target == isOpen then return end
		isOpen = target

		if isOpen then
			window.Visible = true
			window.Position = homePos + UDim2.fromOffset(0, 24)
			tween(window, 0.18, {
				Position = homePos,
				GroupTransparency = 0,
			})
		else
			tween(window, 0.18, {
				Position = homePos + UDim2.fromOffset(0, 24),
				GroupTransparency = 1,
			})
			task.delay(0.18, function()
				if not isOpen then window.Visible = false end
			end)
		end
	end

	function Window:SetTitle(t)
		title.Text = t:upper():gsub(".", "%0 "):gsub(" $", "")
	end

	function Window:Destroy()
		gui:Destroy()
	end

	Window.Gui = gui
	Window.Instance = window

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.RightControl then
			Window:Toggle()
		end
	end)

	buildSettings()
	Window:SelectTab("Main")

	return Window
end

function Vareon:ApplyTheme()
	for _, b in next, Bindings do
		local obj, prop, token = b[1], b[2], b[3]
		if obj and obj.Parent and Theme[token] then
			obj[prop] = Theme[token]
		end
	end
end

return Vareon
