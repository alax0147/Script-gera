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
		DisplayOrder = 100,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.gui.Parent = getParent()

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

	--// Tecla K minimiza / abre a janela
	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.K and not UserInputService:GetFocusedTextBox() then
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
		Size = UDim2.fromOffset(340, 360),
		Position = UDim2.new(0.5, -170, 0.5, -180),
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
			Position = UDim2.fromOffset(20, 80 + (i - 1) * 56),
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
			elseif string.find(lower, "murder", 1, true) or string.find(lower, "mm2", 1, true) then
				suggestion = "Murder Mystery 2"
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
	roleOf = false,
	noNPC = false,
	gunESP = false,
	loot = false,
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

local ROLE_COLORS = {
	innocent = Color3.fromRGB(60, 220, 90),
	killer = Color3.fromRGB(255, 50, 50),
	sheriff = Color3.fromRGB(60, 130, 255),
}
local ROLE_TAGS = { innocent = "[INOCENTE]", killer = "[KILLER]", sheriff = "[XERIFE]" }
esp.Roles = { innocent = true, killer = true, sheriff = true }

local function drawEntity(key: Instance, obj, camPos: Vector3): boolean
	local isNPC = obj.isNPC
	local char: Model?
	local kind = "player"
	local quest = nil
	local role = nil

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
	if role then color = ROLE_COLORS[role] end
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
			label = isNPC and tag or (role and (ROLE_TAGS[role] .. " " .. key.DisplayName) or key.DisplayName)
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

--// Auto click (jogos de farm)
local function addAutoClick(window)
	local tab = window:Tab("AutoClick")
	local ac = { Enabled = false, CPS = 10, Mode = 1, Range = 15, Button = nil, Point = nil }
	local modes = { "Ferramenta", "Botao da tela", "Prompts/Clicks perto", "Ponto da tela" }
	local VIM = game:GetService("VirtualInputManager")
	local GuiService = game:GetService("GuiService")
	local picking = false
	local acc = 0
	local prompts, clicks = nil, nil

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
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				reg(d)
				n += 1
				if n % 4000 == 0 then task.wait() end
			end
		end)
		table.insert(window.connections, workspace.DescendantAdded:Connect(reg))
		table.insert(window.connections, workspace.DescendantRemoving:Connect(function(d)
			prompts[d] = nil
			clicks[d] = nil
		end))
	end

	local function fireButton(btn: GuiButton)
		if getconnections then
			local conns = getconnections(btn.MouseButton1Click)
			if #conns == 0 then conns = getconnections(btn.Activated) end
			for _, c in ipairs(conns) do
				pcall(function() c:Fire() end)
			end
		elseif firesignal then
			pcall(firesignal, btn.MouseButton1Click)
		end
	end

	local function doClick()
		local mode = ac.Mode
		if mode == 1 then
			local char = localPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then tool:Activate() end

		elseif mode == 2 then
			local btn = ac.Button
			if btn and btn.Parent then fireButton(btn) end

		elseif mode == 3 then
			local char = localPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (root and prompts and clicks) then return end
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

		elseif mode == 4 then
			local p = ac.Point
			if p then
				pcall(function()
					VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
					VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
				end)
			end
		end
	end

	tab:Toggle("Auto click", false, function(on)
		ac.Enabled = on
		acc = 0
		if on and ac.Mode == 3 then startInteractTracking() end
	end)
	tab:Slider("Cliques por segundo", 1, 30, 10, function(v) ac.CPS = v end)
	tab:Slider("Alcance (modo prompts)", 5, 50, 15, function(v) ac.Range = v end)

	local targetLabel = tab:Label("Modo: " .. modes[ac.Mode])
	local modeButton
	modeButton = tab:Button("Trocar modo", function()
		ac.Mode = ac.Mode % #modes + 1
		picking = false
		targetLabel.Text = "Modo: " .. modes[ac.Mode]
		if ac.Mode == 3 and ac.Enabled then startInteractTracking() end
	end)

	local pickButton
	pickButton = tab:Button("Escolher alvo (depois toque na tela)", function()
		if ac.Mode == 2 or ac.Mode == 4 then
			picking = true
			targetLabel.Text = "Toque agora no botao/ponto do jogo..."
		else
			targetLabel.Text = "Modo: " .. modes[ac.Mode] .. " (nao precisa de alvo)"
		end
	end)

	table.insert(window.connections, UserInputService.InputBegan:Connect(function(input)
		if not picking then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		picking = false

		local pos = input.Position
		if ac.Mode == 2 then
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
			targetLabel.Text = found and ("Botao: " .. found.Name) or "Nenhum botao ali. Tente de novo."
		else
			local inset = GuiService:GetGuiInset()
			ac.Point = Vector2.new(pos.X + inset.X, pos.Y + inset.Y)
			targetLabel.Text = "Ponto: " .. math.floor(ac.Point.X) .. ", " .. math.floor(ac.Point.Y)
		end
	end))

	table.insert(window.connections, RunService.Heartbeat:Connect(function(dt)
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
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			local c = d.ClassName
			if c == "ProximityPrompt" or c == "Tool" then registry[d] = true end
			n += 1
			if n % 4000 == 0 then task.wait() end
		end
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
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			reg(d)
			n += 1
			if n % 4000 == 0 then task.wait() end
		end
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
			local n = 0
			for _, inst in ipairs(workspace:GetDescendants()) do
				if myToken ~= token then return end
				optimizeInstance(inst)
				if inst:IsA("BasePart") and inst.CastShadow then
					shadowParts[inst] = true
					inst.CastShadow = false
				end
				n += 1
				if n % 3000 == 0 then task.wait() end
			end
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
	visual:Toggle("Ignorar time", false, function(on) esp.TeamCheck = on end)
	visual:Slider("Distancia max", 100, 2000, 1000, function(v) esp.MaxDistance = v end)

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
	TeamCheck = false,
	WallCheck = false,
	TargetPlayers = true,
	TargetRobots = true,
	Lock = true,
	UseCenter = UserInputService.TouchEnabled,
	Mode = UserInputService.TouchEnabled and "Sempre" or "Segurar",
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
				if not sameTeam then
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
		-- suavizacao independente de FPS
		local keep = math.clamp(aim.Smoothing, 0, 95) / 100
		local alpha = 1 - keep ^ math.clamp(dt * 60, 0.2, 5)
		local goal = CFrame.lookAt(camera.CFrame.Position, aimPos)
		camera.CFrame = camera.CFrame:Lerp(goal, alpha)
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
	settings:Label("Tecla K: minimizar / abrir a janela")
	addOptimizer(settings, window)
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
	profile.roleOf = false
	profile.noNPC = false
	profile.gunESP = false
	profile.loot = false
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
	esp.Roles = { innocent = true, killer = true, sheriff = true }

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

	elseif gameName == "Murder Mystery 2" then
		profile.noNPC = true
		profile.roleOf = mm2Role
		profile.gunESP = true

		buildVisualTab(window)
		addSheriffTab(window)
		buildPlayerTab(window)
		buildServerTab(window)

	elseif gameName == "Universal" then
		profile.robotsLabel = "NPCs"
		profile.npcTag = "[NPC]"
		profile.loot = true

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
	return window
end

startLoader = function()
	UI.Loader(launch)
end

startLoader()

return UI
