local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local SoundService = game:GetService("SoundService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local HUB_VERSION = "v6"
local GAMES_BASE_URL = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-Hub-v6/main/src/games/"
local HUB_TOGGLE_KEY = Enum.KeyCode.F8

local GAME_MODULES = {
	{ code = "MM2", slug = "mm2", name = "Murder Mystery 2", desc = "Funcoes, GunDrop e TP" },
	{ code = "PGY", slug = "pgy", name = "Piggy", desc = "Modulo src/games/pgy.lua" },
	{ code = "SPD", slug = "spd", name = "Spider", desc = "Modulo src/games/spd.lua" },
	{ code = "DRS", slug = "drs", name = "Doors", desc = "Modulo src/games/drs.lua" },
	{ code = "MES", slug = "mes", name = "Meme Sea", desc = "Modulo src/games/mes.lua" },
	{ code = "FTAP", slug = "ftap", name = "Fling Things And People", desc = "Dash, forca e ESP" },
	{ code = "NDS", slug = "nds", name = "Natural Disaster Survival", desc = "Modulo src/games/nds.lua" },
}

local PLACE_TO_GAME = {
	-- [142823291] = { code = "MM2", slug = "mm2", name = "Murder Mystery 2" },
	-- [4623386862] = { code = "PGY", slug = "pgy", name = "Piggy" },
}

local THEMES = {
	lilas = {
		label = "Lilas Neon",
		bg = Color3.fromRGB(26, 16, 39),
		top = Color3.fromRGB(17, 10, 27),
		side = Color3.fromRGB(20, 12, 31),
		content = Color3.fromRGB(33, 21, 49),
		row = Color3.fromRGB(45, 28, 66),
		accent = Color3.fromRGB(168, 85, 247),
		accentStrong = Color3.fromRGB(124, 58, 237),
		textSoft = Color3.fromRGB(216, 180, 254),
	},
	cyber = {
		label = "Cyber Roxo",
		bg = Color3.fromRGB(18, 13, 36),
		top = Color3.fromRGB(11, 8, 24),
		side = Color3.fromRGB(15, 11, 30),
		content = Color3.fromRGB(25, 19, 48),
		row = Color3.fromRGB(37, 28, 68),
		accent = Color3.fromRGB(217, 70, 239),
		accentStrong = Color3.fromRGB(147, 51, 234),
		textSoft = Color3.fromRGB(245, 208, 254),
	},
	dark = {
		label = "Dark Contraste",
		bg = Color3.fromRGB(16, 16, 22),
		top = Color3.fromRGB(10, 10, 14),
		side = Color3.fromRGB(13, 13, 18),
		content = Color3.fromRGB(22, 22, 30),
		row = Color3.fromRGB(32, 32, 43),
		accent = Color3.fromRGB(139, 92, 246),
		accentStrong = Color3.fromRGB(91, 33, 182),
		textSoft = Color3.fromRGB(196, 181, 253),
	},
}

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local oldHub = playerGui:FindFirstChild("YuriHubV6")
if oldHub then oldHub:Destroy() end

local loadingGui = playerGui:FindFirstChild("LoadingScreenYuriHubV6")
if loadingGui then loadingGui.Destroying:Wait() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "YuriHubV6"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 50
screenGui.Parent = playerGui

-- Som sutil opcional
local soundEnabled = true
local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://9118823101"
clickSound.Volume = 0.25
clickSound.Parent = SoundService

local function playClick()
	if not soundEnabled then return end
	pcall(function() clickSound:Play() end)
end

-- Logs
local logHistory = {}
local logLabels = {}
local function pushLog(msg)
	local stamp = os.date("%H:%M:%S")
	table.insert(logHistory, 1, "[" .. stamp .. "] " .. tostring(msg))
	if #logHistory > 24 then table.remove(logHistory) end
	for i, lbl in ipairs(logLabels) do
		if lbl and lbl.Parent then lbl.Text = logHistory[i] or "" end
	end
end

-- Toast notifications
local notifyHolder = Instance.new("Frame")
notifyHolder.Size = UDim2.new(0, 300, 1, -24)
notifyHolder.Position = UDim2.new(1, -314, 0, 12)
notifyHolder.BackgroundTransparency = 1
notifyHolder.Parent = screenGui

local notifyLayout = Instance.new("UIListLayout")
notifyLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifyLayout.Padding = UDim.new(0, 8)
notifyLayout.Parent = notifyHolder

local activeTheme = THEMES.lilas
local themeTargets = { bg = {}, top = {}, side = {}, content = {}, row = {}, accent = {}, accentStrong = {}, textSoft = {} }

local function registerTheme(bucket, inst, prop)
	table.insert(themeTargets[bucket], { inst = inst, prop = prop })
end

local function applyTheme(key)
	local t = THEMES[key] or THEMES.lilas
	activeTheme = t
	for bucket, list in pairs(themeTargets) do
		local col = t[bucket]
		for _, item in ipairs(list) do
			if item.inst and item.inst.Parent then
				TweenService:Create(item.inst, TweenInfo.new(0.2), { [item.prop] = col }):Play()
			end
		end
	end
end

local function notify(msg)
	pushLog(msg)
	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, 44)
	toast.BackgroundColor3 = activeTheme.top
	toast.BorderSizePixel = 0
	toast.Parent = notifyHolder
	Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke", toast)
	stroke.Color = activeTheme.accent
	stroke.Thickness = 1

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 8, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = msg
	lbl.TextColor3 = Color3.fromRGB(247, 238, 255)
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextWrapped = true
	lbl.Parent = toast

	task.delay(2.8, function()
		if toast and toast.Parent then
			TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.wait(0.3)
			toast:Destroy()
		end
	end)
end

-- Janela principal
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 580, 0, 380)
mainFrame.Position = UDim2.new(0.5, -290, 0.5, -190)
mainFrame.BackgroundColor3 = activeTheme.bg
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)
registerTheme("bg", mainFrame, "BackgroundColor3")

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = mainFrame

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(360, 240)
sizeConstraint.MaxSize = Vector2.new(920, 640)
sizeConstraint.Parent = mainFrame

local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = activeTheme.accent
mainStroke.Thickness = 1.3
mainStroke.Transparency = 0.25
registerTheme("accent", mainStroke, "Color")

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 46)
topBar.BackgroundColor3 = activeTheme.top
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 1
