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

local function startNPCTracking(window)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.ClassName == "Humanoid" then
			registerNPC(d.Parent)
		end
	end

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

--// Objetos de desenho (chave = Player ou Model de robo)
local objects = {}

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
	objects[key] = {
		isNPC = key:IsA("Model"),
		box = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false }),
		name = newDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
		healthBg = newDrawing("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Visible = false }),
		health = newDrawing("Line", { Thickness = 1, Visible = false }),
		bones = {},
	}
end

local function hideObject(obj)
	if obj.box then obj.box.Visible = false end
	if obj.name then obj.name.Visible = false end
	if obj.healthBg then obj.healthBg.Visible = false end
	if obj.health then obj.health.Visible = false end
	for _, line in ipairs(obj.bones) do
		line.Visible = false
	end
end

local function removeObject(key: Instance)
	local obj = objects[key]
	if not obj then return end
	for _, field in ipairs({ "box", "name", "healthBg", "health" }) do
		if obj[field] then pcall(function() obj[field]:Remove() end) end
	end
	for _, line in ipairs(obj.bones) do
		pcall(function() line:Remove() end)
	end
	objects[key] = nil
end

local function drawEntity(key: Instance, obj, camPos: Vector3): boolean
	local isNPC = obj.isNPC
	local char: Model?
	local kind = "player"
	local quest = nil

	if isNPC then
		if not isNPCModel(key) or not key:IsDescendantOf(workspace) then
			obj.shown = false
			unregisterNPC(key)
			removeObject(key)
			return false
		end
		kind = npcKind(key)
		quest = esp.QuestOn and questTargets[key] or nil
		if not quest then
			if not esp.Enabled then return false end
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
		if esp.TeamCheck and key.Team ~= nil and key.Team == localPlayer.Team then return false end
		char = key.Character
	end

	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local head = char:FindFirstChild("Head") or root
	if not (hum and root and head) or hum.Health <= 0 then return false end

	local dist = (camPos - root.Position).Magnitude
	if dist > esp.MaxDistance then return false end

	local rootPos, onScreen = camera:WorldToViewportPoint(root.Position)
	if not onScreen then return false end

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
	local top = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.7, 0))
	local bottom = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
	local height = math.abs(bottom.Y - top.Y)
	local width = height / 1.8
	local x = rootPos.X - width / 2
	local y = top.Y

	if obj.box then
		obj.box.Size = Vector2.new(width, height)
		obj.box.Position = Vector2.new(x, y)
		obj.box.Color = color
		obj.box.Visible = esp.Box
	end

	if obj.name then
		local label = ""
		if esp.Name or quest then
			label = isNPC and tag or key.DisplayName
		end
		if esp.Distance then
			label = label .. " [" .. math.floor(dist) .. "m]"
		end
		obj.name.Text = label
		obj.name.Position = Vector2.new(rootPos.X, y - 16)
		obj.name.Color = color
		obj.name.Visible = label ~= ""
	end

	if obj.health and obj.healthBg then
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
	end

	local bones = obj.bones
	if esp.Skeleton then
		local set = hum.RigType == Enum.HumanoidRigType.R15 and R15_BONES or R6_BONES
		for i = 1, #set do
			local line = bones[i]
			if not line then
				line = newDrawing("Line", { Thickness = 1, Visible = false })
				if not line then break end
				bones[i] = line
			end
			local p1 = char:FindFirstChild(set[i][1])
			local p2 = char:FindFirstChild(set[i][2])
			if p1 and p2 then
				local a = camera:WorldToViewportPoint(p1.Position)
				local b = camera:WorldToViewportPoint(p2.Position)
				if a.Z > 0 and b.Z > 0 then
					line.From = Vector2.new(a.X, a.Y)
					line.To = Vector2.new(b.X, b.Y)
					line.Color = color
					line.Visible = true
				else
					line.Visible = false
				end
			else
				line.Visible = false
			end
		end
		for i = #set + 1, #bones do
			bones[i].Visible = false
		end
	else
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

	local camPos = camera.CFrame.Position
	for key, obj in pairs(objects) do
		if drawEntity(key, obj, camPos) then
			obj.shown = true
		elseif obj.shown then
			hideObject(obj)
			obj.shown = false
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
	table.insert(window.connections, RunService.RenderStepped:Connect(function()
		pcall(updateESP)
	end))
	table.insert(window.cleanups, function()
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

	-- Campo de visao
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

	tab:Slider("Campo de visao", 40, 120, 90, function(v) fovValue = math.clamp(v, 40, 120) end)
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

	-- Movimento universal: noclip, velocidade e voo
	local noclipConn, flyConn, speedConn
	local oldSpeed
	local flying = false
	local flySpeed = 55
	local speedValue = 32
	local function getCharacterParts()
		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		return char, hum, root
	end

	tab:Toggle("Noclip", false, function(on)
		if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
		if on then
			noclipConn = RunService.Stepped:Connect(function()
				local char = localPlayer.Character
				if not char then return end
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then part.CanCollide = false end
				end
			end)
		else
			local char = localPlayer.Character
			if char then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
				end
			end
		end
	end)

	tab:Slider("Velocidade", 1, 59, 32, function(v) speedValue = math.clamp(v, 1, 59) end)
	tab:Toggle("Ativar velocidade", false, function(on)
		if speedConn then speedConn:Disconnect(); speedConn = nil end
		if on then
			speedConn = RunService.Heartbeat:Connect(function()
				local _, hum = getCharacterParts()
				if hum and hum.Health > 0 then
					if oldSpeed == nil then oldSpeed = hum.WalkSpeed end
					hum.WalkSpeed = speedValue
				end
			end)
		else
			local _, hum = getCharacterParts()
			if hum and oldSpeed ~= nil then hum.WalkSpeed = oldSpeed end
			oldSpeed = nil
		end
	end)

	tab:Slider("Velocidade do fly", 20, 120, 55, function(v) flySpeed = v end)
	tab:Toggle("Fly", false, function(on)
		if flyConn then flyConn:Disconnect(); flyConn = nil end
		flying = on
		if on then
			flyConn = RunService.RenderStepped:Connect(function()
				local _, hum, root = getCharacterParts()
				local cam = workspace.CurrentCamera
				if not hum or not root or not cam or hum.Health <= 0 then return end
				local move = hum.MoveDirection
				local vertical = 0
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical -= 1 end
				if UserInputService.TouchEnabled and hum.MoveDirection.Magnitude == 0 then vertical = 0 end
				root.AssemblyLinearVelocity = (move * flySpeed) + Vector3.new(0, vertical * flySpeed, 0)
				hum:ChangeState(Enum.HumanoidStateType.Physics)
			end)
		else
			local _, hum, root = getCharacterParts()
			if root then root.AssemblyLinearVelocity = Vector3.zero end
			if hum then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
		end
	end)

	-- Auto Clicker: clique esquerdo repetido enquanto ativado
	local clickerConn
	local clickerCPS = 8
	local clickerAccumulator = 0
	tab:Slider("Auto Clicker (CPS)", 1, 20, 8, function(v)
		clickerCPS = math.clamp(v, 1, 20)
	end)
	tab:Toggle("Ativar Auto Clicker", false, function(on)
		if clickerConn then clickerConn:Disconnect(); clickerConn = nil end
		if on then
			local ok, vim = pcall(function()
				return game:GetService("VirtualInputManager")
			end)
			if not ok or not vim then return end
			clickerAccumulator = 0
			clickerConn = RunService.Heartbeat:Connect(function(dt)
				clickerAccumulator += dt
				local interval = 1 / clickerCPS
				if clickerAccumulator >= interval then
					clickerAccumulator %= interval
					local mouse = UserInputService:GetMouseLocation()
					pcall(function()
						vim:SendMouseButtonEvent(mouse.X, mouse.Y, 0, true, game, 0)
						vim:SendMouseButtonEvent(mouse.X, mouse.Y, 0, false, game, 0)
					end)
				end
			end)
		end
	end)

	tab:Label("Feito por L7NS 🇩🇪")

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
		restoreFov()
		if afkConn then afkConn:Disconnect() end
		if clickerConn then clickerConn:Disconnect() end
		if noclipConn then noclipConn:Disconnect() end
		if flyConn then flyConn:Disconnect() end
		if speedConn then speedConn:Disconnect() end
		local char = localPlayer.Character
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
			end
		end
		local _, hum = getCharacterParts()
		if hum and oldSpeed ~= nil then hum.WalkSpeed = oldSpeed end
	end)
end

--// ESP de itens do Dropzone: usa Highlight/BillboardGui, sem Drawing API
local function buildDropzoneLootTab(window)
	local tab = window:Tab("Loot ESP")
	local enabled = false
	local tracked = {}
	local keywords = { "loot", "ammo", "med", "armor", "weapon", "gun", "rifle", "crate", "supply", "cash", "bag", "drop" }
	local function matches(inst: Instance): boolean
		local n = string.lower(inst.Name)
		for _, word in ipairs(keywords) do
			if string.find(n, word, 1, true) then return true end
		end
		return inst:IsA("Tool")
	end
	local function adornee(inst: Instance): BasePart?
		if inst:IsA("BasePart") then return inst end
		if inst:IsA("Model") then return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true) end
		if inst:IsA("Tool") then return inst:FindFirstChildWhichIsA("BasePart", true) end
		return nil
	end
	local function remove(inst: Instance)
		local data = tracked[inst]
		if not data then return end
		if data.highlight then data.highlight:Destroy() end
		if data.gui then data.gui:Destroy() end
		tracked[inst] = nil
	end
	local function add(inst: Instance)
		if tracked[inst] or not matches(inst) then return end
		local part = adornee(inst)
		if not part then return end
		local h = Instance.new("Highlight")
		h.Name = "HubLootHighlight"
		h.Adornee = inst:IsA("Model") and inst or part
		h.FillColor = Color3.fromRGB(255, 205, 70)
		h.OutlineColor = Color3.fromRGB(255, 245, 190)
		h.FillTransparency = 0.72
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Enabled = true
		h.Parent = game:GetService("CoreGui")
		local bb = Instance.new("BillboardGui")
		bb.Name = "HubLootLabel"
		bb.Adornee = part
		bb.Size = UDim2.fromOffset(160, 24)
		bb.StudsOffset = Vector3.new(0, 2, 0)
		bb.AlwaysOnTop = true
		bb.Parent = game:GetService("CoreGui")
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextColor3 = Color3.fromRGB(255, 225, 120)
		label.TextStrokeTransparency = 0.25
		label.Text = inst.Name
		label.Parent = bb
		tracked[inst] = { highlight = h, gui = bb }
	end
	local function refresh()
		for _, inst in ipairs(workspace:GetDescendants()) do
			if inst:IsA("Tool") or inst:IsA("Model") or inst:IsA("BasePart") then add(inst) end
		end
	end
	tab:Label("Marca itens reconhecidos pelo nome no mapa.")
	tab:Toggle("ESP de loot", false, function(on)
		enabled = on
		if on then refresh() else
			for inst in pairs(tracked) do remove(inst) end
		end
	end)
	local addedConn = workspace.DescendantAdded:Connect(function(inst)
		if enabled then task.defer(add, inst) end
	end)
	table.insert(window.connections, addedConn)
	table.insert(window.cleanups, function()
		enabled = false
		for inst in pairs(tracked) do remove(inst) end
	end)
end

--// MM2: identifica funções por dados replicados e ferramentas visíveis
local function getMM2Role(player: Player): string
	local function readValue(container: Instance?): string?
		if not container then return nil end
		for _, obj in ipairs(container:GetDescendants()) do
			if (obj:IsA("StringValue") or obj:IsA("BoolValue")) then
				local n = string.lower(obj.Name)
				local v = string.lower(tostring(obj.Value))
				if n:find("role", 1, true) or n:find("team", 1, true) then
					if v:find("murder", 1, true) or v == "killer" then return "Murderer" end
					if v:find("sheriff", 1, true) or v:find("marshal", 1, true) then return "Sheriff" end
					if v:find("innocent", 1, true) then return "Innocent" end
				end
			end
		end
		return nil
	end
	local role = readValue(player) or readValue(player:FindFirstChild("PlayerData"))
		or readValue(player.Character) or readValue(player:FindFirstChildOfClass("Backpack"))
	if role then return role end
	local function hasTool(words: {string}): boolean
		for _, container in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
			if container then
				for _, obj in ipairs(container:GetChildren()) do
					if obj:IsA("Tool") then
						local n = string.lower(obj.Name)
						for _, word in ipairs(words) do if n:find(word, 1, true) then return true end end
					end
				end
			end
		end
		return false
	end
	if hasTool({ "knife" }) then return "Murderer" end
	if hasTool({ "gun", "revolver", "pistol" }) then return "Sheriff" end
	return "Innocent"
end

local function buildMM2Tab(window)
	local tab = window:Tab("MM2")
	local roleHighlights = {}
	local itemHighlights = {}
	local roleEnabled = { Innocent = false, Murderer = false, Sheriff = false }
	local weaponESP = false
	local coinFarm = false
	local farmConn
	local coinParts = {}
	local function registerCoin(inst: Instance)
		if inst:IsA("BasePart") and string.lower(inst.Name):find("coin", 1, true) then coinParts[inst] = true end
	end
	for _, inst in ipairs(workspace:GetDescendants()) do registerCoin(inst) end
	local coinAdded = workspace.DescendantAdded:Connect(registerCoin)
	local coinRemoved = workspace.DescendantRemoving:Connect(function(inst) coinParts[inst] = nil end)
	table.insert(window.connections, coinAdded)
	table.insert(window.connections, coinRemoved)
	local function clearRole(player)
		local h = roleHighlights[player]
		if h then h:Destroy(); roleHighlights[player] = nil end
	end
	local colors = {
		Innocent = Color3.fromRGB(70, 235, 100),
		Murderer = Color3.fromRGB(255, 65, 65),
		Sheriff = Color3.fromRGB(70, 145, 255),
	}
	local function updateRole(player: Player)
		clearRole(player)
		local role = getMM2Role(player)
		if not roleEnabled[role] or not player.Character then return end
		local h = Instance.new("Highlight")
		h.Name = "HubMM2RoleESP"
		h.Adornee = player.Character
		h.FillColor = colors[role]
		h.OutlineColor = colors[role]
		h.FillTransparency = 0.72
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent = game:GetService("CoreGui")
		roleHighlights[player] = h
	end
	local function refreshRoles()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= localPlayer then updateRole(player) end
		end
	end
	for role, label in pairs({ Innocent = "ESP inocente (verde)", Murderer = "ESP killer (vermelho)", Sheriff = "ESP xerife (azul)" }) do
		tab:Toggle(label, false, function(on) roleEnabled[role] = on; refreshRoles() end)
	end
	tab:Toggle("ESP arma (faca e revólver)", false, function(on)
		weaponESP = on
		for inst, h in pairs(itemHighlights) do h:Destroy(); itemHighlights[inst] = nil end
		if on then
			for _, inst in ipairs(workspace:GetDescendants()) do
				local n = string.lower(inst.Name)
				if (n:find("knife", 1, true) or n:find("gun", 1, true) or n:find("revolver", 1, true)) and (inst:IsA("Tool") or inst:IsA("Model") or inst:IsA("BasePart")) then
					local h = Instance.new("Highlight")
					h.Adornee = inst:IsA("Model") and inst or (inst:IsA("Tool") and inst:FindFirstChildWhichIsA("BasePart", true) or inst)
					if h.Adornee then h.FillColor = Color3.fromRGB(255, 220, 80); h.OutlineColor = h.FillColor; h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; h.Parent = game:GetService("CoreGui"); itemHighlights[inst] = h else h:Destroy() end
				end
			end
		end
	end)
	tab:Toggle("Auto farm moedas", false, function(on)
		coinFarm = on
		if farmConn then farmConn:Disconnect(); farmConn = nil end
		if not on then return end
		if not firetouchinterest then
			tab:Label("Executor sem suporte a coleta por toque.")
			return
		end
		local acc = 0
		farmConn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.35 then return end
			acc = 0
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not hum or not root then return end
			local nearest, nearestDistance = nil, math.huge
			for coin in pairs(coinParts) do
				if coin.Parent and coin:IsDescendantOf(workspace) then
					local distance = (coin.Position - root.Position).Magnitude
					if distance < nearestDistance then nearest, nearestDistance = coin, distance end
				else
					coinParts[coin] = nil
				end
			end
			if nearest then
				if nearestDistance < 12 then
					pcall(firetouchinterest, root, nearest, 0)
					pcall(firetouchinterest, root, nearest, 1)
				else
					hum:MoveTo(nearest.Position)
				end
			end
		end)
	end)
	tab:Label("A identificação depende das informações replicadas pelo servidor.")
	local roleAccumulator = 0
	local roleConn = RunService.Heartbeat:Connect(function(dt)
		roleAccumulator += dt
		if roleAccumulator >= 0.75 then
			roleAccumulator = 0
			if roleEnabled.Innocent or roleEnabled.Murderer or roleEnabled.Sheriff then refreshRoles() end
		end
	end)
	table.insert(window.connections, roleConn)
	table.insert(window.connections, Players.PlayerRemoving:Connect(clearRole))
	table.insert(window.cleanups, function()
		if farmConn then farmConn:Disconnect() end
		for player in pairs(roleHighlights) do clearRole(player) end
		for inst, h in pairs(itemHighlights) do h:Destroy(); itemHighlights[inst] = nil end
		coinFarm = false
		table.clear(coinParts)
	end)
end

local function buildVisualTab(window)
local visual = window:Tab("Visual")
startNPCTracking(window)

if hasDrawing then
	startESP(window)

	visual:Toggle("ESP (ligar/desligar)", false, function(on) esp.Enabled = on end)
	visual:Toggle("Jogadores", true, function(on) esp.ShowPlayers = on end)
	visual:Toggle(profile.robotsLabel, true, function(on) esp.ShowRobots = on end)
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
	visual:Toggle("Ignorar time", false, function(on) esp.TeamCheck = on end)
	visual:Slider("Distancia max", 100, 2000, 1000, function(v) esp.MaxDistance = v end)

	local palette = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 70, 70),
		Color3.fromRGB(70, 255, 120),
		Color3.fromRGB(90, 130, 255),
		Color3.fromRGB(255, 220, 70),
	}
	local colorIndex = 1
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

	if extras then extras(playerTab) end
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
	FOV = 120,
	Smoothing = 30,
	Part = "Head",
	TeamCheck = false,
	WallCheck = false,
	TargetPlayers = true,
	TargetRobots = true,
	Lock = true,
	UseCenter = UserInputService.TouchEnabled and not UserInputService.MouseEnabled,
	Mode = "Segurar",
	BindIsMouse = true,
	BindValue = Enum.UserInputType.MouseButton2,
	Active = false,
}

local genv = (getgenv and getgenv()) or _G
local hasHook = hookmetamethod ~= nil and checkcaller ~= nil and getnamecallmethod ~= nil

--// Estado compartilhado com os hooks (instalados uma vez por versao)
local AIM_VERSION = 2
local previousState = genv.UIAimState
if previousState and previousState.version ~= AIM_VERSION then
	previousState.silent = false
	previousState.target = nil
	previousState.pos = nil
	genv.UIAimState = nil
end

local aimState = genv.UIAimState
if not aimState then
	aimState = { version = AIM_VERSION, silent = false, target = nil, pos = nil }
	genv.UIAimState = aimState

	if hasHook then
		local mouse = localPlayer:GetMouse()
		local wrap = newcclosure or function(f) return f end

		local oldIndex
		oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
			local target, pos = aimState.target, aimState.pos
			if aimState.silent and target and pos and self == mouse and not checkcaller() then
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
			if aimState.silent and target and pos and not checkcaller() then
				local method = getnamecallmethod()

				if method == "Raycast" and self == workspace then
					local args = table.pack(...)
					local origin, dir = args[1], args[2]
					if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
						args[2] = (pos - origin).Unit * dir.Magnitude
						if setnamecallmethod then setnamecallmethod(method) end
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end

				elseif (method == "FindPartOnRay"
					or method == "FindPartOnRayWithIgnoreList"
					or method == "FindPartOnRayWithWhitelist") and self == workspace then
					local args = table.pack(...)
					local ray = args[1]
					if typeof(ray) == "Ray" then
						args[1] = Ray.new(ray.Origin, (pos - ray.Origin).Unit * ray.Direction.Magnitude)
						if setnamecallmethod then setnamecallmethod(method) end
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end

				elseif (method == "ScreenPointToRay" or method == "ViewportPointToRay")
					and self == workspace.CurrentCamera then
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
				local sameTeam = aim.TeamCheck and player.Team ~= nil and player.Team == localPlayer.Team
				local roleAllowed = true
				if profile.mm2Mode then
					roleAllowed = getMM2Role(localPlayer) == "Sheriff" and getMM2Role(player) == "Murderer"
				end
				if not sameTeam and roleAllowed then fn(player.Character) end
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

	local aiming = aim.Enabled and aim.Active
	local part, char = nil, nil
	if aiming or aim.Silent then
		part, char = pickTarget()
	end
	lockedChar = (aim.Lock and char) or nil

	local aimPos = part and part.Position or nil

	aimState.target = (aim.Silent and part) or nil
	aimState.pos = (aim.Silent and aimPos) or nil

	if aiming and aimPos then
		-- suavizacao independente de FPS
		local keep = math.clamp(aim.Smoothing, 0, 95) / 100
		local alpha = 1 - keep ^ math.clamp(dt * 60, 0.2, 5)
		local goal = CFrame.lookAt(camera.CFrame.Position, aimPos)
		camera.CFrame = camera.CFrame:Lerp(goal, alpha)
	end
end

pcall(function() RunService:UnbindFromRenderStep("UIAimbot") end)
RunService:BindToRenderStep("UIAimbot", Enum.RenderPriority.Camera.Value + 1, function(dt)
	pcall(aimStep, dt)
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
if profile.mm2Mode then
	aimTab:Label("MM2: mira no assassino somente quando você for Xerife.")
	aimTab:Label("Botão direito mira; botão esquerdo dispara manualmente.")
end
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
aimTab:Toggle("Mira no centro da tela", aim.UseCenter, function(on) aim.UseCenter = on end)
aimTab:Toggle("Botao de mira na tela", aimButton.Visible, function(on) aimButton.Visible = on end)
aimTab:Toggle("Mover botao de mira", false, function(on) moveMode = on end)
aimTab:Slider("FOV", 30, 300, 120, function(v) aim.FOV = v end)
aimTab:Slider("Suavidade", 0, 95, 30, function(v) aim.Smoothing = v end)

local listening = false
local bindButton
bindButton = aimTab:Button("Tecla: " .. bindName(), function()
	listening = true
	bindButton.Text = "Pressione uma tecla ou botao..."
end)

local modeButton
modeButton = aimTab:Button("Modo: " .. aim.Mode, function()
	aim.Mode = aim.Mode == "Segurar" and "Alternar" or "Segurar"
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

aimTab:Toggle("Ignorar time", false, function(on) aim.TeamCheck = on end)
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
	settings:Label("Tecla L: minimizar / abrir a janela")
	settings:Button("Trocar de jogo", function()
		window:Destroy()
		onSwitch()
	end)
	settings:Button("Fechar interface", function()
		window:Destroy()
	end)
end

--// Perfis de jogo
local startLoader

local function launch(gameName: string)
	profile.classify = false
	profile.robotsLabel = "Robos (IA)"
	profile.npcTag = "[ROBO]"
	profile.bossMinHealth = 300
	profile.mm2Mode = gameName == "Murder Mystery 2"
	table.clear(npcKindCache)

	local window = UI.new("Hub - " .. gameName)

	if gameName == "Projeto Delta" then
		profile.classify = true
		profile.robotsLabel = "Bandidos (IA)"
		profile.npcTag = "[BANDIDO]"

		buildVisualTab(window)
		buildQuestTab(window)
		buildPlayerTab(window, function(tab)
			addNoFall(tab, window)
		end)
		buildServerTab(window)
		buildAimbotTab(window)
		buildScannerTab(window)

	elseif gameName == "Universal" then
		profile.robotsLabel = "NPCs"
		profile.npcTag = "[NPC]"

		buildVisualTab(window)
		buildPlayerTab(window, function(tab)
			addUniversalExtras(tab, window)
		end)
		buildServerTab(window)
		buildAimbotTab(window)
		buildScannerTab(window)

	elseif gameName == "Murder Mystery 2" then
		profile.robotsLabel = "NPCs"
		buildMM2Tab(window)
		buildPlayerTab(window)
		buildServerTab(window)
		buildAimbotTab(window)

	else -- Dropzone
		buildVisualTab(window)
		buildDropzoneLootTab(window)
		buildPlayerTab(window)
		buildServerTab(window)
		buildAimbotTab(window)
	end

	buildConfigTab(window, startLoader)
	return window
end

startLoader = function()
	UI.Loader(launch)
end

startLoader()

return UI
