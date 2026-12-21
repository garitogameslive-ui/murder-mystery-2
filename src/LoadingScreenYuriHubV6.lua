local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local HUB_URL = "https://raw.githubusercontent.com/SEU_USUARIO/Yuri-Hub-v6/main/src/yurihubv6.lua"

local LOAD_DURATION = 4.5 -- Aumente aqui se quiser demorar ainda mais

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("LoadingScreenYuriHubV6")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreenYuriHubV6"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = playerGui

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(16, 9, 26)
bg.BorderSizePixel = 0
bg.Parent = gui

local card = Instance.new("Frame")
card.Size = UDim2.new(0, 340, 0, 215)
card.Position = UDim2.new(0.5, -170, 0.5, -107)
card.BackgroundColor3 = Color3.fromRGB(28, 17, 44)
card.BorderSizePixel = 0
card.Parent = bg
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

local stroke = Instance.new("UIStroke", card)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 1.5

local iconHolder = Instance.new("Frame")
iconHolder.Size = UDim2.new(0, 82, 0, 82)
iconHolder.Position = UDim2.new(0.5, -41, 0, 16)
iconHolder.BackgroundTransparency = 1
iconHolder.Parent = card

local icon = Instance.new("ImageLabel")
icon.Size = UDim2.fromScale(1, 1)
icon.Position = UDim2.fromScale(0.5, 0.5)
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.BackgroundColor3 = Color3.fromRGB(52, 27, 79)
icon.BorderSizePixel = 0
icon.Image = ICON_ASSET_ID
icon.ScaleType = Enum.ScaleType.Crop
icon.Parent = iconHolder
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

local iconStroke = Instance.new("UIStroke", icon)
iconStroke.Color = Color3.fromRGB(216, 180, 254)
iconStroke.Thickness = 2

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0, 28)
title.Position = UDim2.new(0, 12, 0, 108)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub v6"
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.Parent = card

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 22)
status.Position = UDim2.new(0, 12, 0, 138)
status.BackgroundTransparency = 1
status.Text = "Conectando ao repositório..."
status.TextColor3 = Color3.fromRGB(196, 165, 238)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.Parent = card

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -36, 0, 9)
barBg.Position = UDim2.new(0, 18, 0, 174)
barBg.BackgroundColor3 = Color3.fromRGB(48, 29, 71)
barBg.BorderSizePixel = 0
barBg.Parent = card
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(192, 132, 252)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

-- TweenSlop: balanço suave no ícone da Yuri
local slopRunning = true
local slopInfo = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

task.spawn(function()
	while slopRunning and icon and icon.Parent do
		local t1 = TweenService:Create(icon, slopInfo, {
			Rotation = -11,
			Position = UDim2.new(0.5, 0, 0.5, -5),
			Size = UDim2.new(1.06, 0, 1.06, 0),
		})
		t1:Play()
		t1.Completed:Wait()
		if not slopRunning then break end

		local t2 = TweenService:Create(icon, slopInfo, {
			Rotation = 11,
			Position = UDim2.new(0.5, 0, 0.5, 5),
			Size = UDim2.new(0.96, 0, 0.96, 0),
		})
		t2:Play()
		t2.Completed:Wait()
	end
end)

-- Barra + etapas de carregamento
TweenService:Create(barFill, TweenInfo.new(LOAD_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
	Size = UDim2.new(1, 0, 1, 0),
}):Play()

task.spawn(function()
	task.wait(LOAD_DURATION * 0.25)
	if status.Parent then status.Text = "Verificando dispositivo e escala..." end

	task.wait(LOAD_DURATION * 0.35)
	if status.Parent then status.Text = "Sincronizando módulos v6..." end

	task.wait(LOAD_DURATION * 0.40)
	if status.Parent then status.Text = "Abrindo Yuri Hub v6..." end

	local okHttp, src = pcall(function()
		return game:HttpGet(HUB_URL .. "?t=" .. tostring(os.time()))
	end)

	if okHttp and type(src) == "string" and #src > 0 then
		local fn, err = loadstring(src)
		if fn then
			pcall(fn)
		else
			warn("LoadingScreenYuriHubV6 loadstring error:", err)
		end
	else
		warn("LoadingScreenYuriHubV6 HttpGet falhou; verifique HUB_URL.")
	end

	slopRunning = false

	for _, obj in ipairs(gui:GetDescendants()) do
		if obj:IsA("Frame") then
			TweenService:Create(obj, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
		elseif obj:IsA("TextLabel") then
			TweenService:Create(obj, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
		elseif obj:IsA("ImageLabel") then
			TweenService:Create(obj, TweenInfo.new(0.45), { ImageTransparency = 1 }):Play()
		elseif obj:IsA("UIStroke") then
			TweenService:Create(obj, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		end
	end

	task.wait(0.5)
	gui:Destroy()
end)
