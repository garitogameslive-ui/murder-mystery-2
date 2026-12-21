local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local HUB_URLS = {
	"https://raw.githubusercontent.com/garitogameslive-ui/murder-mystery-2/main/src/yurihubv6.lua",
	"https://raw.githubusercontent.com/garitogameslive-ui/Yuri-Hub-v6/main/src/yurihubv6.lua",
}
local ANIM_URLS = {
	"https://raw.githubusercontent.com/garitogameslive-ui/murder-mystery-2/main/src/anim/HubAnimations.lua",
	"https://raw.githubusercontent.com/garitogameslive-ui/Yuri-Hub-v6/main/src/anim/HubAnimations.lua",
}
local LOAD_DURATION = 2.2

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local oldLoading = playerGui:FindFirstChild("LoadingScreenYuriHubV6")
if oldLoading then oldLoading:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreenYuriHubV6"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = playerGui

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(17, 10, 27)
bg.BorderSizePixel = 0
bg.Parent = gui

local holder = Instance.new("Frame")
holder.Size = UDim2.new(0, 110, 0, 110)
holder.Position = UDim2.new(0.5, -55, 0.5, -75)
holder.BackgroundTransparency = 1
holder.Parent = bg

local icon = Instance.new("ImageLabel")
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Position = UDim2.fromScale(0.5, 0.5)
icon.Size = UDim2.fromScale(1, 1)
icon.BackgroundColor3 = Color3.fromRGB(45, 28, 66)
icon.BorderSizePixel = 0
icon.Image = ICON_ASSET_ID
icon.ScaleType = Enum.ScaleType.Crop
icon.Parent = holder
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

local stroke = Instance.new("UIStroke", icon)
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 2.5

local status = Instance.new("TextLabel")
status.Size = UDim2.new(0, 360, 0, 36)
status.Position = UDim2.new(0.5, -180, 0.5, 52)
status.BackgroundTransparency = 1
status.Text = "Carregando Yuri Hub v6..."
status.TextColor3 = Color3.fromRGB(245, 235, 255)
status.Font = Enum.Font.GothamBold
status.TextSize = 14
status.TextWrapped = true
status.Parent = bg

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(0, 260, 0, 8)
barBg.Position = UDim2.new(0.5, -130, 0.5, 94)
barBg.BackgroundColor3 = Color3.fromRGB(33, 21, 49)
barBg.BorderSizePixel = 0
barBg.Parent = bg
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

local function tryFetch(urls)
	for _, baseUrl in ipairs(urls) do
		local ok, src = pcall(function()
			return game:HttpGet(baseUrl .. "?t=" .. tostring(os.time()))
		end)
		if ok and type(src) == "string" and #src > 20 and not src:find("<!DOCTYPE html>", 1, true) then
			return true, src, baseUrl
		end
	end
	return false, "404 ou HTML retornado", ""
end

-- TweenSlop no ícone
local running = true
task.spawn(function()
	local okAnim, animSrc = tryFetch(ANIM_URLS)
	if okAnim then
		local okMod, animMod = pcall(function() return loadstring(animSrc)() end)
		if okMod and type(animMod) == "table" and animMod.startIconSlop then
			local stopFn = animMod.startIconSlop(icon, 0.65)
			while running and icon.Parent do task.wait(0.1) end
			if stopFn then pcall(stopFn) end
			return
		end
	end
	while running and icon.Parent do
		local t1 = TweenService:Create(icon, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Rotation = -10 })
		t1:Play(); t1.Completed:Wait()
		if not running then break end
		local t2 = TweenService:Create(icon, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Rotation = 10 })
		t2:Play(); t2.Completed:Wait()
	end
end)

local steps = {
	{ 0.35, "Verificando modulos R6..." },
	{ 0.7, "Baixando yurihubv6.lua..." },
	{ 1.0, "Abrindo Yuri Hub v6..." },
}

for _, step in ipairs(steps) do
	status.Text = step[2]
	local tw = TweenService:Create(barFill, TweenInfo.new(LOAD_DURATION / #steps, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(step[1], 0, 1, 0),
	})
	tw:Play()
	tw.Completed:Wait()
end

local okHub, hubSrc, usedUrl = tryFetch(HUB_URLS)
local compiledHub = nil
local compileErr = nil

if okHub then
	compiledHub, compileErr = loadstring(hubSrc)
end

running = false

-- Fade-out e remoção do loading
TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
TweenService:Create(status, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
TweenService:Create(barBg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
TweenService:Create(barFill, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
TweenService:Create(icon, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
task.wait(0.32)

if gui and gui.Parent then
	gui:Destroy()
end

if compiledHub then
	local okRun, runErr = pcall(compiledHub)
	if not okRun then
		warn("[YuriHubV6] Erro ao executar hub (" .. usedUrl .. "): " .. tostring(runErr))
	end
else
	-- Fallback visual pra você ver exatamente o que falhou em vez de ficar tela vazia
	local errGui = Instance.new("ScreenGui")
	errGui.Name = "YuriHubV6_LoadError"
	errGui.ResetOnSpawn = false
	errGui.Parent = playerGui

	local box = Instance.new("TextLabel")
	box.Size = UDim2.new(0, 420, 0, 84)
	box.Position = UDim2.new(0.5, -210, 0.5, -42)
	box.BackgroundColor3 = Color3.fromRGB(33, 21, 49)
	box.TextColor3 = Color3.fromRGB(247, 238, 255)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 12
	box.TextWrapped = true
	box.Text = "Falha ao abrir yurihubv6.lua:\n" .. tostring(compileErr or hubSrc)
	box.Parent = errGui
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	task.delay(6, function() if errGui.Parent then errGui:Destroy() end end)
end
