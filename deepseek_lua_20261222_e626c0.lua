--// L7NS_HUB - final build completa: esp missao rosa, esp bau no delta, aimbot mobile+pc, grama das arvores
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")

local HUB_NAME = "L7NS_HUB"
local CONFIG_DIR = "L7NS_HUB"
local localPlayer = Players.LocalPlayer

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
local function genvTable() return (getgenv and getgenv()) or _G end
local function getPlatform() return genvTable().L7NS_PLATFORM end
local function fsAvailable()
	return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
end
local function readJson(path)
	if not fsAvailable() then return nil end
	local ok, data = pcall(function()
		if isfile(path) then return HttpService:JSONDecode(readfile(path)) end
		return nil
	end)
	if ok and type(data) == "table" then return data end
	return nil
end
local function writeJson(path, data)
	if not fsAvailable() then return false end
	local ok = pcall(function()
		if makefolder and isfolder and not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
		writefile(path, HttpService:JSONEncode(data))
	end)
	return ok
end
local function slug(name) return (string.gsub(string.lower(name), "[^%w]+", "_")) end

local UI = {}
UI.__index = UI

function UI.new(title, profileName)
	local self = setmetatable({}, UI)
	self.connections = {}; self.cleanups = {}; self.toggles = {}; self.controls = {}
	self.snapshot = nil; self.allOn = true; self.tabs = {}; self.activeTab = nil
	self.profileName = profileName
	self.configPath = CONFIG_DIR .. "/" .. slug(profileName or "geral") .. ".json"
	self.saved = readJson(self.configPath) or {}
	self.loading = false; self.suspendSave = false; self.saveQueued = false

	if getgenv then
		local old = getgenv().UIInstance
		if old then pcall(function() old:Destroy() end) end
		getgenv().UIInstance = self
	end

	self.gui = create("ScreenGui", {
		Name = HUB_NAME, DisplayOrder = 100, ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.gui.Parent = getParent()

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local w = math.clamp(vp.X - 40, 360, 520)
	local h = math.clamp(vp.Y - 40, 250, 330)

	self.scale = create("UIScale", { Scale = 1 })
	self.main = create("Frame", {
		Size = UDim2.fromOffset(w, h), Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = self.gui,
	}, {
		corner(12), stroke(theme.stroke, 1, 0),
		gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90), self.scale,
	})

	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = theme.panel,
		BorderSizePixel = 0, Parent = self.main,
	}, { corner(12) })
	create("Frame", { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -12),
		BackgroundColor3 = theme.panel, BorderSizePixel = 0, Parent = topbar })
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = topbar },
		{ gradient(theme.accent, theme.accent2, 0) })

	local accentHex, subHex = theme.accent:ToHex(), theme.subtext:ToHex()
	local richTitle
	if title == HUB_NAME then richTitle = '<b><font color="#' .. accentHex .. '">L7NS</font>_HUB</b>'
	else richTitle = "<b>" .. title .. "</b>" end
	if profileName then richTitle = richTitle .. '   <font size="12" color="#' .. subHex .. '">' .. profileName .. "</font>" end

	create("TextLabel", {
		Size = UDim2.new(1, -210, 1, -2), Position = UDim2.fromOffset(16, 0),
		BackgroundTransparency = 1, RichText = true, Text = richTitle, TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = topbar,
	})

	local close = create("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -36, 0, 7),
		BackgroundColor3 = theme.surface, Text = "X", TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Parent = topbar,
	}, { corner(8) })
	table.insert(self.connections, close.MouseEnter:Connect(function()
		tween(close, 0.12, { BackgroundColor3 = theme.danger, TextColor3 = theme.text })
	end))
	table.insert(self.connections, close.MouseLeave:Connect(function()
		tween(close, 0.12, { BackgroundColor3 = theme.surface, TextColor3 = theme.subtext })
	end))
	table.insert(self.connections, close.MouseButton1Click:Connect(function() self:Destroy() end))

	local minimize = create("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -68, 0, 7),
		BackgroundColor3 = theme.surface, Text = "-", TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false, Parent = topbar,
	}, { corner(8) })
	table.insert(self.connections, minimize.MouseEnter:Connect(function()
		tween(minimize, 0.12, { BackgroundColor3 = theme.surfaceHover, TextColor3 = theme.text })
	end))
	table.insert(self.connections, minimize.MouseLeave:Connect(function()
		tween(minimize, 0.12, { BackgroundColor3 = theme.surface, TextColor3 = theme.subtext })
	end))

	local master = create("TextButton", {
		Size = UDim2.fromOffset(104, 28), Position = UDim2.new(1, -180, 0, 7),
		BackgroundColor3 = theme.surface, Text = "Desativar tudo", TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium, TextSize = 11, AutoButtonColor = false, Parent = topbar,
	}, { corner(8), stroke(theme.accent, 1, 0.2) })
	table.insert(self.connections, master.MouseButton1Click:Connect(function()
		self:SetAll(not self.allOn)
		master.Text = self.allOn and "Desativar tudo" or "Reativar tudo"
		tween(master, 0.15, { BackgroundColor3 = self.allOn and theme.surface or theme.surfaceHover })
	end))

	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then return end
		local code = input.KeyCode
		local isPad = getPlatform() == "controle" and code == Enum.KeyCode.ButtonSelect
		if code == Enum.KeyCode.K or isPad then self:SetVisible(not self.main.Visible) end
	end))

	self.bubble = create("TextButton", {
		Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.45, -23),
		BackgroundColor3 = theme.panel, Text = "L7", TextColor3 = theme.text,
		Font = Enum.Font.GothamBold, TextSize = 15, AutoButtonColor = false,
		Visible = false, ZIndex = 5, Parent = self.gui,
	}, { corner(23), stroke(theme.accent, 2, 0) })

	table.insert(self.connections, minimize.MouseButton1Click:Connect(function() self:SetVisible(false) end))
	table.insert(self.connections, self.bubble.MouseButton1Click:Connect(function() self:SetVisible(true) end))

	self.sidebar = create("ScrollingFrame", {
		Size = UDim2.new(0, 114, 1, -74), Position = UDim2.fromOffset(8, 50),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = self.main,
	}, { create("UIListLayout", { Padding = UDim.new(0, 4) }) })

	create("TextLabel", {
		Size = UDim2.fromOffset(114, 16), Position = UDim2.new(0, 8, 1, -22),
		BackgroundTransparency = 1, Text = "feito por L7NS", TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = self.main,
	})
	create("Frame", {
		Size = UDim2.new(0, 1, 1, -62), Position = UDim2.fromOffset(126, 52),
		BackgroundColor3 = theme.stroke, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = self.main,
	})
	self.content = create("Frame", {
		Size = UDim2.new(1, -144, 1, -58), Position = UDim2.fromOffset(134, 50),
		BackgroundTransparency = 1, Parent = self.main,
	})

	self:_makeDraggable(topbar)
	self:SetVisible(true)
	return self
end

function UI:_makeDraggable(handle)
	local dragging, dragStart, startPos = false, nil, nil
	table.insert(self.connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; dragStart = input.Position; startPos = self.main.Position
		end
	end))
	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			self.main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
end

function UI:_register(key, setter, nosave) self.controls[key] = { set = setter, nosave = nosave == true } end
function UI:_changed(key, value)
	if self.loading or self.suspendSave then return end
	local ctl = self.controls[key]
	if ctl and ctl.nosave then return end
	self.saved[key] = value; self:_queueSave()
end
function UI:_queueSave()
	if self.saveQueued then return end
	self.saveQueued = true
	task.delay(0.6, function() self.saveQueued = false; writeJson(self.configPath, self.saved) end)
end
function UI:ApplySaved()
	self.loading = true
	for key, ctl in pairs(self.controls) do
		local value = self.saved[key]
		if value ~= nil and not ctl.nosave then pcall(ctl.set, value) end
	end
	self.loading = false
end
function UI:ClearSaved()
	self.saved = {}
	if typeof(delfile) == "function" and typeof(isfile) == "function" then
		pcall(function() if isfile(self.configPath) then delfile(self.configPath) end end)
	end
end

function UI:Tab(name)
	local window = self
	local tab = {}
	tab.name = name
	table.insert(self.tabs, tab)

	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = theme.surface, BackgroundTransparency = 1,
		Text = "   " .. name, TextColor3 = theme.subtext, Font = Enum.Font.GothamMedium, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, Parent = self.sidebar,
	}, { corner(8) })
	local indicator = create("Frame", {
		Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 4, 0.5, -8),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false, Parent = button,
	}, { corner(2), gradient(theme.accent, theme.accent2, 90) })
	local page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = theme.accent,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = self.content,
	}, { create("UIListLayout", { Padding = UDim.new(0, 6) }) })

	local function setActive(active)
		indicator.Visible = active
		if active then tween(button, 0.15, { BackgroundTransparency = 0, TextColor3 = theme.text })
		else tween(button, 0.15, { BackgroundTransparency = 1, TextColor3 = theme.subtext }) end
	end
	local function select()
		if window.activeTab and window.activeTab ~= tab then
			window.activeTab.page.Visible = false; window.activeTab.setActive(false)
		end
		window.activeTab = tab; page.Visible = true; setActive(true)
	end
	tab.button, tab.page, tab.setActive = button, page, setActive
	table.insert(self.connections, button.MouseButton1Click:Connect(select))
	table.insert(self.connections, button.MouseEnter:Connect(function()
		if window.activeTab ~= tab then tween(button, 0.12, { BackgroundTransparency = 0.5, TextColor3 = theme.text }) end
	end))
	table.insert(self.connections, button.MouseLeave:Connect(function()
		if window.activeTab ~= tab then tween(button, 0.12, { BackgroundTransparency = 1, TextColor3 = theme.subtext }) end
	end))
	if not self.activeTab then select() end

	local function row(height)
		return create("Frame", {
			Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = theme.surface, BorderSizePixel = 0, Parent = page,
		}, { corner(8), stroke(theme.stroke, 1, 0.45) })
	end

	function tab:Button(text, callback)
		local b = create("TextButton", {
			Size = UDim2.new(1, -8, 0, 34), BackgroundColor3 = theme.surface, Text = text,
			TextColor3 = theme.text, Font = Enum.Font.GothamMedium, TextSize = 13,
			AutoButtonColor = false, Parent = page,
		}, { corner(8) })
		local edge = stroke(theme.stroke, 1, 0.45); edge.Parent = b
		table.insert(window.connections, b.MouseEnter:Connect(function()
			tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover })
			tween(edge, 0.12, { Color = theme.accent, Transparency = 0 })
		end))
		table.insert(window.connections, b.MouseLeave:Connect(function()
			tween(b, 0.12, { BackgroundColor3 = theme.surface })
			tween(edge, 0.12, { Color = theme.stroke, Transparency = 0.45 })
		end))
		table.insert(window.connections, b.MouseButton1Click:Connect(function() pcall(callback) end))
		return b
	end

	function tab:Toggle(text, default, callback, nosave)
		local state = default
		local key = name .. "/" .. text
		local r = row(34)
		create("TextLabel", {
			Size = UDim2.new(1, -68, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
			Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r,
		})
		local track = create("TextButton", {
			Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10),
			BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover,
			Text = "", AutoButtonColor = false, Parent = r,
		}, { corner(10) })
		local trackGradient = gradient(theme.accent, theme.accent2, 0)
		trackGradient.Enabled = state; trackGradient.Parent = track
		local knob = create("Frame", {
			Size = UDim2.fromOffset(16, 16), Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2),
			BackgroundColor3 = theme.text, BorderSizePixel = 0, Parent = track,
		}, { corner(8) })
		local function visuals()
			trackGradient.Enabled = state
			tween(track, 0.15, { BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover })
			tween(knob, 0.15, { Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2) })
		end
		local function apply(value) state = value; visuals(); pcall(callback, state); window:_changed(key, state) end
		table.insert(window.connections, track.MouseButton1Click:Connect(function() apply(not state) end))
		local handle = { Set = function(_, value) if value ~= state then apply(value) end end, Get = function() return state end }
		table.insert(window.toggles, handle)
		window:_register(key, function(v) handle:Set(v == true) end, nosave)
		return handle
	end

	function tab:Slider(text, min, max, default, callback)
		local key = name .. "/" .. text
		local value = math.clamp(default, min, max)
		local r = row(52)
		create("TextLabel", {
			Size = UDim2.new(1, -90, 0, 22), Position = UDim2.fromOffset(12, 5), BackgroundTransparency = 1,
			Text = text, TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r,
		})
		local valueLabel = create("TextLabel", {
			Size = UDim2.fromOffset(70, 22), Position = UDim2.new(1, -82, 0, 5), BackgroundTransparency = 1,
			Text = tostring(value), TextColor3 = theme.accent, Font = Enum.Font.GothamBold, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Right, Parent = r,
		})
		local bar = create("TextButton", {
			Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -17),
			BackgroundColor3 = theme.surfaceHover, Text = "", AutoButtonColor = false, Parent = r,
		}, { corner(3) })
		local fill = create("Frame", {
			Size = UDim2.fromScale((value - min) / (max - min), 1), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Parent = bar,
		}, { corner(3), gradient(theme.accent, theme.accent2, 0) })
		local knob = create("Frame", {
			Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((value - min) / (max - min), 0.5),
			BackgroundColor3 = theme.text, BorderSizePixel = 0, ZIndex = 2, Parent = bar,
		}, { corner(6) })
		local function setValue(v, fire)
			value = math.clamp(math.floor(v + 0.5), min, max)
			local alpha = (value - min) / (max - min)
			fill.Size = UDim2.fromScale(alpha, 1); knob.Position = UDim2.fromScale(alpha, 0.5)
			valueLabel.Text = tostring(value)
			if fire then pcall(callback, value); window:_changed(key, value) end
		end
		local dragging = false
		local function update(x)
			local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			setValue(min + (max - min) * alpha, true)
		end
		table.insert(window.connections, bar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then dragging = true; update(input.Position.X) end
		end))
		table.insert(window.connections, UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then update(input.Position.X) end
		end))
		table.insert(window.connections, UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end))
		local handle = { Set = function(_, v) setValue(v, true) end, Get = function() return value end }
		window:_register(key, function(v) if type(v) == "number" then handle:Set(v) end end)
		return handle
	end

	function tab:Label(text)
		return create("TextLabel", {
			Size = UDim2.new(1, -8, 0, 24), BackgroundTransparency = 1, Text = text,
			TextColor3 = theme.subtext, Font = Enum.Font.Gotham, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = page,
		})
	end

	function tab:ColorPicker(text, default, callback)
		local key = name .. "/" .. text .. "_color"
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
				current = c; preview.BackgroundColor3 = c; pcall(callback, c); window:_changed(key, c:ToHex())
			end))
		end

		local rIn = create("TextBox", {
			Size = UDim2.fromOffset(28, 20), Position = UDim2.fromOffset(12, 58),
			BackgroundColor3 = theme.surfaceHover, Text = tostring(math.floor(current.R * 255)),
			TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 11,
			ClearTextOnFocus = false, Parent = r,
		}, { corner(4) })
		local gIn = create("TextBox", {
			Size = UDim2.fromOffset(28, 20), Position = UDim2.fromOffset(44, 58),
			BackgroundColor3 = theme.surfaceHover, Text = tostring(math.floor(current.G * 255)),
			TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 11,
			ClearTextOnFocus = false, Parent = r,
		}, { corner(4) })
		local bIn = create("TextBox", {
			Size = UDim2.fromOffset(28, 20), Position = UDim2.fromOffset(76, 58),
			BackgroundColor3 = theme.surfaceHover, Text = tostring(math.floor(current.B * 255)),
			TextColor3 = theme.text, Font = Enum.Font.Gotham, TextSize = 11,
			ClearTextOnFocus = false, Parent = r,
		}, { corner(4) })
		create("TextLabel", {
			Size = UDim2.fromOffset(80, 20), Position = UDim2.fromOffset(110, 58),
			BackgroundTransparency = 1, Text = "R / G / B", TextColor3 = theme.subtext,
			Font = Enum.Font.Gotham, TextSize = 10, Parent = r,
		})
		local applyBtn = create("TextButton", {
			Size = UDim2.fromOffset(50, 20), Position = UDim2.new(1, -62, 0, 58),
			BackgroundColor3 = theme.accent, Text = "ok", TextColor3 = theme.text,
			Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, Parent = r,
		}, { corner(5) })
		table.insert(window.connections, applyBtn.MouseButton1Click:Connect(function()
			local rv = tonumber(rIn.Text) or 255
			local gv = tonumber(gIn.Text) or 255
			local bv = tonumber(bIn.Text) or 255
			current = Color3.fromRGB(math.clamp(rv, 0, 255), math.clamp(gv, 0, 255), math.clamp(bv, 0, 255))
			preview.BackgroundColor3 = current
			pcall(callback, current); window:_changed(key, current:ToHex())
		end))

		local handle = {
			Set = function(_, v)
				if typeof(v) == "Color3" then
					current = v; preview.BackgroundColor3 = v; pcall(callback, v)
				elseif type(v) == "string" then
					local ok, c = pcall(Color3.fromHex, v)
					if ok and c then current = c; preview.BackgroundColor3 = c; pcall(callback, c) end
				end
			end,
			Get = function() return current end,
		}
		window:_register(key, function(v) handle:Set(v) end)
		return handle
	end

	return tab
end

function UI:SetVisible(visible)
	self.main.Visible = visible
	if self.bubble then self.bubble.Visible = not visible end
	if visible and self.scale then
		self.scale.Scale = 0.94
		tween(self.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end
function UI:SetAll(on)
	if self.allOn == on then return end
	self.allOn = on; self.suspendSave = true
	if on then
		for _, t in ipairs(self.snapshot or {}) do t:Set(true) end
		self.snapshot = nil
	else
		self.snapshot = {}
		for _, t in ipairs(self.toggles) do
			if t:Get() then table.insert(self.snapshot, t); t:Set(false) end
		end
	end
	self.suspendSave = false
end
function UI:Destroy()
	if self.destroyed then return end
	self.destroyed = true
	for _, fn in ipairs(self.cleanups or {}) do pcall(fn) end
	self.cleanups = {}
	for _, conn in ipairs(self.connections) do pcall(function() conn:Disconnect() end) end
	self.connections = {}
	writeJson(self.configPath, self.saved)
	if self.gui then self.gui:Destroy(); self.gui = nil end
end

function UI.Intro(onDone)
	local genv = genvTable()
	if genv.UIIntroGui then pcall(function() genv.UIIntroGui:Destroy() end) end
	local gui = create("ScreenGui", { Name = "L7NS_Intro", ResetOnSpawn = false, DisplayOrder = 300, IgnoreGuiInset = true })
	gui.Parent = getParent(); genv.UIIntroGui = gui
	local skipped = false
	local bg = create("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Parent = gui,
	})
	bg.MouseButton1Click:Connect(function() skipped = true end)
	for i = 1, 7 do
		create("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, i / 8),
			BackgroundColor3 = theme.accent, BackgroundTransparency = 0.93, BorderSizePixel = 0, Parent = bg })
	end
	local group = create("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Parent = bg })
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(0, 0, 0.5, -66), BackgroundTransparency = 1,
		RichText = true, Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 46, Parent = group,
	})
	local line = create("Frame", {
		Size = UDim2.fromOffset(0, 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = group,
	}, { gradient(theme.accent, theme.accent2, 0) })
	local by = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.5, 14), BackgroundTransparency = 1,
		Text = "", TextColor3 = theme.subtext, Font = Enum.Font.GothamMedium, TextSize = 15, Parent = group,
	})
	local function nap(s)
		local untilTime = os.clock() + s
		while os.clock() < untilTime and not skipped do task.wait(0.03) end
	end
	task.spawn(function()
		tween(bg, 0.5, { BackgroundTransparency = 0 }); nap(0.4)
		tween(group, 0.6, { GroupTransparency = 0 }); nap(0.5)
		tween(line, 0.7, { Size = UDim2.fromOffset(240, 2) }, Enum.EasingStyle.Quint); nap(0.5)
		local text = "FEITO POR L7NS"
		for i = 1, #text do
			if skipped then break end
			by.Text = string.sub(text, 1, i); task.wait(0.06)
		end
		by.Text = text; nap(1.2)
		tween(group, 0.4, { GroupTransparency = 1 }); tween(bg, 0.5, { BackgroundTransparency = 1 })
		task.wait(0.5); gui:Destroy(); genv.UIIntroGui = nil; onDone()
	end)
end

function UI.Platform(onPick)
	local genv = genvTable()
	if genv.UIPlatformGui then pcall(function() genv.UIPlatformGui:Destroy() end) end
	local settingsPath = CONFIG_DIR .. "/settings.json"
	local settings = readJson(settingsPath) or {}
	local gui = create("ScreenGui", { Name = "L7NS_Platform", ResetOnSpawn = false, DisplayOrder = 300, IgnoreGuiInset = true })
	gui.Parent = getParent(); genv.UIPlatformGui = gui
	create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gui })
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local cardW = math.clamp(vp.X - 24, 320, 470); local cardH = 250
	local card = create("CanvasGroup", {
		Size = UDim2.fromOffset(cardW, cardH), Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2 + 12),
		BackgroundColor3 = theme.bg, BorderSizePixel = 0, GroupTransparency = 1, Parent = gui,
	}, { corner(14), stroke(theme.stroke, 1, 0), gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90) })
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = card }, { gradient(theme.accent, theme.accent2, 0) })
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 18), BackgroundTransparency = 1,
		RichText = true, Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 28), Position = UDim2.fromOffset(20, 44), BackgroundTransparency = 1,
		Text = "Qual plataforma voce esta usando?", TextColor3 = theme.text,
		Font = Enum.Font.GothamBold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(20, 74), BackgroundTransparency = 1,
		Text = "Isso ajusta os controles do menu", TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	local options = {
		{ id = "mobile", name = "Mobile", desc = "Toque na tela" },
		{ id = "emulador", name = "Emulador", desc = "Mouse e teclado" },
		{ id = "controle", name = "Controle", desc = "Minimizar: Select/View" },
	}
	local gap = 10; local btnW = (cardW - 40 - gap * 2) / 3; local picked = false
	for i, opt in ipairs(options) do
		local isLast = settings.platform == opt.id
		local edge = stroke(isLast and theme.accent or theme.stroke, isLast and 2 or 1, isLast and 0 or 0.3)
		local b = create("TextButton", {
			Size = UDim2.fromOffset(btnW, 120), Position = UDim2.fromOffset(20 + (i - 1) * (btnW + gap), 108),
			BackgroundColor3 = theme.surface, Text = "", AutoButtonColor = false, Parent = card,
		}, { corner(10), edge })
		create("Frame", { Size = UDim2.new(1, -24, 0, 3), Position = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = b },
			{ corner(2), gradient(theme.accent, theme.accent2, 0) })
		create("TextLabel", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 34),
			BackgroundTransparency = 1, Text = opt.name, TextColor3 = theme.text,
			Font = Enum.Font.GothamBold, TextSize = 16, Parent = b })
		create("TextLabel", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 62),
			BackgroundTransparency = 1, Text = opt.desc, TextColor3 = theme.subtext,
			Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top, Parent = b })
		if isLast then
			create("TextLabel", { Size = UDim2.new(1, -12, 0, 14), Position = UDim2.new(0, 6, 1, -20),
				BackgroundTransparency = 1, Text = "ultimo usado", TextColor3 = theme.accent,
				Font = Enum.Font.GothamMedium, TextSize = 10, Parent = b })
		end
		b.MouseEnter:Connect(function()
			if picked then return end
			tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover })
			tween(edge, 0.12, { Color = theme.accent, Transparency = 0 })
		end)
		b.MouseLeave:Connect(function()
			if picked then return end
			tween(b, 0.12, { BackgroundColor3 = theme.surface })
			if not isLast then tween(edge, 0.12, { Color = theme.stroke, Transparency = 0.3 }) end
		end)
		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true; genv.L7NS_PLATFORM = opt.id; settings.platform = opt.id
			writeJson(settingsPath, settings)
			tween(card, 0.3, { GroupTransparency = 1 }); task.wait(0.35)
			gui:Destroy(); genv.UIPlatformGui = nil; onPick(opt.id)
		end)
	end
	tween(card, 0.4, { GroupTransparency = 0 })
	tween(card, 0.4, { Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2) }, Enum.EasingStyle.Quint)
end

function UI.Loader(onPick)
	local genv = genvTable()
	if genv.UILoaderGui then pcall(function() genv.UILoaderGui:Destroy() end) end
	local gui = create("ScreenGui", { Name = "L7NS_Loader", ResetOnSpawn = false, DisplayOrder = 100, IgnoreGuiInset = true })
	gui.Parent = getParent(); genv.UILoaderGui = gui
	create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = gui })
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local cardW = math.clamp(vp.X - 24, 300, 360); local cardH = math.clamp(vp.Y - 16, 300, 430)
	local card = create("CanvasGroup", {
		Size = UDim2.fromOffset(cardW, cardH), Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2 + 10),
		BackgroundColor3 = theme.bg, BorderSizePixel = 0, GroupTransparency = 1, Parent = gui,
	}, { corner(14), stroke(theme.stroke, 1, 0), gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90) })
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = card }, { gradient(theme.accent, theme.accent2, 0) })
	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(20, 14), BackgroundTransparency = 1,
		RichText = true, Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text, Font = Enum.Font.GothamBold, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	local title = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 34), BackgroundTransparency = 1,
		Text = "Selecione o jogo", TextColor3 = theme.text, Font = Enum.Font.GothamBold,
		TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	local sub = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(20, 62), BackgroundTransparency = 1,
		Text = "Detectando jogo...", TextColor3 = theme.subtext, Font = Enum.Font.Gotham,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	local bar = create("Frame", {
		Size = UDim2.new(1, -40, 0, 8), Position = UDim2.new(0, 20, 1, -40),
		BackgroundColor3 = theme.surface, BorderSizePixel = 0, Visible = false, Parent = card,
	}, { corner(4) })
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = bar,
	}, { corner(4), gradient(theme.accent, theme.accent2, 0) })
	local picked = false; local buttons, strokes = {}, {}
	local names = { "Dropzone", "Projeto Delta", "Murder Mystery 2", "Bed Wars", "Universal" }
	local btnH = math.clamp((cardH - 100) / 5 - 8, 30, 46)
	for i, name in ipairs(names) do
		local edge = stroke(theme.stroke, 1, 0.3)
		local b = create("TextButton", {
			Size = UDim2.new(1, -40, 0, btnH), Position = UDim2.fromOffset(20, 90 + (i - 1) * (btnH + 8)),
			BackgroundColor3 = theme.surface, Text = name, TextColor3 = theme.text,
			Font = Enum.Font.GothamMedium, TextSize = 15, AutoButtonColor = false, Parent = card,
		}, { corner(10), edge })
		buttons[name] = b; strokes[name] = edge
		b.MouseEnter:Connect(function() if not picked then tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover }) end end)
		b.MouseLeave:Connect(function() if not picked then tween(b, 0.12, { BackgroundColor3 = theme.surface }) end end)
		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true
			for _, other in pairs(buttons) do other.Visible = false end
			sub.Visible = false; title.Text = "Carregando " .. name .. "..."
			bar.Visible = true; tween(fill, 0.9, { Size = UDim2.fromScale(1, 1) })
			task.wait(0.95); gui:Destroy(); genv.UILoaderGui = nil; onPick(name)
		end)
	end
	tween(card, 0.4, { GroupTransparency = 0 })
	tween(card, 0.4, { Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2) }, Enum.EasingStyle.Quint)
	task.spawn(function()
		local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
		if not gui.Parent then return end
		local gameName = ok and info and info.Name or nil
		local suggestion = "Universal"
		if gameName then
			local lower = string.lower(gameName)
			if string.find(lower, "bed", 1, true) and string.find(lower, "war", 1, true) then suggestion = "Bed Wars"
			elseif string.find(lower, "delta", 1, true) then suggestion = "Projeto Delta"
			elseif string.find(lower, "murder", 1, true) or string.find(lower, "mm2", 1, true) then suggestion = "Murder Mystery 2"
			elseif string.find(lower, "drop", 1, true) then suggestion = "Dropzone" end
		end
		sub.Text = gameName and ("Jogo atual: " .. gameName) or "Nao foi possivel detectar o jogo"
		strokes[suggestion].Color = theme.accent; strokes[suggestion].Thickness = 2
		strokes[suggestion].Transparency = 0; buttons[suggestion].Text = suggestion .. "  (sugerido)"
	end)
end

--// ===================== ESP core =====================
local camera = workspace.CurrentCamera
local hasDrawing = typeof(Drawing) == "table" and Drawing.new ~= nil

local esp = {
	OffsetX = 0, OffsetY = 0, MaxNPCs = 40, Username = false,
	Enabled = false, ShowPlayers = true, ShowRobots = true,
	ShowBosses = true, ShowFriendly = false, QuestOn = false,
	Box = true, Name = true, Distance = true, Health = true,
	ShowHealthText = true, ShowItem = true, Skeleton = false,
	TeamCheck = false, MaxDistance = 1000, ChestOn = false,
	Color = Color3.fromRGB(255, 255, 255),
	RobotColor = Color3.fromRGB(255, 140, 0),
	BossColor = Color3.fromRGB(255, 50, 50),
	FriendlyColor = Color3.fromRGB(80, 220, 200),
	QuestColor = Color3.fromRGB(255, 90, 200),
	ItemColor = Color3.fromRGB(255, 220, 70),
	ChestColor = Color3.fromRGB(255, 255, 255),
	Roles = { innocent = true, killer = true, sheriff = true },
	RoleColors = {
		innocent = Color3.fromRGB(60, 220, 90),
		killer = Color3.fromRGB(255, 50, 50),
		sheriff = Color3.fromRGB(60, 130, 255),
	},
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

local profile = {
	classify = false, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
	bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
	roleOf = false, noNPC = false, gunESP = false, loot = false,
	aimSoft = false, teamDefault = false,
}
local questTargets = {}
local npcKindCache = setmetatable({}, { __mode = "k" })

local function npcKind(model)
	if not profile.classify then return "bandit" end
	local cached = npcKindCache[model]; local now = os.clock()
	if cached and now - cached.t < 5 then return cached.kind end
	local kind = "bandit"
	if model:FindFirstChildWhichIsA("ProximityPrompt", true) then kind = "friendly"
	else
		local hum = model:FindFirstChildOfClass("Humanoid")
		local lname = string.lower(model.Name)
		local boss = hum ~= nil and hum.MaxHealth >= profile.bossMinHealth
		if not boss then
			for _, kw in ipairs(profile.bossKeywords) do
				if string.find(lname, kw, 1, true) then boss = true; break end
			end
		end
		if boss then kind = "boss" end
	end
	npcKindCache[model] = { kind = kind, t = now }
	return kind
end
local function npcLabelName(model, hum)
	local n = (hum and hum.DisplayName ~= "" and hum.DisplayName) or model.Name
	return (string.gsub(n, "_", " "))
end

local npcs = {}
local npcCallbacks = { added = nil, removed = nil }
local function isNPCModel(model)
	return model:IsA("Model") and model ~= localPlayer.Character and Players:GetPlayerFromCharacter(model) == nil
end
local function registerNPC(model)
	if not model or npcs[model] or not isNPCModel(model) then return end
	npcs[model] = true
	if npcCallbacks.added then npcCallbacks.added(model) end
end
local function unregisterNPC(model)
	if not npcs[model] then return end
	npcs[model] = nil
	if npcCallbacks.removed then npcCallbacks.removed(model) end
end

local function scanTree(root, fn)
	local stack = { root }; local n = 0
	while #stack > 0 do
		local inst = table.remove(stack)
		for _, child in ipairs(inst:GetChildren()) do fn(child); stack[#stack + 1] = child end
		n += 1
		if n % 300 == 0 then task.wait() end
	end
end

local function startNPCTracking(window)
	task.spawn(function()
		scanTree(workspace, function(d) if d.ClassName == "Humanoid" then registerNPC(d.Parent) end end)
	end)
	table.insert(window.connections, workspace.DescendantAdded:Connect(function(d)
		if d.ClassName == "Humanoid" then task.defer(function() registerNPC(d.Parent) end) end
	end))
	table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
		if d.ClassName == "Humanoid" and d.Parent then unregisterNPC(d.Parent) end
	end))
	table.insert(window.cleanups, function() npcs = {}; npcCallbacks.added = nil; npcCallbacks.removed = nil end)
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

local objects = {}
local DRAW_FIELDS = { "box", "name", "healthBg", "health", "headCircle", "healthText", "itemText" }
local function newDrawing(class, props)
	local ok, d = pcall(Drawing.new, class)
	if not ok or not d then return nil end
	for k, v in pairs(props) do d[k] = v end
	return d
end
local function createObject(key)
	if objects[key] then return end
	objects[key] = { isNPC = key:IsA("Model"), bones = {}, lastShown = 0, shown = false }
end
local function ensureDrawings(obj)
	if obj.box then return true end
	obj.box = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false })
	obj.name = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
	obj.healthBg = newDrawing("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Visible = false })
	obj.health = newDrawing("Line", { Thickness = 1, Visible = false })
	obj.headCircle = newDrawing("Circle", { Thickness = 2, NumSides = 20, Filled = false, Visible = false })
	obj.healthText = newDrawing("Text", { Size = 12, Center = true, Outline = true, Visible = false })
	obj.itemText = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
	return obj.box ~= nil
end
local function hideObject(obj)
	for _, f in ipairs(DRAW_FIELDS) do if obj[f] then obj[f].Visible = false end end
	for _, line in ipairs(obj.bones) do line.Visible = false end
end
local function releaseDrawings(obj)
	for _, f in ipairs(DRAW_FIELDS) do
		if obj[f] then pcall(function() obj[f]:Remove() end); obj[f] = nil end
	end
	for _, line in ipairs(obj.bones) do pcall(function() line:Remove() end) end
	obj.bones = {}; obj.shown = false
end
local function removeObject(key)
	local obj = objects[key]
	if not obj then return end
	releaseDrawings(obj); objects[key] = nil
end

local ROLE_TAGS = { innocent = "[INOCENTE]", killer = "[KILLER]", sheriff = "[XERIFE]" }

local function guiInset()
	local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
	if ok and inset then return inset end
	return Vector2.zero
end
local function toScreen(pos)
	local v, on = camera:WorldToViewportPoint(pos)
	if not on then return Vector2.new(v.X, v.Y), on, v.Z end
	local ins = guiInset()
	return Vector2.new(v.X - ins.X + esp.OffsetX, v.Y - ins.Y + esp.OffsetY), on, v.Z
end

local function getBoneList(obj, char, hum)
	local now = os.clock()
	if obj.boneChar == char and obj.boneList and now - obj.boneTime < 1 then return obj.boneList end
	local list = {}
	local set = (hum.RigType == Enum.HumanoidRigType.R15) and R15_BONES or R6_BONES
	for _, pair in ipairs(set) do
		local a = char:FindFirstChild(pair[1]); local b = char:FindFirstChild(pair[2])
		if a and b and a:IsA("BasePart") and b:IsA("BasePart") then list[#list + 1] = { a, b } end
	end
	if #list < 2 then
		for _, d in ipairs(char:GetDescendants()) do
			if d.ClassName == "Motor6D" then
				local p0, p1 = d.Part0, d.Part1
				if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart")
					and p0.Name ~= "HumanoidRootPart"
					and not p0:FindFirstAncestorOfClass("Accessory")
					and not p1:FindFirstAncestorOfClass("Accessory")
					and not p0:FindFirstAncestorOfClass("Tool")
					and not p1:FindFirstAncestorOfClass("Tool") then
					list[#list + 1] = { p0, p1 }
					if #list >= 24 then break end
				end
			end
		end
	end
	obj.boneChar, obj.boneList, obj.boneTime = char, list, now
	return list
end

local allowedNPC = {}
local allowedAt = 0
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

local function drawEntity(key, obj, camPos)
	local isNPC = obj.isNPC
	local char, kind, quest, role = nil, "player", nil, nil
	if isNPC then
		if not isNPCModel(key) or not key:IsDescendantOf(workspace) then
			unregisterNPC(key); removeObject(key); return false
		end
		kind = npcKind(key)
		quest = esp.QuestOn and questTargets[key] or nil
		if not quest then
			if not esp.Enabled then return false end
			if not allowedNPC[key] then return false end
			if kind == "boss" then if not esp.ShowBosses then return false end
			elseif kind == "friendly" then if not esp.ShowFriendly then return false end
			elseif not esp.ShowRobots then return false end end
		end
		char = key
	else
		if not esp.Enabled or not esp.ShowPlayers then return false end
		if esp.TeamCheck and sameTeam(key) then return false end
		char = key.Character
		if profile.roleOf then
			role = profile.roleOf(key)
			if not esp.Roles[role] then return false end
		end
	end
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local head = char:FindFirstChild("Head") or root
	if not (hum and root and head) or hum.Health <= 0 then return false end
	local dist = (camPos - root.Position).Magnitude
	if dist > esp.MaxDistance then return false end
	local rootPos, onScreen = toScreen(root.Position)
	if not onScreen then return false end
	if not ensureDrawings(obj) then return false end

	local color = esp.Color; local tag = nil
	if isNPC then
		if quest then color = esp.QuestColor; tag = "[MISSAO] " .. npcLabelName(key, hum)
		elseif kind == "boss" then color = esp.BossColor; tag = "[BOSS] " .. npcLabelName(key, hum)
		elseif kind == "friendly" then color = esp.FriendlyColor; tag = "[NPC] " .. npcLabelName(key, hum)
		else color = esp.RobotColor; tag = profile.npcTag end
	end
	if role then color = esp.RoleColors[role] or esp.Color end

	local top = toScreen(head.Position + Vector3.new(0, 0.7, 0))
	local bottom = toScreen(root.Position - Vector3.new(0, 3, 0))
	local height = math.abs(bottom.Y - top.Y)
	local width = height / 1.8
	local x = rootPos.X - width / 2
	local y = top.Y

	obj.box.Size = Vector2.new(width, height)
	obj.box.Position = Vector2.new(x, y)
	obj.box.Color = color
	obj.box.Visible = esp.Box

	local label = ""
	if esp.Name or quest then
		if isNPC then label = tag
		else
			local shown = key.DisplayName
			if esp.Username and key.Name ~= key.DisplayName then shown = shown .. " (@" .. key.Name .. ")" end
			label = role and (ROLE_TAGS[role] .. " " .. shown) or shown
		end
	end
	if esp.Distance then label = label .. " [" .. math.floor(dist) .. "m]" end
	obj.name.Text = label
	obj.name.Position = Vector2.new(rootPos.X, y - 16)
	obj.name.Color = color
	obj.name.Visible = label ~= ""

	if esp.ShowHealthText then
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		obj.healthText.Text = string.format("%d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth))
		obj.healthText.Position = Vector2.new(x + width + 26, y + height / 2)
		obj.healthText.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), ratio)
		obj.healthText.Visible = true
	else obj.healthText.Visible = false end

	if esp.ShowItem and not isNPC then
		local held = char:FindFirstChildOfClass("Tool")
		if not held then
			local bp = key:FindFirstChildOfClass("Backpack")
			held = bp and bp:FindFirstChildOfClass("Tool") or nil
		end
		if held then
			obj.itemText.Text = "[ITEM] " .. held.Name
			obj.itemText.Position = Vector2.new(rootPos.X, y + height + 16)
			obj.itemText.Color = esp.ItemColor
			obj.itemText.Visible = true
		else obj.itemText.Visible = false end
	else obj.itemText.Visible = false end

	if esp.Health then
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		obj.healthBg.From = Vector2.new(x - 5, y + height + 1)
		obj.healthBg.To = Vector2.new(x - 5, y - 1)
		obj.healthBg.Visible = true
		obj.health.From = Vector2.new(x - 5, y + height)
		obj.health.To = Vector2.new(x - 5, y + height - height * ratio)
		obj.health.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), ratio)
		obj.health.Visible = true
	else obj.healthBg.Visible = false; obj.health.Visible = false end

	local bones = obj.bones
	if esp.Skeleton then
		local list = getBoneList(obj, char, hum)
		for i = 1, #list do
			local line = bones[i]
			if not line then
				line = newDrawing("Line", { Thickness = 2, Visible = false })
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
			local up = toScreen(head.Position + camera.CFrame.UpVector * (head.Size.Y * 1.25))
			obj.headCircle.Position = hp
			obj.headCircle.Radius = math.max((hp - up).Magnitude, 6)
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

local espWasOn = false
local function updateESP()
	camera = workspace.CurrentCamera
	if not camera then return end
	if not esp.Enabled and not esp.QuestOn then
		if espWasOn then
			for _, obj in pairs(objects) do hideObject(obj); obj.shown = false end
			espWasOn = false
		end
		return
	end
	espWasOn = true
	local now = os.clock()
	local camPos = camera.CFrame.Position
	if now - allowedAt > 0.3 then refreshAllowed(camPos) end
	for key, obj in pairs(objects) do
		if drawEntity(key, obj, camPos) then obj.shown = true; obj.lastShown = now
		elseif obj.shown then hideObject(obj); obj.shown = false
		elseif obj.box and now - obj.lastShown > 4 then releaseDrawings(obj) end
	end
end

local function startESP(window)
	for _, player in ipairs(Players:GetPlayers()) do if player ~= localPlayer then createObject(player) end end
	for model in pairs(npcs) do createObject(model) end
	npcCallbacks.added = createObject
	npcCallbacks.removed = removeObject
	table.insert(window.connections, Players.PlayerAdded:Connect(function(player)
		if player ~= localPlayer then createObject(player) end
	end))
	table.insert(window.connections, Players.PlayerRemoving:Connect(removeObject))
	pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
	RunService:BindToRenderStep("L7NSESP", Enum.RenderPriority.Last.Value + 1, function() pcall(updateESP) end)
	table.insert(window.cleanups, function()
		pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
		for key in pairs(objects) do removeObject(key) end
	end)
end

--// ===================== ESP BAU (registry global) =====================
local chest = { on = false, color = Color3.fromRGB(255, 255, 255), selected = {}, maxDist = 600, registry = {} }
local CHEST_WORDS = {
	"chest", "bau", "crate", "caixa", "cashregister", "caixa registradora", "register",
	"airdrop", "air drop", "supply", "drop", "locker", "cofre", "safe", "box",
	"loot", "container", "bag", "sack", "pouch",
}
local function hasChestWord(name)
	local lower = string.lower(name)
	for _, w in ipairs(CHEST_WORDS) do
		if string.find(lower, w, 1, true) then return true end
	end
	return false
end
local function chestNameOf(inst)
	if inst:IsA("ProximityPrompt") then
		local m = inst:FindFirstAncestorOfClass("Model")
		return inst.ObjectText ~= "" and inst.ObjectText or (m and m.Name) or "Bau"
	end
	return inst.Name
end
local function startChestTracking(window)
	local function reg(d)
		if d:IsA("ProximityPrompt") or d:IsA("Model") or d:IsA("BasePart") then
			local n = chestNameOf(d)
			if hasChestWord(n) then chest.registry[d] = true end
		end
	end
	task.spawn(function() scanTree(workspace, reg) end)
	table.insert(window.connections, workspace.DescendantAdded:Connect(reg))
	table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d) chest.registry[d] = nil end))
end

--// ===================== SUPER OTIMIZACAO =====================
local function applySuperOpt(window, tab)
	local state = {
		on = false, token = 0, saved = {},
		shadowParts = setmetatable({}, { __mode = "k" }),
		conn = nil, loopConn = nil, fogConn = nil,
		fogOrig = nil, atmoOrig = {}, qualityOrig = nil,
	}
	local function setProp(inst, prop, value)
		local ok, old = pcall(function() return inst[prop] end)
		if ok and old ~= value then
			table.insert(state.saved, { inst, prop, old })
			pcall(function() inst[prop] = value end)
		end
	end
	local function optInst(inst)
		local c = inst.ClassName
		if c == "ParticleEmitter" or c == "Trail" or c == "Beam" or c == "Smoke"
			or c == "Fire" or c == "Sparkles" then setProp(inst, "Enabled", false)
		elseif inst:IsA("PostEffect") then setProp(inst, "Enabled", false)
		elseif c == "BloomEffect" or c == "SunRaysEffect" or c == "DepthOfFieldEffect"
			or c == "BlurEffect" or c == "ColorCorrectionEffect" then setProp(inst, "Enabled", false)
		end
	end
	local function applyFogKill()
		if not state.fogOrig then
			state.fogOrig = { FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor }
		end
		Lighting.FogStart = 9e8; Lighting.FogEnd = 9e9
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("Atmosphere") then
				if not state.atmoOrig[obj] then
					state.atmoOrig[obj] = { Density = obj.Density, Haze = obj.Haze, Glare = obj.Glare }
				end
				obj.Density = 0; obj.Haze = 0; obj.Glare = 0
			end
		end
	end
	local function applyCore()
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.Brightness = 1
			Lighting.ClockTime = 14
			Lighting.Ambient = Color3.fromRGB(178, 178, 178)
			Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
			Lighting.EnvironmentDiffuseScale = 0
			Lighting.EnvironmentSpecularScale = 0
		end)
	end
	local function enable()
		state.on = true; state.token += 1; local myToken = state.token
		applyCore(); applyFogKill()
		pcall(function()
			if settings and settings().Rendering then
				state.qualityOrig = state.qualityOrig or settings().Rendering.QualityLevel
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			end
		end)
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(function()
				terrain.Decoration = false; terrain.WaterWaveSize = 0
				terrain.WaterReflectance = 0; terrain.WaterTransparency = 0
			end)
		end
		for _, inst in ipairs(Lighting:GetDescendants()) do optInst(inst) end
		task.spawn(function()
			while state.on and myToken == state.token do
				scanTree(workspace, function(inst)
					if not state.on or myToken ~= state.token then return end
					optInst(inst)
					if inst:IsA("BasePart") and inst.CastShadow then
						state.shadowParts[inst] = true; inst.CastShadow = false
					end
				end)
				task.wait(3)
			end
		end)
		if state.loopConn then state.loopConn:Disconnect() end
		state.loopConn = RunService.Heartbeat:Connect(function()
			if not state.on then return end
			applyCore()
			if state.fogConn then applyFogKill() end
		end)
		if state.conn then state.conn:Disconnect() end
		state.conn = workspace.DescendantAdded:Connect(function(inst)
			if state.on then optInst(inst) end
		end)
	end
	local function disable()
		state.on = false; state.token += 1
		if state.conn then state.conn:Disconnect(); state.conn = nil end
		if state.loopConn then state.loopConn:Disconnect(); state.loopConn = nil end
		if state.fogConn then state.fogConn:Disconnect(); state.fogConn = nil end
		for i = #state.saved, 1, -1 do
			local s = state.saved[i]
			if s[1] and s[1].Parent then pcall(function() s[1][s[2]] = s[3] end) end
		end
		state.saved = {}
		for part in pairs(state.shadowParts) do
			if part.Parent then pcall(function() part.CastShadow = true end) end
			state.shadowParts[part] = nil
		end
		if state.fogOrig then
			Lighting.FogStart = state.fogOrig.FogStart; Lighting.FogEnd = state.fogOrig.FogEnd
			Lighting.FogColor = state.fogOrig.FogColor; state.fogOrig = nil
		end
		for atmo, vals in pairs(state.atmoOrig) do
			if atmo.Parent then atmo.Density = vals.Density; atmo.Haze = vals.Haze; atmo.Glare = vals.Glare end
		end
		state.atmoOrig = {}
		pcall(function()
			if state.qualityOrig and settings and settings().Rendering then
				settings().Rendering.QualityLevel = state.qualityOrig
			end
		end)
		state.qualityOrig = nil
	end

	tab:Toggle("Super Otimizacao (FPS maximo)", false, function(on) if on then enable() else disable() end end)
	tab:Toggle("Sem neblina (fog)", false, function(on)
		if on then
			applyFogKill()
			if not state.fogConn then
				state.fogConn = RunService.Heartbeat:Connect(function() pcall(applyFogKill) end)
			end
		else
			if state.fogConn then state.fogConn:Disconnect(); state.fogConn = nil end
			if state.fogOrig then
				Lighting.FogStart = state.fogOrig.FogStart; Lighting.FogEnd = state.fogOrig.FogEnd
				Lighting.FogColor = state.fogOrig.FogColor; state.fogOrig = nil
			end
			for atmo, vals in pairs(state.atmoOrig) do
				if atmo.Parent then atmo.Density = vals.Density; atmo.Haze = vals.Haze end
			end
			state.atmoOrig = {}
		end
	end)
	if setfpscap then
		tab:Toggle("Desbloquear FPS (240)", false, function(on) pcall(setfpscap, on and 240 or 60) end)
	end
	tab:Button("Aplicar otimizacao agora", function()
		if not state.on then enable() end
		applyCore(); applyFogKill()
	end)
	table.insert(window.cleanups, function()
		if state.on then disable() end
		if state.fogConn then state.fogConn:Disconnect(); state.fogConn = nil end
	end)
end

--// ===================== DELTA =====================
local function addDeltaTab(window)
	local tab = window:Tab("Projeto Delta")
	local state = { saved = {}, token = 0, on = {} }
	local function setProp(inst, prop, value)
		local ok, old = pcall(function() return inst[prop] end)
		if ok and old ~= value then
			table.insert(state.saved, { inst, prop, old })
			pcall(function() inst[prop] = value end)
		end
	end

	local function isBush(inst)
		if not inst:IsA("BasePart") and not inst:IsA("Model") then return false end
		local n = string.lower(inst.Name)
		local words = { "bush", "moita", "shrub", "grass", "foliage", "fern",
			"plant", "weed", "clutter", "decor", "vegetation", "flora" }
		for _, w in ipairs(words) do if string.find(n, w, 1, true) then return true end end
		if inst:IsA("BasePart") then
			local m = inst.Material
			if m == Enum.Material.Grass or m == Enum.Material.LeafyGrass or m == Enum.Material.Ground then
				return true
			end
		end
		return false
	end

	local function isTree(inst)
		if not inst:IsA("Model") then return false end
		local n = string.lower(inst.Name)
		local words = { "tree", "arvore", "pine", "oak", "forest", "trunk" }
		for _, w in ipairs(words) do if string.find(n, w, 1, true) then return true end end
		if inst:FindFirstChild("Trunk", true) or inst:FindFirstChild("Leaves", true)
			or inst:FindFirstChild("Foliage", true) or inst:FindFirstChild("Canopy", true) then
			return true
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				local m = d.Material
				if m == Enum.Material.Grass or m == Enum.Material.LeafyGrass then
					if d.Size.Y > 4 or inst:GetExtentsSize().Y > 8 then return true end
				end
			end
		end
		return false
	end

	local function stripTree(inst)
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				local dn = string.lower(d.Name)
				local isTrunk = string.find(dn, "trunk", 1, true) ~= nil
					or string.find(dn, "tronco", 1, true) ~= nil
					or string.find(dn, "log", 1, true) ~= nil
				local isGrassMat = d.Material == Enum.Material.Grass
					or d.Material == Enum.Material.LeafyGrass
					or d.Material == Enum.Material.Ground
				if not isTrunk or isGrassMat then
					setProp(d, "Transparency", 1)
					setProp(d, "CanCollide", false)
					for _, child in ipairs(d:GetChildren()) do
						if child:IsA("ParticleEmitter") then setProp(child, "Enabled", false) end
					end
				end
			elseif d:IsA("Decal") or d:IsA("Texture") then
				setProp(d, "Transparency", 1)
			elseif d:IsA("ParticleEmitter") then
				setProp(d, "Enabled", false)
			end
		end
	end

	local function killSkyEffects()
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("Sky") then
				for _, child in ipairs(obj:GetChildren()) do
					if child:IsA("Sky") then
						setProp(child, "StarCount", 0); setProp(child, "SunAngularSize", 0)
						setProp(child, "MoonAngularSize", 0)
					end
				end
			elseif obj:IsA("Clouds") then
				setProp(obj, "Cover", 0); setProp(obj, "Density", 0); setProp(obj, "Enabled", false)
			elseif obj:IsA("Atmosphere") or obj:IsA("BloomEffect") or obj:IsA("SunRaysEffect")
				or obj:IsA("DepthOfFieldEffect") or obj:IsA("BlurEffect")
				or obj:IsA("ColorCorrectionEffect") then
				setProp(obj, "Enabled", false)
			end
		end
		setProp(Lighting, "FogStart", 9e8); setProp(Lighting, "FogEnd", 9e9)
		pcall(function()
			Lighting.Brightness = 1
			Lighting.EnvironmentDiffuseScale = 0
			Lighting.EnvironmentSpecularScale = 0
		end)
	end

	local function apply(which, on)
		state.on[which] = on; state.token += 1; local myToken = state.token
		if which == "fog" then
			if on then
				Lighting.FogStart = 9e8; Lighting.FogEnd = 9e9
				for _, obj in ipairs(Lighting:GetChildren()) do
					if obj:IsA("Atmosphere") then setProp(obj, "Density", 0); setProp(obj, "Haze", 0) end
				end
			end
			return
		end
		if which == "sky" then if on then killSkyEffects() end return end
		if which == "bushes" then
			if on then
				task.spawn(function()
					scanTree(workspace, function(inst)
						if myToken ~= state.token then return end
						if isBush(inst) then
							if inst:IsA("Model") then setProp(inst, "Parent", nil)
							elseif inst:IsA("BasePart") then
								setProp(inst, "Transparency", 1); setProp(inst, "CanCollide", false)
							end
						end
					end)
				end)
			end
			return
		end
		if which == "trees" then
			if on then
				task.spawn(function()
					scanTree(workspace, function(inst)
						if myToken ~= state.token then return end
						if isTree(inst) then stripTree(inst) end
					end)
				end)
			end
			return
		end
	end

	tab:Label("Projeto Delta: otimizacao do mapa")
	tab:Toggle("Tirar neblina", false, function(on) apply("fog", on) end)
	tab:Toggle("Tirar moitas do chao", false, function(on) apply("bushes", on) end)
	tab:Toggle("Tirar arvores (so tronco)", false, function(on) apply("trees", on) end)
	tab:Toggle("Ceu limpo (so ceu, sem nuvens/brilho)", false, function(on) apply("sky", on) end)
	tab:Button("Aplicar tudo agora", function()
		apply("fog", true); apply("bushes", true); apply("trees", true); apply("sky", true)
	end)
	table.insert(window.cleanups, function()
		state.token += 1
		for i = #state.saved, 1, -1 do
			local s = state.saved[i]
			if s[1] and s[1].Parent then pcall(function() s[1][s[2]] = s[3] end) end
		end
		state.saved = {}
	end)
end

--// ===================== ESP MISSAO + ESP BAU (dentro do delta) =====================
local function addDeltaESP(window, deltaTab)
	local chestPool = {}
	local chestUsed = 0
	local function chestBegin() chestUsed = 0 end
	local function chestPut(text, pos)
		chestUsed += 1
		local t = chestPool[chestUsed]
		if not t then
			t = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false, Color = esp.ChestColor })
			if not t then chestUsed -= 1; return end
			chestPool[chestUsed] = t
		end
		t.Text = text; t.Position = pos; t.Color = esp.ChestColor; t.Visible = true
	end
	local function chestFinish()
		for i = chestUsed + 1, #chestPool do chestPool[i].Visible = false end
	end

	local function chestPosOf(inst)
		local p = inst
		if inst:IsA("ProximityPrompt") then p = inst.Parent end
		if p and p:IsA("BasePart") then return p.Position end
		if p and p:IsA("Model") then return p:GetPivot().Position end
		if p and p:IsA("Attachment") then return p.WorldPosition end
		return nil
	end

	deltaTab:Label("--- ESP Missao ---")
	deltaTab:Toggle("ESP Missao (rosa)", false, function(on) esp.QuestOn = on end)
	deltaTab:ColorPicker("Cor da missao", esp.QuestColor, function(c) esp.QuestColor = c end)

	deltaTab:Label("--- ESP Bau ---")
	local kinds, kindSet = {}, {}
	local kindToggles = {}
	local function registerKind(name)
		if name == "" or kindSet[name] then return end
		kindSet[name] = true
		table.insert(kinds, name)
		if chest.selected[name] == nil then chest.selected[name] = true end
		local handle = deltaTab:Toggle(name, true, function(on)
			chest.selected[name] = on
		end, true)
		kindToggles[name] = handle
	end

	local function rebuildKinds()
		for inst in pairs(chest.registry) do
			if inst.Parent then registerKind(chestNameOf(inst)) end
		end
	end

	deltaTab:Toggle("ESP Bau (ligar/desligar)", false, function(on)
		chest.on = on
		if on then
			task.spawn(function()
				task.wait(0.3)
				rebuildKinds()
			end)
		end
	end)
	deltaTab:ColorPicker("Cor do ESP Bau", esp.ChestColor, function(c)
		esp.ChestColor = c; chest.color = c
		for _, t in ipairs(chestPool) do t.Color = c end
	end)
	deltaTab:Slider("Distancia do ESP bau", 50, 1000, 600, function(v) chest.maxDist = v end)
	deltaTab:Button("Atualizar lista de baus", function()
		rebuildKinds()
	end)

	table.insert(window.connections, RunService.RenderStepped:Connect(function()
		pcall(function()
			if not chest.on then
				if chestUsed > 0 then chestBegin(); chestFinish() end
				return
			end
			local cam = workspace.CurrentCamera
			if not cam then return end
			local camPos = cam.CFrame.Position
			local ins = guiInset()

			chestBegin()
			local count = 0
			for inst in pairs(chest.registry) do
				if count >= 60 then break end
				if inst.Parent then
					local name = chestNameOf(inst)
					local allowed = chest.selected[name]
					if allowed == nil then allowed = true end
					if allowed then
						local pos = chestPosOf(inst)
						if pos then
							local d = (pos - camPos).Magnitude
							if d <= chest.maxDist then
								local sp, onScreen = cam:WorldToViewportPoint(pos)
								if onScreen then
									local screenPos = Vector2.new(sp.X - ins.X + esp.OffsetX, sp.Y - ins.Y + esp.OffsetY)
									chestPut(name .. " [" .. math.floor(d) .. "m]", screenPos)
									count += 1
								end
							end
						end
					end
				else chest.registry[inst] = nil end
			end
			chestFinish()
		end)
	end))

	table.insert(window.cleanups, function()
		for _, t in ipairs(chestPool) do pcall(function() t:Remove() end) end
		chestPool = {}
		chest.on = false
		esp.QuestOn = false
	end)
end

--// ===================== AIMBOT =====================
local function buildAimbotTab(window)
	local aim = {
		Enabled = false, Silent = false, ShowFOV = true, FOV = 200,
		Smoothing = 30, Part = "Head", TeamCheck = profile.teamDefault,
		WallCheck = false, TargetPlayers = true, TargetRobots = true,
		Lock = true, Soft = false, Strength = 30,
		ReleaseOnLook = false, RangeMax = math.huge,
		UseCenter = UserInputService.TouchEnabled,
		Mode = UserInputService.TouchEnabled and "Sempre" or "Segurar",
		BindIsMouse = true, BindValue = Enum.UserInputType.MouseButton2,
		Active = false, Mode2 = "Sempre",
	}

	local genv = (getgenv and getgenv()) or _G
	local hasHook = hookmetamethod ~= nil and checkcaller ~= nil and getnamecallmethod ~= nil
	local AIM_VERSION = 4
	local previousState = genv.UIAimState
	if previousState and previousState.version ~= AIM_VERSION then
		previousState.silent = false; previousState.target = nil; previousState.pos = nil
		genv.UIAimState = nil
	end

	local aimState = genv.UIAimState
	if not aimState then
		aimState = { version = AIM_VERSION, silent = false, target = nil, pos = nil, bridge = nil, part = nil }
		genv.UIAimState = aimState

		if hasHook then
			local mouse = localPlayer:GetMouse()
			local wrap = newcclosure or function(f) return f end

			local oldIndex
			oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
				local target, pos = aimState.target, aimState.pos
				local active = aimState.silent
				local b = aimState.bridge
				if b then target, pos, active = b.part, b.hit, true end
				if active and target and pos and self == mouse and not checkcaller() then
					if key == "Hit" then return CFrame.new(pos)
					elseif key == "Target" then return target end
				end
				return oldIndex(self, key)
			end))

			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local target, pos = aimState.target, aimState.pos
				local active = aimState.silent
				local b = aimState.bridge
				if b then target, pos, active = b.part, b.hit, true end
				if active and target and pos and not checkcaller() then
					local method = getnamecallmethod()
					if method == "Raycast" and self == workspace then
						local args = table.pack(...)
						local origin, dir = args[1], args[2]
						if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
							if b then args[1] = b.origin; args[2] = b.dir * math.max(dir.Magnitude, 12)
							else args[2] = (pos - origin).Unit * dir.Magnitude end
							if setnamecallmethod then setnamecallmethod(method) end
							return oldNamecall(self, table.unpack(args, 1, args.n))
						end
					elseif (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
						or method == "FindPartOnRayWithWhitelist") and self == workspace then
						local args = table.pack(...)
						local ray = args[1]
						if typeof(ray) == "Ray" then
							if b then args[1] = Ray.new(b.origin, b.dir * math.max(ray.Direction.Magnitude, 12))
							else args[1] = Ray.new(ray.Origin, (pos - ray.Origin).Unit * ray.Direction.Magnitude) end
							if setnamecallmethod then setnamecallmethod(method) end
							return oldNamecall(self, table.unpack(args, 1, args.n))
						end
					elseif (method == "ScreenPointToRay" or method == "ViewportPointToRay")
						and self == workspace.CurrentCamera then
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
		Color = Color3.fromRGB(255, 255, 255),
	}) or nil

	local mousePos = Vector2.zero
	local lastLook = 0
	local holding = false

	local function matchesBind(input)
		if aim.BindIsMouse then return input.UserInputType == aim.BindValue end
		return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == aim.BindValue
	end

	table.insert(window.connections, UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if UserInputService:GetFocusedTextBox() then return end
		if matchesBind(input) then holding = true end
	end))
	table.insert(window.connections, UserInputService.InputEnded:Connect(function(input)
		if matchesBind(input) then holding = false end
	end))

	table.insert(window.connections, UserInputService.InputChanged:Connect(function(input, processed)
		if processed then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			if input.Delta.Magnitude > 1.2 then lastLook = os.clock() end
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2 then
			lastLook = os.clock()
		end
	end))

	local function isVisible(part, char)
		local ignore = { char }
		if localPlayer.Character then table.insert(ignore, localPlayer.Character) end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		local origin = camera.CFrame.Position
		return workspace:Raycast(origin, part.Position - origin, params) == nil
	end

	local function getAimPart(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return nil end
		return char:FindFirstChild(aim.Part) or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	end

	local function forEachCandidate(fn)
		if aim.TargetPlayers then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= localPlayer and p.Character then
					if not (aim.TeamCheck and sameTeam(p)) then
						local part = getAimPart(p.Character)
						if part then fn(part, p.Character, p) end
					end
				end
			end
		end
		if aim.TargetRobots and not profile.noNPC then
			for model in pairs(npcs) do
				if model.Parent then
					local part = getAimPart(model)
					if part then fn(part, model, nil) end
				end
			end
		end
	end

	local function bestTarget(center)
		local best, bestScore, bestPart, bestChar = nil, math.huge, nil, nil
		forEachCandidate(function(part, char)
			if aim.WallCheck and not isVisible(part, char) then return end
			local sp, onScreen = camera:WorldToViewportPoint(part.Position)
			if not onScreen then return end
			local screenPos = Vector2.new(sp.X, sp.Y)
			local dx, dy = screenPos.X - center.X, screenPos.Y - center.Y
			local d = math.sqrt(dx * dx + dy * dy)
			if d > aim.FOV then return end
			if d < bestScore then
				bestScore = d; best = part; bestPart = part; bestChar = char
			end
		end)
		return best, bestPart, bestChar
	end

	table.insert(window.connections, RunService.RenderStepped:Connect(function()
		camera = workspace.CurrentCamera
		if not camera then return end
		local vp = camera.ViewportSize
		local center = Vector2.new(vp.X / 2, vp.Y / 2)
		mousePos = center

		local active = false
		if aim.Enabled then
			if aim.Mode2 == "Sempre" then active = true
			elseif aim.Mode2 == "Segurar" and holding then active = true
			elseif aim.Mode2 == "Toggle" then active = aim.Active end
		end

		if fovCircle then
			fovCircle.Position = center
			fovCircle.Radius = aim.FOV / 2
			fovCircle.Visible = aim.Enabled and aim.ShowFOV
		end

		if not active then
			aimState.target = nil; aimState.pos = nil; aimState.bridge = nil
			if fovCircle then fovCircle.Color = Color3.fromRGB(255, 255, 255) end
			return
		end

		local part, targetPart, char = bestTarget(center)
		if part then
			aimState.target = targetPart or part
			aimState.pos = part.Position
			aimState.silent = aim.Silent
			if fovCircle then fovCircle.Color = Color3.fromRGB(255, 80, 80) end

			if not aim.Silent then
				local camPos = camera.CFrame.Position
				local desired = CFrame.lookAt(camPos, part.Position)
				local alpha = 1 / math.max(aim.Smoothing, 1)
				camera.CFrame = camera.CFrame:Lerp(desired, alpha)
			end

			if aim.Lock then
				local camPos = camera.CFrame.Position
				local dir = (part.Position - camPos)
				aimState.bridge = {
					part = targetPart or part, hit = part.Position,
					origin = camPos, dir = dir.Unit,
				}
			else
				aimState.bridge = nil
			end
		else
			aimState.target = nil; aimState.pos = nil; aimState.bridge = nil
			if fovCircle then fovCircle.Color = Color3.fromRGB(255, 255, 255) end
		end
	end))

	local tab = window:Tab("Aimbot")
	tab:Toggle("Aimbot", false, function(on)
		aim.Enabled = on
		if not on then aimState.target = nil; aimState.pos = nil; aimState.bridge = nil end
	end)
	tab:Toggle("Silent aim", false, function(on) aim.Silent = on end)
	tab:Toggle("Travar mira (lock)", true, function(on) aim.Lock = on end)
	tab:Toggle("Mostrar FOV", true, function(on) aim.ShowFOV = on end)
	tab:Slider("FOV", 50, 800, 200, function(v) aim.FOV = v end)
	tab:Slider("Suavidade", 1, 100, 30, function(v) aim.Smoothing = v end)
	tab:Toggle("Ignorar time", aim.TeamCheck, function(on) aim.TeamCheck = on end)
	tab:Toggle("Checar parede", false, function(on) aim.WallCheck = on end)
	tab:Toggle("Alvos: jogadores", true, function(on) aim.TargetPlayers = on end)
	tab:Toggle("Alvos: robos", true, function(on) aim.TargetRobots = on end)
	tab:Button("Trocar parte alvo", function()
		aim.Part = aim.Part == "Head" and "HumanoidRootPart" or "Head"
	end)

	local modes = { "Sempre", "Segurar", "Toggle" }
	local modeBtn
	modeBtn = tab:Button("Modo: " .. aim.Mode2, function()
		local idx = 1
		for i, m in ipairs(modes) do if m == aim.Mode2 then idx = i end end
		idx = idx % #modes + 1
		aim.Mode2 = modes[idx]
		aim.Active = false
		modeBtn.Text = "Modo: " .. aim.Mode2
	end)

	local bindBtn
	bindBtn = tab:Button("Tecla: " .. aim.BindValue.Name, function()
		bindBtn.Text = "Pressione uma tecla ou botao..."
		local conn
		conn = UserInputService.InputBegan:Connect(function(input, gp)
			if gp then return end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode ~= Enum.KeyCode.Escape then
					aim.BindIsMouse = false; aim.BindValue = input.KeyCode
				end
			elseif input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.MouseButton2
				or input.UserInputType == Enum.UserInputType.MouseButton3 then
				aim.BindIsMouse = true; aim.BindValue = input.UserInputType
			end
			bindBtn.Text = "Tecla: " .. aim.BindValue.Name
			conn:Disconnect()
		end)
		table.insert(window.connections, conn)
	end)

	local aimBtn = create("TextButton", {
		Name = "AimButton",
		Size = UDim2.fromOffset(64, 64),
		Position = UDim2.new(0, 20, 0.5, 110),
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 0.2,
		Text = "AIM",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
		Visible = UserInputService.TouchEnabled,
		ZIndex = 5,
		Parent = window.gui,
	}, {
		corner(32),
		create("UIStroke", { Color = Color3.fromRGB(255, 90, 200), Thickness = 2 }),
	})
	table.insert(window.connections, aimBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = true
			aim.Active = true
		end
	end))
	table.insert(window.connections, aimBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = false
			aim.Active = false
		end
	end))
	tab:Toggle("Botao AIM na tela", aimBtn.Visible, function(on) aimBtn.Visible = on end)
	if not UserInputService.TouchEnabled then aimBtn.Visible = false end

	table.insert(window.cleanups, function()
		aim.Enabled = false
		aimState.silent = false; aimState.target = nil; aimState.pos = nil; aimState.bridge = nil
		if fovCircle then pcall(function() fovCircle:Remove() end) end
		if aimBtn then pcall(function() aimBtn:Destroy() end) end
	end)
end

--// ===================== BOOT =====================
local function detectProfile(gameName)
	if gameName == "Projeto Delta" then
		return { classify = true, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
			bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
			roleOf = false, noNPC = false, gunESP = false, loot = true,
			aimSoft = false, teamDefault = false }
	elseif gameName == "Murder Mystery 2" then
		return { classify = false, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
			bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
			roleOf = nil, noNPC = true, gunESP = true, loot = false,
			aimSoft = false, teamDefault = false }
	elseif gameName == "Bed Wars" then
		return { classify = false, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
			bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
			roleOf = false, noNPC = true, gunESP = false, loot = true,
			aimSoft = false, teamDefault = true }
	elseif gameName == "Dropzone" then
		return { classify = true, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
			bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
			roleOf = false, noNPC = false, gunESP = false, loot = true,
			aimSoft = true, teamDefault = true }
	end
	return { classify = false, robotsLabel = "Robos (IA)", npcTag = "[ROBO]",
		bossKeywords = { "boss", "chefe", "warlord" }, bossMinHealth = 300,
		roleOf = false, noNPC = false, gunESP = false, loot = false,
		aimSoft = false, teamDefault = false }
end

local function finishLoader(gameName)
	local cfg = detectProfile(gameName); profile = cfg
	if gameName == "Murder Mystery 2" then
		profile.roleOf = function(player)
			local char = player.Character
			local bp = player:FindFirstChildOfClass("Backpack")
			if (char and char:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife")) then return "killer" end
			if (char and char:FindFirstChild("Gun")) or (bp and bp:FindFirstChild("Gun")) then return "sheriff" end
			return "innocent"
		end
	end

	local window = UI.new(HUB_NAME, gameName)

	local visual = window:Tab("Visual")
	if not profile.noNPC then startNPCTracking(window) end
	if hasDrawing then
		startESP(window)
		visual:Toggle("ESP (ligar/desligar)", false, function(on) esp.Enabled = on end)
		visual:Toggle("Jogadores", true, function(on) esp.ShowPlayers = on end)
		if not profile.noNPC then visual:Toggle(profile.robotsLabel, true, function(on) esp.ShowRobots = on end) end
		if profile.roleOf then
			visual:Toggle("Inocentes (verde)", true, function(on) esp.Roles.innocent = on end)
			visual:Toggle("Killer (vermelho)", true, function(on) esp.Roles.killer = on end)
			visual:Toggle("Xerife (azul)", true, function(on) esp.Roles.sheriff = on end)
			visual:ColorPicker("Cor inocente", esp.RoleColors.innocent, function(c) esp.RoleColors.innocent = c end)
			visual:ColorPicker("Cor killer", esp.RoleColors.killer, function(c) esp.RoleColors.killer = c end)
			visual:ColorPicker("Cor xerife", esp.RoleColors.sheriff, function(c) esp.RoleColors.sheriff = c end)
		end
		if profile.classify then
			visual:Toggle("Bosses", true, function(on) esp.ShowBosses = on end)
			visual:Toggle("NPCs amigos", false, function(on) esp.ShowFriendly = on end)
			visual:Slider("Vida minima de boss", 100, 3000, profile.bossMinHealth, function(v)
				profile.bossMinHealth = v; table.clear(npcKindCache)
			end)
			visual:ColorPicker("Cor boss", esp.BossColor, function(c) esp.BossColor = c end)
			visual:ColorPicker("Cor NPC amigo", esp.FriendlyColor, function(c) esp.FriendlyColor = c end)
		end
		visual:Toggle("Caixa", true, function(on) esp.Box = on end)
		visual:Toggle("Nome", true, function(on) esp.Name = on end)
		visual:Toggle("Distancia", true, function(on) esp.Distance = on end)
		visual:Toggle("Vida (barra)", true, function(on) esp.Health = on end)
		visual:Toggle("ESP vida (barra + numero)", true, function(on) esp.ShowHealthText = on end)
		visual:Toggle("ESP item (o que o player segura)", true, function(on) esp.ShowItem = on end)
		visual:Toggle("Esqueleto", false, function(on) esp.Skeleton = on end)
		visual:Toggle("Ignorar time", esp.TeamCheck, function(on) esp.TeamCheck = on end)
		visual:Toggle("Mostrar @usuario", false, function(on) esp.Username = on end)
		visual:Slider("Distancia max", 100, 2000, 1000, function(v) esp.MaxDistance = v end)
		visual:Slider("Max. de IAs desenhadas", 10, 120, 40, function(v) esp.MaxNPCs = v end)
		visual:Slider("Ajuste X do ESP", -80, 80, 0, function(v) esp.OffsetX = v end)
		visual:Slider("Ajuste Y do ESP", -80, 80, 0, function(v) esp.OffsetY = v end)
		visual:ColorPicker("Cor jogador", esp.Color, function(c) esp.Color = c end)
		if not profile.noNPC then
			visual:ColorPicker("Cor robo/IA", esp.RobotColor, function(c) esp.RobotColor = c end)
		end
		visual:ColorPicker("Cor missao (rosa)", esp.QuestColor, function(c) esp.QuestColor = c end)
		visual:ColorPicker("Cor item", esp.ItemColor, function(c) esp.ItemColor = c end)
		visual:ColorPicker("Cor bau", esp.ChestColor, function(c)
			esp.ChestColor = c; chest.color = c
		end)
	else
		visual:Label("Executor sem suporte a Drawing API")
	end

	local optTab = window:Tab("Super Otimizacao")
	applySuperOpt(window, optTab)

	if gameName == "Projeto Delta" then
		startChestTracking(window)
		addDeltaTab(window)
		local dtab = nil
		for _, t in ipairs(window.tabs) do
			if t.name == "Projeto Delta" then dtab = t end
		end
		if dtab then addDeltaESP(window, dtab) end
	end

	local playerTab = window:Tab("Player")
	local jumpConn
	playerTab:Toggle("Pulo infinito", false, function(on)
		if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
		if on then
			jumpConn = UserInputService.JumpRequest:Connect(function()
				local char = localPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
			end)
		end
	end)
	table.insert(window.cleanups, function() if jumpConn then jumpConn:Disconnect() end end)

	local noclipConn
	local original = setmetatable({}, { __mode = "k" })
	playerTab:Toggle("Noclip (atravessar paredes)", false, function(on)
		if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
		if not on then return end
		noclipConn = RunService.Stepped:Connect(function()
			local char = localPlayer.Character
			if not char then return end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					original[part] = true; part.CanCollide = false
				end
			end
		end)
	end)
	table.insert(window.cleanups, function()
		if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
		for part in pairs(original) do
			if part.Parent then part.CanCollide = true end
			original[part] = nil
		end
	end)

	buildAimbotTab(window)
	window:ApplySaved()
end

UI.Intro(function()
	UI.Platform(function()
		UI.Loader(function(gameName)
			finishLoader(gameName)
		end)
	end)
end)