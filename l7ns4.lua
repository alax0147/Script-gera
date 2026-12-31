--// L7NS_HUB - Universal Build (beta 0.0.3)
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")

local HUB_NAME = "L7NS_HUB"
local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera
local hasDrawing = typeof(Drawing) == "table" and Drawing.new ~= nil

local theme = {
	bg = Color3.fromRGB(11, 13, 20), panel = Color3.fromRGB(16, 19, 29),
	surface = Color3.fromRGB(23, 27, 40), surfaceHover = Color3.fromRGB(34, 40, 60),
	stroke = Color3.fromRGB(44, 52, 78), accent = Color3.fromRGB(0, 150, 255),
	accent2 = Color3.fromRGB(125, 85, 255), text = Color3.fromRGB(236, 241, 250),
	subtext = Color3.fromRGB(128, 138, 165), danger = Color3.fromRGB(255, 70, 90),
}

local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props) do inst[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	return inst
end
local function corner(r) return create("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(color, th, tr)
	return create("UIStroke", { Color = color, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function gradient(c1, c2, rot)
	return create("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 0 })
end
local function tween(inst, s, props, style)
	local t = TweenService:Create(inst, TweenInfo.new(s, style or Enum.EasingStyle.Quad), props)
	t:Play(); return t
end
local function getParent()
	local ok, r = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
	return (ok and r) or localPlayer:WaitForChild("PlayerGui")
end

--// ===================== INTRO =====================
local function showIntro(onDone)
	local gui = create("ScreenGui", { Name = "L7NS_Intro", ResetOnSpawn = false, DisplayOrder = 500, IgnoreGuiInset = true })
	gui.Parent = getParent()
	local bg = create("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0, BorderSizePixel = 0, Parent = gui,
	})
	create("TextLabel", {
		Size = UDim2.fromOffset(160, 20), Position = UDim2.new(1, -170, 0, 10),
		BackgroundTransparency = 1, Text = "versão beta 0.0.3", TextColor3 = Color3.fromRGB(180, 180, 180),
		Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, Parent = bg,
	})
	local title = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 0.5, -80),
		BackgroundTransparency = 1, Text = "L7NS_HUB",
		TextColor3 = Color3.fromRGB(255, 0, 0), Font = Enum.Font.GothamBlack, TextSize = 62,
		TextTransparency = 0, Parent = bg,
	})
	local barBg = create("Frame", {
		Size = UDim2.fromOffset(300, 8), Position = UDim2.new(0.5, -150, 0.5, 40),
		BackgroundColor3 = Color3.fromRGB(40, 40, 40), BorderSizePixel = 0, Parent = bg,
	}, { corner(4) })
	local barFill = create("Frame", {
		Size = UDim2.fromOffset(0, 8), BackgroundColor3 = Color3.fromRGB(0, 220, 90),
		BorderSizePixel = 0, Parent = barBg,
	}, { corner(4), gradient(Color3.fromRGB(0, 180, 70), Color3.fromRGB(0, 255, 120), 0) })
	local loading = create("TextLabel", {
		Size = UDim2.fromOffset(300, 20), Position = UDim2.new(0.5, -150, 0.5, 56),
		BackgroundTransparency = 1, Text = "carregando... 0%", TextColor3 = Color3.fromRGB(200, 200, 200),
		Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = bg,
	})
	create("TextLabel", {
		Size = UDim2.fromOffset(300, 20), Position = UDim2.new(0.5, -150, 1, -40),
		BackgroundTransparency = 1, Text = "Criador do projeto :Ghost", TextColor3 = Color3.fromRGB(160, 160, 160),
		Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = bg,
	})
	task.spawn(function()
		local total = 4.0
		local elapsed = 0
		while elapsed < total do
			elapsed += task.wait()
			local alpha = math.clamp(elapsed / total, 0, 1)
			barFill.Size = UDim2.fromOffset(300 * alpha, 8)
			loading.Text = string.format("carregando... %d%%", math.floor(alpha * 100))
			if alpha >= 1 then break end
		end
		loading.Text = "carregando... 100%"
		task.wait(0.35)
		local welcome = create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 80), Position = UDim2.new(0, 0, 0.5, -40),
			BackgroundTransparency = 1, Text = "BEM VINDO",
			TextColor3 = Color3.fromRGB(0, 255, 120), Font = Enum.Font.GothamBlack, TextSize = 54,
			TextTransparency = 1, Parent = bg,
		})
		tween(welcome, 0.4, { TextTransparency = 0 })
		tween(bg, 0.4, { BackgroundTransparency = 1 })
		tween(title, 0.4, { TextTransparency = 1 })
		tween(barBg, 0.4, { BackgroundTransparency = 1 })
		tween(barFill, 0.4, { BackgroundTransparency = 1 })
		tween(loading, 0.4, { TextTransparency = 1 })
		task.wait(0.6)
		gui:Destroy()
		onDone()
	end)
end

--// ===================== PICKER =====================
local function showPicker(onPick)
	local gui = create("ScreenGui", { Name = "L7NS_Picker", ResetOnSpawn = false, DisplayOrder = 490, IgnoreGuiInset = true })
	gui.Parent = getParent()
	create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 9), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gui })
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local cardW = math.clamp(vp.X - 24, 320, 470)
	local cardH = 250
	local card = create("CanvasGroup", {
		Size = UDim2.fromOffset(cardW, cardH), Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2 + 12),
		BackgroundColor3 = theme.bg, BorderSizePixel = 0, GroupTransparency = 1, Parent = gui,
	}, { corner(14), stroke(theme.stroke, 1, 0), gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90) })
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = card }, { gradient(theme.accent, theme.accent2, 0) })
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 18), BackgroundTransparency = 1, RichText = true,
		Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 28), Position = UDim2.fromOffset(20, 44), BackgroundTransparency = 1,
		Text = "Qual jogo voce esta?", TextColor3 = theme.text, Font = Enum.Font.GothamBold,
		TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	local names = { "Dropzone", "Murder Mystery 2", "Bed Wars", "Universal" }
	local gap = 10
	local btnW = (cardW - 40 - gap * 3) / 4
	local picked = false
	for i, name in ipairs(names) do
		local b = create("TextButton", {
			Size = UDim2.fromOffset(btnW, 120), Position = UDim2.fromOffset(20 + (i - 1) * (btnW + gap), 108),
			BackgroundColor3 = theme.surface, Text = "", AutoButtonColor = false, Parent = card,
		}, { corner(10), stroke(theme.stroke, 1, 0.3) })
		create("TextLabel", {
			Size = UDim2.new(1, -8, 0, 40), Position = UDim2.fromOffset(4, 30), BackgroundTransparency = 1,
			Text = name, TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
			TextWrapped = true, Parent = b,
		})
		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true
			tween(card, 0.3, { GroupTransparency = 1 })
			task.wait(0.35)
			gui:Destroy()
			onPick(name)
		end)
	end
	tween(card, 0.4, { GroupTransparency = 0 })
	tween(card, 0.4, { Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2) }, Enum.EasingStyle.Quint)
end

--// ===================== UI =====================
local UI = {}
UI.__index = UI
function UI.new(title)
	local self = setmetatable({}, UI)
	self.connections = {}; self.cleanups = {}; self.toggles = {}; self.tabs = {}; self.activeTab = nil
	self.gui = create("ScreenGui", { Name = HUB_NAME, DisplayOrder = 100, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	self.gui.Parent = getParent()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local w = math.clamp(vp.X - 40, 340, 480)
	local h = math.clamp(vp.Y - 40, 240, 320)
	self.scale = create("UIScale", { Scale = 1 })
	self.main = create("Frame", {
		Size = UDim2.fromOffset(w, h), Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = self.gui,
	}, { corner(12), stroke(theme.stroke, 1, 0), gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90), self.scale })
	local topbar = create("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = theme.panel, BorderSizePixel = 0, Parent = self.main }, { corner(12) })
	create("Frame", { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -12), BackgroundColor3 = theme.panel, BorderSizePixel = 0, Parent = topbar })
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = topbar }, { gradient(theme.accent, theme.accent2, 0) })
	create("TextLabel", {
		Size = UDim2.new(1, -60, 1, -2), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1, RichText = true,
		Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>  <font size="12" color="#' .. theme.subtext:ToHex() .. '">' .. title .. "</font>",
		TextColor3 = theme.text, Font = Enum.Font.GothamMedium, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = topbar,
	})
	local close = create("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -36, 0, 7), BackgroundColor3 = theme.surface, Text = "X",
		TextColor3 = theme.subtext, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Parent = topbar,
	}, { corner(8) })
	table.insert(self.connections, close.MouseButton1Click:Connect(function() self:Destroy() end))
	local minimize = create("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -68, 0, 7), BackgroundColor3 = theme.surface, Text = "-",
		TextColor3 = theme.subtext, Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false, Parent = topbar,
	}, { corner(8) })
	self.sidebar = create("ScrollingFrame", {
		Size = UDim2.new(0, 110, 1, -50), Position = UDim2.fromOffset(8, 50), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = self.main,
	}, { create("UIListLayout", { Padding = UDim.new(0, 4) }) })
	self.content = create("Frame", {
		Size = UDim2.new(1, -136, 1, -58), Position = UDim2.fromOffset(126, 50), BackgroundTransparency = 1, Parent = self.main,
	})
	self.bubble = create("TextButton", {
		Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.45, -23), BackgroundColor3 = theme.panel, Text = "L7",
		TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 15, AutoButtonColor = false, Visible = false, ZIndex = 5, Parent = self.gui,
	}, { corner(23), stroke(theme.accent, 2, 0) })
	table.insert(self.connections, minimize.MouseButton1Click:Connect(function() self:SetVisible(false) end))
	table.insert(self.connections, self.bubble.MouseButton1Click:Connect(function() self:SetVisible(true) end))
	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == Enum.KeyCode.K then self:SetVisible(not self.main.Visible) end
	end))
	self:_makeDraggable(topbar)
	self:SetVisible(true)
	return self
end
function UI:_makeDraggable(handle)
	local dragging, dragStart, startPos = false, nil, nil
	table.insert(self.connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; dragStart = input.Position; startPos = self.main.Position
		end
	end))
	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			self.main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
end
function UI:SetVisible(v)
	self.main.Visible = v
	if self.bubble then self.bubble.Visible = not v end
	if v and self.scale then self.scale.Scale = 0.94; tween(self.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end
end
function UI:Destroy()
	if self.destroyed then return end
	self.destroyed = true
	for _, fn in ipairs(self.cleanups or {}) do pcall(fn) end
	for _, conn in ipairs(self.connections) do pcall(function() conn:Disconnect() end) end
	if self.gui then self.gui:Destroy() end
end
function UI:Tab(name)
	local window = self; local tab = {}
	tab.name = name; table.insert(self.tabs, tab)
	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = theme.surface, BackgroundTransparency = 1, Text = "   " .. name,
		TextColor3 = theme.subtext, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false, Parent = self.sidebar,
	}, { corner(8) })
	local indicator = create("Frame", { Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 4, 0.5, -8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false, Parent = button }, { corner(2), gradient(theme.accent, theme.accent2, 90) })
	local page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = theme.accent,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = self.content,
	}, { create("UIListLayout", { Padding = UDim.new(0, 6) }) })
	local function setActive(active)
		indicator.Visible = active
		if active then tween(button, 0.15, { BackgroundTransparency = 0, TextColor3 = theme.text })
		else tween(button, 0.15, { BackgroundTransparency = 1, TextColor3 = theme.subtext }) end
	end
	local function select()
		if window.activeTab and window.activeTab ~= tab then window.activeTab.page.Visible = false; window.activeTab.setActive(false) end
		window.activeTab = tab; page.Visible = true; setActive(true)
	end
	tab.button, tab.page, tab.setActive = button, page, setActive
	table.insert(self.connections, button.MouseButton1Click:Connect(select))
	if not self.activeTab then select() end
	local function row(height)
		return create("Frame", { Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = theme.surface, BorderSizePixel = 0, Parent = page }, { corner(8), stroke(theme.stroke, 1, 0.45) })
	end
	function tab:Button(text, callback)
		local b = create("TextButton", { Size = UDim2.new(1, -8, 0, 34), BackgroundColor3 = theme.surface, Text = text, TextColor3 = theme.text, Font = Enum.Font.GothamMedium, TextSize = 13, AutoButtonColor = false, Parent = page }, { corner(8) })
		local edge = stroke(theme.stroke, 1, 0.45); edge.Parent = b
		table.insert(window.connections, b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover }); tween(edge, 0.12, { Color = theme.accent, Transparency = 0 }) end))
		table.insert(window.connections, b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = theme.surface }); tween(edge, 0.12, { Color = theme.stroke, Transparency = 0.45 }) end))
		table.insert(window.connections, b.MouseButton1Click:Connect(function() pcall(callback) end))
		return b
	end
	function tab:Toggle(text, default, callback)
		local state = default; local r = row(34)
		create("TextLabel", { Size = UDim2.new(1, -68, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		local track = create("TextButton", { Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10), BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover, Text = "", AutoButtonColor = false, Parent = r }, { corner(10) })
		local tg = gradient(theme.accent, theme.accent2, 0); tg.Enabled = state; tg.Parent = track
		local knob = create("Frame", { Size = UDim2.fromOffset(16, 16), Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2), BackgroundColor3 = theme.text, BorderSizePixel = 0, Parent = track }, { corner(8) })
		local function visuals()
			tg.Enabled = state
			tween(track, 0.15, { BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover })
			tween(knob, 0.15, { Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2) })
		end
		local function apply(v) state = v; visuals(); pcall(callback, state) end
		table.insert(window.connections, track.MouseButton1Click:Connect(function() apply(not state) end))
		local handle = { Set = function(_, v) if v ~= state then apply(v) end end, Get = function() return state end }
		table.insert(window.toggles, handle)
		return handle
	end
	function tab:Slider(text, min, max, default, callback)
		local value = math.clamp(default, min, max); local r = row(52)
		create("TextLabel", { Size = UDim2.new(1, -90, 0, 22), Position = UDim2.fromOffset(12, 5), BackgroundTransparency = 1, Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local valueLabel = create("TextLabel", { Size = UDim2.fromOffset(70, 22), Position = UDim2.new(1, -82, 0, 5), BackgroundTransparency = 1, Text = tostring(value), TextColor3 = theme.accent, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
		local bar = create("TextButton", { Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -17), BackgroundColor3 = theme.surfaceHover, Text = "", AutoButtonColor = false, Parent = r }, { corner(3) })
		local fill = create("Frame", { Size = UDim2.fromScale((value - min) / (max - min), 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = bar }, { corner(3), gradient(theme.accent, theme.accent2, 0) })
		local knob = create("Frame", { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((value - min) / (max - min), 0.5), BackgroundColor3 = theme.text, BorderSizePixel = 0, ZIndex = 2, Parent = bar }, { corner(6) })
		local function setValue(v, fire)
			value = math.clamp(math.floor(v + 0.5), min, max)
			local alpha = (value - min) / (max - min)
			fill.Size = UDim2.fromScale(alpha, 1); knob.Position = UDim2.fromScale(alpha, 0.5); valueLabel.Text = tostring(value)
			if fire then pcall(callback, value) end
		end
		local dragging = false
		local function update(x)
			local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			setValue(min + (max - min) * alpha, true)
		end
		table.insert(window.connections, bar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; update(input.Position.X) end
		end))
		table.insert(window.connections, UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input.Position.X) end
		end))
		table.insert(window.connections, UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end))
		return { Set = function(_, v) setValue(v, true) end, Get = function() return value end }
	end
	function tab:Label(text)
		return create("TextLabel", { Size = UDim2.new(1, -8, 0, 24), BackgroundTransparency = 1, Text = text, TextColor3 = theme.subtext, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
	end
	function tab:Keybind(text, defaultKey, callback)
		local current = defaultKey or Enum.KeyCode.F
		local listening = false
		local r = row(34)
		create("TextLabel", {
			Size = UDim2.new(1, -92, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
			Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r,
		})
		local box = create("TextButton", {
			Size = UDim2.fromOffset(72, 22), Position = UDim2.new(1, -80, 0.5, -11),
			BackgroundColor3 = theme.surfaceHover, Text = current.Name, TextColor3 = theme.accent,
			Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, Parent = r,
		}, { corner(6), stroke(theme.accent, 1, 0.4) })
		table.insert(window.connections, box.MouseButton1Click:Connect(function()
			listening = true; box.Text = "..."
		end))
		table.insert(window.connections, UserInputService.InputBegan:Connect(function(input, gp)
			if gp then return end
			if UserInputService:GetFocusedTextBox() then return end
			if listening and input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode ~= Enum.KeyCode.Escape then current = input.KeyCode end
				box.Text = current.Name; listening = false; return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == current then
				pcall(callback, current)
			end
		end))
		return { Get = function() return current end, Set = function(_, k) current = k; box.Text = k.Name end }
	end
	function tab:ColorPicker(text, default, callback)
		local current = default
		local r = row(80)
		create("TextLabel", {
			Size = UDim2.new(1, -60, 0, 20), Position = UDim2.fromOffset(12, 5), BackgroundTransparency = 1,
			Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = r,
		})
		local preview = create("Frame", {
			Size = UDim2.fromOffset(36, 20), Position = UDim2.new(1, -48, 0, 5),
			BackgroundColor3 = current, BorderSizePixel = 0, Parent = r,
		}, { corner(6), stroke(theme.stroke, 1, 0) })
		local palette = {
			Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70),
			Color3.fromRGB(70, 255, 120), Color3.fromRGB(90, 130, 255),
			Color3.fromRGB(255, 220, 70), Color3.fromRGB(255, 90, 200),
			Color3.fromRGB(0, 220, 255), Color3.fromRGB(180, 100, 255),
		}
		local gap = 4
		local sw = (r.AbsoluteSize.X - 24 - gap * (#palette - 1)) / #palette
		if sw <= 0 then sw = 22 end
		for i, c in ipairs(palette) do
			local b = create("TextButton", {
				Size = UDim2.fromOffset(sw, 22),
				Position = UDim2.fromOffset(12 + (i - 1) * (sw + gap), 32),
				BackgroundColor3 = c, Text = "", AutoButtonColor = false, Parent = r,
			}, { corner(5), stroke(theme.stroke, 1, 0.3) })
			table.insert(window.connections, b.MouseButton1Click:Connect(function()
				current = c; preview.BackgroundColor3 = c; pcall(callback, c)
			end))
		end
		return { Set = function(_, v) if typeof(v) == "Color3" then current = v; preview.BackgroundColor3 = v; pcall(callback, v) end end, Get = function() return current end }
	end
	create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1,
		Text = "Criador do projeto :Ghost", TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, Parent = page,
	})
	return tab
end

--// ===================== UTIL =====================
local function scanTree(root, fn)
	local stack = { root }; local n = 0
	while #stack > 0 do
		local inst = table.remove(stack)
		for _, child in ipairs(inst:GetChildren()) do fn(child); stack[#stack + 1] = child end
		n += 1
		if n % 400 == 0 then task.wait() end
	end
end
local function newDrawing(class, props)
	local ok, d = pcall(Drawing.new, class)
	if not ok or not d then return nil end
	for k, v in pairs(props) do d[k] = v end
	return d
end
local function toScreen(pos)
	local v, on = camera:WorldToViewportPoint(pos)
	return Vector2.new(v.X, v.Y), on, v.Z
end

--// ===================== FPS BOOST =====================
local fpsBoost = { on = false, target = 30, saved = {}, conn = nil }
local function fpsKillProps()
	local saved = {}
	local function kill(inst, prop, val)
		local ok, old = pcall(function() return inst[prop] end)
		if ok and old ~= val then table.insert(saved, { inst, prop, old }); pcall(function() inst[prop] = val end) end
	end
	kill(Lighting, "GlobalShadows", false); kill(Lighting, "Brightness", 1)
	kill(Lighting, "EnvironmentDiffuseScale", 0); kill(Lighting, "EnvironmentSpecularScale", 0)
	kill(Lighting, "FogStart", 9e8); kill(Lighting, "FogEnd", 9e9)
	for _, o in ipairs(Lighting:GetChildren()) do
		if o:IsA("BloomEffect") or o:IsA("SunRaysEffect") or o:IsA("DepthOfFieldEffect")
			or o:IsA("BlurEffect") or o:IsA("ColorCorrectionEffect") or o:IsA("Atmosphere")
			or o:IsA("Clouds") then kill(o, "Enabled", false) end
	end
	return saved
end
local function setFps30()
	fpsBoost.on = true
	fpsBoost.saved = fpsKillProps()
	if setfpscap then pcall(setfpscap, fpsBoost.target) end
	pcall(function() if settings and settings().Rendering then settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end end)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then pcall(function() terrain.Decoration = false; terrain.WaterWaveSize = 0; terrain.WaterReflectance = 0 end) end
	scanTree(workspace, function(inst)
		if not fpsBoost.on then return end
		if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
			or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles")
			or inst:IsA("Explosion") then pcall(function() inst.Enabled = false end)
		elseif inst:IsA("BasePart") and inst.CastShadow then pcall(function() inst.CastShadow = false end)
		elseif inst:IsA("Light") then pcall(function() inst.Enabled = false end) end
	end)
	if fpsBoost.conn then fpsBoost.conn:Disconnect() end
	fpsBoost.conn = RunService.Heartbeat:Connect(function()
		if not fpsBoost.on then return end
		pcall(function() Lighting.GlobalShadows = false; Lighting.Brightness = 1 end)
	end)
	task.spawn(function()
		while fpsBoost.on do
			task.wait(2.5)
			if not fpsBoost.on then break end
			scanTree(workspace, function(inst)
				if not fpsBoost.on then return end
				if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
					or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles")
					or inst:IsA("Explosion") then pcall(function() inst.Enabled = false end)
				elseif inst:IsA("BasePart") and inst.CastShadow then pcall(function() inst.CastShadow = false end)
				elseif inst:IsA("Light") then pcall(function() inst.Enabled = false end) end
			end)
		end
	end)
end
local function resetFps()
	fpsBoost.on = false
	if fpsBoost.conn then fpsBoost.conn:Disconnect(); fpsBoost.conn = nil end
	if setfpscap then pcall(setfpscap, 60) end
	for i = #fpsBoost.saved, 1, -1 do
		local s = fpsBoost.saved[i]
		if s[1] and s[1].Parent then pcall(function() s[1][s[2]] = s[3] end) end
	end
	fpsBoost.saved = {}
	pcall(function() if settings and settings().Rendering then settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end end)
end

--// ===================== ESP =====================
local esp = {
	Enabled = true, ShowPlayers = true, ShowNPCs = true, ShowBoss = true,
	ShowItems = false, ShowCorpses = false,
	Box = true, BoxOutline = true,
	Name = true, Distance = true, Health = true, HealthOutline = true,
	ShowHealthText = true, ShowItem = true, ActiveGun = true,
	Skeleton = false, SkeletonThickness = 2,
	MaxDistance = 1000, MaxNPCs = 8, MaxItems = 30, OffsetX = 0, OffsetY = 0,
	TeamCheck = false, Crosshair = false, CrosshairColor = Color3.fromRGB(255, 255, 255),
	BoxOutlineColor = Color3.fromRGB(0, 0, 0),
	HealthOutlineColor = Color3.fromRGB(0, 0, 0),
	Color = Color3.fromRGB(255, 255, 255),
	RobotColor = Color3.fromRGB(255, 140, 0),
	BossColor = Color3.fromRGB(255, 50, 50),
	ItemColor = Color3.fromRGB(255, 220, 70),
	ActiveGunColor = Color3.fromRGB(200, 220, 255),
	CorpseColor = Color3.fromRGB(0, 120, 255),
}
local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}
local npcs = {}
local objects = {}
local allowedNPC, allowedAt = {}, 0
local bboxCache = setmetatable({}, { __mode = "k" })
local function isNPCModel(model)
	return model:IsA("Model") and model ~= localPlayer.Character and Players:GetPlayerFromCharacter(model) == nil
end
local function registerNPC(model)
	if not model or npcs[model] or not isNPCModel(model) then return end
	npcs[model] = true
end
local function unregisterNPC(model)
	if not npcs[model] then return end
	npcs[model] = nil
end
local DRAW_FIELDS = { "box", "boxOutline", "name", "healthBg", "health", "healthOutline", "headCircle", "healthText", "itemText", "gunText" }
local function createObject(key)
	if objects[key] then return end
	objects[key] = { isNPC = key:IsA("Model"), bones = {}, lastShown = 0, shown = false }
end
local function ensureDrawings(obj)
	if obj.box then return true end
	obj.boxOutline = newDrawing("Square", { Thickness = 3, Filled = false, Visible = false, Color = esp.BoxOutlineColor })
	obj.box = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false })
	obj.name = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
	obj.healthOutline = newDrawing("Line", { Thickness = 3, Color = esp.HealthOutlineColor, Visible = false })
	obj.healthBg = newDrawing("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Visible = false })
	obj.health = newDrawing("Line", { Thickness = 1, Visible = false })
	obj.headCircle = newDrawing("Circle", { Thickness = 2, NumSides = 16, Filled = false, Visible = false })
	obj.healthText = newDrawing("Text", { Size = 12, Center = true, Outline = true, Visible = false })
	obj.itemText = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
	obj.gunText = newDrawing("Text", { Size = 12, Center = true, Outline = true, Visible = false })
	return obj.box ~= nil
end
local function hideObject(obj)
	for _, f in ipairs(DRAW_FIELDS) do if obj[f] then obj[f].Visible = false end end
	for _, line in ipairs(obj.bones) do line.Visible = false end
end
local function releaseDrawings(obj)
	for _, f in ipairs(DRAW_FIELDS) do if obj[f] then pcall(function() obj[f]:Remove() end); obj[f] = nil end end
	for _, line in ipairs(obj.bones) do pcall(function() line:Remove() end) end
	obj.bones = {}; obj.shown = false
end
local function removeObject(key)
	local obj = objects[key]
	if not obj then return end
	releaseDrawings(obj); objects[key] = nil
end
local function getBoneList(obj, char, hum)
	local now = os.clock()
	if obj.boneChar == char and obj.boneList and now - obj.boneTime < 1.5 then return obj.boneList end
	local list = {}
	local set = (hum.RigType == Enum.HumanoidRigType.R15) and R15_BONES or R6_BONES
	for _, pair in ipairs(set) do
		local a = char:FindFirstChild(pair[1]); local b = char:FindFirstChild(pair[2])
		if a and b and a:IsA("BasePart") and b:IsA("BasePart") then list[#list + 1] = { a, b } end
	end
	obj.boneChar, obj.boneList, obj.boneTime = char, list, now
	return list
end
local function getBBox(char, key)
	local c = bboxCache[key]
	local now = os.clock()
	if c and now - c.t < 0.5 then return c.cf, c.size end
	local ok, cf, size = pcall(function()
		local a, b = char:GetBoundingBox()
		return a, b
	end)
	if ok and cf and size then
		bboxCache[key] = { cf = cf, size = size, t = now }
		return cf, size
	end
	return nil, nil
end
local function refreshAllowed(camPos)
	allowedAt = os.clock(); local list = {}
	for key, obj in pairs(objects) do
		if obj.isNPC then
			local root = key:FindFirstChild("HumanoidRootPart") or key.PrimaryPart
			if root then
				local d = (camPos - root.Position).Magnitude
				if d <= esp.MaxDistance then list[#list + 1] = { key, d } end
			end
		end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	allowedNPC = {}
	for i = 1, math.min(#list, esp.MaxNPCs) do allowedNPC[list[i][1]] = true end
end
local TEAM_KEYS = { "Team", "team", "TeamName", "TeamId", "Squad", "squad", "SquadId", "Party", "Faction" }
local function teamKey(p)
	if p.Team ~= nil then return p.Team end
	if not p.Neutral then return p.TeamColor end
	for _, k in ipairs(TEAM_KEYS) do
		local v = p:GetAttribute(k)
		if v ~= nil then return k .. ":" .. tostring(v) end
		local child = p:FindFirstChild(k)
		if child and child:IsA("ValueBase") then return k .. ":" .. tostring(child.Value) end
	end
	local char = p.Character
	if char then
		for _, k in ipairs(TEAM_KEYS) do
			local v = char:GetAttribute(k)
			if v ~= nil then return k .. ":" .. tostring(v) end
		end
	end
	return nil
end
local function sameTeam(p)
	local a = teamKey(localPlayer)
	if a == nil then return false end
	return a == teamKey(p)
end
local function drawEntity(key, obj, camPos)
	if not esp.Enabled then return false end
	local isNPC = obj.isNPC
	local char
	if isNPC then
		if not isNPCModel(key) or not key:IsDescendantOf(workspace) then
			unregisterNPC(key); removeObject(key); return false
		end
		if not esp.ShowNPCs then return false end
		local hum0 = key:FindFirstChildOfClass("Humanoid")
		if hum0 and hum0.MaxHealth >= 300 and not esp.ShowBoss then return false end
		if not allowedNPC[key] then return false end
		char = key
	else
		if not esp.ShowPlayers then return false end
		if esp.TeamCheck and sameTeam(key) then return false end
		char = key.Character
	end
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local head = char:FindFirstChild("Head") or root
	if not (hum and root and head) or hum.Health <= 0 then return false end
	local dist = (camPos - root.Position).Magnitude
	if dist > esp.MaxDistance then return false end
	local _, onScreen = toScreen(root.Position)
	if not onScreen then return false end
	if not ensureDrawings(obj) then return false end
	local color = esp.Color
	if isNPC then
		local hum0 = char:FindFirstChildOfClass("Humanoid")
		if hum0 and hum0.MaxHealth >= 300 then color = esp.BossColor
		else color = esp.RobotColor end
	end
	local cf, size = getBBox(char, key)
	if not cf or not size then return false end
	local center = cf.Position
	local corners = {
		center + Vector3.new(size.X/2, size.Y/2, size.Z/2),
		center + Vector3.new(-size.X/2, size.Y/2, size.Z/2),
		center + Vector3.new(size.X/2, -size.Y/2, size.Z/2),
		center + Vector3.new(-size.X/2, -size.Y/2, size.Z/2),
		center + Vector3.new(size.X/2, size.Y/2, -size.Z/2),
		center + Vector3.new(-size.X/2, size.Y/2, -size.Z/2),
		center + Vector3.new(size.X/2, -size.Y/2, -size.Z/2),
		center + Vector3.new(-size.X/2, -size.Y/2, -size.Z/2),
	}
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	local anyOn = false
	for _, c in ipairs(corners) do
		local v, on = camera:WorldToViewportPoint(c)
		if on then
			anyOn = true
			if v.X < minX then minX = v.X end
			if v.X > maxX then maxX = v.X end
			if v.Y < minY then minY = v.Y end
			if v.Y > maxY then maxY = v.Y end
		end
	end
	if not anyOn then return false end
	local boxPos = Vector2.new(minX + esp.OffsetX, minY + esp.OffsetY)
	local boxSize = Vector2.new(math.max(maxX - minX, 8), math.max(maxY - minY, 8))

	obj.boxOutline.Size = boxSize; obj.boxOutline.Position = boxPos
	obj.boxOutline.Color = esp.BoxOutlineColor; obj.boxOutline.Visible = esp.Box and esp.BoxOutline
	obj.box.Size = boxSize; obj.box.Position = boxPos
	obj.box.Color = color; obj.box.Visible = esp.Box

	if esp.Health then
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		obj.healthOutline.From = Vector2.new(boxPos.X - 6, boxPos.Y + boxSize.Y)
		obj.healthOutline.To = Vector2.new(boxPos.X - 6, boxPos.Y)
		obj.healthOutline.Visible = esp.HealthOutline
		obj.healthBg.From = Vector2.new(boxPos.X - 5, boxPos.Y + boxSize.Y)
		obj.healthBg.To = Vector2.new(boxPos.X - 5, boxPos.Y)
		obj.healthBg.Visible = true
		obj.health.From = Vector2.new(boxPos.X - 5, boxPos.Y + boxSize.Y)
		obj.health.To = Vector2.new(boxPos.X - 5, boxPos.Y + boxSize.Y - ratio * boxSize.Y)
		obj.health.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), ratio)
		obj.health.Visible = true
	else
		obj.healthOutline.Visible = false; obj.healthBg.Visible = false; obj.health.Visible = false
	end

	if esp.ShowHealthText then
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		obj.healthText.Text = string.format("%d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth))
		obj.healthText.Position = Vector2.new(boxPos.X + boxSize.X + 26, boxPos.Y + boxSize.Y / 2)
		obj.healthText.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), ratio)
		obj.healthText.Visible = true
	else obj.healthText.Visible = false end

	if esp.ShowItem and not isNPC then
		local held = char:FindFirstChildOfClass("Tool")
		if held then
			obj.itemText.Text = "[ITEM] " .. tostring(held.Name)
			obj.itemText.Position = Vector2.new(boxPos.X + boxSize.X / 2, boxPos.Y + boxSize.Y + 17)
			obj.itemText.Color = esp.ItemColor
			obj.itemText.Visible = true
		else obj.itemText.Visible = false end
	else obj.itemText.Visible = false end

	if esp.ActiveGun and not isNPC then
		local held = char:FindFirstChildOfClass("Tool")
		if held then
			obj.gunText.Text = tostring(held.Name)
			obj.gunText.Position = Vector2.new(boxPos.X + boxSize.X / 2, boxPos.Y + boxSize.Y + 32)
			obj.gunText.Color = esp.ActiveGunColor
			obj.gunText.Visible = true
		else obj.gunText.Visible = false end
	else obj.gunText.Visible = false end

	local label = ""
	if esp.Name then
		if isNPC then label = "[NPC] " .. key.Name
		else label = key.DisplayName end
	end
	if esp.Distance then label = label .. " [" .. math.floor(dist) .. "m]" end
	obj.name.Text = label
	obj.name.Position = Vector2.new(boxPos.X + boxSize.X / 2, boxPos.Y - 16)
	obj.name.Color = color
	obj.name.Visible = esp.Name and label ~= ""

	local bones = obj.bones
	if esp.Skeleton then
		local list = getBoneList(obj, char, hum)
		for i = 1, #list do
			local line = bones[i]
			if not line then
				line = newDrawing("Line", { Thickness = esp.SkeletonThickness, Visible = false })
				if not line then break end
				bones[i] = line
			end
			local p0, p1 = list[i][1], list[i][2]
			if p0.Parent and p1.Parent then
				local a, _, az = toScreen(p0.Position)
				local b, _, bz = toScreen(p1.Position)
				if az > 0 and bz > 0 then
					line.From = a; line.To = b; line.Color = color; line.Visible = true
				else line.Visible = false end
			else line.Visible = false end
		end
		for i = #list + 1, #bones do bones[i].Visible = false end
		local hp, _, hz = toScreen(head.Position)
		if hz > 0 then
			local up = toScreen(head.Position + camera.CFrame.UpVector * (head.Size.Y * 0.9))
			obj.headCircle.Position = hp
			obj.headCircle.Radius = math.max((hp - up).Magnitude, 5)
			obj.headCircle.Thickness = 2
			obj.headCircle.Color = color
			obj.headCircle.Visible = true
		else obj.headCircle.Visible = false end
	else
		obj.headCircle.Visible = false
		for _, line in ipairs(bones) do line.Visible = false end
	end
	return true
end
local espTick = 0
local function updateESP()
	camera = workspace.CurrentCamera
	if not camera then return end
	espTick += 1
	if espTick % 6 ~= 0 then return end
	local now = os.clock()
	local camPos = camera.CFrame.Position
	if now - allowedAt > 1.0 then refreshAllowed(camPos) end
	for key, obj in pairs(objects) do
		if drawEntity(key, obj, camPos) then
			obj.shown = true; obj.lastShown = now
		elseif obj.shown then
			hideObject(obj); obj.shown = false
		elseif obj.box and now - obj.lastShown > 4 then
			releaseDrawings(obj)
		end
	end
end

--// ESP ITENS NO CHÃO
local itemPool, itemUsed = {}, 0
local function updateItems()
	if not esp.ShowItems or not esp.Enabled then return end
	if espTick % 6 ~= 0 then return end
	local cam = workspace.CurrentCamera; if not cam then return end
	local camPos = cam.CFrame.Position
	itemUsed = 0
	local count = 0
	for _, d in ipairs(workspace:GetChildren()) do
		if count >= esp.MaxItems then break end
		if d:IsA("Tool") or (d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") == nil) then
			local pos = nil
			if d:IsA("Model") then pos = d:GetPivot().Position
			elseif d:IsA("BasePart") then pos = d.Position end
			if pos then
				local dist = (pos - camPos).Magnitude
				if dist <= esp.MaxDistance then
					local sp, on = cam:WorldToViewportPoint(pos)
					if on then
						itemUsed += 1
						local t = itemPool[itemUsed]
						if not t then
							t = newDrawing("Text", { Size = 12, Center = true, Outline = true, Visible = false, Color = esp.ItemColor })
							itemPool[itemUsed] = t
						end
						if t then
							t.Text = d.Name .. " [" .. math.floor(dist) .. "m]"
							t.Position = Vector2.new(sp.X + esp.OffsetX, sp.Y + esp.OffsetY)
							t.Color = esp.ItemColor
							t.Visible = true
						end
						count += 1
					end
				end
			end
		end
	end
	for i = itemUsed + 1, #itemPool do itemPool[i].Visible = false end
end

--// CROSSHAIR
local crosshairLines = {}
if hasDrawing then
	for i = 1, 4 do crosshairLines[i] = newDrawing("Line", { Thickness = 2, Visible = false, Color = esp.CrosshairColor }) end
end
local function updateCrosshair()
	if not esp.Crosshair or not crosshairLines[1] then return end
	local cam = workspace.CurrentCamera; if not cam then return end
	local vp = cam.ViewportSize
	local cx, cy = vp.X / 2, vp.Y / 2
	local gap, len = 6, 12
	crosshairLines[1].From = Vector2.new(cx - gap - len, cy); crosshairLines[1].To = Vector2.new(cx - gap, cy)
	crosshairLines[2].From = Vector2.new(cx + gap, cy); crosshairLines[2].To = Vector2.new(cx + gap + len, cy)
	crosshairLines[3].From = Vector2.new(cx, cy - gap - len); crosshairLines[3].To = Vector2.new(cx, cy - gap)
	crosshairLines[4].From = Vector2.new(cx, cy + gap); crosshairLines[4].To = Vector2.new(cx, cy + gap + len)
	for i = 1, 4 do crosshairLines[i].Color = esp.CrosshairColor; crosshairLines[i].Visible = true end
end

--// ===================== AIMBOT =====================
local aim = {
	Enabled = false, Silent = false, ShowFOV = true, FOV = 200, FOVTransparency = 0.5,
	Smoothing = 1, Part = "Head", WallCheck = false, TeamCheck = false,
	TargetPlayers = true, TargetRobots = true, Prediction = true,
	Active = false, Mode2 = "Segurar", BindIsMouse = true, BindValue = Enum.UserInputType.MouseButton2,
}
local aimState = ((getgenv and getgenv()) or _G).L7NSAimState
if not aimState then
	aimState = { silent = false, target = nil, pos = nil, bridge = nil, predictedPos = nil }
	((getgenv and getgenv()) or _G).L7NSAimState = aimState
	if hookmetamethod and checkcaller and getnamecallmethod then
		local mouse = localPlayer:GetMouse(); local wrap = newcclosure or function(f) return f end
		local oldIndex
		oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
			local target, pos = aimState.target, aimState.pos; local active = aimState.silent; local b = aimState.bridge
			if b then target, pos, active = b.part, b.hit, true end
			if active and target and pos and self == mouse and not checkcaller() then
				if key == "Hit" then return CFrame.new(pos) end
				if key == "Target" then return target end
			end
			return oldIndex(self, key)
		end))
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			local target, pos = aimState.target, aimState.pos; local active = aimState.silent; local b = aimState.bridge
			if b then target, pos, active = b.part, b.hit, true end
			if active and target and pos and not checkcaller() then
				local method = getnamecallmethod()
				if method == "Raycast" and self == workspace then
					local args = table.pack(...); local origin, dir = args[1], args[2]
					if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
						if b then args[1] = b.origin; args[2] = b.dir * math.max(dir.Magnitude, 12)
						else args[2] = (pos - origin).Unit * dir.Magnitude end
						if setnamecallmethod then setnamecallmethod(method) end
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end
				elseif (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist") and self == workspace then
					local args = table.pack(...); local ray = args[1]
					if typeof(ray) == "Ray" then
						if b then args[1] = Ray.new(b.origin, b.dir * math.max(ray.Direction.Magnitude, 12))
						else args[1] = Ray.new(ray.Origin, (pos - ray.Origin).Unit * ray.Direction.Magnitude) end
						if setnamecallmethod then setnamecallmethod(method) end
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end
				elseif (method == "ScreenPointToRay" or method == "ViewportPointToRay") and self == workspace.CurrentCamera then
					if b then return Ray.new(b.origin, b.dir) end
					local origin = self.CFrame.Position
					return Ray.new(origin, (pos - origin).Unit)
				end
			end
			return oldNamecall(self, ...)
		end))
	end
end
local fovCircle = hasDrawing and newDrawing("Circle", {
	Thickness = 1, NumSides = 64, Filled = false, Visible = false,
	Color = Color3.fromRGB(129, 210, 255), Transparency = 0.5,
}) or nil
local holding = false
local function matchesBind(input)
	if aim.BindIsMouse then return input.UserInputType == aim.BindValue end
	return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == aim.BindValue
end
local function isVisible(part, char)
	local ignore = { char }; if localPlayer.Character then table.insert(ignore, localPlayer.Character) end
	local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances = ignore
	local origin = camera.CFrame.Position
	return workspace:Raycast(origin, part.Position - origin, params) == nil
end
local function getAimPart(char)
	local hum = char:FindFirstChildOfClass("Humanoid"); if not hum or hum.Health <= 0 then return nil end
	return char:FindFirstChild(aim.Part) or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
end
local function forEachCandidate(fn)
	if aim.TargetPlayers then for _, p in ipairs(Players:GetPlayers()) do if p ~= localPlayer and p.Character then
		if not (aim.TeamCheck and sameTeam(p)) then
			local part = getAimPart(p.Character); if part then fn(part, p.Character, p) end
		end
	end end end
	if aim.TargetRobots then for model in pairs(npcs) do if model.Parent then local part = getAimPart(model); if part then fn(part, model, nil) end end end end
end
local aimTick = 0
local function bestTarget(center)
	local best, bestScore, bestPart, bestChar = nil, math.huge, nil, nil
	forEachCandidate(function(part, char)
		if aim.WallCheck and not isVisible(part, char) then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		local vel = root and root.AssemblyLinearVelocity or Vector3.zero
		local pos = part.Position
		if aim.Prediction then
			local dist = (pos - camera.CFrame.Position).Magnitude
			local lead = vel * (dist / 1400)
			if lead.Magnitude > 20 then lead = lead.Unit * 20 end
			pos = pos + lead
		end
		local sp, onScreen = camera:WorldToViewportPoint(pos); if not onScreen then return end
		local dx, dy = sp.X - center.X, sp.Y - center.Y; local d = math.sqrt(dx * dx + dy * dy)
		if d > aim.FOV then return end
		if d < bestScore then bestScore = d; best = part; bestPart = part; bestChar = char; aimState.predictedPos = pos end
	end)
	return best, bestPart, bestChar
end

--// ===================== NO FALL / AUTO CLICK =====================
local fallState = { enabled = false, conn = nil }
local function ensureFallHook()
	local genv = (getgenv and getgenv()) or _G
	local st = genv.L7FallState; if st then return st end
	st = { enabled = false }; genv.L7FallState = st
	if hookmetamethod and checkcaller and getnamecallmethod then
		local wrap = newcclosure or function(f) return f end
		local old
		old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			if st.enabled and not checkcaller() then
				local method = getnamecallmethod()
				if method == "FireServer" or method == "InvokeServer" then
					local ok, name = pcall(function() return string.lower(self.Name) end)
					if ok and (string.find(name, "fall", 1, true) or string.find(name, "falldamage", 1, true) or string.find(name, "fall_damage", 1, true)) then return nil end
				end
			end
			return old(self, ...)
		end))
	end
	return st
end

local autoClick = { enabled = false, cps = 12, mode = 1, problem = "", clicks = 0, lastClick = 0 }
local function doAutoClick()
	local char = localPlayer.Character; if not char then return end
	if autoClick.mode == 1 then
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then pcall(function() tool:Activate() end); autoClick.clicks += 1
		else autoClick.problem = "sem tool equipada" end
	end
end

--// ===================== TELETRANSPORTE, CAMERA =====================
local tpState = { enabled = false, key = Enum.KeyCode.T }

--// ===================== BUILD =====================
local function buildUI(gameName)
	local window = UI.new(gameName)
	local visual = window:Tab("Visual")
	visual:Toggle("ESP (ligar/desligar)", true, function(on) esp.Enabled = on end)
	visual:Keybind("Tecla ESP", Enum.KeyCode.G, function() esp.Enabled = not esp.Enabled end)
	visual:Toggle("Jogadores", true, function(on) esp.ShowPlayers = on end)
	visual:Toggle("Robos/NPCs", true, function(on) esp.ShowNPCs = on end)
	visual:Toggle("Bosses", true, function(on) esp.ShowBoss = on end)
	visual:Toggle("Caixa", true, function(on) esp.Box = on end)
	visual:Toggle("Outline da caixa", true, function(on) esp.BoxOutline = on end)
	visual:Toggle("Nome", true, function(on) esp.Name = on end)
	visual:Toggle("Distancia", true, function(on) esp.Distance = on end)
	visual:Toggle("Vida (barra)", true, function(on) esp.Health = on end)
	visual:Toggle("Vida (outline)", true, function(on) esp.HealthOutline = on end)
	visual:Toggle("Vida (numero)", true, function(on) esp.ShowHealthText = on end)
	visual:Toggle("Item equipado", true, function(on) esp.ShowItem = on end)
	visual:Toggle("Arma ativa", true, function(on) esp.ActiveGun = on end)
	visual:Toggle("Esqueleto", false, function(on) esp.Skeleton = on end)
	visual:Toggle("Itens no chao", false, function(on) esp.ShowItems = on end)
	visual:Toggle("Ignorar time", false, function(on) esp.TeamCheck = on end)
	visual:Slider("Distancia max", 100, 2000, 1000, function(v) esp.MaxDistance = v end)
	visual:Slider("Max NPCs", 10, 120, 8, function(v) esp.MaxNPCs = v end)
	visual:Slider("Max itens", 10, 100, 30, function(v) esp.MaxItems = v end)
	visual:Slider("Ajuste X do ESP", -60, 60, 0, function(v) esp.OffsetX = v end)
	visual:Slider("Ajuste Y do ESP", -60, 60, 0, function(v) esp.OffsetY = v end)
	visual:ColorPicker("Cor jogador", esp.Color, function(c) esp.Color = c end)
	visual:ColorPicker("Cor robo", esp.RobotColor, function(c) esp.RobotColor = c end)
	visual:ColorPicker("Cor boss", esp.BossColor, function(c) esp.BossColor = c end)
	visual:ColorPicker("Cor item", esp.ItemColor, function(c) esp.ItemColor = c end)
	visual:ColorPicker("Cor arma ativa", esp.ActiveGunColor, function(c) esp.ActiveGunColor = c end)

	local playerTab = window:Tab("Player")
	local jumpConn
	playerTab:Toggle("Pulo infinito", false, function(on)
		if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
		if on then jumpConn = UserInputService.JumpRequest:Connect(function() local char = localPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid"); if hum and hum.Health > 0 then hum:ChangeState(Enum.HumanoidStateType.Jumping) end end) end
	end)
	table.insert(window.cleanups, function() if jumpConn then jumpConn:Disconnect() end end)
	local noclipConn; local original = setmetatable({}, { __mode = "k" })
	playerTab:Toggle("Noclip", false, function(on)
		if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
		if not on then return end
		noclipConn = RunService.Stepped:Connect(function() local char = localPlayer.Character; if not char then return end; for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") and part.CanCollide then original[part] = true; part.CanCollide = false end end end)
	end)
	table.insert(window.cleanups, function() if noclipConn then noclipConn:Disconnect() end; for part in pairs(original) do if part.Parent then part.CanCollide = true end; original[part] = nil end end)

	playerTab:Toggle("Sem dano de queda", false, function(on)
		fallState.enabled = on; local st = ensureFallHook(); st.enabled = on
		if on then
			if not fallState.conn then
				fallState.conn = RunService.Heartbeat:Connect(function()
					if not fallState.enabled then return end
					local char = localPlayer.Character
					local root = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if root and hum and hum.Health > 0 then
						local v = root.AssemblyLinearVelocity
						if v.Y < -15 then root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) end
					end
				end)
			end
		elseif fallState.conn then fallState.conn:Disconnect(); fallState.conn = nil end
	end)
	table.insert(window.cleanups, function() if fallState.conn then fallState.conn:Disconnect() end end)

	playerTab:Toggle("Auto Click", false, function(on) autoClick.enabled = on end)
	playerTab:Slider("Auto click CPS", 1, 30, 12, function(v) autoClick.cps = v end)
	playerTab:Button("Modo: Tool:Activate", function() autoClick.mode = autoClick.mode % 1 end)

	playerTab:Toggle("Teleporte por clique", false, function(on) tpState.enabled = on end)
	playerTab:Keybind("Tecla do TP", Enum.KeyCode.T, function(k) tpState.key = k end)

	playerTab:Slider("FOV", 40, 120, 90, function(v)
		if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end
	end)
	playerTab:Slider("Zoom maximo", 20, 300, 128, function(v)
		localPlayer.CameraMaxZoomDistance = v
	end)

	local afkConn
	playerTab:Toggle("Anti-AFK", false, function(on)
		if afkConn then afkConn:Disconnect(); afkConn = nil end
		if on then
			afkConn = localPlayer.Idled:Connect(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end
	end)
	table.insert(window.cleanups, function() if afkConn then afkConn:Disconnect() end end)

	local hideState = { conn = nil, enabled = false }
	playerTab:Toggle("Esconder acessorios", false, function(on)
		hideState.enabled = on
		if on then
			if not hideState.conn then
				hideState.conn = RunService.Heartbeat:Connect(function()
					if not hideState.enabled then return end
					local char = localPlayer.Character; if not char then return end
					for _, acc in ipairs(char:GetDescendants()) do
						if acc:IsA("Accessory") then pcall(function() acc:Destroy() end) end
					end
				end)
			end
		elseif hideState.conn then hideState.conn:Disconnect(); hideState.conn = nil end
	end)
	table.insert(window.cleanups, function() if hideState.conn then hideState.conn:Disconnect() end end)

	local bhConn
	playerTab:Toggle("Bunny Hop", false, function(on)
		if bhConn then bhConn:Disconnect(); bhConn = nil end
		if on then
			bhConn = RunService.Heartbeat:Connect(function()
				local char = localPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and hum.MoveDirection.Magnitude > 0 then
					if hum:GetState() ~= Enum.HumanoidStateType.Jumping and hum:GetState() ~= Enum.HumanoidStateType.Freefall then
						hum:ChangeState(Enum.HumanoidStateType.Jumping)
					end
				end
			end)
		end
	end)
	table.insert(window.cleanups, function() if bhConn then bhConn:Disconnect() end end)

	local sprintConn
	playerTab:Toggle("Auto Sprint", false, function(on)
		if sprintConn then sprintConn:Disconnect(); sprintConn = nil end
		if on then
			sprintConn = RunService.Heartbeat:Connect(function()
				local char = localPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then hum.WalkSpeed = 22 end
			end)
		end
	end)
	table.insert(window.cleanups, function() if sprintConn then sprintConn:Disconnect() end end)

	local serverTab = window:Tab("Server")
	serverTab:Label("Tempo do jogo:")
	local timeLabel = serverTab:Label("00:00")
	local function refreshTime()
		local h = math.floor(Lighting.ClockTime); local m = math.floor((Lighting.ClockTime - h) * 60)
		timeLabel.Text = string.format("%02d:%02d", h, m)
	end
	refreshTime()
	serverTab:Toggle("Dia", false, function(on) if on then Lighting.ClockTime = 12; refreshTime() end end)
	serverTab:Toggle("Noite", false, function(on) if on then Lighting.ClockTime = 0; refreshTime() end end)
	local fbOrig = nil
	serverTab:Toggle("Fullbright", false, function(on)
		if on then
			if not fbOrig then fbOrig = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient } end
			pcall(function() Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.GlobalShadows = false; Lighting.Ambient = Color3.fromRGB(178, 178, 178); Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178) end)
		elseif fbOrig then
			pcall(function() Lighting.Brightness = fbOrig.Brightness; Lighting.ClockTime = fbOrig.ClockTime; Lighting.GlobalShadows = fbOrig.GlobalShadows; Lighting.Ambient = fbOrig.Ambient; Lighting.OutdoorAmbient = fbOrig.OutdoorAmbient end)
			fbOrig = nil
		end
	end)
	serverTab:Toggle("Crosshair", false, function(on) esp.Crosshair = on; for _, l in ipairs(crosshairLines) do l.Visible = on end end)
	serverTab:ColorPicker("Cor do Crosshair", esp.CrosshairColor, function(c) esp.CrosshairColor = c; for _, l in ipairs(crosshairLines) do l.Color = c end end)
	serverTab:Label("Jogadores no servidor:")
	local playerListLabel = create("TextLabel", { Size = UDim2.new(1, -8, 0, 24), BackgroundTransparency = 1, Text = "", TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = serverTab.page })
	local function refreshPlayers()
		local names = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local dist = 0
			if p.Character and p.Character:FindFirstChild("HumanoidRootPart") and localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") then
				dist = math.floor((p.Character.HumanoidRootPart.Position - localPlayer.Character.HumanoidRootPart.Position).Magnitude)
			end
			table.insert(names, p.DisplayName .. " [" .. dist .. "m]")
		end
		playerListLabel.Text = table.concat(names, ", ")
	end
	refreshPlayers()
	table.insert(window.connections, Players.PlayerAdded:Connect(refreshPlayers))
	table.insert(window.connections, Players.PlayerRemoving:Connect(refreshPlayers))
	local refreshAcc = 0
	table.insert(window.connections, RunService.Heartbeat:Connect(function(dt)
		refreshAcc += dt
		if refreshAcc >= 2 then refreshAcc = 0; refreshPlayers() end
	end))
	serverTab:Button("Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer) end) end)
	serverTab:Button("Server Hop", function()
		pcall(function()
			local servers = TeleportService:GetServerListAsync()
			if servers and #servers > 1 then
				for _, s in ipairs(servers) do if s.Id ~= game.JobId then TeleportService:TeleportToPlaceInstance(game.PlaceId, s.Id, localPlayer); break end end
			end
		end)
	end)

	local optTab = window:Tab("Otimizacao")
	optTab:Toggle("FPS Boost (30 FPS)", false, function(on) if on then setFps30() else resetFps() end end)
	optTab:Label("Criador do projeto :Ghost")

	local aimTab = window:Tab("Aimbot")
	aimTab:Toggle("Aimbot", false, function(on) aim.Enabled = on; if not on then aimState.target = nil; aimState.pos = nil; aimState.bridge = nil; aimState.predictedPos = nil end end)
	aimTab:Keybind("Tecla Aimbot", Enum.KeyCode.F, function() aim.Enabled = not aim.Enabled; if not aim.Enabled then aimState.target = nil; aimState.pos = nil; aimState.bridge = nil; aimState.predictedPos = nil end end)
	aimTab:Toggle("Silent aim", false, function(on) aim.Silent = on end)
	aimTab:Toggle("Prediction", true, function(on) aim.Prediction = on end)
	aimTab:Toggle("Mostrar FOV", true, function(on) aim.ShowFOV = on end)
	aimTab:Slider("FOV", 50, 800, 200, function(v) aim.FOV = v end)
	aimTab:Slider("Transparencia do FOV", 0, 100, 50, function(v) aim.FOVTransparency = v / 100; if fovCircle then fovCircle.Transparency = aim.FOVTransparency end end)
	aimTab:Slider("Suavidade", 1, 100, 1, function(v) aim.Smoothing = v end)
	aimTab:Toggle("Alvos: jogadores", true, function(on) aim.TargetPlayers = on end)
	aimTab:Toggle("Alvos: robos", true, function(on) aim.TargetRobots = on end)
	aimTab:Toggle("Ignorar time", false, function(on) aim.TeamCheck = on end)
	aimTab:Button("Trocar parte alvo", function() aim.Part = aim.Part == "Head" and "HumanoidRootPart" or "Head" end)
	local modes = { "Sempre", "Segurar", "Toggle" }; local modeBtn
	modeBtn = aimTab:Button("Modo: Segurar", function() local idx = 1; for i, m in ipairs(modes) do if m == aim.Mode2 then idx = i end end; idx = idx % #modes + 1; aim.Mode2 = modes[idx]; aim.Active = false; modeBtn.Text = "Modo: " .. aim.Mode2 end)
	local aimBtn = create("TextButton", { Name = "AimButton", Size = UDim2.fromOffset(64, 64), Position = UDim2.new(0, 20, 0.5, 110), BackgroundColor3 = theme.surface, BackgroundTransparency = 0.2, Text = "AIM", TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Visible = UserInputService.TouchEnabled, ZIndex = 5, Parent = window.gui }, { corner(32), create("UIStroke", { Color = Color3.fromRGB(255, 90, 200), Thickness = 2 }) })
	table.insert(window.connections, aimBtn.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then holding = true; aim.Active = true end end))
	table.insert(window.connections, aimBtn.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then holding = false; aim.Active = false end end))
	aimTab:Toggle("Botao AIM na tela", aimBtn.Visible, function(on) aimBtn.Visible = on end)
	if not UserInputService.TouchEnabled then aimBtn.Visible = false end

	--// INTERAGIR
	local interactConn
	playerTab:Toggle("Auto interagir (ProximityPrompt)", false, function(on)
		if interactConn then interactConn:Disconnect(); interactConn = nil end
		if on then
			interactConn = RunService.Heartbeat:Connect(function()
				local char = localPlayer.Character; local root = char and char:FindFirstChild("HumanoidRootPart")
				if not root then return end
				local count = 0
				for _, d in ipairs(workspace:GetDescendants()) do
					if count >= 3 then break end
					if d:IsA("ProximityPrompt") and d.Enabled then
						local pos = d.Parent and d.Parent:IsA("BasePart") and d.Parent.Position or nil
						if pos and (pos - root.Position).Magnitude <= 15 then
							count += 1
							if fireproximityprompt then pcall(fireproximityprompt, d) end
						end
					end
				end
			end)
		end
	end)
	table.insert(window.cleanups, function() if interactConn then interactConn:Disconnect() end end)

	--// AUTO DROP
	local autoDropConn
	playerTab:Toggle("Auto dropar tool (tecla)", false, function(on)
		if autoDropConn then autoDropConn:Disconnect(); autoDropConn = nil end
		if on then
			autoDropConn = UserInputService.InputBegan:Connect(function(input, gp)
				if gp then return end
				if input.KeyCode == Enum.KeyCode.X then
					local char = localPlayer.Character; if not char then return end
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then pcall(function() tool:Destroy() end) end
				end
			end)
		end
	end)
	table.insert(window.cleanups, function() if autoDropConn then autoDropConn:Disconnect() end end)

	--// BEDWARS
	if gameName == "Bed Wars" then
		local bwTab = window:Tab("Bed Wars")
		local bridgeState = { enabled = false, conn = nil }
		bwTab:Toggle("Auto construir ponte", false, function(on)
			bridgeState.enabled = on
			if on then
				if not bridgeState.conn then
					bridgeState.conn = RunService.Heartbeat:Connect(function()
						if not bridgeState.enabled then return end
						local char = localPlayer.Character; if not char then return end
						local root = char:FindFirstChild("HumanoidRootPart"); local hum = char:FindFirstChildOfClass("Humanoid")
						if not (root and hum) then return end
						local cam = workspace.CurrentCamera; if not cam then return end
						local look = cam.CFrame.LookVector; look = Vector3.new(look.X, 0, look.Z).Unit
						local below = root.CFrame * CFrame.new(0, -4, -2.5)
						local hit = workspace:FindPartOnRay(Ray.new(below.Position, Vector3.new(0, -4, 0)), char)
						if not hit then
							hum:ChangeState(Enum.HumanoidStateType.Jumping)
							task.delay(0.05, function()
								if not bridgeState.enabled or not root.Parent then return end
								local rs = game:GetService("ReplicatedStorage")
								local rem = rs:FindFirstChild("BuildBlock") or rs:FindFirstChild("PlaceBlock")
								if rem and rem:IsA("RemoteEvent") then pcall(function() rem:FireServer(below.Position) end) end
							end)
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.W) then
							root.AssemblyLinearVelocity = Vector3.new(look.X * 20, root.AssemblyLinearVelocity.Y, look.Z * 20)
						end
					end)
				end
			elseif bridgeState.conn then bridgeState.conn:Disconnect(); bridgeState.conn = nil end
		end)
		table.insert(window.cleanups, function() if bridgeState.conn then bridgeState.conn:Disconnect() end end)
	end

	--// LOOPS
	pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
	RunService:BindToRenderStep("L7NSESP", Enum.RenderPriority.Last.Value + 1, function()
		pcall(updateESP); pcall(updateItems); pcall(updateCrosshair)
	end)

	table.insert(window.connections, UserInputService.InputBegan:Connect(function(input, gp) if gp then return end; if UserInputService:GetFocusedTextBox() then return end; if matchesBind(input) then holding = true end end))
	table.insert(window.connections, UserInputService.InputEnded:Connect(function(input) if matchesBind(input) then holding = false end end))
	table.insert(window.connections, RunService.RenderStepped:Connect(function()
		camera = workspace.CurrentCamera; if not camera then return end
		aimTick += 1
		local vp = camera.ViewportSize; local center = Vector2.new(vp.X / 2, vp.Y / 2)
		local active = false
		if aim.Enabled then if aim.Mode2 == "Sempre" then active = true elseif aim.Mode2 == "Segurar" and holding then active = true elseif aim.Mode2 == "Toggle" then active = aim.Active end end
		if fovCircle then fovCircle.Position = center; fovCircle.Radius = aim.FOV / 2; fovCircle.Visible = aim.Enabled and aim.ShowFOV; fovCircle.Transparency = aim.FOVTransparency end
		if not active then aimState.target = nil; aimState.pos = nil; aimState.bridge = nil; aimState.predictedPos = nil; return end
		if aimTick % 2 ~= 0 and aimState.target then
		else
			local part, targetPart, char = bestTarget(center)
			if part then
				aimState.target = targetPart or part
				aimState.pos = aimState.predictedPos or part.Position
				aimState.silent = aim.Silent
				local camPos = camera.CFrame.Position
				local dir = (aimState.pos - camPos)
				if aim.Lock then aimState.bridge = { part = targetPart or part, hit = aimState.pos, origin = camPos, dir = dir.Unit } else aimState.bridge = nil end
			else
				aimState.target = nil; aimState.pos = nil; aimState.bridge = nil; aimState.predictedPos = nil
			end
		end
		if aimState.target and aimState.pos and not aim.Silent then
			local camPos = camera.CFrame.Position
			local desired = CFrame.lookAt(camPos, aimState.pos)
			local alpha = 1 / math.max(aim.Smoothing, 1)
			camera.CFrame = camera.CFrame:Lerp(desired, alpha)
		end
	end))

	table.insert(window.connections, RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if autoClick.enabled and now - autoClick.lastClick >= 1 / math.max(autoClick.cps, 1) then
			autoClick.lastClick = now
			pcall(doAutoClick)
		end
		if tpState.enabled and UserInputService:IsKeyDown(tpState.key) then
			local char = localPlayer.Character; if not char then return end
			local root = char:FindFirstChild("HumanoidRootPart"); if not root then return end
			local mouse = localPlayer:GetMouse()
			if mouse and mouse.Hit then
				pcall(function() root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)) end)
			end
		end
	end))

	table.insert(window.cleanups, function()
		pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
		if fovCircle then pcall(function() fovCircle:Remove() end) end
		if aimBtn then pcall(function() aimBtn:Destroy() end) end
		for key in pairs(objects) do removeObject(key) end
		if fallState.conn then fallState.conn:Disconnect() end
		if fpsBoost.on then resetFps() end
	end)
	return window
end

--// ===================== START =====================
showIntro(function()
	showPicker(function(gameName)
		local window = buildUI(gameName)
		task.spawn(function() scanTree(workspace, function(d) if d.ClassName == "Humanoid" then registerNPC(d.Parent) end end) end)
		table.insert(window.connections, workspace.DescendantAdded:Connect(function(d) if d.ClassName == "Humanoid" then task.defer(function() registerNPC(d.Parent) end) end end))
		table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d) if d.ClassName == "Humanoid" and d.Parent then unregisterNPC(d.Parent) end end))
		for _, p in ipairs(Players:GetPlayers()) do if p ~= localPlayer then createObject(p) end end
		table.insert(window.connections, Players.PlayerAdded:Connect(function(p) if p ~= localPlayer then createObject(p) end end))
		table.insert(window.connections, Players.PlayerRemoving:Connect(removeObject))
	end)
end)