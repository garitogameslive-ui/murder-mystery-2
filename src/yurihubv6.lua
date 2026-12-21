local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local ICON_ASSET_ID = "rbxassetid://81069588413317"
local HUB_VERSION = "v6"
local GAMES_BASE_URL = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-Hub-v6/main/src/games/"
local CARTOON_FALL_URL = "https://raw.githubusercontent.com/garitogameslive-ui/Yuri-Hub-v6/main/src/anim/R6CartoonFall.lua"
local HUB_TOGGLE_KEY = Enum.KeyCode.F8

local GAME_MODULES = {
	{ code = "MM2", slug = "mm2", name = "Murder Mystery 2", desc = "Auto Farm Coins, GunDrop e TP" },
	{ code = "PGY", slug = "pgy", name = "Piggy", desc = "Modulo src/games/pgy.lua" },
	{ code = "SPD", slug = "spd", name = "Spider", desc = "Modulo src/games/spd.lua" },
	{ code = "DRS", slug = "drs", name = "Doors", desc = "Modulo src/games/drs.lua" },
	{ code = "MES", slug = "mes", name = "Meme Sea", desc = "Modulo src/games/mes.lua" },
	{ code = "FTAP", slug = "ftap", name = "Fling Things And People", desc = "Resonance preset: Dash e Jump" },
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

local destroyed = false
local connections = {}
local function trackConn(conn)
	if conn then table.insert(connections, conn) end
	return conn
end

local soundEnabled = true
local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://9118823101"
clickSound.Volume = 0.25
clickSound.Parent = SoundService

local function playClick()
	if destroyed or not soundEnabled then return end
	pcall(function() clickSound:Play() end)
end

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
	if destroyed then return end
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
	if destroyed then return end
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
		if destroyed or not toast or not toast.Parent then return end
		TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
		task.wait(0.3)
		if toast and toast.Parent then toast:Destroy() end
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
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)
registerTheme("top", topBar, "BackgroundColor3")

local topIcon = Instance.new("ImageLabel")
topIcon.Size = UDim2.new(0, 28, 0, 28)
topIcon.Position = UDim2.new(0, 12, 0.5, -14)
topIcon.BackgroundColor3 = activeTheme.row
topIcon.BorderSizePixel = 0
topIcon.Image = ICON_ASSET_ID
topIcon.ScaleType = Enum.ScaleType.Crop
topIcon.Parent = topBar
Instance.new("UICorner", topIcon).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 175, 1, 0)
title.Position = UDim2.new(0, 48, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Yuri Hub " .. HUB_VERSION
title.TextColor3 = Color3.fromRGB(247, 238, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local badge = Instance.new("TextLabel")
badge.Size = UDim2.new(0, 84, 0, 22)
badge.Position = UDim2.new(0, 168, 0.5, -11)
badge.BackgroundColor3 = activeTheme.accentStrong
badge.Text = "SHOWCASE v6"
badge.TextColor3 = Color3.fromRGB(245, 235, 255)
badge.Font = Enum.Font.GothamBold
badge.TextSize = 10
badge.Parent = topBar
Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)
registerTheme("accentStrong", badge, "BackgroundColor3")

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -74, 0.5, -15)
minBtn.BackgroundColor3 = activeTheme.accentStrong
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 16
minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)
registerTheme("accentStrong", minBtn, "BackgroundColor3")

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0.5, -15)
closeBtn.BackgroundColor3 = Color3.fromRGB(139, 44, 118)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

-- Circulo flutuante da Yuri (minimizar)
local miniIconBtn = Instance.new("ImageButton")
miniIconBtn.Name = "YuriMiniCircle"
miniIconBtn.Size = UDim2.new(0, 56, 0, 56)
miniIconBtn.Position = UDim2.new(0, 18, 1, -76)
miniIconBtn.BackgroundColor3 = activeTheme.bg
miniIconBtn.BorderSizePixel = 0
miniIconBtn.Image = ICON_ASSET_ID
miniIconBtn.ScaleType = Enum.ScaleType.Crop
miniIconBtn.Active = true
miniIconBtn.Draggable = true
miniIconBtn.Visible = false
miniIconBtn.Parent = screenGui
Instance.new("UICorner", miniIconBtn).CornerRadius = UDim.new(1, 0)
registerTheme("bg", miniIconBtn, "BackgroundColor3")

local miniStroke = Instance.new("UIStroke", miniIconBtn)
miniStroke.Color = activeTheme.accent
miniStroke.Thickness = 2.4
registerTheme("accent", miniStroke, "Color")

local defaultDeviceScale = 1.0
local isAnimatingHub = false

local function clampMainFrame()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local s = uiScale.Scale
	local w = mainFrame.AbsoluteSize.X * s
	local h = mainFrame.AbsoluteSize.Y * s
	local maxX = math.max(12, vp.X - math.min(w, vp.X - 24))
	local maxY = math.max(12, vp.Y - math.min(h, vp.Y - 24))
	local x = math.clamp(mainFrame.Position.X.Offset, 12, maxX)
	local y = math.clamp(mainFrame.Position.Y.Offset, 12, maxY)
	mainFrame.Position = UDim2.new(0, x, 0, y)
end

local function setHubVisible(vis)
	if destroyed or isAnimatingHub then return end
	isAnimatingHub = true
	playClick()

	if vis then
		clampMainFrame()
		mainFrame.Visible = true
		miniIconBtn.Visible = false
		uiScale.Scale = defaultDeviceScale * 0.86
		mainFrame.BackgroundTransparency = 0.25

		local tScale = TweenService:Create(uiScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = defaultDeviceScale,
		})
		local tBg = TweenService:Create(mainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0,
		})
		tScale:Play()
		tBg:Play()
		tScale.Completed:Wait()
	else
		local tScale = TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = defaultDeviceScale * 0.82,
		})
		local tBg = TweenService:Create(mainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 0.35,
		})
		tScale:Play()
		tBg:Play()
		tScale.Completed:Wait()

		mainFrame.Visible = false
		mainFrame.BackgroundTransparency = 0
		uiScale.Scale = defaultDeviceScale

		miniIconBtn.Visible = true
		miniIconBtn.ImageTransparency = 0.3
		local origSize = miniIconBtn.Size
		miniIconBtn.Size = UDim2.new(0, math.floor(origSize.X.Offset * 0.72), 0, math.floor(origSize.Y.Offset * 0.72))
		TweenService:Create(miniIconBtn, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = origSize,
			ImageTransparency = 0,
		}):Play()
	end

	isAnimatingHub = false
end

-- ESP Global
local HubESP = { playersEnabled = false, namesEnabled = false, maxDistance = 600, connections = {}, highlights = {}, tags = {} }
function HubESP:clear()
	for _, c in ipairs(self.connections) do if c and c.Connected then c:Disconnect() end end
	table.clear(self.connections)
	for _, h in pairs(self.highlights) do if h and h.Parent then h:Destroy() end end
	table.clear(self.highlights)
	for _, e in pairs(self.tags) do if e and e.gui and e.gui.Parent then e.gui:Destroy() end end
	table.clear(self.tags)
end
local function attachPlayerVisuals(plr)
	if plr == player or not plr.Character then return end
	if HubESP.playersEnabled and not HubESP.highlights[plr] then
		local hl = Instance.new("Highlight")
		hl.Name = "YuriHub_PlayerESP"; hl.Adornee = plr.Character; hl.FillColor = activeTheme.accent
		hl.OutlineColor = Color3.fromRGB(233, 213, 255); hl.FillTransparency = 0.65; hl.Parent = plr.Character
		HubESP.highlights[plr] = hl
	end
	local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
	if HubESP.namesEnabled and head and not HubESP.tags[plr] then
		local bb = Instance.new("BillboardGui")
		bb.Name = "YuriHub_NameTag"; bb.Size = UDim2.new(0, 150, 0, 34); bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.AlwaysOnTop = true; bb.Adornee = head; bb.Parent = head
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextColor3 = Color3.fromRGB(245, 235, 255)
		lbl.TextStrokeTransparency = 0.35; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11; lbl.Parent = bb
		HubESP.tags[plr] = { gui = bb, label = lbl }
	end
end
function HubESP:refresh()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			if not self.playersEnabled and self.highlights[plr] then self.highlights[plr]:Destroy(); self.highlights[plr] = nil end
			if not self.namesEnabled and self.tags[plr] then self.tags[plr].gui:Destroy(); self.tags[plr] = nil end
			attachPlayerVisuals(plr)
		end
	end
	if (self.playersEnabled or self.namesEnabled) and #self.connections == 0 then
		local function hook(plr)
			table.insert(self.connections, plr.CharacterAdded:Connect(function() task.wait(0.25); attachPlayerVisuals(plr) end))
		end
		table.insert(self.connections, Players.PlayerAdded:Connect(hook))
		for _, plr in ipairs(Players:GetPlayers()) do if plr ~= player then hook(plr) end end
		table.insert(self.connections, RunService.RenderStepped:Connect(function()
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for plr, entry in pairs(self.tags) do
				local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if myRoot and root and entry.gui and entry.label then
					local d = math.floor((myRoot.Position - root.Position).Magnitude)
					entry.gui.Enabled = d <= self.maxDistance
					if entry.gui.Enabled then entry.label.Text = string.format("%s [%dm]", plr.DisplayName, d) end
				end
			end
		end))
	elseif not self.playersEnabled and not self.namesEnabled then
		self:clear()
	end
end

-- Movimento, Camera, Checkpoints & Emotes R6
local noclipConn, infJumpConn, antiAfkConn, freeCamConn = nil, nil, nil, nil
local freeCamOn = false
local freeCamSpeed = 48
local savedCheckpoints = {}
local origLighting = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
local cartoonCtrl = nil
local cartoonWindow = nil
local explorerWindow = nil
local toolboxWindow = nil

local function setNoclip(on)
	if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
	if not on then return end
	noclipConn = RunService.Stepped:Connect(function()
		local c = player.Character
		if not c then return end
		for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
	end)
end

local function setInfJump(on)
	if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
	if not on then return end
	infJumpConn = UserInputService.JumpRequest:Connect(function()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
end

local function setFreeCam(on)
	freeCamOn = on
	if freeCamConn then freeCamConn:Disconnect(); freeCamConn = nil end
	local cam = workspace.CurrentCamera
	if not on or not cam then
		if cam then cam.CameraType = Enum.CameraType.Custom end
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	freeCamConn = RunService.RenderStepped:Connect(function(dt)
		if not freeCamOn or not workspace.CurrentCamera then return end
		local move = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
		cam.CFrame = cam.CFrame + move * freeCamSpeed * dt
	end)
end

local function setAntiAfk(on)
	if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
	if not on then return end
	antiAfkConn = player.Idled:Connect(function()
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController(); vu:ClickButton2(Vector2.new())
		end)
	end)
end

local function clearHubWorkspaceVisuals()
	local names = { YuriHub_ESP = true, YuriHub_MM2 = true, YuriHub_GunTag = true, YuriHub_SPD = true, YuriHub_DRS = true, YuriHub_MES = true, YuriHub_FTAP = true, YuriHub_CartoonAirFloor = true }
	for _, obj in ipairs(workspace:GetDescendants()) do if names[obj.Name] then obj:Destroy() end end
end

local function sendChatEmote(cmd)
	local sent = false
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general and general.SendAsync then
				general:SendAsync(cmd)
				sent = true
			end
		end
	end)
	if not sent then
		pcall(function() player:Chat(cmd); sent = true end)
	end
	return sent
end

local function triggerR6Emote(emoteName)
	sendChatEmote("/e " .. emoteName)
	local char = player.Character
	local torso = char and char:FindFirstChild("Torso")
	if not torso then return end
	local rSh = torso:FindFirstChild("Right Shoulder")
	local lSh = torso:FindFirstChild("Left Shoulder")
	local rHip = torso:FindFirstChild("Right Hip")
	local lHip = torso:FindFirstChild("Left Hip")
	if not (rSh and lSh and rHip and lHip) then return end
	local bRSh, bLSh, bRHip, bLHip = rSh.C0, lSh.C0, rHip.C0, lHip.C0
	task.spawn(function()
		if emoteName == "wave" then
			local up = bRSh * CFrame.Angles(math.rad(-145), 0, math.rad(18))
			local t = TweenService:Create(rSh, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = up })
			t:Play(); t.Completed:Wait()
			for i = 1, 3 do
				local s = (i % 2 == 0) and 1 or -1
				local tw = TweenService:Create(rSh, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { C0 = up * CFrame.Angles(0, 0, math.rad(28 * s)) })
				tw:Play(); tw.Completed:Wait()
			end
		elseif emoteName == "cheer" then
			local t1 = TweenService:Create(rSh, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = bRSh * CFrame.Angles(math.rad(-165), 0, 0) })
			local t2 = TweenService:Create(lSh, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = bLSh * CFrame.Angles(math.rad(-165), 0, 0) })
			t1:Play(); t2:Play(); t2.Completed:Wait(); task.wait(0.45)
		elseif emoteName == "point" then
			local t = TweenService:Create(rSh, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = bRSh * CFrame.Angles(math.rad(-90), 0, 0) })
			t:Play(); t.Completed:Wait(); task.wait(0.55)
		elseif emoteName == "laugh" then
			for i = 1, 4 do
				local s = (i % 2 == 0) and 1 or -1
				local neck = torso:FindFirstChild("Neck")
				local tw = TweenService:Create(neck or rSh, TweenInfo.new(0.14), { C0 = (neck and neck.C0 or bRSh) * CFrame.Angles(math.rad(14 * s), 0, 0) })
				tw:Play(); tw.Completed:Wait()
			end
		else
			for i = 1, 6 do
				local s = (i % 2 == 0) and 1 or -1
				TweenService:Create(lSh, TweenInfo.new(0.22), { C0 = bLSh * CFrame.Angles(math.rad(-65 * s), 0, math.rad(-25)) }):Play()
				TweenService:Create(rSh, TweenInfo.new(0.22), { C0 = bRSh * CFrame.Angles(math.rad(65 * s), 0, math.rad(25)) }):Play()
				TweenService:Create(lHip, TweenInfo.new(0.22), { C0 = bLHip * CFrame.Angles(math.rad(24 * s), 0, 0) }):Play()
				local tw = TweenService:Create(rHip, TweenInfo.new(0.22), { C0 = bRHip * CFrame.Angles(math.rad(-24 * s), 0, 0) })
				tw:Play(); tw.Completed:Wait()
			end
		end
		if rSh.Parent then TweenService:Create(rSh, TweenInfo.new(0.2), { C0 = bRSh }):Play() end
		if lSh.Parent then TweenService:Create(lSh, TweenInfo.new(0.2), { C0 = bLSh }):Play() end
		if rHip.Parent then TweenService:Create(rHip, TweenInfo.new(0.2), { C0 = bRHip }):Play() end
		if lHip.Parent then TweenService:Create(lHip, TweenInfo.new(0.2), { C0 = bLHip }):Play() end
	end)
end

local function selfDestroyHub()
	if destroyed then return end
	destroyed = true
	for _, c in ipairs(connections) do if c and c.Connected then c:Disconnect() end end
	table.clear(connections)
	if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
	if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
	if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
	if freeCamConn then freeCamConn:Disconnect(); freeCamConn = nil end
	if cartoonCtrl and cartoonCtrl.destroy then pcall(cartoonCtrl.destroy) end
	if cartoonWindow and cartoonWindow.Parent then cartoonWindow:Destroy() end
	if explorerWindow and explorerWindow.Parent then explorerWindow:Destroy() end
	if toolboxWindow and toolboxWindow.Parent then toolboxWindow:Destroy() end
	HubESP.playersEnabled = false; HubESP.namesEnabled = false; HubESP:clear()
	clearHubWorkspaceVisuals()
	Lighting.Ambient = origLighting.Ambient; Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
	Lighting.GlobalShadows = origLighting.GlobalShadows; Lighting.ClockTime = origLighting.ClockTime
	Lighting.FogEnd = origLighting.FogEnd; Lighting.FogStart = origLighting.FogStart
	if workspace.CurrentCamera then
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		workspace.CurrentCamera.FieldOfView = 70
	end
	if clickSound and clickSound.Parent then clickSound:Destroy() end
	if screenGui and screenGui.Parent then screenGui:Destroy() end
end

minBtn.MouseButton1Click:Connect(function() setHubVisible(false); notify("Minimizado para o circulo da Yuri") end)
miniIconBtn.MouseButton1Click:Connect(function() setHubVisible(true) end)
closeBtn.MouseButton1Click:Connect(function() playClick(); selfDestroyHub() end)

-- Deteccao de dispositivo + atalho F8
local function detectDevice()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if GuiService:IsTenFootInterface() then return "Console" end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled then
		if math.min(vp.X, vp.Y) >= 700 or (vp.X >= 900 and vp.Y >= 600) then return "Tablet" end
		return "Mobile"
	end
	if UserInputService.KeyboardEnabled or UserInputService.MouseEnabled then return "PC" end
	return "Outro"
end

local detectedDevice = detectDevice()
local pcShortcutEnabled = false

local function applyDevicePreset()
	if detectedDevice == "PC" then
		defaultDeviceScale = 1.0; uiScale.Scale = 1.0; miniIconBtn.Size = UDim2.new(0, 56, 0, 56); pcShortcutEnabled = true
		notify("Pc Detectado Use A letra F8 para abrir a hub")
	elseif detectedDevice == "Tablet" then
		defaultDeviceScale = 1.22; uiScale.Scale = 1.22; miniIconBtn.Size = UDim2.new(0, 70, 0, 70); pcShortcutEnabled = false
		notify("Tablet Detectado: hub e icone ampliados")
	elseif detectedDevice == "Mobile" then
		defaultDeviceScale = 1.0; uiScale.Scale = 1.0; miniIconBtn.Size = UDim2.new(0, 56, 0, 56); pcShortcutEnabled = false
		notify("Mobile Detectado: modo padrao ativado")
	else
		defaultDeviceScale = 1.0; uiScale.Scale = 1.0; miniIconBtn.Size = UDim2.new(0, 56, 0, 56); pcShortcutEnabled = false
		notify("Dispositivo detectado: " .. detectedDevice .. " (use o circulo)")
	end
end

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if destroyed or gp then return end
	if pcShortcutEnabled and input.KeyCode == HUB_TOGGLE_KEY then
		setHubVisible(not mainFrame.Visible)
	end
end))

-- Sidebar + Busca
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 148, 1, -60); sidebar.Position = UDim2.new(0, 10, 0, 52)
sidebar.BackgroundColor3 = activeTheme.side; sidebar.BorderSizePixel = 0; sidebar.Parent = mainFrame
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 9); registerTheme("side", sidebar, "BackgroundColor3")

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -14, 0, 30); searchBox.Position = UDim2.new(0, 7, 0, 8)
searchBox.BackgroundColor3 = activeTheme.row; searchBox.PlaceholderText = "Buscar..."; searchBox.PlaceholderColor3 = Color3.fromRGB(160, 138, 188)
searchBox.Text = ""; searchBox.TextColor3 = Color3.fromRGB(245, 235, 255); searchBox.Font = Enum.Font.Gotham; searchBox.TextSize = 12
searchBox.ClearTextOnFocus = false; searchBox.Parent = sidebar
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6); registerTheme("row", searchBox, "BackgroundColor3")

local tabList = Instance.new("Frame")
tabList.Size = UDim2.new(1, -14, 1, -48); tabList.Position = UDim2.new(0, 7, 0, 44); tabList.BackgroundTransparency = 1; tabList.Parent = sidebar
Instance.new("UIListLayout", tabList).Padding = UDim.new(0, 5)

-- Conteudo
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -174, 1, -60); content.Position = UDim2.new(0, 166, 0, 52)
content.BackgroundColor3 = activeTheme.content; content.BorderSizePixel = 0; content.Parent = mainFrame
Instance.new("UICorner", content).CornerRadius = UDim.new(0, 9); registerTheme("content", content, "BackgroundColor3")

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -20, 0, 24); footer.Position = UDim2.new(0, 10, 1, -28); footer.BackgroundTransparency = 1
footer.Text = "Pronto • " .. player.DisplayName; footer.TextColor3 = activeTheme.textSoft; footer.Font = Enum.Font.Gotham
footer.TextSize = 12; footer.TextXAlignment = Enum.TextXAlignment.Left; footer.Parent = content
registerTheme("textSoft", footer, "TextColor3")

-- Construtor de paginas + Favoritos
local pages, tabButtons, searchableRows = {}, {}, {}
local pinnedPage = nil
local pinnedRows = {}

local function createPage(name)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = name; scroll.Size = UDim2.new(1, -16, 1, -44); scroll.Position = UDim2.new(0, 8, 0, 8)
	scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0; scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = activeTheme.accent; scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.Visible = false; scroll.Parent = content
	Instance.new("UIListLayout", scroll).Padding = UDim.new(0, 8)
	registerTheme("accent", scroll, "ScrollBarImageColor3")
	pages[name] = scroll
	return scroll
end

local function addSection(page, text)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 22); lbl.BackgroundTransparency = 1; lbl.Text = string.upper(text)
	lbl.TextColor3 = activeTheme.textSoft; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = page
	registerTheme("textSoft", lbl, "TextColor3")
end

local function attachPin(row, labelText)
	if not pinnedPage then return end
	local pin = Instance.new("TextButton")
	pin.Size = UDim2.new(0, 24, 0, 24); pin.Position = UDim2.new(0, 6, 0.5, -12)
	pin.BackgroundColor3 = activeTheme.top; pin.Text = "*"; pin.TextColor3 = Color3.fromRGB(250, 204, 21)
	pin.Font = Enum.Font.GothamBold; pin.TextSize = 14; pin.Parent = row
	Instance.new("UICorner", pin).CornerRadius = UDim.new(0, 6)
	pin.MouseButton1Click:Connect(function()
		playClick()
		if pinnedRows[labelText] then pinnedRows[labelText]:Destroy(); pinnedRows[labelText] = nil; notify("Removido dos favoritos: " .. labelText); return end
		local clone = row:Clone(); clone.Parent = pinnedPage; pinnedRows[labelText] = clone; notify("Fixado no topo: " .. labelText)
	end)
end

local function addToggle(page, labelText, defaultState, callback)
	local state = defaultState or false
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 44); row.BackgroundColor3 = activeTheme.row; row.BorderSizePixel = 0; row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7); registerTheme("row", row, "BackgroundColor3")
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -118, 1, 0); lbl.Position = UDim2.new(0, 36, 0, 0); lbl.BackgroundTransparency = 1
	lbl.Text = labelText; lbl.TextColor3 = Color3.fromRGB(242, 233, 255); lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 13; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0, 62, 0, 26); btn.Position = UDim2.new(1, -72, 0.5, -13); btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	local function refresh() btn.Text = state and "ON" or "OFF"; TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = state and activeTheme.accent or Color3.fromRGB(68, 46, 96) }):Play() end
	refresh()
	btn.MouseButton1Click:Connect(function() playClick(); state = not state; refresh(); notify(labelText .. (state and " ON" or " OFF")); if callback then callback(state) end end)
	attachPin(row, labelText); table.insert(searchableRows, { frame = row, page = page, name = string.lower(labelText) })
end

local function addButton(page, labelText, btnText, callback)
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 44); row.BackgroundColor3 = activeTheme.row; row.BorderSizePixel = 0; row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7); registerTheme("row", row, "BackgroundColor3")
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -150, 1, 0); lbl.Position = UDim2.new(0, 36, 0, 0); lbl.BackgroundTransparency = 1
	lbl.Text = labelText; lbl.TextColor3 = Color3.fromRGB(242, 233, 255); lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 13; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0, 96, 0, 28); btn.Position = UDim2.new(1, -106, 0.5, -14); btn.BackgroundColor3 = activeTheme.accentStrong; btn.Text = btnText; btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6); registerTheme("accentStrong", btn, "BackgroundColor3")
	btn.MouseButton1Click:Connect(function() playClick(); if callback then callback() end end)
	attachPin(row, labelText); table.insert(searchableRows, { frame = row, page = page, name = string.lower(labelText) })
end

local function addSlider(page, labelText, minVal, maxVal, defaultVal, callback)
	local val = defaultVal
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 56); row.BackgroundColor3 = activeTheme.row; row.BorderSizePixel = 0; row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7); registerTheme("row", row, "BackgroundColor3")
	local top = Instance.new("TextLabel"); top.Size = UDim2.new(1, -24, 0, 22); top.Position = UDim2.new(0, 12, 0, 4); top.BackgroundTransparency = 1
	top.Text = labelText .. ": " .. tostring(val); top.TextColor3 = Color3.fromRGB(242, 233, 255); top.Font = Enum.Font.GothamSemibold; top.TextSize = 13; top.TextXAlignment = Enum.TextXAlignment.Left; top.Parent = row
	local track = Instance.new("Frame"); track.Size = UDim2.new(1, -24, 0, 8); track.Position = UDim2.new(0, 12, 0, 36); track.BackgroundColor3 = activeTheme.top; track.BorderSizePixel = 0; track.Parent = row
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame"); fill.Size = UDim2.new(math.clamp((val - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0); fill.BackgroundColor3 = activeTheme.textSoft; fill.BorderSizePixel = 0; fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0); registerTheme("textSoft", fill, "BackgroundColor3")
	local dragging = false
	local function updateFromX(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		val = math.floor(minVal + (maxVal - minVal) * alpha + 0.5)
		fill.Size = UDim2.new((val - minVal) / (maxVal - minVal), 0, 1, 0)
		top.Text = labelText .. ": " .. tostring(val)
		if callback then callback(val) end
	end
	track.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; updateFromX(input.Position.X) end end)
	trackConn(UserInputService.InputChanged:Connect(function(input) if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then updateFromX(input.Position.X) end end))
	trackConn(UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end end))
	table.insert(searchableRows, { frame = row, page = page, name = string.lower(labelText) })
end

-- Subpainel dinamico de jogo
local gameSubPage = createPage("GameSub")
local loadedGameModules = {}
local function openGameModule(code, slug, gameName)
	for _, c in ipairs(gameSubPage:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
	addButton(gameSubPage, "Voltar para Games", "<- Voltar", function() for k, p in pairs(pages) do p.Visible = (k == "Games") end end)
	addButton(gameSubPage, "Recarregar src/games/" .. slug .. ".lua", "Recarregar", function() loadedGameModules[slug] = nil; openGameModule(code, slug, gameName) end)
	addSection(gameSubPage, code .. " • " .. gameName)
	local api = {
		addSection = function(t) addSection(gameSubPage, t) end, addToggle = function(t, d, cb) addToggle(gameSubPage, t, d, cb) end,
		addButton = function(t, b, cb) addButton(gameSubPage, t, b, cb) end, addSlider = function(t, mn, mx, d, cb) addSlider(gameSubPage, t, mn, mx, d, cb) end,
		notify = notify, clearVisuals = clearHubWorkspaceVisuals,
	}
	local mod = loadedGameModules[slug]
	if not mod then
		local okHttp, src = pcall(function() return game:HttpGet(GAMES_BASE_URL .. slug .. ".lua?t=" .. tostring(os.time())) end)
		if okHttp and type(src) == "string" and #src > 0 then
			local okFn, compiled = pcall(function() return loadstring(src)() end)
			if okFn and type(compiled) == "function" then mod = compiled; loadedGameModules[slug] = mod; notify("Carregado: " .. slug .. ".lua") else notify("Erro ao compilar " .. slug .. ".lua") end
		else notify("Modulo nao encontrado em " .. slug .. ".lua") end
	end
	if type(mod) == "function" then local okRun, err = pcall(function() mod(api) end); if not okRun then notify("Erro em " .. slug .. ": " .. tostring(err)) end
	else addButton(gameSubPage, "Modulo pendente no GitHub", "OK", function() notify("Suba src/games/" .. slug .. ".lua") end) end
	for k, p in pairs(pages) do p.Visible = (k == "GameSub") end
	footer.Text = code .. " • src/games/" .. slug .. ".lua"
end

-- Paginas
local inicio = createPage("Inicio")
addSection(inicio, "Status do Servidor & Telemetria")
local statsRow = Instance.new("TextLabel"); statsRow.Size = UDim2.new(1, 0, 0, 38); statsRow.BackgroundColor3 = activeTheme.row; statsRow.TextColor3 = Color3.fromRGB(245, 235, 255)
statsRow.Font = Enum.Font.GothamBold; statsRow.TextSize = 12; statsRow.Text = "FPS: -- | Ping: -- ms | Players: --"; statsRow.Parent = inicio
Instance.new("UICorner", statsRow).CornerRadius = UDim.new(0, 7); registerTheme("row", statsRow, "BackgroundColor3")
addButton(inicio, "Rejoin no servidor atual", "Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end) end)
addButton(inicio, "Copiar PlaceId", "Copiar", function() if type(setclipboard) == "function" then pcall(setclipboard, tostring(game.PlaceId)) end; notify("PlaceId: " .. tostring(game.PlaceId)) end)
addSection(inicio, "Favoritos Fixados (*)")
local favHolder = Instance.new("Frame"); favHolder.Size = UDim2.new(1, 0, 0, 140); favHolder.BackgroundTransparency = 1; favHolder.Parent = inicio
Instance.new("UIListLayout", favHolder).Padding = UDim.new(0, 6); pinnedPage = favHolder

local games = createPage("Games")
local detected = PLACE_TO_GAME[game.PlaceId]
if detected then addSection(games, "Jogo Detectado"); addButton(games, detected.code .. " • " .. detected.name, "Abrir", function() openGameModule(detected.code, detected.slug, detected.name) end) end
addSection(games, "Modulos Dinamicos")
for _, g in ipairs(GAME_MODULES) do addButton(games, g.code .. " • " .. g.name .. " (" .. g.desc .. ")", "Carregar", function() openGameModule(g.code, g.slug, g.name) end) end

local movimento = createPage("Movimento")
addSection(movimento, "Fisica & Escape")
addSlider(movimento, "WalkSpeed", 16, 80, 16, function(v) local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = v end end)
addSlider(movimento, "JumpPower", 50, 140, 50, function(v) local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.UseJumpPower = true; h.JumpPower = v end end)
addToggle(movimento, "Noclip", false, setNoclip)
addToggle(movimento, "Infinite Jump", false, setInfJump)
addSection(movimento, "Checkpoints A / B & TP")
addButton(movimento, "Salvar Checkpoint A", "Salvar A", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then savedCheckpoints.A = r.CFrame; notify("Checkpoint A salvo!") end end)
addButton(movimento, "TP Checkpoint A", "Ir A", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r and savedCheckpoints.A then r.CFrame = savedCheckpoints.A; notify("TP A!") else notify("Salve A primeiro") end end)
addButton(movimento, "Salvar Checkpoint B", "Salvar B", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then savedCheckpoints.B = r.CFrame; notify("Checkpoint B salvo!") end end)
addButton(movimento, "TP Checkpoint B", "Ir B", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r and savedCheckpoints.B then r.CFrame = savedCheckpoints.B; notify("TP B!") else notify("Salve B primeiro") end end)

-- Janela flutuante fora da hub: Cartoon Fall R6
cartoonWindow = Instance.new("Frame")
cartoonWindow.Name = "YuriHub_CartoonWindow"
cartoonWindow.Size = UDim2.new(0, 310, 0, 236)
cartoonWindow.Position = UDim2.new(0.5, 165, 0.5, -118)
cartoonWindow.BackgroundColor3 = activeTheme.bg
cartoonWindow.BorderSizePixel = 0; cartoonWindow.Active = true; cartoonWindow.Draggable = true; cartoonWindow.Visible = false; cartoonWindow.Parent = screenGui
Instance.new("UICorner", cartoonWindow).CornerRadius = UDim.new(0, 12); registerTheme("bg", cartoonWindow, "BackgroundColor3")
local cwStroke = Instance.new("UIStroke", cartoonWindow); cwStroke.Color = activeTheme.accent; cwStroke.Thickness = 1.4; registerTheme("accent", cwStroke, "Color")
local cwTop = Instance.new("Frame"); cwTop.Size = UDim2.new(1, 0, 0, 38); cwTop.BackgroundColor3 = activeTheme.top; cwTop.BorderSizePixel = 0; cwTop.Parent = cartoonWindow
Instance.new("UICorner", cwTop).CornerRadius = UDim.new(0, 12); registerTheme("top", cwTop, "BackgroundColor3")
local cwTitle = Instance.new("TextLabel"); cwTitle.Size = UDim2.new(1, -84, 1, 0); cwTitle.Position = UDim2.new(0, 12, 0, 0); cwTitle.BackgroundTransparency = 1
cwTitle.Text = "Cartoon Fall R6"; cwTitle.TextColor3 = Color3.fromRGB(247, 238, 255); cwTitle.Font = Enum.Font.GothamBold; cwTitle.TextSize = 13; cwTitle.TextXAlignment = Enum.TextXAlignment.Left; cwTitle.Parent = cwTop
local cwMin = Instance.new("TextButton"); cwMin.Size = UDim2.new(0, 26, 0, 26); cwMin.Position = UDim2.new(1, -62, 0.5, -13); cwMin.BackgroundColor3 = activeTheme.accentStrong; cwMin.Text = "-"; cwMin.TextColor3 = Color3.fromRGB(255, 255, 255); cwMin.Font = Enum.Font.GothamBold; cwMin.TextSize = 15; cwMin.Parent = cwTop; Instance.new("UICorner", cwMin).CornerRadius = UDim.new(0, 6)
local cwClose = Instance.new("TextButton"); cwClose.Size = UDim2.new(0, 26, 0, 26); cwClose.Position = UDim2.new(1, -32, 0.5, -13); cwClose.BackgroundColor3 = Color3.fromRGB(139, 44, 118); cwClose.Text = "X"; cwClose.TextColor3 = Color3.fromRGB(255, 255, 255); cwClose.Font = Enum.Font.GothamBold; cwClose.TextSize = 12; cwClose.Parent = cwTop; Instance.new("UICorner", cwClose).CornerRadius = UDim.new(0, 6)
local cwBody = Instance.new("Frame"); cwBody.Size = UDim2.new(1, -16, 1, -50); cwBody.Position = UDim2.new(0, 8, 0, 44); cwBody.BackgroundTransparency = 1; cwBody.Parent = cartoonWindow; Instance.new("UIListLayout", cwBody).Padding = UDim.new(0, 7)

local function ensureCartoonController()
	if cartoonCtrl then return cartoonCtrl end
	local ok, mod = pcall(function() return loadstring(game:HttpGet(CARTOON_FALL_URL .. "?t=" .. tostring(os.time())))() end)
	if ok and type(mod) == "table" and mod.createController then
		cartoonCtrl = mod.createController({ intensity = 1.15, floorSpan = 2048, floorThickness = 0.8 })
	else
		local airFloor = nil
		local function clearFloor() if airFloor and airFloor.Parent then airFloor:Destroy() end; airFloor = nil end
		cartoonCtrl = {
			setWalkOnAir = function(on)
				clearFloor()
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if on and root then
					local p = Instance.new("Part"); p.Name = "YuriHub_CartoonAirFloor"; p.Size = Vector3.new(2048, 0.8, 2048); p.Anchored = true; p.Transparency = 1
					p.CFrame = CFrame.new(root.Position.X, root.Position.Y - 3.3, root.Position.Z); p.Parent = workspace; airFloor = p
				end
			end,
			setAnimEnabled = function() end,
			wave = function() triggerR6Emote("wave") end,
			destroy = function() clearFloor() end,
		}
	end
	return cartoonCtrl
end

local airOn, animOn = false, false
local function makeCwBtn(text, onClick)
	local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 36); b.BackgroundColor3 = activeTheme.row; b.Text = text; b.TextColor3 = Color3.fromRGB(245, 235, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.Parent = cwBody
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7); registerTheme("row", b, "BackgroundColor3")
	b.MouseButton1Click:Connect(function() playClick(); onClick(b) end)
	return b
end
local airBtn = makeCwBtn("Andar no ar (2048x2048): OFF", function(btn) airOn = not airOn; ensureCartoonController().setWalkOnAir(airOn); btn.Text = airOn and "Andar no ar (2048x2048): ON" or "Andar no ar (2048x2048): OFF"; notify(airOn and "Plataforma gigante ativa!" or "Plataforma removida: caindo!") end)
local animBtn = makeCwBtn("Animacao Cartoon Fall: OFF", function(btn) animOn = not animOn; ensureCartoonController().setAnimEnabled(animOn); btn.Text = animOn and "Animacao Cartoon Fall: ON" or "Animacao Cartoon Fall: OFF" end)
makeCwBtn("Tchau classico R6 (/e wave)", function() ensureCartoonController().wave(); notify("Executando /e wave") end)
makeCwBtn("Resetar tudo", function() airOn = false; animOn = false; airBtn.Text = "Andar no ar (2048x2048): OFF"; animBtn.Text = "Animacao Cartoon Fall: OFF"; if cartoonCtrl then cartoonCtrl.setWalkOnAir(false); cartoonCtrl.setAnimEnabled(false) end; notify("Cartoon Fall resetado") end)
cwMin.MouseButton1Click:Connect(function() playClick(); local c = cwBody.Visible; cwBody.Visible = not c; cartoonWindow.Size = c and UDim2.new(0, 310, 0, 38) or UDim2.new(0, 310, 0, 236) end)
cwClose.MouseButton1Click:Connect(function() playClick(); cartoonWindow.Visible = false end)

-- Janela flutuante fora da hub: Explorer
explorerWindow = Instance.new("Frame")
explorerWindow.Name = "YuriHub_ExplorerWindow"
explorerWindow.Size = UDim2.new(0, 340, 0, 360)
explorerWindow.Position = UDim2.new(0.5, -470, 0.5, -180)
explorerWindow.BackgroundColor3 = activeTheme.bg
explorerWindow.BorderSizePixel = 0; explorerWindow.Active = true; explorerWindow.Draggable = true; explorerWindow.Visible = false; explorerWindow.Parent = screenGui
Instance.new("UICorner", explorerWindow).CornerRadius = UDim.new(0, 12); registerTheme("bg", explorerWindow, "BackgroundColor3")
local exStroke = Instance.new("UIStroke", explorerWindow); exStroke.Color = activeTheme.accent; exStroke.Thickness = 1.4; registerTheme("accent", exStroke, "Color")
local exTop = Instance.new("Frame"); exTop.Size = UDim2.new(1, 0, 0, 38); exTop.BackgroundColor3 = activeTheme.top; exTop.BorderSizePixel = 0; exTop.Parent = explorerWindow
Instance.new("UICorner", exTop).CornerRadius = UDim.new(0, 12); registerTheme("top", exTop, "BackgroundColor3")
local exTitle = Instance.new("TextLabel"); exTitle.Size = UDim2.new(1, -90, 1, 0); exTitle.Position = UDim2.new(0, 12, 0, 0); exTitle.BackgroundTransparency = 1
exTitle.Text = "Explorer"; exTitle.TextColor3 = Color3.fromRGB(247, 238, 255); exTitle.Font = Enum.Font.GothamBold; exTitle.TextSize = 13; exTitle.TextXAlignment = Enum.TextXAlignment.Left; exTitle.Parent = exTop
local exMin = Instance.new("TextButton"); exMin.Size = UDim2.new(0, 26, 0, 26); exMin.Position = UDim2.new(1, -62, 0.5, -13); exMin.BackgroundColor3 = activeTheme.accentStrong; exMin.Text = "-"; exMin.TextColor3 = Color3.fromRGB(255, 255, 255); exMin.Font = Enum.Font.GothamBold; exMin.TextSize = 15; exMin.Parent = exTop; Instance.new("UICorner", exMin).CornerRadius = UDim.new(0, 6)
local exClose = Instance.new("TextButton"); exClose.Size = UDim2.new(0, 26, 0, 26); exClose.Position = UDim2.new(1, -32, 0.5, -13); exClose.BackgroundColor3 = Color3.fromRGB(139, 44, 118); exClose.Text = "X"; exClose.TextColor3 = Color3.fromRGB(255, 255, 255); exClose.Font = Enum.Font.GothamBold; exClose.TextSize = 12; exClose.Parent = exTop; Instance.new("UICorner", exClose).CornerRadius = UDim.new(0, 6)
local exPath = Instance.new("TextLabel"); exPath.Size = UDim2.new(1, -96, 0, 24); exPath.Position = UDim2.new(0, 10, 0, 44); exPath.BackgroundColor3 = activeTheme.content; exPath.Text = "  Raiz (Servicos)"; exPath.TextColor3 = activeTheme.textSoft; exPath.Font = Enum.Font.Code; exPath.TextSize = 11; exPath.TextXAlignment = Enum.TextXAlignment.Left; exPath.TextTruncate = Enum.TextTruncate.AtEnd; exPath.Parent = explorerWindow; Instance.new("UICorner", exPath).CornerRadius = UDim.new(0, 6)
local exBackBtn = Instance.new("TextButton"); exBackBtn.Size = UDim2.new(0, 74, 0, 24); exBackBtn.Position = UDim2.new(1, -82, 0, 44); exBackBtn.BackgroundColor3 = activeTheme.accentStrong; exBackBtn.Text = "<- Voltar"; exBackBtn.TextColor3 = Color3.fromRGB(255, 255, 255); exBackBtn.Font = Enum.Font.GothamBold; exBackBtn.TextSize = 11; exBackBtn.Parent = explorerWindow; Instance.new("UICorner", exBackBtn).CornerRadius = UDim.new(0, 6)
local exScroll = Instance.new("ScrollingFrame"); exScroll.Size = UDim2.new(1, -16, 1, -84); exScroll.Position = UDim2.new(0, 8, 0, 74); exScroll.BackgroundTransparency = 1; exScroll.BorderSizePixel = 0; exScroll.ScrollBarThickness = 4; exScroll.ScrollBarImageColor3 = activeTheme.accent; exScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; exScroll.CanvasSize = UDim2.new(0, 0, 0, 0); exScroll.Parent = explorerWindow; Instance.new("UIListLayout", exScroll).Padding = UDim.new(0, 5)

local ROOT_SERVICES = { workspace, game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("Lighting"), game:GetService("StarterGui"), game:GetService("StarterPack"), game:GetService("SoundService"), game:GetService("Teams") }
local currentExNode = nil
local function renderExplorer(node)
	currentExNode = node
	for _, c in ipairs(exScroll:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
	local list = node and node:GetChildren() or ROOT_SERVICES
	exPath.Text = node and ("  " .. node:GetFullName()) or "  Raiz (Servicos)"
	for i, inst in ipairs(list) do
		if i > 120 then break end
		local row = Instance.new("TextButton"); row.Size = UDim2.new(1, -4, 0, 28); row.BackgroundColor3 = activeTheme.row; row.TextColor3 = Color3.fromRGB(242, 233, 255); row.Font = Enum.Font.GothamSemibold; row.TextSize = 11; row.TextXAlignment = Enum.TextXAlignment.Left; row.TextTruncate = Enum.TextTruncate.AtEnd; row.Parent = exScroll
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
		local count = 0; pcall(function() count = #inst:GetChildren() end)
		row.Text = string.format("  [%s] %s (%d)", inst.ClassName, inst.Name, count)
		row.MouseButton1Click:Connect(function()
			playClick()
			if count > 0 then renderExplorer(inst)
			else if type(setclipboard) == "function" then pcall(setclipboard, inst:GetFullName()) end; notify("Copiado: " .. inst:GetFullName()) end
		end)
	end
end
exBackBtn.MouseButton1Click:Connect(function() playClick(); if not currentExNode then return end; if currentExNode.Parent == game or currentExNode.Parent == nil then renderExplorer(nil) else renderExplorer(currentExNode.Parent) end end)
exMin.MouseButton1Click:Connect(function() playClick(); local c = exScroll.Visible; exScroll.Visible = not c; exPath.Visible = not c; exBackBtn.Visible = not c; explorerWindow.Size = c and UDim2.new(0, 340, 0, 38) or UDim2.new(0, 340, 0, 360) end)
exClose.MouseButton1Click:Connect(function() playClick(); explorerWindow.Visible = false end)

-- Janela flutuante fora da hub: Caixa de Ferramentas
toolboxWindow = Instance.new("Frame")
toolboxWindow.Name = "YuriHub_ToolboxWindow"
toolboxWindow.Size = UDim2.new(0, 290, 0, 290)
toolboxWindow.Position = UDim2.new(0.5, 165, 0.5, -145)
toolboxWindow.BackgroundColor3 = activeTheme.bg
toolboxWindow.BorderSizePixel = 0; toolboxWindow.Active = true; toolboxWindow.Draggable = true; toolboxWindow.Visible = false; toolboxWindow.Parent = screenGui
Instance.new("UICorner", toolboxWindow).CornerRadius = UDim.new(0, 12); registerTheme("bg", toolboxWindow, "BackgroundColor3")
local tbStroke = Instance.new("UIStroke", toolboxWindow); tbStroke.Color = activeTheme.accent; tbStroke.Thickness = 1.4; registerTheme("accent", tbStroke, "Color")
local tbTop = Instance.new("Frame"); tbTop.Size = UDim2.new(1, 0, 0, 38); tbTop.BackgroundColor3 = activeTheme.top; tbTop.BorderSizePixel = 0; tbTop.Parent = toolboxWindow
Instance.new("UICorner", tbTop).CornerRadius = UDim.new(0, 12); registerTheme("top", tbTop, "BackgroundColor3")
local tbTitle = Instance.new("TextLabel"); tbTitle.Size = UDim2.new(1, -84, 1, 0); tbTitle.Position = UDim2.new(0, 12, 0, 0); tbTitle.BackgroundTransparency = 1
tbTitle.Text = "Caixa de Ferramentas"; tbTitle.TextColor3 = Color3.fromRGB(247, 238, 255); tbTitle.Font = Enum.Font.GothamBold; tbTitle.TextSize = 13; tbTitle.TextXAlignment = Enum.TextXAlignment.Left; tbTitle.Parent = tbTop
local tbMin = Instance.new("TextButton"); tbMin.Size = UDim2.new(0, 26, 0, 26); tbMin.Position = UDim2.new(1, -62, 0.5, -13); tbMin.BackgroundColor3 = activeTheme.accentStrong; tbMin.Text = "-"; tbMin.TextColor3 = Color3.fromRGB(255, 255, 255); tbMin.Font = Enum.Font.GothamBold; tbMin.TextSize = 15; tbMin.Parent = tbTop; Instance.new("UICorner", tbMin).CornerRadius = UDim.new(0, 6)
local tbClose = Instance.new("TextButton"); tbClose.Size = UDim2.new(0, 26, 0, 26); tbClose.Position = UDim2.new(1, -32, 0.5, -13); tbClose.BackgroundColor3 = Color3.fromRGB(139, 44, 118); tbClose.Text = "X"; tbClose.TextColor3 = Color3.fromRGB(255, 255, 255); tbClose.Font = Enum.Font.GothamBold; tbClose.TextSize = 12; tbClose.Parent = tbTop; Instance.new("UICorner", tbClose).CornerRadius = UDim.new(0, 6)
local tbBody = Instance.new("Frame"); tbBody.Size = UDim2.new(1, -16, 1, -50); tbBody.Position = UDim2.new(0, 8, 0, 44); tbBody.BackgroundTransparency = 1; tbBody.Parent = toolboxWindow; Instance.new("UIListLayout", tbBody).Padding = UDim.new(0, 6)

local function addToolBtn(text, cb)
	local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 34); b.BackgroundColor3 = activeTheme.row; b.Text = text; b.TextColor3 = Color3.fromRGB(245, 235, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.Parent = tbBody
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7); registerTheme("row", b, "BackgroundColor3")
	b.MouseButton1Click:Connect(function() playClick(); cb() end)
end
addToolBtn("Abrir Explorer", function() renderExplorer(nil); exScroll.Visible = true; exPath.Visible = true; exBackBtn.Visible = true; explorerWindow.Size = UDim2.new(0, 340, 0, 360); explorerWindow.Visible = true end)
addToolBtn("Copiar Posicao (Vector3)", function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then local txt = string.format("%.2f, %.2f, %.2f", r.Position.X, r.Position.Y, r.Position.Z); if type(setclipboard) == "function" then pcall(setclipboard, txt) end; notify("Posicao copiada: " .. txt) end end)
addToolBtn("Remover Neblina (NoFog)", function() Lighting.FogEnd = 1000000; Lighting.FogStart = 999999; notify("Neblina removida") end)
addToolBtn("Resetar Personagem", function() local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.Health = 0 end end)
addToolBtn("Limpar Visuais da Hub", function() clearHubWorkspaceVisuals(); notify("Visuais limpos") end)
addToolBtn("Rejoin no Servidor", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end) end)
tbMin.MouseButton1Click:Connect(function() playClick(); local c = tbBody.Visible; tbBody.Visible = not c; toolboxWindow.Size = c and UDim2.new(0, 290, 0, 38) or UDim2.new(0, 290, 0, 290) end)
tbClose.MouseButton1Click:Connect(function() playClick(); toolboxWindow.Visible = false end)

local visual = createPage("Visual")
addSection(visual, "Temas da Hub")
addButton(visual, "Tema: Lilas Neon", "Aplicar", function() applyTheme("lilas") end)
addButton(visual, "Tema: Cyber Roxo", "Aplicar", function() applyTheme("cyber") end)
addButton(visual, "Tema: Dark Contraste", "Aplicar", function() applyTheme("dark") end)
addSection(visual, "Janelas Flutuantes & Emotes R6")
addButton(visual, "Janela: Cartoon Fall", "Abrir", function() ensureCartoonController(); cwBody.Visible = true; cartoonWindow.Size = UDim2.new(0, 310, 0, 236); cartoonWindow.Visible = true end)
addButton(visual, "Janela: Explorer", "Abrir", function() renderExplorer(nil); exScroll.Visible = true; exPath.Visible = true; exBackBtn.Visible = true; explorerWindow.Size = UDim2.new(0, 340, 0, 360); explorerWindow.Visible = true end)
for _, em in ipairs({ "wave", "dance", "dance2", "dance3", "cheer", "laugh", "point" }) do
	addButton(visual, "Emote R6: /e " .. em, "Ativar", function() triggerR6Emote(em); notify("Emote /e " .. em) end)
end
addSection(visual, "ESP Global")
addToggle(visual, "ESP Players", false, function(on) HubESP.playersEnabled = on; HubESP:refresh() end)
addToggle(visual, "ESP Nomes & Distancia", false, function(on) HubESP.namesEnabled = on; HubESP:refresh() end)
addSlider(visual, "Distancia Maxima ESP", 50, 1200, 600, function(v) HubESP.maxDistance = v end)
addSection(visual, "Camera Livre & Luz")
addSlider(visual, "FOV", 60, 110, 70, function(v) if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end end)
addSlider(visual, "Velocidade Camera Livre", 15, 140, 48, function(v) freeCamSpeed = v end)
addToggle(visual, "Camera Livre (WASD/QE)", false, setFreeCam)
addToggle(visual, "Fullbright", false, function(on)
	Lighting.Ambient = on and Color3.fromRGB(255, 255, 255) or origLighting.Ambient
	Lighting.OutdoorAmbient = on and Color3.fromRGB(255, 255, 255) or origLighting.OutdoorAmbient
	Lighting.GlobalShadows = not on and origLighting.GlobalShadows or false
end)

local config = createPage("Config")
addSection(config, "Dispositivo & Som")
addButton(config, "Dispositivo: " .. detectedDevice, "Reaplicar", applyDevicePreset)
addButton(config, "Janela: Caixa de Ferramentas", "Abrir", function() tbBody.Visible = true; toolboxWindow.Size = UDim2.new(0, 290, 0, 290); toolboxWindow.Visible = true end)
addToggle(config, "Som de clique sutil", true, function(on) soundEnabled = on end)
addToggle(config, "Anti-AFK", false, setAntiAfk)
addButton(config, "Self-Destroy (remover hub)", "Destruir", selfDestroyHub)
addSection(config, "Logs Recentes")
for i = 1, 8 do
	local row = Instance.new("TextLabel"); row.Size = UDim2.new(1, 0, 0, 22); row.BackgroundColor3 = activeTheme.top; row.TextColor3 = activeTheme.textSoft
	row.Font = Enum.Font.Code; row.TextSize = 10; row.TextXAlignment = Enum.TextXAlignment.Left; row.TextTruncate = Enum.TextTruncate.AtEnd
	row.Text = logHistory[i] or ""; row.Parent = config; Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5); table.insert(logLabels, row)
end

-- Abas + Busca
local tabNames = { "Inicio", "Games", "Movimento", "Visual", "Config" }
local activePage = "Inicio"
local function selectTab(name)
	activePage = name
	for k, p in pairs(pages) do p.Visible = (k == name) end
	for k, b in pairs(tabButtons) do
		local active = (k == name)
		b.BackgroundColor3 = active and activeTheme.accentStrong or activeTheme.row
		b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(192, 170, 220)
	end
end
for _, name in ipairs(tabNames) do
	local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 34); b.Text = name; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.BorderSizePixel = 0; b.Parent = tabList
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6); tabButtons[name] = b
	b.MouseButton1Click:Connect(function() playClick(); selectTab(name) end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(searchBox.Text)
	if q == "" then selectTab(activePage); for _, item in ipairs(searchableRows) do item.frame.Visible = true end; return end
	for _, p in pairs(pages) do p.Visible = true end
	for _, item in ipairs(searchableRows) do item.frame.Visible = string.find(item.name, q, 1, true) ~= nil end
end)

task.spawn(function()
	local frames, last = 0, os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		if destroyed then return end
		frames += 1
		local now = os.clock()
		if now - last >= 1 then
			local pingMs = math.floor(player:GetNetworkPing() * 1000)
			statsRow.Text = string.format("FPS: %d | Ping: %d ms | Players: %d | %s", frames, pingMs, #Players:GetPlayers(), detectedDevice)
			frames = 0; last = now
		end
	end)
	trackConn(conn)
end)

applyDevicePreset()
selectTab("Inicio")
notify("Yuri Hub v6 carregado!")
