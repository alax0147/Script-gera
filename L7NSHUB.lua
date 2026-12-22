--// L7NS_HUB - interface base (ScreenGui): janela arrastavel, abas, botao, toggle, slider
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local HUB_NAME = "L7NS_HUB"
local CONFIG_DIR = "L7NS_HUB"

local theme = {
	bg = Color3.fromRGB(11, 13, 20),
	panel = Color3.fromRGB(16, 19, 29),
	surface = Color3.fromRGB(23, 27, 40),
	surfaceHover = Color3.fromRGB(34, 40, 60),
	stroke = Color3.fromRGB(44, 52, 78),
	accent = Color3.fromRGB(0, 150, 255),
	accent2 = Color3.fromRGB(125, 85, 255),
	text = Color3.fromRGB(236, 241, 250),
	subtext = Color3.fromRGB(128, 138, 165),
	danger = Color3.fromRGB(255, 70, 90),
}

local function create(class: string, props: {[string]: any}, children: {Instance}?)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		inst[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function corner(r: number)
	return create("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(color: Color3, thickness: number?, transparency: number?)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function gradient(c1: Color3, c2: Color3, rotation: number?)
	return create("UIGradient", {
		Color = ColorSequence.new(c1, c2),
		Rotation = rotation or 0,
	})
end

local function tween(inst: Instance, seconds: number, props: {[string]: any}, style: Enum.EasingStyle?)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end

local function getParent(): Instance
	local ok, result = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and result then
		return result
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function genvTable(): {[string]: any}
	return (getgenv and getgenv()) or _G
end

local function getPlatform(): string?
	return genvTable().L7NS_PLATFORM
end

--// Arquivos (auto-save). Precisa de writefile/readfile no executor.
local function fsAvailable(): boolean
	return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
end

local function readJson(path: string)
	if not fsAvailable() then return nil end
	local ok, data = pcall(function()
		if isfile(path) then
			return HttpService:JSONDecode(readfile(path))
		end
		return nil
	end)
	if ok and type(data) == "table" then return data end
	return nil
end

local function writeJson(path: string, data): boolean
	if not fsAvailable() then return false end
	local ok = pcall(function()
		if makefolder and isfolder and not isfolder(CONFIG_DIR) then
			makefolder(CONFIG_DIR)
		end
		writefile(path, HttpService:JSONEncode(data))
	end)
	return ok
end

local function slug(name: string): string
	return (string.gsub(string.lower(name), "[^%w]+", "_"))
end

local UI = {}
UI.__index = UI

function UI.new(title: string, profileName: string?)
	local self = setmetatable({}, UI)
	self.connections = {}
	self.cleanups = {}
	self.toggles = {}
	self.controls = {}
	self.snapshot = nil
	self.allOn = true
	self.tabs = {}
	self.activeTab = nil
	self.profileName = profileName
	self.configPath = CONFIG_DIR .. "/" .. slug(profileName or "geral") .. ".json"
	self.saved = readJson(self.configPath) or {}
	self.loading = false
	self.suspendSave = false
	self.saveQueued = false

	if getgenv then
		local old = getgenv().UIInstance
		if old then
			pcall(function() old:Destroy() end)
		end
		getgenv().UIInstance = self
	end

	self.gui = create("ScreenGui", {
		Name = HUB_NAME,
		DisplayOrder = 100,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.gui.Parent = getParent()

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local w = math.clamp(vp.X - 40, 360, 520)
	local h = math.clamp(vp.Y - 40, 250, 330)

	self.scale = create("UIScale", { Scale = 1 })
	self.main = create("Frame", {
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = self.gui,
	}, {
		corner(12),
		stroke(theme.stroke, 1, 0),
		gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90),
		self.scale,
	})

	--// Barra superior
	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = theme.panel,
		BorderSizePixel = 0,
		Parent = self.main,
	}, { corner(12) })

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 12),
		Position = UDim2.new(0, 0, 1, -12),
		BackgroundColor3 = theme.panel,
		BorderSizePixel = 0,
		Parent = topbar,
	})

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 1, -2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = topbar,
	}, { gradient(theme.accent, theme.accent2, 0) })

	local accentHex = theme.accent:ToHex()
	local subHex = theme.subtext:ToHex()
	local richTitle
	if title == HUB_NAME then
		richTitle = '<b><font color="#' .. accentHex .. '">L7NS</font>_HUB</b>'
	else
		richTitle = "<b>" .. title .. "</b>"
	end
	if profileName then
		richTitle = richTitle .. '   <font size="12" color="#' .. subHex .. '">' .. profileName .. "</font>"
	end

	create("TextLabel", {
		Size = UDim2.new(1, -210, 1, -2),
		Position = UDim2.fromOffset(16, 0),
		BackgroundTransparency = 1,
		RichText = true,
		Text = richTitle,
		TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = topbar,
	})

	local close = create("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -36, 0, 7),
		BackgroundColor3 = theme.surface,
		Text = "X",
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
		Parent = topbar,
	}, { corner(8) })
	table.insert(self.connections, close.MouseEnter:Connect(function()
		tween(close, 0.12, { BackgroundColor3 = theme.danger, TextColor3 = theme.text })
	end))
	table.insert(self.connections, close.MouseLeave:Connect(function()
		tween(close, 0.12, { BackgroundColor3 = theme.surface, TextColor3 = theme.subtext })
	end))
	table.insert(self.connections, close.MouseButton1Click:Connect(function()
		self:Destroy()
	end))

	local minimize = create("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -68, 0, 7),
		BackgroundColor3 = theme.surface,
		Text = "-",
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		AutoButtonColor = false,
		Parent = topbar,
	}, { corner(8) })
	table.insert(self.connections, minimize.MouseEnter:Connect(function()
		tween(minimize, 0.12, { BackgroundColor3 = theme.surfaceHover, TextColor3 = theme.text })
	end))
	table.insert(self.connections, minimize.MouseLeave:Connect(function()
		tween(minimize, 0.12, { BackgroundColor3 = theme.surface, TextColor3 = theme.subtext })
	end))

	local master = create("TextButton", {
		Size = UDim2.fromOffset(104, 28),
		Position = UDim2.new(1, -180, 0, 7),
		BackgroundColor3 = theme.surface,
		Text = "Desativar tudo",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		AutoButtonColor = false,
		Parent = topbar,
	}, { corner(8), stroke(theme.accent, 1, 0.2) })

	table.insert(self.connections, master.MouseButton1Click:Connect(function()
		self:SetAll(not self.allOn)
		master.Text = self.allOn and "Desativar tudo" or "Reativar tudo"
		tween(master, 0.15, { BackgroundColor3 = self.allOn and theme.surface or theme.surfaceHover })
	end))

	--// Tecla K (e Select/View no controle) minimiza / abre a janela
	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then return end
		local code = input.KeyCode
		local isPad = getPlatform() == "controle" and code == Enum.KeyCode.ButtonSelect
		if code == Enum.KeyCode.K or isPad then
			self:SetVisible(not self.main.Visible)
		end
	end))

	--// Bolha para reabrir quando minimizado
	self.bubble = create("TextButton", {
		Size = UDim2.fromOffset(46, 46),
		Position = UDim2.new(0, 10, 0.45, -23),
		BackgroundColor3 = theme.panel,
		Text = "L7",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 5,
		Parent = self.gui,
	}, { corner(23), stroke(theme.accent, 2, 0) })

	table.insert(self.connections, minimize.MouseButton1Click:Connect(function()
		self:SetVisible(false)
	end))
	table.insert(self.connections, self.bubble.MouseButton1Click:Connect(function()
		self:SetVisible(true)
	end))

	--// Barra lateral (abas)
	self.sidebar = create("ScrollingFrame", {
		Size = UDim2.new(0, 114, 1, -74),
		Position = UDim2.fromOffset(8, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = self.main,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 4) }),
	})

	create("TextLabel", {
		Size = UDim2.fromOffset(114, 16),
		Position = UDim2.new(0, 8, 1, -22),
		BackgroundTransparency = 1,
		Text = "feito por L7NS",
		TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = self.main,
	})

	create("Frame", {
		Size = UDim2.new(0, 1, 1, -62),
		Position = UDim2.fromOffset(126, 52),
		BackgroundColor3 = theme.stroke,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Parent = self.main,
	})

	self.content = create("Frame", {
		Size = UDim2.new(1, -144, 1, -58),
		Position = UDim2.fromOffset(134, 50),
		BackgroundTransparency = 1,
		Parent = self.main,
	})

	self:_makeDraggable(topbar)
	self:SetVisible(true)
	return self
end

function UI:_makeDraggable(handle: GuiObject)
	local dragging = false
	local dragStart, startPos

	table.insert(self.connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = self.main.Position
		end
	end))

	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			self.main.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end))

	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

--// Auto-save
function UI:_register(key: string, setter: (any) -> (), nosave: boolean?)
	self.controls[key] = { set = setter, nosave = nosave == true }
end

function UI:_changed(key: string, value: any)
	if self.loading or self.suspendSave then return end
	local ctl = self.controls[key]
	if ctl and ctl.nosave then return end
	self.saved[key] = value
	self:_queueSave()
end

function UI:_queueSave()
	if self.saveQueued then return end
	self.saveQueued = true
	task.delay(0.6, function()
		self.saveQueued = false
		writeJson(self.configPath, self.saved)
	end)
end

function UI:ApplySaved()
	self.loading = true
	for key, ctl in pairs(self.controls) do
		local value = self.saved[key]
		if value ~= nil and not ctl.nosave then
			pcall(ctl.set, value)
		end
	end
	self.loading = false
end

function UI:ClearSaved()
	self.saved = {}
	if typeof(delfile) == "function" and typeof(isfile) == "function" then
		pcall(function()
			if isfile(self.configPath) then delfile(self.configPath) end
		end)
	end
end

function UI:Tab(name: string)
	local window = self
	local tab = {}

	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 1,
		Text = "   " .. name,
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
		Parent = self.sidebar,
	}, { corner(8) })

	local indicator = create("Frame", {
		Size = UDim2.fromOffset(3, 16),
		Position = UDim2.new(0, 4, 0.5, -8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	}, { corner(2), gradient(theme.accent, theme.accent2, 90) })

	local page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = self.content,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 6) }),
	})

	local function setActive(active: boolean)
		indicator.Visible = active
		if active then
			tween(button, 0.15, { BackgroundTransparency = 0, TextColor3 = theme.text })
		else
			tween(button, 0.15, { BackgroundTransparency = 1, TextColor3 = theme.subtext })
		end
	end

	local function select()
		if window.activeTab and window.activeTab ~= tab then
			window.activeTab.page.Visible = false
			window.activeTab.setActive(false)
		end
		window.activeTab = tab
		page.Visible = true
		setActive(true)
	end

	tab.button, tab.page, tab.setActive = button, page, setActive
	table.insert(self.connections, button.MouseButton1Click:Connect(select))
	table.insert(self.connections, button.MouseEnter:Connect(function()
		if window.activeTab ~= tab then
			tween(button, 0.12, { BackgroundTransparency = 0.5, TextColor3 = theme.text })
		end
	end))
	table.insert(self.connections, button.MouseLeave:Connect(function()
		if window.activeTab ~= tab then
			tween(button, 0.12, { BackgroundTransparency = 1, TextColor3 = theme.subtext })
		end
	end))
	if not self.activeTab then select() end

	local function row(height: number)
		return create("Frame", {
			Size = UDim2.new(1, -8, 0, height),
			BackgroundColor3 = theme.surface,
			BorderSizePixel = 0,
			Parent = page,
		}, { corner(8), stroke(theme.stroke, 1, 0.45) })
	end

	function tab:Button(text: string, callback: () -> ())
		local b = create("TextButton", {
			Size = UDim2.new(1, -8, 0, 34),
			BackgroundColor3 = theme.surface,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			AutoButtonColor = false,
			Parent = page,
		}, { corner(8) })
		local edge = stroke(theme.stroke, 1, 0.45)
		edge.Parent = b

		table.insert(window.connections, b.MouseEnter:Connect(function()
			tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover })
			tween(edge, 0.12, { Color = theme.accent, Transparency = 0 })
		end))
		table.insert(window.connections, b.MouseLeave:Connect(function()
			tween(b, 0.12, { BackgroundColor3 = theme.surface })
			tween(edge, 0.12, { Color = theme.stroke, Transparency = 0.45 })
		end))
		table.insert(window.connections, b.MouseButton1Click:Connect(function()
			pcall(callback)
		end))
		return b
	end

	function tab:Toggle(text: string, default: boolean, callback: (boolean) -> (), nosave: boolean?)
		local state = default
		local key = name .. "/" .. text
		local r = row(34)

		create("TextLabel", {
			Size = UDim2.new(1, -68, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = r,
		})

		local track = create("TextButton", {
			Size = UDim2.fromOffset(40, 20),
			Position = UDim2.new(1, -52, 0.5, -10),
			BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover,
			Text = "",
			AutoButtonColor = false,
			Parent = r,
		}, { corner(10) })
		local trackGradient = gradient(theme.accent, theme.accent2, 0)
		trackGradient.Enabled = state
		trackGradient.Parent = track

		local knob = create("Frame", {
			Size = UDim2.fromOffset(16, 16),
			Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2),
			BackgroundColor3 = theme.text,
			BorderSizePixel = 0,
			Parent = track,
		}, { corner(8) })

		local function visuals()
			trackGradient.Enabled = state
			tween(track, 0.15, { BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.surfaceHover })
			tween(knob, 0.15, {
				Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2),
			})
		end

		local function apply(value: boolean)
			state = value
			visuals()
			pcall(callback, state)
			window:_changed(key, state)
		end

		table.insert(window.connections, track.MouseButton1Click:Connect(function()
			apply(not state)
		end))

		local handle = {
			Set = function(_, value: boolean)
				if value ~= state then apply(value) end
			end,
			Get = function()
				return state
			end,
		}
		table.insert(window.toggles, handle)
		window:_register(key, function(v) handle:Set(v == true) end, nosave)
		return handle
	end

	function tab:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
		local key = name .. "/" .. text
		local value = math.clamp(default, min, max)
		local r = row(52)

		create("TextLabel", {
			Size = UDim2.new(1, -90, 0, 22),
			Position = UDim2.fromOffset(12, 5),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = r,
		})
		local valueLabel = create("TextLabel", {
			Size = UDim2.fromOffset(70, 22),
			Position = UDim2.new(1, -82, 0, 5),
			BackgroundTransparency = 1,
			Text = tostring(value),
			TextColor3 = theme.accent,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = r,
		})

		local bar = create("TextButton", {
			Size = UDim2.new(1, -24, 0, 6),
			Position = UDim2.new(0, 12, 1, -17),
			BackgroundColor3 = theme.surfaceHover,
			Text = "",
			AutoButtonColor = false,
			Parent = r,
		}, { corner(3) })
		local fill = create("Frame", {
			Size = UDim2.fromScale((value - min) / (max - min), 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = bar,
		}, { corner(3), gradient(theme.accent, theme.accent2, 0) })
		local knob = create("Frame", {
			Size = UDim2.fromOffset(12, 12),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((value - min) / (max - min), 0.5),
			BackgroundColor3 = theme.text,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = bar,
		}, { corner(6) })

		local function setValue(v: number, fire: boolean)
			value = math.clamp(math.floor(v + 0.5), min, max)
			local alpha = (value - min) / (max - min)
			fill.Size = UDim2.fromScale(alpha, 1)
			knob.Position = UDim2.fromScale(alpha, 0.5)
			valueLabel.Text = tostring(value)
			if fire then
				pcall(callback, value)
				window:_changed(key, value)
			end
		end

		local dragging = false
		local function update(x: number)
			local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			setValue(min + (max - min) * alpha, true)
		end

		table.insert(window.connections, bar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				update(input.Position.X)
			end
		end))
		table.insert(window.connections, UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				update(input.Position.X)
			end
		end))
		table.insert(window.connections, UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))

		local handle = {
			Set = function(_, v: number) setValue(v, true) end,
			Get = function() return value end,
		}
		window:_register(key, function(v)
			if type(v) == "number" then handle:Set(v) end
		end)
		return handle
	end

	function tab:Label(text: string)
		local label = create("TextLabel", {
			Size = UDim2.new(1, -8, 0, 24),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = theme.subtext,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = page,
		})
		return label
	end

	return tab
end

function UI:SetVisible(visible: boolean)
	self.main.Visible = visible
	if self.bubble then
		self.bubble.Visible = not visible
	end
	if visible and self.scale then
		self.scale.Scale = 0.94
		tween(self.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

function UI:SetAll(on: boolean)
	if self.allOn == on then return end
	self.allOn = on
	self.suspendSave = true
	if on then
		for _, t in ipairs(self.snapshot or {}) do
			t:Set(true)
		end
		self.snapshot = nil
	else
		self.snapshot = {}
		for _, t in ipairs(self.toggles) do
			if t:Get() then
				table.insert(self.snapshot, t)
				t:Set(false)
			end
		end
	end
	self.suspendSave = false
end

function UI:Destroy()
	if self.destroyed then return end
	self.destroyed = true
	for _, fn in ipairs(self.cleanups or {}) do
		pcall(fn)
	end
	self.cleanups = {}
	for _, conn in ipairs(self.connections) do
		pcall(function() conn:Disconnect() end)
	end
	self.connections = {}
	writeJson(self.configPath, self.saved)
	if self.gui then
		self.gui:Destroy()
		self.gui = nil
	end
end

--// ===================== Telas de entrada =====================

--// Tela 1: "feito por L7NS" (abertura estilo cutscene)
function UI.Intro(onDone: () -> ())
	local genv = genvTable()
	if genv.UIIntroGui then pcall(function() genv.UIIntroGui:Destroy() end) end

	local gui = create("ScreenGui", {
		Name = "L7NS_Intro",
		ResetOnSpawn = false,
		DisplayOrder = 300,
		IgnoreGuiInset = true,
	})
	gui.Parent = getParent()
	genv.UIIntroGui = gui

	local skipped = false
	local bg = create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = gui,
	})
	bg.MouseButton1Click:Connect(function() skipped = true end)

	-- linhas finas ao fundo (visual tecnologico)
	for i = 1, 7 do
		create("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromScale(0, i / 8),
			BackgroundColor3 = theme.accent,
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			Parent = bg,
		})
	end

	local group = create("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = bg,
	})

	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 56),
		Position = UDim2.new(0, 0, 0.5, -66),
		BackgroundTransparency = 1,
		RichText = true,
		Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 46,
		Parent = group,
	})

	local line = create("Frame", {
		Size = UDim2.fromOffset(0, 2),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = group,
	}, { gradient(theme.accent, theme.accent2, 0) })

	local by = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.new(0, 0, 0.5, 14),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		Parent = group,
	})

	local function nap(seconds: number)
		local untilTime = os.clock() + seconds
		while os.clock() < untilTime and not skipped do
			task.wait(0.03)
		end
	end

	task.spawn(function()
		tween(bg, 0.5, { BackgroundTransparency = 0 })
		nap(0.4)
		tween(group, 0.6, { GroupTransparency = 0 })
		nap(0.5)
		tween(line, 0.7, { Size = UDim2.fromOffset(240, 2) }, Enum.EasingStyle.Quint)
		nap(0.5)

		local text = "FEITO POR L7NS"
		for i = 1, #text do
			if skipped then break end
			by.Text = string.sub(text, 1, i)
			task.wait(0.06)
		end
		by.Text = text
		nap(1.2)

		tween(group, 0.4, { GroupTransparency = 1 })
		tween(bg, 0.5, { BackgroundTransparency = 1 })
		task.wait(0.5)
		gui:Destroy()
		genv.UIIntroGui = nil
		onDone()
	end)
end

--// Tela 2: escolha da plataforma (Mobile / Emulador / Controle)
function UI.Platform(onPick: (string) -> ())
	local genv = genvTable()
	if genv.UIPlatformGui then pcall(function() genv.UIPlatformGui:Destroy() end) end

	local settingsPath = CONFIG_DIR .. "/settings.json"
	local settings = readJson(settingsPath) or {}

	local gui = create("ScreenGui", {
		Name = "L7NS_Platform",
		ResetOnSpawn = false,
		DisplayOrder = 300,
		IgnoreGuiInset = true,
	})
	gui.Parent = getParent()
	genv.UIPlatformGui = gui

	create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local cardW = math.clamp(vp.X - 24, 320, 470)
	local cardH = 250

	local card = create("CanvasGroup", {
		Size = UDim2.fromOffset(cardW, cardH),
		Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2 + 12),
		BackgroundColor3 = theme.bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = gui,
	}, {
		corner(14),
		stroke(theme.stroke, 1, 0),
		gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90),
	})

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	}, { gradient(theme.accent, theme.accent2, 0) })

	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.fromOffset(20, 18),
		BackgroundTransparency = 1,
		RichText = true,
		Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 28),
		Position = UDim2.fromOffset(20, 44),
		BackgroundTransparency = 1,
		Text = "Qual plataforma voce esta usando?",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = card,
	})

	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 16),
		Position = UDim2.fromOffset(20, 74),
		BackgroundTransparency = 1,
		Text = "Isso ajusta os controles do menu",
		TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local options = {
		{ id = "mobile", name = "Mobile", desc = "Toque na tela" },
		{ id = "emulador", name = "Emulador", desc = "Mouse e teclado" },
		{ id = "controle", name = "Controle", desc = "Minimizar: Select/View" },
	}

	local gap = 10
	local btnW = (cardW - 40 - gap * 2) / 3
	local picked = false

	for i, opt in ipairs(options) do
		local isLast = settings.platform == opt.id
		local edge = stroke(isLast and theme.accent or theme.stroke, isLast and 2 or 1, isLast and 0 or 0.3)
		local b = create("TextButton", {
			Size = UDim2.fromOffset(btnW, 120),
			Position = UDim2.fromOffset(20 + (i - 1) * (btnW + gap), 108),
			BackgroundColor3 = theme.surface,
			Text = "",
			AutoButtonColor = false,
			Parent = card,
		}, { corner(10), edge })

		create("Frame", {
			Size = UDim2.new(1, -24, 0, 3),
			Position = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = b,
		}, { corner(2), gradient(theme.accent, theme.accent2, 0) })

		create("TextLabel", {
			Size = UDim2.new(1, -12, 0, 26),
			Position = UDim2.fromOffset(6, 34),
			BackgroundTransparency = 1,
			Text = opt.name,
			TextColor3 = theme.text,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Parent = b,
		})
		create("TextLabel", {
			Size = UDim2.new(1, -16, 0, 34),
			Position = UDim2.fromOffset(8, 62),
			BackgroundTransparency = 1,
			Text = opt.desc,
			TextColor3 = theme.subtext,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = b,
		})
		if isLast then
			create("TextLabel", {
				Size = UDim2.new(1, -12, 0, 14),
				Position = UDim2.new(0, 6, 1, -20),
				BackgroundTransparency = 1,
				Text = "ultimo usado",
				TextColor3 = theme.accent,
				Font = Enum.Font.GothamMedium,
				TextSize = 10,
				Parent = b,
			})
		end

		b.MouseEnter:Connect(function()
			if picked then return end
			tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover })
			tween(edge, 0.12, { Color = theme.accent, Transparency = 0 })
		end)
		b.MouseLeave:Connect(function()
			if picked then return end
			tween(b, 0.12, { BackgroundColor3 = theme.surface })
			if not isLast then
				tween(edge, 0.12, { Color = theme.stroke, Transparency = 0.3 })
			end
		end)
		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true
			genv.L7NS_PLATFORM = opt.id
			settings.platform = opt.id
			writeJson(settingsPath, settings)
			tween(card, 0.3, { GroupTransparency = 1 })
			task.wait(0.35)
			gui:Destroy()
			genv.UIPlatformGui = nil
			onPick(opt.id)
		end)
	end

	tween(card, 0.4, { GroupTransparency = 0 })
	tween(card, 0.4, { Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2) }, Enum.EasingStyle.Quint)
end

--// Tela 3: escolha do jogo (carregamento)
function UI.Loader(onPick: (string) -> ())
	local genv = genvTable()
	if genv.UILoaderGui then
		pcall(function() genv.UILoaderGui:Destroy() end)
	end

	local gui = create("ScreenGui", {
		Name = "L7NS_Loader",
		ResetOnSpawn = false,
		DisplayOrder = 100,
		IgnoreGuiInset = true,
	})
	gui.Parent = getParent()
	genv.UILoaderGui = gui

	create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	local cardW = math.clamp(vp.X - 24, 300, 360)
	local cardH = math.clamp(vp.Y - 16, 300, 430)

	local card = create("CanvasGroup", {
		Size = UDim2.fromOffset(cardW, cardH),
		Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2 + 10),
		BackgroundColor3 = theme.bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = gui,
	}, {
		corner(14),
		stroke(theme.stroke, 1, 0),
		gradient(Color3.fromRGB(16, 19, 30), Color3.fromRGB(9, 11, 17), 90),
	})

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	}, { gradient(theme.accent, theme.accent2, 0) })

	create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 18),
		Position = UDim2.fromOffset(20, 14),
		BackgroundTransparency = 1,
		RichText = true,
		Text = '<b><font color="#' .. theme.accent:ToHex() .. '">L7NS</font>_HUB</b>',
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local title = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 26),
		Position = UDim2.fromOffset(20, 34),
		BackgroundTransparency = 1,
		Text = "Selecione o jogo",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local sub = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 16),
		Position = UDim2.fromOffset(20, 62),
		BackgroundTransparency = 1,
		Text = "Detectando jogo...",
		TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = card,
	})

	local bar = create("Frame", {
		Size = UDim2.new(1, -40, 0, 8),
		Position = UDim2.new(0, 20, 1, -40),
		BackgroundColor3 = theme.surface,
		BorderSizePixel = 0,
		Visible = false,
		Parent = card,
	}, { corner(4) })
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = bar,
	}, { corner(4), gradient(theme.accent, theme.accent2, 0) })

	local picked = false
	local buttons = {}
	local strokes = {}
	local names = { "Dropzone", "Projeto Delta", "Murder Mystery 2", "Bed Wars", "Universal" }
	local btnH = math.clamp((cardH - 100) / 5 - 8, 30, 46)

	for i, name in ipairs(names) do
		local edge = stroke(theme.stroke, 1, 0.3)
		local b = create("TextButton", {
			Size = UDim2.new(1, -40, 0, btnH),
			Position = UDim2.fromOffset(20, 90 + (i - 1) * (btnH + 8)),
			BackgroundColor3 = theme.surface,
			Text = name,
			TextColor3 = theme.text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			AutoButtonColor = false,
			Parent = card,
		}, { corner(10), edge })
		buttons[name] = b
		strokes[name] = edge

		b.MouseEnter:Connect(function()
			if not picked then tween(b, 0.12, { BackgroundColor3 = theme.surfaceHover }) end
		end)
		b.MouseLeave:Connect(function()
			if not picked then tween(b, 0.12, { BackgroundColor3 = theme.surface }) end
		end)
		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true
			for _, other in pairs(buttons) do
				other.Visible = false
			end
			sub.Visible = false
			title.Text = "Carregando " .. name .. "..."
			bar.Visible = true
			tween(fill, 0.9, { Size = UDim2.fromScale(1, 1) })
			task.wait(0.95)
			gui:Destroy()
			genv.UILoaderGui = nil
			onPick(name)
		end)
	end

	tween(card, 0.4, { GroupTransparency = 0 })
	tween(card, 0.4, { Position = UDim2.new(0.5, -cardW / 2, 0.5, -cardH / 2) }, Enum.EasingStyle.Quint)

	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
		end)
		if not gui.Parent then return end

		local gameName = ok and info and info.Name or nil
		local suggestion = "Universal"
		if gameName then
			local lower = string.lower(gameName)
			if string.find(lower, "bed", 1, true) and string.find(lower, "war", 1, true) then
				suggestion = "Bed Wars"
			elseif string.find(lower, "delta", 1, true) then
				suggestion = "Projeto Delta"
			elseif string.find(lower, "murder", 1, true) or string.find(lower, "mm2", 1, true) then
				suggestion = "Murder Mystery 2"
			elseif string.find(lower, "drop", 1, true) then
				suggestion = "Dropzone"
			end
		end

		sub.Text = gameName and ("Jogo atual: " .. gameName) or "Nao foi possivel detectar o jogo"
		strokes[suggestion].Color = theme.accent
		strokes[suggestion].Thickness = 2
		strokes[suggestion].Transparency = 0
		buttons[suggestion].Text = suggestion .. "  (sugerido)"
	end)
end


--// ESP (Drawing API)
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

local hasDrawing = typeof(Drawing) == "table" and Drawing.new ~= nil

local esp = {
	OffsetX = 0,
	OffsetY = 0,
	MaxNPCs = 40,
	Username = false,
	Enabled = false,
	ShowPlayers = true,
	ShowRobots = true,
	ShowBosses = true,
	ShowFriendly = false,
	QuestOn = false,
	Box = true,
	Name = true,
	Distance = true,
	Health = true,
	Skeleton = false,
	TeamCheck = false,
	MaxDistance = 1000,
	Color = Color3.fromRGB(255, 255, 255),
	RobotColor = Color3.fromRGB(255, 140, 0),
	BossColor = Color3.fromRGB(255, 50, 50),
	FriendlyColor = Color3.fromRGB(80, 220, 200),
	QuestColor = Color3.fromRGB(255, 220, 70),
}

local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
	{ "Head", "Torso" },
	{ "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

--// Perfil do jogo selecionado
local profile = {
	classify = false,
	robotsLabel = "Robos (IA)",
	npcTag = "[ROBO]",
	bossKeywords = { "boss", "chefe", "warlord" },
	bossMinHealth = 300,
	roleOf = false,
	noNPC = false,
	gunESP = false,
	loot = false,
	aimSoft = false,
	teamDefault = false,
}
local questTargets = {}
local npcKindCache = setmetatable({}, { __mode = "k" })

-- "friendly" = NPC interativo (tem ProximityPrompt), "boss" = nome/vida de chefe, "bandit" = demais
local function npcKind(model: Model): string
	if not profile.classify then return "bandit" end

	local cached = npcKindCache[model]
	local now = os.clock()
	if cached and now - cached.t < 5 then
		return cached.kind
	end

	local kind = "bandit"
	if model:FindFirstChildWhichIsA("ProximityPrompt", true) then
		kind = "friendly"
	else
		local hum = model:FindFirstChildOfClass("Humanoid")
		local lname = string.lower(model.Name)
		local boss = hum ~= nil and hum.MaxHealth >= profile.bossMinHealth
		if not boss then
			for _, kw in ipairs(profile.bossKeywords) do
				if string.find(lname, kw, 1, true) then
					boss = true
					break
				end
			end
		end
		if boss then kind = "boss" end
	end

	npcKindCache[model] = { kind = kind, t = now }
	return kind
end

local function npcLabelName(model: Model, hum: Humanoid?): string
	local n = (hum and hum.DisplayName ~= "" and hum.DisplayName) or model.Name
	return (string.gsub(n, "_", " "))
end

--// Robos (IA): modelos com Humanoid que nao pertencem a nenhum jogador
local npcs = {}
local npcCallbacks = { added = nil, removed = nil }

local function isNPCModel(model: Instance): boolean
	return model:IsA("Model")
		and model ~= localPlayer.Character
		and Players:GetPlayerFromCharacter(model) == nil
end

local function registerNPC(model: Instance?)
	if not model or npcs[model] or not isNPCModel(model) then return end
	npcs[model] = true
	if npcCallbacks.added then npcCallbacks.added(model) end
end

local function unregisterNPC(model: Instance)
	if not npcs[model] then return end
	npcs[model] = nil
	if npcCallbacks.removed then npcCallbacks.removed(model) end
end

--// Percorre uma arvore sem montar uma tabela gigante (evita estouro de memoria no celular)
local function scanTree(root: Instance, fn: (Instance) -> ())
	local stack = { root }
	local n = 0
	while #stack > 0 do
		local inst = table.remove(stack)
		for _, child in ipairs(inst:GetChildren()) do
			fn(child)
			stack[#stack + 1] = child
		end
		n += 1
		if n % 300 == 0 then task.wait() end
	end
end

local function copyText(text: string)
	print(text)
	if setclipboard then pcall(setclipboard, text) end
end

local function startNPCTracking(window)
	task.spawn(function()
		scanTree(workspace, function(d)
			if d.ClassName == "Humanoid" then
				registerNPC(d.Parent)
			end
		end)
	end)

	table.insert(window.connections, workspace.DescendantAdded:Connect(function(d)
		if d.ClassName == "Humanoid" then
			task.defer(function()
				registerNPC(d.Parent)
			end)
		end
	end))

	table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
		if d.ClassName == "Humanoid" and d.Parent then
			unregisterNPC(d.Parent)
		end
	end))

	table.insert(window.cleanups, function()
		npcs = {}
		npcCallbacks.added = nil
		npcCallbacks.removed = nil
	end)
end

--// Time: tenta Team, TeamColor e atributos/valores comuns (squad, party...)
local TEAM_KEYS = { "Team", "team", "TeamName", "TeamId", "Squad", "squad", "SquadId", "Party", "Faction" }

local function teamKey(p: Player): any
	if p.Team ~= nil then return p.Team end
	if not p.Neutral then return p.TeamColor end
	for _, k in ipairs(TEAM_KEYS) do
		local v = p:GetAttribute(k)
		if v ~= nil then return k .. ":" .. tostring(v) end
		local child = p:FindFirstChild(k)
		if child and child:IsA("ValueBase") then return k .. ":" .. tostring((child :: any).Value) end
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

local function sameTeam(p: Player): boolean
	local a = teamKey(localPlayer)
	if a == nil then return false end
	return a == teamKey(p)
end

--// Objetos de desenho (chave = Player ou Model de IA). Os desenhos so existem enquanto aparecem.
local objects = {}
local DRAW_FIELDS = { "box", "name", "healthBg", "health", "headCircle" }

local function newDrawing(class: string, props: {[string]: any})
	local ok, d = pcall(Drawing.new, class)
	if not ok or not d then return nil end
	for k, v in pairs(props) do
		d[k] = v
	end
	return d
end

local function createObject(key: Instance)
	if objects[key] then return end
	objects[key] = { isNPC = key:IsA("Model"), bones = {}, lastShown = 0, shown = false }
end

local function ensureDrawings(obj): boolean
	if obj.box then return true end
	obj.box = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false })
	obj.name = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
	obj.healthBg = newDrawing("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Visible = false })
	obj.health = newDrawing("Line", { Thickness = 1, Visible = false })
	obj.headCircle = newDrawing("Circle", { Thickness = 2, NumSides = 20, Filled = false, Visible = false })
	return obj.box ~= nil
end

local function hideObject(obj)
	for _, f in ipairs(DRAW_FIELDS) do
		if obj[f] then obj[f].Visible = false end
	end
	for _, line in ipairs(obj.bones) do
		line.Visible = false
	end
end

local function releaseDrawings(obj)
	for _, f in ipairs(DRAW_FIELDS) do
		if obj[f] then
			pcall(function() obj[f]:Remove() end)
			obj[f] = nil
		end
	end
	for _, line in ipairs(obj.bones) do
		pcall(function() line:Remove() end)
	end
	obj.bones = {}
	obj.shown = false
end

local function removeObject(key: Instance)
	local obj = objects[key]
	if not obj then return end
	releaseDrawings(obj)
	objects[key] = nil
end

local ROLE_COLORS = {
	innocent = Color3.fromRGB(60, 220, 90),
	killer = Color3.fromRGB(255, 50, 50),
	sheriff = Color3.fromRGB(60, 130, 255),
}
local ROLE_TAGS = { innocent = "[INOCENTE]", killer = "[KILLER]", sheriff = "[XERIFE]" }
esp.Roles = { innocent = true, killer = true, sheriff = true }

--// Projecao com ajuste manual (calibra o ESP se o executor desenhar deslocado)
local function toScreen(pos: Vector3): (Vector2, boolean, number)
	local v, on = camera:WorldToViewportPoint(pos)
	return Vector2.new(v.X + esp.OffsetX, v.Y + esp.OffsetY), on, v.Z
end

--// Esqueleto completo: usa as juntas (Motor6D) reais do personagem
local function getBoneList(obj, char: Model, hum: Humanoid)
	local now = os.clock()
	if obj.boneChar == char and obj.boneList and now - obj.boneTime < 2 then
		return obj.boneList
	end
	local list = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d.ClassName == "Motor6D" then
			local p0, p1 = d.Part0, d.Part1
			if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart")
				and p0.Name ~= "HumanoidRootPart" and p0.Name ~= "Handle" and p1.Name ~= "Handle"
				and not p1:FindFirstAncestorOfClass("Accessory")
				and not p1:FindFirstAncestorOfClass("Tool") then
				list[#list + 1] = { p0, p1 }
				if #list >= 24 then break end
			end
		end
	end
	if #list < 4 then
		local set = hum.RigType == Enum.HumanoidRigType.R15 and R15_BONES or R6_BONES
		for _, pair in ipairs(set) do
			local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
			if a and b then list[#list + 1] = { a, b } end
		end
	end
	obj.boneChar, obj.boneList, obj.boneTime = char, list, now
	return list
end

--// Limite de IAs desenhadas ao mesmo tempo (mais leve, evita crash em mapas com muitos bots)
local allowedNPC = {}
local allowedAt = 0

local function refreshAllowed(camPos: Vector3)
	allowedAt = os.clock()
	local list = {}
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
	for i = 1, math.min(#list, esp.MaxNPCs) do
		allowedNPC[list[i][1]] = true
	end
end

local function drawEntity(key: Instance, obj, camPos: Vector3): boolean
	local isNPC = obj.isNPC
	local char: Model?
	local kind = "player"
	local quest = nil
	local role = nil

	if isNPC then
		if not isNPCModel(key) or not key:IsDescendantOf(workspace) then
			unregisterNPC(key)
			removeObject(key)
			return false
		end
		kind = npcKind(key)
		quest = esp.QuestOn and questTargets[key] or nil
		if not quest then
			if not esp.Enabled then return false end
			if not allowedNPC[key] then return false end
			if kind == "boss" then
				if not esp.ShowBosses then return false end
			elseif kind == "friendly" then
				if not esp.ShowFriendly then return false end
			elseif not esp.ShowRobots then
				return false
			end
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

	local color = esp.Color
	local tag = nil
	if isNPC then
		if quest then
			color = esp.QuestColor
			tag = "[QUEST] " .. npcLabelName(key, hum)
		elseif kind == "boss" then
			color = esp.BossColor
			tag = "[BOSS] " .. npcLabelName(key, hum)
		elseif kind == "friendly" then
			color = esp.FriendlyColor
			tag = "[NPC] " .. npcLabelName(key, hum)
		else
			color = esp.RobotColor
			tag = profile.npcTag
		end
	end
	if role then color = ROLE_COLORS[role] end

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
		if isNPC then
			label = tag
		else
			local shown = key.DisplayName
			if esp.Username and key.Name ~= key.DisplayName then shown = shown .. " (@" .. key.Name .. ")" end
			label = role and (ROLE_TAGS[role] .. " " .. shown) or shown
		end
	end
	if esp.Distance then
		label = label .. " [" .. math.floor(dist) .. "m]"
	end
	obj.name.Text = label
	obj.name.Position = Vector2.new(rootPos.X, y - 16)
	obj.name.Color = color
	obj.name.Visible = label ~= ""

	if esp.Health then
		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		obj.healthBg.From = Vector2.new(x - 5, y + height + 1)
		obj.healthBg.To = Vector2.new(x - 5, y - 1)
		obj.healthBg.Visible = true
		obj.health.From = Vector2.new(x - 5, y + height)
		obj.health.To = Vector2.new(x - 5, y + height - height * ratio)
		obj.health.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), ratio)
		obj.health.Visible = true
	else
		obj.healthBg.Visible = false
		obj.health.Visible = false
	end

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
					line.From = a
					line.To = b
					line.Color = color
					line.Visible = true
				else
					line.Visible = false
				end
			else
				line.Visible = false
			end
		end
		for i = #list + 1, #bones do
			bones[i].Visible = false
		end

		-- cabeca um pouco maior para dar mais visibilidade ao boneco
		local hp, _, hz = toScreen(head.Position)
		if hz > 0 then
			local up = toScreen(head.Position + camera.CFrame.UpVector * (head.Size.Y * 0.65))
			obj.headCircle.Position = hp
			obj.headCircle.Radius = math.max((hp - up).Magnitude, 3)
			obj.headCircle.Color = color
			obj.headCircle.Visible = true
		else
			obj.headCircle.Visible = false
		end
	else
		obj.headCircle.Visible = false
		for _, line in ipairs(bones) do
			line.Visible = false
		end
	end

	return true
end

local espWasOn = false

local function updateESP()
	camera = workspace.CurrentCamera
	if not camera then return end

	if not esp.Enabled and not esp.QuestOn then
		if espWasOn then
			for _, obj in pairs(objects) do
				hideObject(obj)
				obj.shown = false
			end
			espWasOn = false
		end
		return
	end
	espWasOn = true

	local now = os.clock()
	local camPos = camera.CFrame.Position
	if now - allowedAt > 0.3 then
		refreshAllowed(camPos)
	end

	for key, obj in pairs(objects) do
		if drawEntity(key, obj, camPos) then
			obj.shown = true
			obj.lastShown = now
		elseif obj.shown then
			hideObject(obj)
			obj.shown = false
		elseif obj.box and now - obj.lastShown > 4 then
			releaseDrawings(obj)
		end
	end
end

local function startESP(window)
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer then createObject(player) end
	end
	for model in pairs(npcs) do
		createObject(model)
	end

	npcCallbacks.added = createObject
	npcCallbacks.removed = removeObject

	table.insert(window.connections, Players.PlayerAdded:Connect(function(player)
		if player ~= localPlayer then createObject(player) end
	end))
	table.insert(window.connections, Players.PlayerRemoving:Connect(removeObject))

	-- roda DEPOIS da camera do jogo e do aimbot: o ESP fica exatamente em cima do personagem
	pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
	RunService:BindToRenderStep("L7NSESP", Enum.RenderPriority.Last.Value + 1, function()
		pcall(updateESP)
	end)

	table.insert(window.cleanups, function()
		pcall(function() RunService:UnbindFromRenderStep("L7NSESP") end)
		for key in pairs(objects) do
			removeObject(key)
		end
	end)
end

--// ---------------------------------------------------------------
--// Missao / Scanner / Extras
--// ---------------------------------------------------------------
local QUEST_WORDS = { "quest", "mission", "missao", "missão", "task", "tarefa", "objetivo", "objective" }

local function hasQuestWord(str: string): boolean
	local lower = string.lower(str)
	for _, w in ipairs(QUEST_WORDS) do
		if string.find(lower, w, 1, true) then
			return true
		end
	end
	return false
end

local function guiShown(obj: Instance, root: Instance): boolean
	local cur: Instance? = obj
	while cur and cur ~= root do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

local function isQuestRelated(d: Instance, root: Instance): boolean
	if hasQuestWord(d.Text) then return true end
	local cur = d.Parent
	while cur and cur ~= root do
		if hasQuestWord(cur.Name) then return true end
		cur = cur.Parent
	end
	return false
end

local function collectQuestTexts(ignore: Instance?): {string}
	local texts, seen = {}, {}
	local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not gui then return texts end

	for _, d in ipairs(gui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and #d.Text > 3
			and not (ignore and d:IsDescendantOf(ignore))
			and guiShown(d, gui) and isQuestRelated(d, gui) then
			local t = string.gsub(d.Text, "<[^>]+>", "")
			t = string.gsub(t, "%s+", " ")
			if not seen[t] then
				seen[t] = true
				table.insert(texts, t)
				if #texts >= 12 then break end
			end
		end
	end
	return texts
end

local function nameCandidates(model: Model): {string}
	local out = {}
	local function add(n: string)
		n = string.lower(n)
		if #n >= 3 then table.insert(out, n) end
	end
	add(model.Name)
	add((string.gsub(model.Name, "[_%-]+", " ")))
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and hum.DisplayName ~= "" then add(hum.DisplayName) end
	return out
end

local function buildQuestTab(window)
	local tab = window:Tab("Missao")
	local lines = {}
	local hudOn = true
	local conn

	local function setHud(texts: {string})
		if not hasDrawing then return end
		for i = 1, 6 do
			local d = lines[i]
			if not d then
				d = newDrawing("Text", {
					Size = 15,
					Outline = true,
					Color = esp.QuestColor,
					Visible = false,
				})
				lines[i] = d
			end
			if d then
				local t = hudOn and texts[i] or nil
				if t then
					d.Text = "[Missao] " .. (#t > 70 and (string.sub(t, 1, 70) .. "...") or t)
					d.Position = Vector2.new(24, 110 + (i - 1) * 18)
					d.Visible = true
				else
					d.Visible = false
				end
			end
		end
	end

	local lastTexts = {}
	local function refresh()
		local texts = collectQuestTexts(window.gui)
		lastTexts = texts
		table.clear(questTargets)

		for model in pairs(npcs) do
			local found = false
			for _, n in ipairs(nameCandidates(model)) do
				for _, t in ipairs(texts) do
					if string.find(string.lower(t), n, 1, true) then
						questTargets[model] = t
						found = true
						break
					end
				end
				if found then break end
			end
		end
		setHud(texts)
	end

	tab:Label("Le a missao atual na interface do jogo")
	tab:Toggle("Quest ESP (missao atual)", false, function(on)
		esp.QuestOn = on
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if on then
			pcall(refresh)
			local acc = 0
			conn = RunService.Heartbeat:Connect(function(dt)
				acc += dt
				if acc >= 3 then
					acc = 0
					pcall(refresh)
				end
			end)
		else
			table.clear(questTargets)
			setHud({})
		end
	end)
	tab:Toggle("Mostrar texto da missao na tela", true, function(on)
		hudOn = on
		setHud(lastTexts)
	end)
	tab:Button("Atualizar agora", function()
		pcall(refresh)
	end)

	table.insert(window.cleanups, function()
		esp.QuestOn = false
		if conn then conn:Disconnect() end
		table.clear(questTargets)
		for _, d in pairs(lines) do
			pcall(function() d:Remove() end)
		end
	end)
end

local function buildScannerTab(window)
	local tab = window:Tab("Scanner")
	local status = tab:Label("Saida: console + area de transferencia")

	local function emit(title: string, lines: {string})
		local text = title .. "\n" .. table.concat(lines, "\n")
		print(text)
		local copied = false
		if setclipboard then
			copied = pcall(setclipboard, text)
		end
		status.Text = title .. ": " .. #lines .. (copied and " itens (copiado)" or " itens (veja o console)")
	end

	tab:Button("Listar NPCs", function()
		local lines = {}
		local cam = workspace.CurrentCamera
		for model in pairs(npcs) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			local dist = (root and cam) and (root.Position - cam.CFrame.Position).Magnitude or -1
			table.insert(lines, string.format(
				"%s | tipo=%s | vida=%.0f/%.0f | prompt=%s | dist=%.0f | %s",
				model.Name, npcKind(model),
				hum and hum.Health or 0, hum and hum.MaxHealth or 0,
				tostring(model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil),
				dist, model:GetFullName()
			))
			if #lines >= 150 then break end
		end
		emit("NPCs", lines)
	end)

	tab:Button("Listar textos de missao", function()
		emit("Textos de missao", collectQuestTexts(window.gui))
	end)

	tab:Button("Listar remotes", function()
		local lines = {}
		for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				table.insert(lines, d.ClassName .. " | " .. d:GetFullName())
				if #lines >= 300 then break end
			end
		end
		emit("Remotes", lines)
	end)
end

--// Sem dano de queda (bloqueia o aviso de queda enviado ao servidor)
local function ensureFallHook()
	local genv = (getgenv and getgenv()) or _G
	local state = genv.UIFallState
	if state then return state end

	state = { enabled = false }
	genv.UIFallState = state

	if hookmetamethod and checkcaller and getnamecallmethod then
		local wrap = newcclosure or function(f) return f end
		local old
		old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			if state.enabled and not checkcaller() then
				local method = getnamecallmethod()
				if method == "FireServer" or method == "InvokeServer" then
					local ok, name = pcall(function() return string.lower(self.Name) end)
					if ok and string.find(name, "fall", 1, true) then
						return nil
					end
					if setnamecallmethod then setnamecallmethod(method) end
				end
			end
			return old(self, ...)
		end))
	end
	return state
end

local function addNoFall(tab, window)
	if not (hookmetamethod and checkcaller and getnamecallmethod) then
		tab:Label("Sem dano de queda: executor sem hookmetamethod")
		return
	end
	local state = ensureFallHook()
	tab:Toggle("Sem dano de queda", false, function(on)
		state.enabled = on
	end)
	table.insert(window.cleanups, function()
		state.enabled = false
	end)
end

--// Extras do perfil Universal
local function addUniversalExtras(tab, window)
	-- Fullbright
	local fbOriginal, fbConn
	local function applyFullbright()
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
	end
	local function restoreFullbright()
		if fbConn then
			fbConn:Disconnect()
			fbConn = nil
		end
		if fbOriginal then
			for k, v in pairs(fbOriginal) do
				pcall(function() Lighting[k] = v end)
			end
			fbOriginal = nil
		end
	end

	tab:Toggle("Fullbright", false, function(on)
		if on then
			if not fbOriginal then
				fbOriginal = {
					Brightness = Lighting.Brightness,
					ClockTime = Lighting.ClockTime,
					GlobalShadows = Lighting.GlobalShadows,
					Ambient = Lighting.Ambient,
					OutdoorAmbient = Lighting.OutdoorAmbient,
				}
			end
			applyFullbright()
			if not fbConn then
				local acc = 0
				fbConn = RunService.Heartbeat:Connect(function(dt)
					acc += dt
					if acc >= 0.5 then
						acc = 0
						pcall(applyFullbright)
					end
				end)
			end
		else
			restoreFullbright()
		end
	end)

	-- Anti-AFK
	local afkConn
	tab:Toggle("Anti-AFK", false, function(on)
		if afkConn then
			afkConn:Disconnect()
			afkConn = nil
		end
		if on then
			local VirtualUser = game:GetService("VirtualUser")
			afkConn = localPlayer.Idled:Connect(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end
	end)

	table.insert(window.cleanups, function()
		restoreFullbright()
		if afkConn then afkConn:Disconnect() end
	end)
end

--// ---------------------------------------------------------------
--// Camera, movimento, auto click, loot, MM2 e otimizacao
--// ---------------------------------------------------------------
local function makeLabelPool(color: Color3)
	local pool, used = {}, 0
	local api = {}

	function api.begin()
		used = 0
	end

	function api.put(text: string, pos: Vector2)
		used += 1
		local t = pool[used]
		if not t then
			t = newDrawing("Text", { Size = 14, Center = true, Outline = true, Visible = false, Color = color })
			if not t then
				used -= 1
				return
			end
			pool[used] = t
		end
		t.Text = text
		t.Position = pos
		t.Visible = true
	end

	function api.finish()
		for i = used + 1, #pool do
			pool[i].Visible = false
		end
	end

	function api.clear()
		for i = 1, #pool do
			local t = pool[i]
			pcall(function() t:Remove() end)
		end
		pool, used = {}, 0
	end

	return api
end

local function instancePosition(inst: Instance): Vector3?
	local p = inst.Parent
	if p and p:IsA("BasePart") then return p.Position end
	if p and p:IsA("Attachment") then return p.WorldPosition end
	if p and p:IsA("Model") then return p:GetPivot().Position end
	return nil
end

--// Camera: campo de visao (max 120, limite da Roblox) e zoom (ate 300)
local function addCameraTools(tab, window)
	local fovValue = 90
	local fovOriginal, fovConn

	local function restoreFov()
		if fovConn then
			fovConn:Disconnect()
			fovConn = nil
		end
		if fovOriginal and workspace.CurrentCamera then
			workspace.CurrentCamera.FieldOfView = fovOriginal
		end
		fovOriginal = nil
	end

	tab:Slider("Campo de visao (max 120)", 40, 120, 90, function(v) fovValue = v end)
	tab:Toggle("Mudar campo de visao", false, function(on)
		if on then
			local cam = workspace.CurrentCamera
			if cam and not fovOriginal then fovOriginal = cam.FieldOfView end
			if not fovConn then
				fovConn = RunService.RenderStepped:Connect(function()
					local c = workspace.CurrentCamera
					if c then c.FieldOfView = fovValue end
				end)
			end
		else
			restoreFov()
		end
	end)

	local zoomValue = 300
	local zoomOriginal
	tab:Slider("Zoom da camera (max 300)", 20, 300, 300, function(v)
		zoomValue = v
		if zoomOriginal then localPlayer.CameraMaxZoomDistance = v end
	end)
	tab:Toggle("Liberar zoom da camera", false, function(on)
		if on then
			zoomOriginal = zoomOriginal or localPlayer.CameraMaxZoomDistance
			localPlayer.CameraMaxZoomDistance = zoomValue
		elseif zoomOriginal then
			localPlayer.CameraMaxZoomDistance = zoomOriginal
			zoomOriginal = nil
		end
	end)

	table.insert(window.cleanups, function()
		restoreFov()
		if zoomOriginal then
			localPlayer.CameraMaxZoomDistance = zoomOriginal
			zoomOriginal = nil
		end
	end)
end

--// Noclip (disponivel em todos os perfis)
local function addNoclip(tab, window)
	local noclipConn
	local original = setmetatable({}, { __mode = "k" })

	local function restoreNoclip()
		if noclipConn then
			noclipConn:Disconnect()
			noclipConn = nil
		end
		for part in pairs(original) do
			if part.Parent then part.CanCollide = true end
			original[part] = nil
		end
	end

	tab:Toggle("Noclip (atravessar paredes)", false, function(on)
		restoreNoclip()
		if not on then return end
		noclipConn = RunService.Stepped:Connect(function()
			local char = localPlayer.Character
			if not char then return end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					original[part] = true
					part.CanCollide = false
				end
			end
		end)
	end)

	table.insert(window.cleanups, restoreNoclip)
end

--// Movimento: fly e velocidade
local function addMovement(tab, window)
	-- Fly
	local flySpeed = 80
	local flyConn, flyVelocity

	local function stopFly()
		if flyConn then
			flyConn:Disconnect()
			flyConn = nil
		end
		if flyVelocity then
			flyVelocity:Destroy()
			flyVelocity = nil
		end
		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
	end

	tab:Slider("Velocidade do fly", 20, 300, 80, function(v) flySpeed = v end)
	tab:Toggle("Fly (voar)", false, function(on)
		stopFly()
		if not on then return end
		flyConn = RunService.Heartbeat:Connect(function()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local cam = workspace.CurrentCamera
			if not (hum and root and cam) then return end

			if not flyVelocity or flyVelocity.Parent ~= root then
				if flyVelocity then flyVelocity:Destroy() end
				flyVelocity = Instance.new("BodyVelocity")
				flyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
				flyVelocity.Velocity = Vector3.zero
				flyVelocity.Parent = root
			end
			hum.PlatformStand = true

			-- direcao = joystick/WASD relativo a camera (olhar para cima sobe)
			local localMove = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
			local dir = cam.CFrame.LookVector * (-localMove.Z) + cam.CFrame.RightVector * localMove.X
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
			flyVelocity.Velocity = dir * flySpeed
		end)
	end)

	-- Velocidade de movimento
	local speedValue = 50
	local speedConn
	local speedOriginal

	local function restoreSpeed()
		if speedConn then
			speedConn:Disconnect()
			speedConn = nil
		end
		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = speedOriginal or 16 end
		speedOriginal = nil
	end

	tab:Slider("Velocidade de movimento", 16, 300, 50, function(v) speedValue = v end)
	tab:Toggle("Velocidade", false, function(on)
		restoreSpeed()
		if not on then return end
		speedConn = RunService.Heartbeat:Connect(function()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if speedOriginal == nil and hum.WalkSpeed ~= speedValue then
					speedOriginal = hum.WalkSpeed
				end
				hum.WalkSpeed = speedValue
			end
		end)
	end)

	table.insert(window.cleanups, function()
		stopFly()
		restoreSpeed()
	end)
end

--// Auto click (jogos de farm) - marcador na tela: voce arrasta, ele clica ali
local function addAutoClick(window)
	local tab = window:Tab("AutoClick")
	local ac = {
		Enabled = false,
		Running = false,
		CPS = 12,
		Mode = 4,
		Range = 15,
		Button = nil,
		Clicks = 0,
		Problem = "",
	}
	local modes = { "Ferramenta", "Botao da tela", "Prompts/Clicks perto", "Marcador na tela" }
	local VIM = nil
	pcall(function() VIM = game:GetService("VirtualInputManager") end)
	local GuiService = game:GetService("GuiService")
	local picking = false
	local dragging = false
	local acc = 0
	local statusAcc = 0
	local prompts, clicks = nil, nil
	local acToggle

	--// Marcador arrastavel (o anel fica livre para o toque passar para o jogo)
	local marker = create("Frame", {
		Name = "ClickMarker",
		Size = UDim2.fromOffset(64, 64),
		BackgroundTransparency = 0.82,
		BackgroundColor3 = theme.accent,
		BorderSizePixel = 0,
		Visible = false,
		Active = false,
		ZIndex = 20,
		Parent = window.gui,
	}, { corner(32), stroke(theme.accent, 2, 0) })

	create("Frame", {
		Size = UDim2.fromOffset(8, 8),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = theme.text,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 21,
		Parent = marker,
	}, { corner(4) })

	local panel = create("Frame", {
		Size = UDim2.fromOffset(158, 30),
		Position = UDim2.new(0.5, -79, 1, 10),
		BackgroundColor3 = theme.panel,
		BorderSizePixel = 0,
		ZIndex = 22,
		Parent = marker,
	}, { corner(10), stroke(theme.accent, 1, 0.2) })

	local function panelButton(text: string, x: number, w: number)
		return create("TextButton", {
			Size = UDim2.fromOffset(w, 22),
			Position = UDim2.fromOffset(x, 4),
			BackgroundColor3 = theme.surface,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 23,
			Parent = panel,
		}, { corner(6) })
	end

	local gripBtn = panelButton("MOVER", 4, 52)
	local runBtn = panelButton("INICIAR", 60, 60)
	local closeBtn = panelButton("X", 124, 30)

	local function markerCenter(): Vector2
		return marker.AbsolutePosition + marker.AbsoluteSize / 2
	end

	local function placeMarkerDefault()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
		marker.Position = UDim2.fromOffset(vp.X / 2 - 32, vp.Y / 2 - 60)
	end

	local function setRunning(on: boolean)
		ac.Running = on
		runBtn.Text = on and "PARAR" or "INICIAR"
		runBtn.BackgroundColor3 = on and theme.danger or theme.surface
		marker.BackgroundTransparency = on and 0.6 or 0.82
	end

	local function refreshMarker()
		local show = ac.Enabled and ac.Mode == 4
		marker.Visible = show
		if not show then setRunning(false) end
	end

	table.insert(window.connections, runBtn.MouseButton1Click:Connect(function()
		setRunning(not ac.Running)
	end))
	table.insert(window.connections, closeBtn.MouseButton1Click:Connect(function()
		if acToggle then acToggle:Set(false) end
	end))

	-- arrastar pelo botao MOVER (clique pausado enquanto arrasta)
	table.insert(window.connections, gripBtn.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end

		dragging = true
		local startPos = input.Position
		local origin = marker.AbsolutePosition
		local moveConn, endConn
		moveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed == input or changed.UserInputType == Enum.UserInputType.MouseMovement then
				local p = changed.Position
				marker.Position = UDim2.fromOffset(
					origin.X + (p.X - startPos.X),
					origin.Y + (p.Y - startPos.Y)
				)
			end
		end)
		endConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				moveConn:Disconnect()
				endConn:Disconnect()
			end
		end)
	end))

	local function startInteractTracking()
		if prompts then return end
		prompts, clicks = {}, {}
		local function reg(d: Instance)
			local c = d.ClassName
			if c == "ProximityPrompt" then
				prompts[d] = true
			elseif c == "ClickDetector" then
				clicks[d] = true
			end
		end
		task.spawn(function()
			scanTree(workspace, reg)
		end)
		table.insert(window.connections, workspace.DescendantAdded:Connect(reg))
		table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
			prompts[d] = nil
			clicks[d] = nil
		end))
	end

	-- toque/clique real na tela (coordenadas da tela cheia, ja que a GUI ignora o inset)
	local function tapAt(p: Vector2): boolean
		if not VIM then return false end
		if UserInputService.TouchEnabled then
			local ok = pcall(function()
				VIM:SendTouchEvent(1, 0, p.X, p.Y)
				VIM:SendTouchEvent(1, 2, p.X, p.Y)
			end)
			if ok then return true end
		end
		return (pcall(function()
			VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
			VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
		end))
	end

	local function pressButton(btn: GuiButton): boolean
		local fired = false
		if getconnections then
			local ok, conns = pcall(getconnections, btn.MouseButton1Click)
			if not ok or not conns or #conns == 0 then
				ok, conns = pcall(getconnections, btn.Activated)
			end
			if ok and conns then
				for _, c in ipairs(conns) do
					if pcall(function() c:Fire() end) then fired = true end
				end
			end
		end
		if not fired then
			local center = btn.AbsolutePosition + btn.AbsoluteSize / 2 + GuiService:GetGuiInset()
			fired = tapAt(center)
		end
		return fired
	end

	local function doClick()
		local mode = ac.Mode
		ac.Problem = ""

		if mode == 1 then
			local char = localPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then
				tool:Activate()
				ac.Clicks += 1
			else
				ac.Problem = "equipe uma ferramenta"
			end

		elseif mode == 2 then
			local btn = ac.Button
			if btn and btn.Parent then
				if pressButton(btn) then
					ac.Clicks += 1
				else
					ac.Problem = "nao consegui clicar no botao"
				end
			else
				ac.Problem = "escolha um botao (Escolher botao)"
			end

		elseif mode == 3 then
			local char = localPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (root and prompts and clicks) then return end
			if not fireproximityprompt and not fireclickdetector then
				ac.Problem = "executor sem fireproximityprompt"
				return
			end
			local count = 0
			for prompt in pairs(prompts) do
				if count >= 5 then break end
				if fireproximityprompt and prompt.Enabled then
					local pos = instancePosition(prompt)
					if pos and (pos - root.Position).Magnitude <= ac.Range then
						count += 1
						pcall(fireproximityprompt, prompt)
					end
				end
			end
			for detector in pairs(clicks) do
				if count >= 5 then break end
				if fireclickdetector then
					local pos = instancePosition(detector)
					if pos and (pos - root.Position).Magnitude <= ac.Range then
						count += 1
						pcall(fireclickdetector, detector)
					end
				end
			end
			if count > 0 then
				ac.Clicks += count
			else
				ac.Problem = "nada interagivel por perto"
			end

		elseif mode == 4 then
			if not ac.Running or dragging then return end
			if tapAt(markerCenter()) then
				ac.Clicks += 1
			else
				ac.Problem = "executor sem VirtualInputManager"
			end
		end
	end

	-- o auto click nao e salvo: nao deve ligar sozinho ao entrar
	acToggle = tab:Toggle("Auto click", false, function(on)
		ac.Enabled = on
		acc = 0
		if on and ac.Mode == 3 then startInteractTracking() end
		if on and ac.Mode == 4 then
			placeMarkerDefault()
			window:SetVisible(false) -- libera a tela para voce posicionar o marcador
		end
		refreshMarker()
	end, true)

	tab:Slider("Cliques por segundo", 1, 30, 12, function(v) ac.CPS = v end)
	tab:Slider("Alcance (modo prompts)", 5, 50, 15, function(v) ac.Range = v end)

	local statusLabel = tab:Label("")
	statusLabel.Size = UDim2.new(1, -8, 0, 54)
	statusLabel.TextWrapped = true
	statusLabel.TextYAlignment = Enum.TextYAlignment.Top

	local function targetText(): string
		if ac.Mode == 2 then
			return ac.Button and ("Botao: " .. ac.Button.Name) or "Botao: nenhum"
		elseif ac.Mode == 4 then
			return ac.Enabled and (ac.Running and "clicando no marcador" or "mova o marcador e toque INICIAR")
				or "ligue o Auto click"
		end
		return ""
	end

	local function refreshStatus()
		statusLabel.Text = "Modo: " .. modes[ac.Mode] .. "  " .. targetText()
			.. "\nCliques enviados: " .. ac.Clicks
			.. (ac.Problem ~= "" and ("\nProblema: " .. ac.Problem) or "")
	end
	refreshStatus()

	tab:Button("Trocar modo", function()
		ac.Mode = ac.Mode % #modes + 1
		picking = false
		if ac.Mode == 3 and ac.Enabled then startInteractTracking() end
		if ac.Mode == 4 and ac.Enabled then placeMarkerDefault() end
		refreshMarker()
		refreshStatus()
	end)

	tab:Button("Escolher botao (so no modo Botao da tela)", function()
		if ac.Mode == 2 then
			picking = true
			statusLabel.Text = "Toque agora no botao do jogo..."
			window:SetVisible(false)
		else
			ac.Problem = "troque para o modo Botao da tela"
			refreshStatus()
		end
	end)

	tab:Button("Zerar contador", function()
		ac.Clicks = 0
		refreshStatus()
	end)

	table.insert(window.connections, UserInputService.InputBegan:Connect(function(input)
		if not picking then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		picking = false

		local pos = input.Position
		local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
		local found = nil
		if gui then
			for _, obj in ipairs(gui:GetGuiObjectsAtPosition(pos.X, pos.Y)) do
				if obj:IsA("GuiButton") and obj.Visible then
					found = obj
					break
				end
			end
		end
		ac.Button = found
		ac.Problem = found and "" or "nenhum botao ali, tente de novo"
		window:SetVisible(true)
		refreshStatus()
	end))

	table.insert(window.connections, RunService.Heartbeat:Connect(function(dt)
		statusAcc += dt
		if statusAcc >= 0.5 then
			statusAcc = 0
			if window.main.Visible then refreshStatus() end
		end

		if not ac.Enabled then return end
		acc += dt
		local interval = 1 / ac.CPS
		local runs = 0
		while acc >= interval and runs < 3 do
			acc -= interval
			runs += 1
			pcall(doClick)
		end
		if acc > interval * 3 then acc = 0 end
	end))

	table.insert(window.cleanups, function()
		ac.Enabled = false
		ac.Running = false
	end)
end

--// Loot ESP (itens no chao: prompts de pegar + Tools soltas)
local LOOT_WORDS = {
	"pegar", "pick", "take", "coletar", "collect", "loot", "grab",
	"equip", "equipar", "saquear", "search", "revistar", "open", "abrir",
}

local function addLootESP(tab, window)
	if not hasDrawing then
		tab:Label("Loot ESP: executor sem Drawing API")
		return
	end

	local loot = { Enabled = false, All = false, MaxDistance = 300 }
	local registry = {}
	local entries = {}
	local started = false
	local pool = makeLabelPool(Color3.fromRGB(255, 220, 70))

	local function isPickup(prompt: ProximityPrompt): boolean
		local lower = string.lower(prompt.ActionText .. " " .. prompt.ObjectText)
		for _, w in ipairs(LOOT_WORDS) do
			if string.find(lower, w, 1, true) then return true end
		end
		return false
	end

	local function describe(inst: Instance): (string?, Vector3?)
		if inst:IsA("ProximityPrompt") then
			local model = inst:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then return nil, nil end
			if not (loot.All or isPickup(inst)) then return nil, nil end
			local pos = instancePosition(inst)
			if not pos then return nil, nil end
			local p = inst.Parent
			local name = inst.ObjectText ~= "" and inst.ObjectText
				or (model and model.Name)
				or (p and p.Name)
				or "Item"
			return name, pos

		elseif inst:IsA("Tool") then
			local parent = inst.Parent
			if not parent or parent:IsA("Backpack") or parent:FindFirstChildOfClass("Humanoid") then
				return nil, nil
			end
			local handle = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
			if not handle then return nil, nil end
			return inst.Name, handle.Position
		end
		return nil, nil
	end

	local function rebuild()
		local list = {}
		for inst in pairs(registry) do
			if inst.Parent then
				local name, pos = describe(inst)
				if name and pos then
					table.insert(list, { name = name, pos = pos })
				end
			else
				registry[inst] = nil
			end
		end
		entries = list
	end

	local function start()
		if started then return end
		started = true
		scanTree(workspace, function(d)
			local c = d.ClassName
			if c == "ProximityPrompt" or c == "Tool" then registry[d] = true end
		end)
		if not window.gui then return end
		table.insert(window.connections, workspace.DescendantAdded:Connect(function(d)
			local c = d.ClassName
			if c == "ProximityPrompt" or c == "Tool" then registry[d] = true end
		end))
		table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
			registry[d] = nil
		end))
		pcall(rebuild)
	end

	local acc = 1.5
	local wasOn = false

	local function drawLoot(dt: number)
		if not loot.Enabled then
			if wasOn then
				pool.begin()
				pool.finish()
				wasOn = false
			end
			return
		end
		wasOn = true

		acc += dt
		if acc >= 1.5 then
			acc = 0
			rebuild()
		end

		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position

		pool.begin()
		local drawn = 0
		for _, e in ipairs(entries) do
			if drawn >= 40 then break end
			local d = (e.pos - camPos).Magnitude
			if d <= loot.MaxDistance then
				local sp, onScreen = cam:WorldToViewportPoint(e.pos)
				if onScreen then
					drawn += 1
					pool.put(e.name .. " [" .. math.floor(d) .. "m]", Vector2.new(sp.X, sp.Y))
				end
			end
		end
		pool.finish()
	end

	tab:Toggle("ESP de loot (itens)", false, function(on)
		loot.Enabled = on
		if on then task.spawn(start) end
	end)
	tab:Toggle("Loot: mostrar tudo interativo", false, function(on)
		loot.All = on
		pcall(rebuild)
	end)
	tab:Slider("Distancia do loot", 50, 1000, 300, function(v) loot.MaxDistance = v end)

	table.insert(window.connections, RunService.RenderStepped:Connect(function(dt)
		pcall(drawLoot, dt)
	end))
	table.insert(window.cleanups, function()
		pool.clear()
	end)
end

--// MM2: papeis, arma caida e tiro no murder
local function mm2HasTool(player: Player, name: string): boolean
	local char = player.Character
	if char and char:FindFirstChild(name) then return true end
	local backpack = player:FindFirstChildOfClass("Backpack")
	return backpack ~= nil and backpack:FindFirstChild(name) ~= nil
end

local function mm2Role(player: Player): string
	if mm2HasTool(player, "Knife") then return "killer" end
	if mm2HasTool(player, "Gun") then return "sheriff" end
	return "innocent"
end

local function addGunESP(tab, window)
	if not hasDrawing then return end

	local gunOn = false
	local drops = {}
	local pool = makeLabelPool(Color3.fromRGB(0, 220, 255))

	local function reg(d: Instance)
		if d.Name == "GunDrop" then drops[d] = true end
	end

	task.spawn(function()
		scanTree(workspace, reg)
	end)
	table.insert(window.connections, workspace.DescendantAdded:Connect(reg))
	table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
		drops[d] = nil
	end))

	tab:Toggle("ESP arma caida", false, function(on) gunOn = on end)

	local wasOn = false
	table.insert(window.connections, RunService.RenderStepped:Connect(function()
		pcall(function()
			if not gunOn then
				if wasOn then
					pool.begin()
					pool.finish()
					wasOn = false
				end
				return
			end
			wasOn = true

			local cam = workspace.CurrentCamera
			if not cam then return end
			local camPos = cam.CFrame.Position

			pool.begin()
			for d in pairs(drops) do
				if d.Parent then
					local pos = nil
					if d:IsA("BasePart") then
						pos = d.Position
					elseif d:IsA("Model") then
						pos = d:GetPivot().Position
					end
					if pos then
						local sp, onScreen = cam:WorldToViewportPoint(pos)
						if onScreen then
							local dist = math.floor((pos - camPos).Magnitude)
							pool.put("[ARMA] " .. dist .. "m", Vector2.new(sp.X, sp.Y))
						end
					end
				else
					drops[d] = nil
				end
			end
			pool.finish()
		end)
	end))

	table.insert(window.cleanups, function()
		pool.clear()
	end)
end

local function ensureShotHook()
	local genv = (getgenv and getgenv()) or _G
	local st = genv.UIShotState
	if st then return st end

	st = { pos = nil, target = nil }
	genv.UIShotState = st

	if hookmetamethod and checkcaller then
		local mouse = localPlayer:GetMouse()
		local wrap = newcclosure or function(f) return f end
		local old
		old = hookmetamethod(game, "__index", wrap(function(self, key)
			local pos = st.pos
			if pos and self == mouse and not checkcaller() then
				if key == "Hit" then
					return CFrame.new(pos)
				elseif key == "Target" then
					return st.target
				end
			end
			return old(self, key)
		end))
	end
	return st
end

local function addSheriffTab(window)
	local tab = window:Tab("Xerife")
	local cfg = {
		Enabled = true,
		BindIsMouse = true,
		BindValue = Enum.UserInputType.MouseButton2,
	}
	local VIM = game:GetService("VirtualInputManager")
	local shooting = false
	local listening = false

	local statusLabel = tab:Label("Estado: pronto")
	statusLabel.Size = UDim2.new(1, -6, 0, 36)
	statusLabel.TextWrapped = true
	statusLabel.TextYAlignment = Enum.TextYAlignment.Top

	local mouseNames = {
		[Enum.UserInputType.MouseButton1] = "Botao esquerdo",
		[Enum.UserInputType.MouseButton2] = "Botao direito",
		[Enum.UserInputType.MouseButton3] = "Botao do meio",
	}

	local function bindName(): string
		if cfg.BindIsMouse then
			return mouseNames[cfg.BindValue] or cfg.BindValue.Name
		end
		return cfg.BindValue.Name
	end

	local function matches(input: InputObject): boolean
		if cfg.BindIsMouse then
			return input.UserInputType == cfg.BindValue
		end
		return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == cfg.BindValue
	end

	local function findMurderer(): Player?
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= localPlayer and mm2HasTool(p, "Knife") then
				return p
			end
		end
		return nil
	end

	local function shoot()
		if shooting or not cfg.Enabled then return end

		local murderer = findMurderer()
		if not murderer then
			statusLabel.Text = "Estado: murder nao encontrado"
			return
		end

		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (char and hum) or hum.Health <= 0 then return end

		local gun = char:FindFirstChild("Gun")
		if not gun then
			local backpack = localPlayer:FindFirstChildOfClass("Backpack")
			gun = backpack and backpack:FindFirstChild("Gun")
		end
		if not gun then
			statusLabel.Text = "Estado: voce nao tem a arma (nao e xerife)"
			return
		end

		shooting = true
		task.spawn(function()
			if gun.Parent ~= char then
				hum:EquipTool(gun)
				task.wait(0.2)
			end

			local cam = workspace.CurrentCamera
			local state = ensureShotHook()
			local t0 = os.clock()
			local fired = false

			while os.clock() - t0 < 0.6 do
				local mc = murderer.Character
				local target = mc and (mc:FindFirstChild("UpperTorso")
					or mc:FindFirstChild("Torso")
					or mc:FindFirstChild("HumanoidRootPart"))
				if not (target and cam) then break end

				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, target.Position)
				state.pos = target.Position
				state.target = target

				if not fired then
					fired = true
					local sp = cam:WorldToViewportPoint(target.Position)
					pcall(function()
						VIM:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
						task.wait(0.03)
						VIM:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
					end)
					pcall(function() gun:Activate() end)
				end
				RunService.RenderStepped:Wait()
			end

			state.pos = nil
			state.target = nil
			shooting = false
			statusLabel.Text = "Estado: tiro enviado em " .. murderer.DisplayName
		end)
	end

	tab:Toggle("Atirar no Murder", true, function(on) cfg.Enabled = on end)

	local bindButton
	bindButton = tab:Button("Tecla de tiro: " .. bindName(), function()
		listening = true
		bindButton.Text = "Pressione uma tecla ou botao..."
	end)

	local shootButton = create("TextButton", {
		Name = "ShootButton",
		Size = UDim2.fromOffset(64, 64),
		Position = UDim2.new(0, 90, 0.5, 110),
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 0.1,
		Text = "ATIRAR",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
		Visible = UserInputService.TouchEnabled,
		ZIndex = 5,
		Parent = window.gui,
	}, {
		corner(32),
		create("UIStroke", { Color = Color3.fromRGB(255, 70, 70), Thickness = 2 }),
	})
	table.insert(window.connections, shootButton.MouseButton1Click:Connect(shoot))
	tab:Toggle("Botao ATIRAR na tela", shootButton.Visible, function(on) shootButton.Visible = on end)

	local roleLabel = tab:Label("Voce: - | Murder: -")
	local roleNames = { innocent = "inocente", killer = "murder", sheriff = "xerife" }
	local acc = 1
	table.insert(window.connections, RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 then return end
		acc = 0
		local murderer = findMurderer()
		roleLabel.Text = "Voce: " .. roleNames[mm2Role(localPlayer)]
			.. " | Murder: " .. (murderer and murderer.DisplayName or "-")
	end))

	table.insert(window.connections, UserInputService.InputBegan:Connect(function(input)
		if listening then
			local t = input.UserInputType
			if t == Enum.UserInputType.Keyboard then
				listening = false
				if input.KeyCode ~= Enum.KeyCode.Escape then
					cfg.BindIsMouse = false
					cfg.BindValue = input.KeyCode
				end
				bindButton.Text = "Tecla de tiro: " .. bindName()
			elseif mouseNames[t] then
				listening = false
				cfg.BindIsMouse = true
				cfg.BindValue = t
				bindButton.Text = "Tecla de tiro: " .. bindName()
			end
			return
		end

		if UserInputService:GetFocusedTextBox() then return end
		if matches(input) then shoot() end
	end))
end

--// Otimizacao (FPS): efeitos, particulas, sombras e decoracao do terreno
local function addOptimizer(tab, window)
	local saved = {}
	local shadowParts = setmetatable({}, { __mode = "k" })
	local addedConn
	local token = 0
	local qualityOriginal
	local isOn = false

	local function setProp(inst: Instance, prop: string, value: any)
		local ok, old = pcall(function() return inst[prop] end)
		if ok and old ~= value then
			table.insert(saved, { inst, prop, old })
			pcall(function() inst[prop] = value end)
		end
	end

	local function optimizeInstance(inst: Instance)
		local c = inst.ClassName
		if c == "ParticleEmitter" or c == "Trail" or c == "Beam" or c == "Smoke"
			or c == "Fire" or c == "Sparkles" then
			setProp(inst, "Enabled", false)
		elseif inst:IsA("PostEffect") then
			setProp(inst, "Enabled", false)
		end
	end

	local function enable()
		isOn = true
		token += 1
		local myToken = token

		setProp(Lighting, "GlobalShadows", false)
		pcall(function()
			qualityOriginal = qualityOriginal or settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			setProp(terrain, "Decoration", false)
			setProp(terrain, "WaterWaveSize", 0)
			setProp(terrain, "WaterReflectance", 0)
		end

		for _, inst in ipairs(Lighting:GetDescendants()) do
			optimizeInstance(inst)
		end

		task.spawn(function()
			scanTree(workspace, function(inst)
				if myToken ~= token then return end
				optimizeInstance(inst)
				if inst:IsA("BasePart") and inst.CastShadow then
					shadowParts[inst] = true
					inst.CastShadow = false
				end
			end)
		end)

		addedConn = workspace.DescendantAdded:Connect(optimizeInstance)
	end

	local function disable()
		isOn = false
		token += 1
		if addedConn then
			addedConn:Disconnect()
			addedConn = nil
		end
		for i = #saved, 1, -1 do
			local s = saved[i]
			if s[1].Parent then
				pcall(function() s[1][s[2]] = s[3] end)
			end
		end
		saved = {}
		for part in pairs(shadowParts) do
			if part.Parent then part.CastShadow = true end
			shadowParts[part] = nil
		end
		if qualityOriginal then
			local q = qualityOriginal
			pcall(function() settings().Rendering.QualityLevel = q end)
			qualityOriginal = nil
		end
	end

	tab:Toggle("Modo FPS (otimizar)", false, function(on)
		if on then enable() else disable() end
	end)

	if setfpscap then
		tab:Toggle("Desbloquear FPS (240)", false, function(on)
			pcall(setfpscap, on and 240 or 60)
		end)
	end

	table.insert(window.cleanups, function()
		if isOn then disable() end
	end)
end

local function buildVisualTab(window)
local visual = window:Tab("Visual")
if not profile.noNPC then startNPCTracking(window) end

if hasDrawing then
	startESP(window)

	visual:Toggle("ESP (ligar/desligar)", false, function(on) esp.Enabled = on end)
	visual:Toggle("Jogadores", true, function(on) esp.ShowPlayers = on end)
	if not profile.noNPC then
		visual:Toggle(profile.robotsLabel, true, function(on) esp.ShowRobots = on end)
	end
	if profile.roleOf then
		visual:Toggle("Inocentes (verde)", true, function(on) esp.Roles.innocent = on end)
		visual:Toggle("Killer (vermelho)", true, function(on) esp.Roles.killer = on end)
		visual:Toggle("Xerife (azul)", true, function(on) esp.Roles.sheriff = on end)
	end
	if profile.classify then
		visual:Toggle("Bosses", true, function(on) esp.ShowBosses = on end)
		visual:Toggle("NPCs amigos", false, function(on) esp.ShowFriendly = on end)
		visual:Slider("Vida minima de boss", 100, 3000, profile.bossMinHealth, function(v)
			profile.bossMinHealth = v
			table.clear(npcKindCache)
		end)
	end
	visual:Toggle("Caixa", true, function(on) esp.Box = on end)
	visual:Toggle("Nome", true, function(on) esp.Name = on end)
	visual:Toggle("Distancia", true, function(on) esp.Distance = on end)
	visual:Toggle("Vida", true, function(on) esp.Health = on end)
	visual:Toggle("Esqueleto", false, function(on) esp.Skeleton = on end)
	visual:Toggle("Ignorar time", esp.TeamCheck, function(on) esp.TeamCheck = on end)
	visual:Toggle("Mostrar @usuario", false, function(on) esp.Username = on end)
	visual:Slider("Distancia max", 100, 2000, 1000, function(v) esp.MaxDistance = v end)
	visual:Slider("Max. de IAs desenhadas", 10, 120, 40, function(v) esp.MaxNPCs = v end)
	visual:Slider("Ajuste X do ESP", -80, 80, 0, function(v) esp.OffsetX = v end)
	visual:Slider("Ajuste Y do ESP", -80, 80, 0, function(v) esp.OffsetY = v end)

	if profile.gunESP then addGunESP(visual, window) end
	if profile.loot then addLootESP(visual, window) end

	local palette = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 70, 70),
		Color3.fromRGB(70, 255, 120),
		Color3.fromRGB(90, 130, 255),
		Color3.fromRGB(255, 220, 70),
	}
	local colorIndex = 1
	for i, c in ipairs(palette) do
		if c == esp.Color then colorIndex = i end
	end
	visual:Button("Trocar cor (jogadores)", function()
		colorIndex = colorIndex % #palette + 1
		esp.Color = palette[colorIndex]
	end)
else
	visual:Label("Executor sem suporte a Drawing API")
end
end

local function buildPlayerTab(window, extras)
--// Aba Player

local playerTab = window:Tab("Player")
local jumpConn

playerTab:Toggle("Pulo infinito", false, function(on)
	if jumpConn then
		jumpConn:Disconnect()
		jumpConn = nil
	end
	if on then
		jumpConn = UserInputService.JumpRequest:Connect(function()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
	end
end)

table.insert(window.cleanups, function()
	if jumpConn then jumpConn:Disconnect() end
end)

	addNoclip(playerTab, window)
	if extras then extras(playerTab) end
	addCameraTools(playerTab, window)
end

local function buildServerTab(window)
--// Aba Server
local serverTab = window:Tab("Server")

local fogOriginal = nil
local atmoOriginal = {}
local fogConn

local function applyNoFog()
	Lighting.FogStart = 9e8
	Lighting.FogEnd = 9e9
	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("Atmosphere") then
			if not atmoOriginal[obj] then
				atmoOriginal[obj] = { Density = obj.Density, Haze = obj.Haze }
			end
			obj.Density = 0
			obj.Haze = 0
		end
	end
end

local function restoreFog()
	if fogConn then
		fogConn:Disconnect()
		fogConn = nil
	end
	if fogOriginal then
		Lighting.FogStart = fogOriginal.FogStart
		Lighting.FogEnd = fogOriginal.FogEnd
		fogOriginal = nil
	end
	for atmo, vals in pairs(atmoOriginal) do
		if atmo.Parent then
			atmo.Density = vals.Density
			atmo.Haze = vals.Haze
		end
	end
	atmoOriginal = {}
end

serverTab:Toggle("Sem neblina (fog)", false, function(on)
	if on then
		if not fogOriginal then
			fogOriginal = { FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd }
		end
		applyNoFog()
		if not fogConn then
			local acc = 0
			fogConn = RunService.Heartbeat:Connect(function(dt)
				acc += dt
				if acc >= 0.25 then
					acc = 0
					pcall(applyNoFog)
				end
			end)
		end
	else
		restoreFog()
	end
end)

table.insert(window.cleanups, restoreFog)

local playersHeader = serverTab:Label("")
local nameLabels = {}

local function refreshHeader()
	playersHeader.Text = "Players no servidor: " .. #Players:GetPlayers()
end

local function addPlayerLabel(p: Player)
	if nameLabels[p] then return end
	nameLabels[p] = serverTab:Label("  " .. p.DisplayName .. " (@" .. p.Name .. ")")
	refreshHeader()
end

local function removePlayerLabel(p: Player)
	local label = nameLabels[p]
	if label then
		label:Destroy()
		nameLabels[p] = nil
	end
	task.defer(refreshHeader)
end

for _, p in ipairs(Players:GetPlayers()) do
	addPlayerLabel(p)
end
refreshHeader()

table.insert(window.connections, Players.PlayerAdded:Connect(addPlayerLabel))
table.insert(window.connections, Players.PlayerRemoving:Connect(removePlayerLabel))
end

local function buildAimbotTab(window)
--// Aba Aimbot
local aim = {
	Enabled = false,
	Silent = false,
	ShowFOV = true,
	FOV = 200,
	Smoothing = 30,
	Part = "Head",
	TeamCheck = profile.teamDefault,
	WallCheck = false,
	TargetPlayers = true,
	TargetRobots = true,
	Lock = not profile.aimSoft,
	Soft = profile.aimSoft,
	Strength = 30,
	ReleaseOnLook = profile.aimSoft,
	RangeMax = math.huge,
	UseCenter = UserInputService.TouchEnabled,
	Mode = UserInputService.TouchEnabled and "Sempre" or "Segurar",
	BindIsMouse = true,
	BindValue = Enum.UserInputType.MouseButton2,
	Active = false,
}

local genv = (getgenv and getgenv()) or _G
local hasHook = hookmetamethod ~= nil and checkcaller ~= nil and getnamecallmethod ~= nil

--// Estado compartilhado com os hooks (instalados uma vez por versao)
local AIM_VERSION = 3
local previousState = genv.UIAimState
if previousState and previousState.version ~= AIM_VERSION then
	previousState.silent = false
	previousState.target = nil
	previousState.pos = nil
	genv.UIAimState = nil
end

local aimState = genv.UIAimState
if not aimState then
	aimState = { version = AIM_VERSION, silent = false, target = nil, pos = nil, bridge = nil }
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
				if key == "Hit" then
					return CFrame.new(pos)
				elseif key == "Target" then
					return target
				end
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
						if b then
							args[1] = b.origin
							args[2] = b.dir * math.max(dir.Magnitude, 12)
						else
							args[2] = (pos - origin).Unit * dir.Magnitude
						end
						if setnamecallmethod then setnamecallmethod(method) end
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end

				elseif (method == "FindPartOnRay"
					or method == "FindPartOnRayWithIgnoreList"
					or method == "FindPartOnRayWithWhitelist") and self == workspace then
					local args = table.pack(...)
					local ray = args[1]
					if typeof(ray) == "Ray" then
						if b then
							args[1] = Ray.new(b.origin, b.dir * math.max(ray.Direction.Magnitude, 12))
						else
							args[1] = Ray.new(ray.Origin, (pos - ray.Origin).Unit * ray.Direction.Magnitude)
						end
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

--// FOV na tela
local fovCircle = hasDrawing and newDrawing("Circle", {
	Thickness = 1,
	NumSides = 64,
	Filled = false,
	Visible = false,
	Color = Color3.fromRGB(255, 255, 255),
}) or nil

local mousePos = Vector2.zero
local lastLook = 0

-- detecta quando voce mexe a camera (o modo suave solta a mira nesse momento)
table.insert(window.connections, UserInputService.InputChanged:Connect(function(input, processed)
	if processed then return end
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
		if input.Delta.Magnitude > 1.2 then lastLook = os.clock() end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2 then
		lastLook = os.clock()
	end
end))
local lockedChar: Model? = nil

--// Selecao de alvo (jogadores + robos)
local function isVisible(part: BasePart, char: Model): boolean
	local ignore = { char }
	if localPlayer.Character then
		table.insert(ignore, localPlayer.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local origin = camera.CFrame.Position
	return workspace:Raycast(origin, part.Position - origin, params) == nil
end

local function getAimPart(char: Model): BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return char:FindFirstChild(aim.Part) or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
end

local function forEachCandidate(fn: (Model) -> ())
	if aim.TargetPlayers then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= localPlayer and player.Character then
				local sameTeamHit = aim.TeamCheck and sameTeam(player)
				if not sameTeamHit then
					fn(player.Character)
				end
			end
		end
	end
	if aim.TargetRobots then
		for model in pairs(npcs) do
			if model.Parent and isNPCModel(model) and npcKind(model) ~= "friendly" then
				fn(model)
			end
		end
	end
end

local function evaluate(char: Model, maxDist: number): (BasePart?, number)
	local part = getAimPart(char)
	if not part then return nil, math.huge end
	if aim.RangeMax < math.huge
		and (part.Position - camera.CFrame.Position).Magnitude > aim.RangeMax then
		return nil, math.huge
	end

	local pos, onScreen = camera:WorldToViewportPoint(part.Position)
	if not onScreen then return nil, math.huge end

	local d = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude
	if d > maxDist then return nil, math.huge end
	if aim.WallCheck and not isVisible(part, char) then return nil, math.huge end
	return part, d
end

local function pickTarget(): (BasePart?, Model?)
	-- mantem o alvo atual enquanto ele continuar valido (evita trocar de alvo e "contornar")
	if aim.Lock and lockedChar and lockedChar.Parent then
		local part = evaluate(lockedChar, aim.FOV * 1.5)
		if part then
			return part, lockedChar
		end
	end

	local bestPart, bestChar, bestDist = nil, nil, math.huge
	forEachCandidate(function(char)
		local part, d = evaluate(char, aim.FOV)
		if part and d < bestDist then
			bestPart, bestChar, bestDist = part, char, d
		end
	end)
	return bestPart, bestChar
end

local aimStatus
local statusAcc = 0

--// Loop principal
local function aimStep(dt: number)
	camera = workspace.CurrentCamera
	if not camera then return end
	mousePos = aim.UseCenter and (camera.ViewportSize / 2) or UserInputService:GetMouseLocation()

	if fovCircle then
		fovCircle.Position = mousePos
		fovCircle.Radius = aim.FOV
		fovCircle.Visible = aim.ShowFOV and (aim.Enabled or aim.Silent)
	end

	local aiming = aim.Enabled and (aim.Mode == "Sempre" or aim.Active)
	local part, char = nil, nil
	if aiming or aim.Silent then
		part, char = pickTarget()
	end
	lockedChar = (aim.Lock and char) or nil

	local aimPos = part and part.Position or nil

	aimState.target = (aim.Silent and part) or nil
	aimState.pos = (aim.Silent and aimPos) or nil

	if aiming and aimPos then
		local lookingAround = aim.ReleaseOnLook and (os.clock() - lastLook) < 0.18
		if not lookingAround then
			local alpha
			if aim.Soft then
				-- puxa so um pouco por frame: voce ainda mexe a camera livremente
				local strength = math.clamp(aim.Strength, 1, 100) / 100
				alpha = 1 - (1 - 0.22 * strength) ^ math.clamp(dt * 60, 0.2, 5)
			else
				local keep = math.clamp(aim.Smoothing, 0, 95) / 100
				alpha = 1 - keep ^ math.clamp(dt * 60, 0.2, 5)
			end
			local goal = CFrame.lookAt(camera.CFrame.Position, aimPos)
			camera.CFrame = camera.CFrame:Lerp(goal, alpha)
		end
	end

	statusAcc += dt
	if aimStatus and statusAcc >= 0.3 then
		statusAcc = 0
		aimStatus.Text = "Aimbot: " .. (aim.Enabled and "ligado" or "desligado")
			.. " | modo: " .. aim.Mode
			.. " | mirando: " .. (aiming and "sim" or "nao")
			.. " | alvo: " .. (char and char.Name or "nenhum")
	end
end

pcall(function() RunService:UnbindFromRenderStep("UIAimbot") end)
local aimErrorShown = false
RunService:BindToRenderStep("UIAimbot", Enum.RenderPriority.Last.Value, function(dt)
	local ok, err = pcall(aimStep, dt)
	if not ok and not aimErrorShown then
		aimErrorShown = true
		warn("[aimbot] erro: " .. tostring(err))
		if aimStatus then aimStatus.Text = "Erro: " .. tostring(err) end
	end
end)

table.insert(window.cleanups, function()
	pcall(function() RunService:UnbindFromRenderStep("UIAimbot") end)
	if fovCircle then pcall(function() fovCircle:Remove() end) end
	aimState.silent = false
	aimState.target = nil
	aimState.pos = nil
end)

--// Tecla / botao do mouse
local mouseNames = {
	[Enum.UserInputType.MouseButton1] = "Botao esquerdo",
	[Enum.UserInputType.MouseButton2] = "Botao direito",
	[Enum.UserInputType.MouseButton3] = "Botao do meio",
}

local function bindName(): string
	if aim.BindIsMouse then
		return mouseNames[aim.BindValue] or aim.BindValue.Name
	end
	return aim.BindValue.Name
end

local function matchesBind(input: InputObject): boolean
	if aim.BindIsMouse then
		return input.UserInputType == aim.BindValue
	end
	return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == aim.BindValue
end

--// Botao de mira na tela (celular) - segura para mirar
local moveMode = false

local aimButton = create("TextButton", {
	Name = "AimButton",
	Size = UDim2.fromOffset(64, 64),
	Position = UDim2.new(0, 90, 0.5, 30),
	BackgroundColor3 = theme.surface,
	BackgroundTransparency = 0.1,
	Text = "MIRA",
	TextColor3 = theme.text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
	Visible = UserInputService.TouchEnabled,
	ZIndex = 5,
	Parent = window.gui,
}, {
	corner(32),
	create("UIStroke", { Color = theme.accent, Thickness = 2 }),
})

local function setActive(on: boolean)
	aim.Active = on
	aimButton.BackgroundColor3 = on and theme.accent or theme.surface
end

table.insert(window.connections, aimButton.InputBegan:Connect(function(input)
	local t = input.UserInputType
	if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end

	if moveMode then
		local startPos, origin = input.Position, aimButton.Position
		local moveConn, endConn
		moveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed == input or changed.UserInputType == Enum.UserInputType.MouseMovement then
				local p = changed.Position
				aimButton.Position = UDim2.new(
					origin.X.Scale, origin.X.Offset + (p.X - startPos.X),
					origin.Y.Scale, origin.Y.Offset + (p.Y - startPos.Y)
				)
			end
		end)
		endConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				moveConn:Disconnect()
				endConn:Disconnect()
			end
		end)
		return
	end

	if aim.Mode == "Segurar" then
		setActive(true)
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				conn:Disconnect()
				setActive(false)
			end
		end)
	else
		setActive(not aim.Active)
	end
end))

local aimTab = window:Tab("Aimbot")
aimStatus = aimTab:Label("Estado: aguardando...")
aimStatus.Size = UDim2.new(1, -6, 0, 36)
aimStatus.TextWrapped = true
aimStatus.TextYAlignment = Enum.TextYAlignment.Top
aimTab:Toggle("Aimbot", false, function(on)
	aim.Enabled = on
	if not on then setActive(false) end
end)

if hasHook then
	aimTab:Toggle("Silent aim (bala segue)", false, function(on)
		aim.Silent = on
		aimState.silent = on
		if not on then
			aimState.target = nil
			aimState.pos = nil
		end
	end)
else
	aimTab:Label("Silent aim: executor sem hookmetamethod")
end

aimTab:Toggle("Mirar jogadores", true, function(on) aim.TargetPlayers = on end)
aimTab:Toggle("Mirar " .. profile.robotsLabel, true, function(on) aim.TargetRobots = on end)
aimTab:Toggle("Travar no alvo", true, function(on)
	aim.Lock = on
	if not on then lockedChar = nil end
end)
aimTab:Toggle("Mostrar FOV", true, function(on) aim.ShowFOV = on end)
aimTab:Toggle("Modo suave (deixa mexer a camera)", aim.Soft, function(on)
	aim.Soft = on
	if on then aim.Lock = false end
end)
aimTab:Slider("Forca do modo suave", 5, 100, 30, function(v) aim.Strength = v end)
aimTab:Toggle("Soltar ao mexer a camera", aim.ReleaseOnLook, function(on) aim.ReleaseOnLook = on end)

local customRange = 150
local rangeModes = {
	{ "Curta (60m)", 60 }, { "Media (150m)", 150 }, { "Longa (400m)", 400 },
	{ "Personalizada", -1 }, { "Sempre", math.huge },
}
local rangeIndex = 5
local rangeButton
local function applyRange()
	local v = rangeModes[rangeIndex][2]
	aim.RangeMax = (v == -1) and customRange or v
	rangeButton.Text = "Alcance do aimbot: " .. rangeModes[rangeIndex][1]
end
rangeButton = aimTab:Button("Alcance do aimbot: Sempre", function()
	rangeIndex = rangeIndex % #rangeModes + 1
	applyRange()
end)
aimTab:Slider("Alcance personalizado (m)", 20, 1000, 150, function(v)
	customRange = v
	applyRange()
end)
aimTab:Toggle("Mira no centro da tela", aim.UseCenter, function(on) aim.UseCenter = on end)
aimTab:Toggle("Botao de mira na tela", aimButton.Visible, function(on) aimButton.Visible = on end)
aimTab:Toggle("Mover botao de mira", false, function(on) moveMode = on end)
aimTab:Slider("FOV", 30, 500, 200, function(v) aim.FOV = v end)
aimTab:Slider("Suavidade", 0, 95, 30, function(v) aim.Smoothing = v end)

local listening = false
local bindButton
bindButton = aimTab:Button("Tecla: " .. bindName(), function()
	listening = true
	bindButton.Text = "Pressione uma tecla ou botao..."
end)

local modeButton
modeButton = aimTab:Button("Modo: " .. aim.Mode, function()
	aim.Mode = (aim.Mode == "Segurar" and "Alternar") or (aim.Mode == "Alternar" and "Sempre") or "Segurar"
	setActive(false)
	modeButton.Text = "Modo: " .. aim.Mode
end)

local partButton
partButton = aimTab:Button("Alvo: Cabeca", function()
	if aim.Part == "Head" then
		aim.Part = "HumanoidRootPart"
		partButton.Text = "Alvo: Corpo"
	else
		aim.Part = "Head"
		partButton.Text = "Alvo: Cabeca"
	end
end)

aimTab:Toggle("Ignorar time", aim.TeamCheck, function(on) aim.TeamCheck = on end)
local teamBtn
teamBtn = aimTab:Button("Copiar dados de time (debug)", function()
	local lines = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local attrs = {}
		for k, v in pairs(pl:GetAttributes()) do attrs[#attrs + 1] = k .. "=" .. tostring(v) end
		lines[#lines + 1] = pl.Name .. " | Team=" .. tostring(pl.Team) .. " | Cor=" .. tostring(pl.TeamColor)
			.. " | Neutral=" .. tostring(pl.Neutral) .. " | mesmoTime=" .. tostring(sameTeam(pl))
			.. " | attrs: " .. table.concat(attrs, ",")
	end
	copyText("== TIMES ==\n" .. table.concat(lines, "\n"))
	teamBtn.Text = "Copiado!"
	task.delay(1.5, function() if teamBtn.Parent then teamBtn.Text = "Copiar dados de time (debug)" end end)
end)
aimTab:Toggle("Checar parede", false, function(on) aim.WallCheck = on end)

table.insert(window.connections, UserInputService.InputBegan:Connect(function(input)
	if listening then
		local t = input.UserInputType
		if t == Enum.UserInputType.Keyboard then
			listening = false
			if input.KeyCode ~= Enum.KeyCode.Escape then
				aim.BindIsMouse = false
				aim.BindValue = input.KeyCode
			end
			bindButton.Text = "Tecla: " .. bindName()
		elseif mouseNames[t] then
			listening = false
			aim.BindIsMouse = true
			aim.BindValue = t
			bindButton.Text = "Tecla: " .. bindName()
		end
		return
	end

	if UserInputService:GetFocusedTextBox() then return end
	if matchesBind(input) then
		if aim.Mode == "Segurar" then
			setActive(true)
		else
			setActive(not aim.Active)
		end
	end
end))

table.insert(window.connections, UserInputService.InputEnded:Connect(function(input)
	if aim.Mode == "Segurar" and matchesBind(input) then
		setActive(false)
	end
end))
end

--// Config
local function buildConfigTab(window, onSwitch)
	local settings = window:Tab("Config")
	local genv = (getgenv and getgenv()) or _G
	local platform = genv.L7NS_PLATFORM or "mobile"
	if platform == "controle" then
		settings:Label("Minimizar: botao Select/View do controle (ou K)")
	else
		settings:Label("Tecla K: minimizar / abrir a janela")
	end
	settings:Label(window.configPath and typeof(writefile) == "function"
		and "Auto-save: ligado (salva sozinho cada ajuste)"
		or "Auto-save: indisponivel neste executor")
	addOptimizer(settings, window)
	settings:Button("Apagar configuracao salva", function()
		window:ClearSaved()
	end)
	settings:Button("Trocar de jogo", function()
		window:Destroy()
		onSwitch()
	end)
	settings:Button("Fechar interface", function()
		window:Destroy()
	end)
end

--// ---------------------------------------------------------------
--// Marcadores genericos (saidas, corpos, camas, geradores)
--// ---------------------------------------------------------------
local function makeMarkerESP(tab, window, cfg)
	if not hasDrawing then
		tab:Label(cfg.toggleText .. ": executor sem Drawing API")
		return nil
	end

	local st = { Enabled = false }
	local registry = {}
	local entries = {}
	local started = false
	local acc = 10
	local wasOn = false
	local pool = makeLabelPool(cfg.color)
	local bindName = "L7NS_" .. cfg.id

	local function consider(d: Instance)
		local label = cfg.match(d)
		if label then registry[d] = label end
	end

	local function start()
		if started then return end
		started = true
		if cfg.match then
			task.spawn(function() scanTree(workspace, consider) end)
			table.insert(window.connections, workspace.DescendantAdded:Connect(consider))
			table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
				registry[d] = nil
			end))
		end
		if cfg.onStart then cfg.onStart(window) end
	end

	local function rebuild(camPos: Vector3)
		local list = {}
		for inst, label in pairs(registry) do
			if inst.Parent then
				if not registry[inst.Parent] then
					local pos
					if inst:IsA("Model") then
						pos = inst:GetPivot().Position
					elseif inst:IsA("BasePart") then
						pos = inst.Position
					end
					if pos and (pos - camPos).Magnitude <= cfg.maxDistance then
						list[#list + 1] = { label = label, pos = pos }
					end
				end
			else
				registry[inst] = nil
			end
		end
		if cfg.extraEntries then
			for _, e in ipairs(cfg.extraEntries()) do
				if (e.pos - camPos).Magnitude <= cfg.maxDistance then
					list[#list + 1] = e
				end
			end
		end
		table.sort(list, function(a, b)
			return (a.pos - camPos).Magnitude < (b.pos - camPos).Magnitude
		end)
		entries = list
	end

	local function draw(dt: number)
		if not st.Enabled then
			if wasOn then
				pool.begin()
				pool.finish()
				wasOn = false
			end
			return
		end
		wasOn = true

		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position

		acc += dt
		if acc >= 1.2 then
			acc = 0
			rebuild(camPos)
		end

		local center = cam.ViewportSize / 2
		pool.begin()
		local drawn = 0
		for _, e in ipairs(entries) do
			if drawn >= cfg.maxLabels then break end
			local v, on = cam:WorldToViewportPoint(e.pos)
			local text = e.label .. " [" .. math.floor((e.pos - camPos).Magnitude) .. "m]"
			if on then
				pool.put(text, Vector2.new(v.X + esp.OffsetX, v.Y + esp.OffsetY))
				drawn += 1
			elseif cfg.arrows then
				local rel = cam.CFrame:PointToObjectSpace(e.pos)
				local dir = Vector2.new(rel.X, rel.Z)
				if dir.Magnitude < 0.001 then dir = Vector2.new(0, -1) end
				dir = dir.Unit
				pool.put((dir.X < 0 and "<< " or ">> ") .. text, center + dir * (math.min(center.X, center.Y) * 0.8))
				drawn += 1
			end
		end
		pool.finish()
	end

	pcall(function() RunService:UnbindFromRenderStep(bindName) end)
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value + 1, function(dt)
		pcall(draw, dt)
	end)

	table.insert(window.cleanups, function()
		pcall(function() RunService:UnbindFromRenderStep(bindName) end)
		pool.clear()
	end)

	tab:Toggle(cfg.toggleText, false, function(on)
		st.Enabled = on
		acc = 10
		if on then start() end
	end)
	return st
end

--// Gravador de remotes com argumentos (para eu ajustar as funcoes de cada jogo)
local function fmtArg(v: any, depth: number): string
	local t = typeof(v)
	if t == "string" then
		return '"' .. string.sub(v, 1, 40) .. '"'
	elseif t == "number" or t == "boolean" then
		return tostring(v)
	elseif t == "Vector3" then
		return string.format("Vector3(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z)
	elseif t == "CFrame" then
		local p = v.Position
		return string.format("CFrame(%.1f,%.1f,%.1f)", p.X, p.Y, p.Z)
	elseif t == "Instance" then
		return v.ClassName .. ":" .. v.Name
	elseif t == "table" then
		if depth >= 2 then return "{...}" end
		local parts, n = {}, 0
		for k, val in pairs(v) do
			n += 1
			if n > 6 then
				parts[#parts + 1] = "..."
				break
			end
			parts[#parts + 1] = tostring(k) .. "=" .. fmtArg(val, depth + 1)
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return t
end

local function getRecorder()
	local genv = (getgenv and getgenv()) or _G
	local st = genv.UIRecorder
	if st and st.version == 1 then return st end
	if st then st.recording = false end
	st = { version = 1, recording = false, log = {} }
	genv.UIRecorder = st

	if hookmetamethod and checkcaller and getnamecallmethod then
		local wrap = newcclosure or function(f) return f end
		local old
		old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			if st.recording and not checkcaller() then
				local method = getnamecallmethod()
				if method == "FireServer" or method == "InvokeServer" then
					pcall(function()
						local name = self.Name
						local parent = self.Parent
						local path = parent and (parent.Name .. "/" .. name) or name
						local entry = st.log[path]
						if not entry then
							entry = { count = 0, samples = {} }
							st.log[path] = entry
						end
						entry.count += 1
						if #entry.samples < 2 then
							local args = table.pack(...)
							local parts = {}
							for i = 1, math.min(args.n, 6) do
								parts[#parts + 1] = fmtArg(args[i], 0)
							end
							entry.samples[#entry.samples + 1] = method .. "(" .. table.concat(parts, ", ") .. ")"
						end
					end)
					if setnamecallmethod then setnamecallmethod(method) end
				end
			end
			return old(self, ...)
		end))
	end
	return st
end

local function addRemoteRecorder(tab, window)
	if not (hookmetamethod and checkcaller and getnamecallmethod) then
		tab:Label("Gravador de remotes: executor sem hookmetamethod")
		return
	end
	local st = getRecorder()
	tab:Toggle("Gravar remotes (com argumentos)", false, function(on)
		st.recording = on
	end, true)
	local copyBtn
	copyBtn = tab:Button("Copiar gravacao de remotes", function()
		local lines = {}
		for path, e in pairs(st.log) do
			lines[#lines + 1] = path .. "  x" .. e.count .. "\n    " .. table.concat(e.samples, "\n    ")
		end
		table.sort(lines)
		copyText("== REMOTES GRAVADOS ==\n" .. table.concat(lines, "\n"))
		copyBtn.Text = "Copiado!"
		task.delay(1.5, function() if copyBtn.Parent then copyBtn.Text = "Copiar gravacao de remotes" end end)
	end)
	tab:Button("Limpar gravacao", function() st.log = {} end)
	table.insert(window.cleanups, function() st.recording = false end)
end

--// ---------------------------------------------------------------
--// Projeto Delta: corpos, saidas (rosa) e som da mascara de gas
--// ---------------------------------------------------------------
local EXIT_WORDS = { "extract", "evac", "escape", "saida" }

local function exitMatch(d: Instance): string?
	if not (d:IsA("BasePart") or d.ClassName == "Model") then return nil end
	local n = string.lower(d.Name)
	for _, w in ipairs(EXIT_WORDS) do
		if string.find(n, w, 1, true) then return "[SAIDA] " .. d.Name end
	end
	if string.find(n, "exit", 1, true) and #n <= 16 then return "[SAIDA] " .. d.Name end
	return nil
end

local MASK_WORDS = { "gas", "mask", "breath", "respirat" }

local function addMaskMute(tab, window)
	local on = false
	local saved = setmetatable({}, { __mode = "k" })
	local watchers = {}

	local function matches(s: Sound): boolean
		local n = string.lower(s.Name)
		local pn = s.Parent and string.lower(s.Parent.Name) or ""
		for _, w in ipairs(MASK_WORDS) do
			if string.find(n, w, 1, true) or string.find(pn, w, 1, true) then return true end
		end
		return false
	end

	local function mute(s: Instance)
		if s.ClassName ~= "Sound" or not matches(s :: Sound) then return end
		local sound = s :: Sound
		if saved[sound] == nil then saved[sound] = sound.Volume end
		sound.Volume = 0
		if not watchers[sound] then
			watchers[sound] = sound:GetPropertyChangedSignal("Volume"):Connect(function()
				if on and sound.Volume ~= 0 then sound.Volume = 0 end
			end)
		end
	end

	local roots = {}
	local function addRoots()
		roots = { game:GetService("SoundService"), workspace.CurrentCamera }
		local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if gui then roots[#roots + 1] = gui end
		if localPlayer.Character then roots[#roots + 1] = localPlayer.Character end
	end

	local conns = {}
	local function enable()
		on = true
		addRoots()
		for _, r in ipairs(roots) do
			if r then
				task.spawn(function()
					mute(r)
					scanTree(r, mute)
				end)
				conns[#conns + 1] = r.DescendantAdded:Connect(function(d)
					if on then mute(d) end
				end)
			end
		end
		conns[#conns + 1] = localPlayer.CharacterAdded:Connect(function(char)
			task.wait(1)
			if not on then return end
			scanTree(char, mute)
			conns[#conns + 1] = char.DescendantAdded:Connect(function(d)
				if on then mute(d) end
			end)
		end)
	end

	local function disable()
		on = false
		for _, c in ipairs(conns) do c:Disconnect() end
		conns = {}
		for sound, vol in pairs(saved) do
			if sound.Parent then pcall(function() sound.Volume = vol end) end
		end
		for sound, c in pairs(watchers) do
			c:Disconnect()
			watchers[sound] = nil
		end
		saved = setmetatable({}, { __mode = "k" })
	end

	tab:Toggle("Mutar som da mascara de gas", false, function(v)
		if v then enable() else disable() end
	end)
	table.insert(window.cleanups, disable)
end

local function addDeltaTab(window)
	local tab = window:Tab("Delta")

	-- corpos no chao: "Corpo de <nome>" + distancia
	local corpses = {}
	local corpseConns = {}
	local function watchHumanoid(h: Instance)
		if h.ClassName ~= "Humanoid" then return end
		local hum = h :: Humanoid
		local model = hum.Parent
		if not (model and model:IsA("Model")) or model == localPlayer.Character then return end
		if hum.Health <= 0 then
			corpses[model] = true
		elseif not corpseConns[hum] then
			local c
			c = hum.Died:Connect(function()
				corpses[model] = true
				c:Disconnect()
				corpseConns[hum] = nil
			end)
			corpseConns[hum] = c
		end
	end

	makeMarkerESP(tab, window, {
		id = "corpos",
		toggleText = "ESP corpos",
		color = Color3.fromRGB(215, 215, 215),
		maxDistance = 700,
		maxLabels = 20,
		arrows = false,
		onStart = function()
			task.spawn(function() scanTree(workspace, watchHumanoid) end)
			table.insert(window.connections, workspace.DescendantAdded:Connect(function(d)
				if d.ClassName == "Humanoid" then task.defer(watchHumanoid, d) end
			end))
			table.insert(window.cleanups, function()
				for _, c in pairs(corpseConns) do c:Disconnect() end
				corpseConns = {}
			end)
		end,
		extraEntries = function()
			local list = {}
			for model in pairs(corpses) do
				if model.Parent then
					local hum = model:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						corpses[model] = nil
					else
						local isPlayer = Players:FindFirstChild(model.Name) ~= nil
						local who = isPlayer and model.Name or npcLabelName(model, hum)
						list[#list + 1] = { label = "Corpo de " .. who, pos = model:GetPivot().Position }
					end
				else
					corpses[model] = nil
				end
			end
			return list
		end,
	})

	-- zonas de extracao em rosa
	makeMarkerESP(tab, window, {
		id = "saidas",
		toggleText = "ESP saidas (rosa)",
		color = Color3.fromRGB(255, 105, 180),
		maxDistance = 8000,
		maxLabels = 8,
		arrows = true,
		match = exitMatch,
	})

	addMaskMute(tab, window)

	local soundBtn
	soundBtn = tab:Button("Listar sons tocando (copiar)", function()
		local lines = {}
		local roots = { game:GetService("SoundService"), workspace.CurrentCamera, localPlayer:FindFirstChildOfClass("PlayerGui"), localPlayer.Character }
		for _, r in ipairs(roots) do
			if r then
				scanTree(r, function(d)
					if d.ClassName == "Sound" and (d :: Sound).IsPlaying and #lines < 60 then
						lines[#lines + 1] = d:GetFullName() .. "  vol=" .. string.format("%.2f", (d :: Sound).Volume)
					end
				end)
			end
		end
		copyText("== SONS TOCANDO ==\n" .. table.concat(lines, "\n"))
		soundBtn.Text = "Copiado!"
		task.delay(1.5, function() if soundBtn.Parent then soundBtn.Text = "Listar sons tocando (copiar)" end end)
	end)

	addRemoteRecorder(tab, window)
end

--// ---------------------------------------------------------------
--// Bed Wars: camas, geradores e auto ponte
--// ---------------------------------------------------------------
local function bedMatch(d: Instance): string?
	if not (d:IsA("BasePart") or d.ClassName == "Model") then return nil end
	local n = string.lower(d.Name)
	if #n <= 14 and string.find(n, "bed", 1, true) and not string.find(n, "rock", 1, true) then
		return "[CAMA]"
	end
	return nil
end

local function genMatch(d: Instance): string?
	if not (d:IsA("BasePart") or d.ClassName == "Model") then return nil end
	local n = string.lower(d.Name)
	if #n > 28 then return nil end
	local isGen = string.find(n, "gen", 1, true) or string.find(n, "spawner", 1, true)
	if string.find(n, "diamond", 1, true) and isGen then return "[GERADOR DIAMANTE]" end
	if string.find(n, "emerald", 1, true) and isGen then return "[GERADOR ESMERALDA]" end
	return nil
end

local BLOCK_WORDS = { "wool", "plank", "clay", "stone", "obsidian", "endstone", "ceramic", "glass", "block", "wood", "brick", "concrete", "sponge" }
local NOT_BLOCK_WORDS = { "sword", "pickaxe", "axe", "shears", "bow", "arrow", "fireball", "tnt", "potion", "apple", "pearl", "egg", "trap", "armor" }

local function isBlockTool(tool: Tool): boolean
	local n = string.lower(tool.Name)
	for _, w in ipairs(NOT_BLOCK_WORDS) do
		if string.find(n, w, 1, true) then return false end
	end
	for _, w in ipairs(BLOCK_WORDS) do
		if string.find(n, w, 1, true) then return true end
	end
	return tool:GetAttribute("Block") == true or tool:GetAttribute("IsBlock") == true
end

local function addBedwarsTab(window)
	local tab = window:Tab("BedWars")
	makeMarkerESP(tab, window, {
		id = "camas",
		toggleText = "ESP camas",
		color = Color3.fromRGB(255, 90, 120),
		maxDistance = 3000,
		maxLabels = 10,
		arrows = true,
		match = bedMatch,
	})
	makeMarkerESP(tab, window, {
		id = "geradores",
		toggleText = "ESP geradores (diamante/esmeralda)",
		color = Color3.fromRGB(80, 220, 255),
		maxDistance = 3000,
		maxLabels = 10,
		arrows = true,
		match = genMatch,
	})
end

local function addBridgeTab(window)
	local tab = window:Tab("Ponte")
	local genv = (getgenv and getgenv()) or _G
	local aimState = genv.UIAimState
	local br = {
		Enabled = false,
		Interval = 0.12,
		Size = 3,
		AnyTool = false,
		Tap = UserInputService.TouchEnabled,
		Status = "ligue a Auto ponte",
		LockDir = nil,
		LastMove = 0,
		Placed = 0,
	}
	local VIM = nil
	pcall(function() VIM = game:GetService("VirtualInputManager") end)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local function tapCenter()
		if not VIM then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local c = cam.ViewportSize / 2
		pcall(function()
			if UserInputService.TouchEnabled then
				VIM:SendTouchEvent(2, 0, c.X, c.Y)
				VIM:SendTouchEvent(2, 2, c.X, c.Y)
			else
				VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
				VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
			end
		end)
	end

	local function step()
		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root) or hum.Health <= 0 then
			br.Status = "sem personagem"
			return
		end

		local tool = char:FindFirstChildOfClass("Tool")
		if not tool then
			br.Status = "sem item na mao"
			return
		end
		if not (br.AnyTool or isBlockTool(tool)) then
			br.Status = "item nao e bloco: " .. tool.Name
			return
		end

		local move = hum.MoveDirection
		if move.Magnitude < 0.1 then
			br.Status = "parado - ande para fazer a ponte"
			return
		end

		-- linha reta: trava no eixo mais proximo e mantem enquanto voce continua andando
		local now = os.clock()
		if not br.LockDir or now - br.LastMove > 0.6 then
			local flat = Vector3.new(move.X, 0, move.Z).Unit
			if math.abs(flat.X) > math.abs(flat.Z) then
				br.LockDir = Vector3.new(flat.X > 0 and 1 or -1, 0, 0)
			else
				br.LockDir = Vector3.new(0, 0, flat.Z > 0 and 1 or -1)
			end
		end
		br.LastMove = now
		local dir = br.LockDir

		params.FilterDescendantsInstances = { char }
		local below = workspace:Raycast(root.Position, Vector3.new(0, -14, 0), params)
		if not below then
			br.Status = "sem chao embaixo"
			return
		end
		local floorY = below.Position.Y

		local ahead = root.Position + dir * br.Size
		local aheadFloor = workspace:Raycast(ahead, Vector3.new(0, -14, 0), params)
		if aheadFloor and math.abs(aheadFloor.Position.Y - floorY) < br.Size * 0.6 then
			br.Status = "ja tem chao a frente"
			return
		end

		-- mira na face da frente do bloco de apoio, olhando de dentro do espaco vazio
		local origin = Vector3.new(ahead.X, floorY - br.Size / 2, ahead.Z)
		local face = workspace:Raycast(origin, -dir * (br.Size * 2), params)
		if not face then
			br.Status = "nao achei o bloco de apoio"
			return
		end

		aimState.bridge = { origin = origin, dir = -dir, hit = face.Position, part = face.Instance }
		br.Status = "colocando bloco..."
		pcall(function() tool:Activate() end)
		if br.Tap then tapCenter() end
		br.Placed += 1
		task.delay(0.09, function()
			if aimState then aimState.bridge = nil end
		end)
	end

	if not aimState or not (hookmetamethod and checkcaller and getnamecallmethod) then
		tab:Label("Auto ponte precisa de hookmetamethod (executor sem suporte)")
	else
		tab:Toggle("Auto ponte", false, function(on)
			br.Enabled = on
			br.LockDir = nil
			if not on then aimState.bridge = nil end
		end)
		tab:Slider("Velocidade (ms entre blocos)", 60, 300, 120, function(v) br.Interval = v / 1000 end)
		tab:Slider("Tamanho do bloco (studs)", 2, 6, 3, function(v) br.Size = v end)
		tab:Toggle("Aceitar qualquer item como bloco", false, function(on) br.AnyTool = on end)
		tab:Toggle("Tocar na tela tambem", br.Tap, function(on) br.Tap = on end)
	end

	local statusLabel = tab:Label("")
	statusLabel.Size = UDim2.new(1, -8, 0, 40)
	statusLabel.TextWrapped = true
	statusLabel.TextYAlignment = Enum.TextYAlignment.Top
	tab:Label("Segure um bloco e ande em linha reta")

	local acc, statusAcc = 0, 0
	table.insert(window.connections, RunService.Heartbeat:Connect(function(dt)
		statusAcc += dt
		if statusAcc >= 0.4 then
			statusAcc = 0
			statusLabel.Text = "Ponte: " .. (br.Enabled and br.Status or "desligada") .. "\nBlocos enviados: " .. br.Placed
		end
		if not br.Enabled or not aimState then return end
		acc += dt
		if acc < br.Interval then return end
		acc = 0
		local ok, err = pcall(step)
		if not ok then br.Status = "erro: " .. tostring(err) end
	end))

	table.insert(window.cleanups, function()
		br.Enabled = false
		if aimState then aimState.bridge = nil end
	end)

	addRemoteRecorder(tab, window)
end

--// Perfis de jogo
local startLoader

local function launch(gameName: string)
	profile.classify = false
	profile.robotsLabel = "Robos (IA)"
	profile.npcTag = "[ROBO]"
	profile.bossMinHealth = 300
	profile.roleOf = false
	profile.noNPC = false
	profile.gunESP = false
	profile.loot = false
	profile.aimSoft = false
	profile.teamDefault = false
	table.clear(npcKindCache)

	esp.Enabled = false
	esp.QuestOn = false
	esp.ShowPlayers = true
	esp.ShowRobots = true
	esp.ShowBosses = true
	esp.ShowFriendly = false
	esp.Box = true
	esp.Name = true
	esp.Distance = true
	esp.Health = true
	esp.Skeleton = false
	esp.TeamCheck = false
	esp.MaxDistance = 1000
	esp.Color = Color3.fromRGB(255, 255, 255)
	esp.OffsetX = 0
	esp.OffsetY = 0
	esp.MaxNPCs = 40
	esp.Username = false
	esp.Roles = { innocent = true, killer = true, sheriff = true }

	local window = UI.new(HUB_NAME, gameName)

	if gameName == "Projeto Delta" then
		profile.classify = true
		profile.robotsLabel = "Bandidos (IA)"
		profile.npcTag = "[BANDIDO]"
		profile.aimSoft = true

		buildVisualTab(window)
		buildQuestTab(window)
		addDeltaTab(window)
		buildPlayerTab(window, function(tab)
			addNoFall(tab, window)
		end)
		buildServerTab(window)
		buildAimbotTab(window)
		buildScannerTab(window)

	elseif gameName == "Murder Mystery 2" then
		profile.noNPC = true
		profile.roleOf = mm2Role
		profile.gunESP = true

		buildVisualTab(window)
		addSheriffTab(window)
		buildPlayerTab(window)
		buildServerTab(window)

	elseif gameName == "Bed Wars" then
		profile.noNPC = true
		profile.aimSoft = true
		profile.teamDefault = true
		esp.TeamCheck = true
		esp.Color = Color3.fromRGB(255, 60, 60)

		buildVisualTab(window)
		addBedwarsTab(window)
		buildPlayerTab(window)
		buildAimbotTab(window)
		addBridgeTab(window)
		buildScannerTab(window)

	elseif gameName == "Universal" then
		profile.robotsLabel = "NPCs"
		profile.npcTag = "[NPC]"
		profile.loot = true
		esp.Color = Color3.fromRGB(255, 60, 60)

		buildVisualTab(window)
		buildPlayerTab(window, function(tab)
			addUniversalExtras(tab, window)
			addMovement(tab, window)
		end)
		buildServerTab(window)
		buildAimbotTab(window)
		addAutoClick(window)
		buildScannerTab(window)

	else -- Dropzone (como estava)
		profile.loot = true
		buildVisualTab(window)
		buildPlayerTab(window)
		buildServerTab(window)
		buildAimbotTab(window)
	end

	buildConfigTab(window, startLoader)
	window:ApplySaved()
	return window
end

startLoader = function()
	UI.Loader(launch)
end

UI.Intro(function()
	UI.Platform(function()
		startLoader()
	end)
end)

return UI
