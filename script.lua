--// Interface base (ScreenGui) - janela arrastavel, abas, botao, toggle, slider
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local theme = {
	bg = Color3.fromRGB(24, 24, 30),
	surface = Color3.fromRGB(34, 34, 42),
	surfaceHover = Color3.fromRGB(44, 44, 54),
	accent = Color3.fromRGB(90, 130, 255),
	text = Color3.fromRGB(235, 235, 240),
	subtext = Color3.fromRGB(150, 150, 165),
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

local function getParent(): Instance
	local ok, result = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and result then
		return result
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local UI = {}
UI.__index = UI

function UI.new(title: string)
	local self = setmetatable({}, UI)
	self.connections = {}
	self.cleanups = {}
	self.toggles = {}
	self.snapshot = nil
	self.allOn = true
	self.tabs = {}
	self.activeTab = nil

	if getgenv then
		local old = getgenv().UIInstance
		if old then
			pcall(function() old:Destroy() end)
		end
		getgenv().UIInstance = self
	end

	self.gui = create("ScreenGui", {
		Name = "BaseUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.gui.Parent = getParent()

	--// Indicadores de desempenho: FPS e ping
	local Stats = game:GetService("Stats")
	self.performanceLabel = create("TextLabel", {
		Name = "PerformanceStats",
		Size = UDim2.fromOffset(150, 24),
		Position = UDim2.new(1, -158, 0, 8),
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Text = "FPS: -- | Ping: --",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		ZIndex = 10,
		Parent = self.gui,
	}, { corner(6) })

	local frameCount, elapsed = 0, 0
	table.insert(self.connections, game:GetService("RunService").RenderStepped:Connect(function(dt)
		frameCount += 1
		elapsed += dt
		if elapsed >= 0.5 then
			local fps = math.floor(frameCount / elapsed + 0.5)
			local pingText = "--"
			local ok, value = pcall(function()
				return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString()
			end)
			if ok and value then
				pingText = tostring(value):gsub(" ms", "") .. " ms"
			end
			self.performanceLabel.Text = string.format("FPS: %d | Ping: %s", fps, pingText)
			frameCount, elapsed = 0, 0
		end
	end))

	self.main = create("Frame", {
		Size = UDim2.fromOffset(460, 300),
		Position = UDim2.new(0.5, -230, 0.5, -150),
		BackgroundColor3 = theme.bg,
		BorderSizePixel = 0,
		Parent = self.gui,
	}, { corner(10) })

	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = theme.surface,
		BorderSizePixel = 0,
		Parent = self.main,
	}, { corner(10) })

	create("TextLabel", {
		Size = UDim2.new(1, -210, 1, 0),
		Position = UDim2.fromOffset(14, 0),
		BackgroundTransparency = 1,
		Text = title,
		TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = topbar,
	})

	local close = create("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -32, 0, 4),
		BackgroundTransparency = 1,
		Text = "X",
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Parent = topbar,
	})
	table.insert(self.connections, close.MouseButton1Click:Connect(function()
		self:Destroy()
	end))

	local master = create("TextButton", {
		Size = UDim2.fromOffset(104, 24),
		Position = UDim2.new(1, -176, 0, 6),
		BackgroundColor3 = theme.accent,
		Text = "Desativar tudo",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		AutoButtonColor = false,
		Parent = topbar,
	}, { corner(6) })

	table.insert(self.connections, master.MouseButton1Click:Connect(function()
		self:SetAll(not self.allOn)
		master.Text = self.allOn and "Desativar tudo" or "Reativar tudo"
		master.BackgroundColor3 = self.allOn and theme.accent or theme.surfaceHover
	end))

	--// Tecla L minimiza / abre a janela
	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.L and not UserInputService:GetFocusedTextBox() then
			self:SetVisible(not self.main.Visible)
		end
	end))

	--// Botao minimizar + bolha para reabrir (celular)
	local minimize = create("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -64, 0, 4),
		BackgroundTransparency = 1,
		Text = "-",
		TextColor3 = theme.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		Parent = topbar,
	})

	self.bubble = create("TextButton", {
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(0, 8, 0.45, -22),
		BackgroundColor3 = theme.accent,
		Text = "UI",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 5,
		Parent = self.gui,
	}, { corner(22) })

	table.insert(self.connections, minimize.MouseButton1Click:Connect(function()
		self:SetVisible(false)
	end))
	table.insert(self.connections, self.bubble.MouseButton1Click:Connect(function()
		self:SetVisible(true)
	end))

	self.sidebar = create("Frame", {
		Size = UDim2.new(0, 110, 1, -44),
		Position = UDim2.fromOffset(6, 40),
		BackgroundTransparency = 1,
		Parent = self.main,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 4) }),
	})

	self.content = create("Frame", {
		Size = UDim2.new(1, -128, 1, -48),
		Position = UDim2.fromOffset(120, 42),
		BackgroundTransparency = 1,
		Parent = self.main,
	})

	self:_makeDraggable(topbar)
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

function UI:Tab(name: string)
	local window = self
	local tab = {}

	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = theme.surface,
		Text = name,
		TextColor3 = theme.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		AutoButtonColor = false,
		Parent = self.sidebar,
	}, { corner(6) })

	local page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = self.content,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 6) }),
	})

	local function select()
		if window.activeTab then
			window.activeTab.page.Visible = false
			window.activeTab.button.TextColor3 = theme.subtext
			window.activeTab.button.BackgroundColor3 = theme.surface
		end
		window.activeTab = tab
		page.Visible = true
		button.TextColor3 = theme.text
		button.BackgroundColor3 = theme.accent
	end

	tab.button, tab.page = button, page
	table.insert(self.connections, button.MouseButton1Click:Connect(select))
	if not self.activeTab then select() end

	local function row(height: number)
		return create("Frame", {
			Size = UDim2.new(1, -6, 0, height),
			BackgroundColor3 = theme.surface,
			BorderSizePixel = 0,
			Parent = page,
		}, { corner(6) })
	end

	function tab:Button(text: string, callback: () -> ())
		local b = create("TextButton", {
			Size = UDim2.new(1, -6, 0, 32),
			BackgroundColor3 = theme.surface,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			AutoButtonColor = false,
			Parent = page,
		}, { corner(6) })
		table.insert(window.connections, b.MouseEnter:Connect(function()
			b.BackgroundColor3 = theme.surfaceHover
		end))
		table.insert(window.connections, b.MouseLeave:Connect(function()
			b.BackgroundColor3 = theme.surface
		end))
		table.insert(window.connections, b.MouseButton1Click:Connect(function()
			pcall(callback)
		end))
		return b
	end

	function tab:Toggle(text: string, default: boolean, callback: (boolean) -> ())
		local state = default
		local r = row(32)
		create("TextLabel", {
			Size = UDim2.new(1, -60, 1, 0),
			Position = UDim2.fromOffset(10, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = theme.text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = r,
		})
		local track = create("TextButton", {
			Size = UDim2.fromOffset(36, 18),
			Position = UDim2.new(1, -46, 0.5, -9),
			BackgroundColor3 = state and theme.accent or theme.surfaceHover,
			Text = "",
			AutoButtonColor = false,
			Parent = r,
		}, { corner(9) })
		local knob = create("Frame", {
			Size = UDim2.fromOffset(14, 14),
			Position = state and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2),
			BackgroundColor3 = theme.text,
			BorderSizePixel = 0,
			Parent = track,
		}, { corner(7) })

		local function apply(value: boolean)
			state = value
			local info = TweenInfo.new(0.15)
			TweenService:Create(track, info, {
				BackgroundColor3 = state and theme.accent or theme.surfaceHover,
			}):Play()
			TweenService:Create(knob, info, {
				Position = state and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2),
			}):Play()
			pcall(callback, state)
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
		return handle
	end

	function tab:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
		local value = math.clamp(default, min, max)
		local r = row(48)
		local label = create("TextLabel", {
			Size = UDim2.new(1, -20, 0, 20),
			Position = UDim2.fromOffset(10, 4),
			BackgroundTransparency = 1,
			Text = text .. ": " .. value,
			TextColor3 = theme.text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = r,
		})
		local bar = create("TextButton", {
			Size = UDim2.new(1, -20, 0, 6),
			Position = UDim2.new(0, 10, 1, -14),
			BackgroundColor3 = theme.surfaceHover,
			Text = "",
			AutoButtonColor = false,
			Parent = r,
		}, { corner(3) })
		local fill = create("Frame", {
			Size = UDim2.fromScale((value - min) / (max - min), 1),
			BackgroundColor3 = theme.accent,
			BorderSizePixel = 0,
			Parent = bar,
		}, { corner(3) })

		local dragging = false
		local function update(x: number)
			local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			value = math.floor(min + (max - min) * alpha + 0.5)
			fill.Size = UDim2.fromScale(alpha, 1)
			label.Text = text .. ": " .. value
			pcall(callback, value)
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
	end

	function tab:Label(text: string)
		local label = create("TextLabel", {
			Size = UDim2.new(1, -6, 0, 24),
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
end

function UI:SetAll(on: boolean)
	if self.allOn == on then return end
	self.allOn = on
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
end

function UI:Destroy()
	for _, fn in ipairs(self.cleanups or {}) do
		pcall(fn)
	end
	for _, conn in ipairs(self.connections) do
		pcall(function() conn:Disconnect() end)
	end
	self.connections = {}
	if self.gui then
		self.gui:Destroy()
		self.gui = nil
	end
end

--// Tela de selecao de jogo (carregamento)
function UI.Loader(onPick: (string) -> ())
	local genv = (getgenv and getgenv()) or _G
	if genv.UILoaderGui then
		pcall(function() genv.UILoaderGui:Destroy() end)
	end

	local gui = create("ScreenGui", {
		Name = "HubLoader",
		ResetOnSpawn = false,
		DisplayOrder = 100,
		IgnoreGuiInset = true,
	})
	gui.Parent = getParent()
	genv.UILoaderGui = gui

	create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local card = create("Frame", {
		Size = UDim2.fromOffset(340, 340),
		Position = UDim2.new(0.5, -170, 0.5, -170),
		BackgroundColor3 = theme.bg,
		BorderSizePixel = 0,
		Parent = gui,
	}, { corner(12) })

	local title = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 28),
		Position = UDim2.fromOffset(20, 16),
		BackgroundTransparency = 1,
		Text = "Selecione o jogo",
		TextColor3 = theme.text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local sub = create("TextLabel", {
		Size = UDim2.new(1, -40, 0, 18),
		Position = UDim2.fromOffset(20, 46),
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
		BackgroundColor3 = theme.accent,
		BorderSizePixel = 0,
		Parent = bar,
	}, { corner(4) })

	local picked = false
	local buttons = {}
	local strokes = {}

	for i, name in ipairs({ "Dropzone", "Projeto Delta", "Murder Mystery 2", "Universal" }) do
		local stroke = create("UIStroke", { Color = theme.surfaceHover, Thickness = 1 })
		local b = create("TextButton", {
			Size = UDim2.new(1, -40, 0, 46),
			Position = UDim2.fromOffset(20, 76 + (i - 1) * 56),
			BackgroundColor3 = theme.surface,
			Text = name,
			TextColor3 = theme.text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			AutoButtonColor = false,
			Parent = card,
		}, { corner(8), stroke })
		buttons[name] = b
		strokes[name] = stroke

		b.MouseButton1Click:Connect(function()
			if picked then return end
			picked = true
			for _, other in pairs(buttons) do
				other.Visible = false
			end
			sub.Visible = false
			title.Text = "Carregando " .. name .. "..."
			bar.Visible = true
			TweenService:Create(fill, TweenInfo.new(0.9), { Size = UDim2.fromScale(1, 1) }):Play()
			task.wait(0.95)
			gui:Destroy()
			genv.UILoaderGui = nil
			onPick(name)
		end)
	end

	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
		end)
		if not gui.Parent then return end

		local gameName = ok and info and info.Name or nil
		local suggestion = "Universal"
		if gameName then
			local lower = string.lower(gameName)
			if string.find(lower, "delta", 1, true) then
				suggestion = "Projeto Delta"
			elseif string.find(lower, "drop", 1, true) then
				suggestion = "Dropzone"
			end
		end

		sub.Text = gameName and ("Jogo atual: " .. gameName) or "Nao foi possivel detectar o jogo"
		strokes[suggestion].Color = theme.accent
		strokes[suggestion].Thickness = 2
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
}
local questTargets = {}
local npcKindCache = {}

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

--//
