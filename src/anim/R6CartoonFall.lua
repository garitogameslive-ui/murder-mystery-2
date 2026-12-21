local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")

local R6CartoonFall = {}

local JOINT_NAMES = {
	"Neck",
	"Left Shoulder",
	"Right Shoulder",
	"Left Hip",
	"Right Hip",
}

local function captureDefaults(torso)
	local defaults = {}
	for _, name in ipairs(JOINT_NAMES) do
		local joint = torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then
			defaults[name] = joint.C0
		end
	end
	return defaults
end

local function setAnimateEnabled(character, enabled)
	local animate = character and character:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then
		pcall(function()
			animate.Disabled = not enabled
		end)
	end
end

function R6CartoonFall.playWaveR6(character)
	local player = Players.LocalPlayer
	local sentChat = false

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general and general.SendAsync then
				general:SendAsync("/e wave")
				sentChat = true
			end
		end
	end)

	if not sentChat and player then
		pcall(function()
			player:Chat("/e wave")
			sentChat = true
		end)
	end

	local char = character or (player and player.Character)
	local torso = char and char:FindFirstChild("Torso")
	local shoulder = torso and torso:FindFirstChild("Right Shoulder")
	if shoulder and shoulder:IsA("Motor6D") then
		local baseC0 = shoulder.C0
		task.spawn(function()
			local upC0 = baseC0 * CFrame.Angles(math.rad(-145), 0, math.rad(18))
			local tUp = TweenService:Create(shoulder, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = upC0 })
			tUp:Play()
			tUp.Completed:Wait()

			for i = 1, 3 do
				local dir = (i % 2 == 0) and 1 or -1
				local tWave = TweenService:Create(shoulder, TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					C0 = upC0 * CFrame.Angles(0, 0, math.rad(28 * dir)),
				})
				tWave:Play()
				tWave.Completed:Wait()
			end

			TweenService:Create(shoulder, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = baseC0 }):Play()
		end)
	end

	return sentChat
end

function R6CartoonFall.createController(opts)
	opts = opts or {}
	local player = Players.LocalPlayer
	local intensity = math.clamp(tonumber(opts.intensity) or 1.15, 0.2, 2.5)
	local fallThreshold = tonumber(opts.fallVelocityThreshold) or -16

	-- Comprimento gigante pros lados (X e Z), espessura fina no Y
	local spanXZ = math.clamp(tonumber(opts.floorSpan) or 2048, 128, 4096)
	local floorThickness = math.clamp(tonumber(opts.floorThickness) or 0.8, 0.2, 4)

	local animEnabled = false
	local walkOnAirEnabled = false
	local floorY = nil
	local airPart = nil
	local wasFalling = false
	local peakFallSpeed = 0
	local legSpinPhase = 0
	local defaults = {}
	local pausedAnimate = false

	local function destroyAirPart()
		if airPart and airPart.Parent then
			airPart:Destroy()
		end
		airPart = nil
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj.Name == "YuriHub_CartoonAirFloor" then
				pcall(function() obj:Destroy() end)
			end
		end
	end

	local function ensureAirPart()
		if airPart and airPart.Parent then
			airPart.Size = Vector3.new(spanXZ, floorThickness, spanXZ)
			return airPart
		end
		destroyAirPart()
		local p = Instance.new("Part")
		p.Name = "YuriHub_CartoonAirFloor"
		p.Size = Vector3.new(spanXZ, floorThickness, spanXZ)
		p.Anchored = true
		p.CanCollide = true
		p.Transparency = 1
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = workspace
		airPart = p
		return p
	end

	local function restoreJoints(character, dur)
		local torso = character and character:FindFirstChild("Torso")
		if not torso then return end
		local info = TweenInfo.new(dur or 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for name, base in pairs(defaults) do
			local joint = torso:FindFirstChild(name)
			if joint and joint:IsA("Motor6D") then
				TweenService:Create(joint, info, { C0 = base }):Play()
			end
		end
	end

	local function triggerSquash(character, root, humanoid, impactSpeed)
		local torso = character and character:FindFirstChild("Torso")
		if not torso then return end
		local scale = math.clamp(impactSpeed / 65, 0.5, 1.8) * intensity
		local squashInfo = TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		if torso:FindFirstChild("Neck") and defaults["Neck"] then
			TweenService:Create(torso["Neck"], squashInfo, {
				C0 = defaults["Neck"] * CFrame.new(0, -0.14 * scale, 0) * CFrame.Angles(math.rad(14 * scale), 0, 0),
			}):Play()
		end
		if torso:FindFirstChild("Left Shoulder") and defaults["Left Shoulder"] then
			TweenService:Create(torso["Left Shoulder"], squashInfo, {
				C0 = defaults["Left Shoulder"] * CFrame.Angles(0, 0, math.rad(-42 * scale)),
			}):Play()
		end
		if torso:FindFirstChild("Right Shoulder") and defaults["Right Shoulder"] then
			TweenService:Create(torso["Right Shoulder"], squashInfo, {
				C0 = defaults["Right Shoulder"] * CFrame.Angles(0, 0, math.rad(42 * scale)),
			}):Play()
		end

		task.delay(0.14, function()
			if not character or not character.Parent then return end
			restoreJoints(character, 0.28)
			if pausedAnimate then
				pausedAnimate = false
				setAnimateEnabled(character, true)
			end
		end)

		if impactSpeed >= 45 and root and root.Parent and humanoid and not humanoid.Sit then
			local bv = Instance.new("BodyVelocity")
			bv.MaxForce = Vector3.new(0, 45000, 0)
			bv.Velocity = Vector3.new(0, math.clamp(12 * scale, 6, 20), 0)
			bv.Parent = root
			task.delay(0.08, function()
				if bv and bv.Parent then bv:Destroy() end
			end)
		end
	end

	local stepConn = RunService.RenderStepped:Connect(function(dt)
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local torso = char and char:FindFirstChild("Torso")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hum or not torso or not root then
			destroyAirPart()
			return
		end

		if next(defaults) == nil then
			defaults = captureDefaults(torso)
		end

		if walkOnAirEnabled then
			if floorY == nil then
				floorY = root.Position.Y - 3.3
			end
			local floor = ensureAirPart()
			floor.CFrame = CFrame.new(root.Position.X, floorY, root.Position.Z)
		else
			floorY = nil
			destroyAirPart()
		end

		if not animEnabled then
			return
		end

		local vy = root.AssemblyLinearVelocity.Y
		local state = hum:GetState()
		local fallingNow = (not walkOnAirEnabled)
			and (state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.FallingDown)
			and (vy < fallThreshold)

		if fallingNow then
			if not wasFalling then
				wasFalling = true
				peakFallSpeed = math.abs(vy)
				if not pausedAnimate then
					pausedAnimate = true
					setAnimateEnabled(character, false)
				end
			else
				peakFallSpeed = math.max(peakFallSpeed, math.abs(vy))
			end

			legSpinPhase += dt * (16 + math.clamp(math.abs(vy) * 0.25, 0, 22))
			local spinA = math.sin(legSpinPhase) * 1.15 * intensity
			local spinB = math.sin(legSpinPhase + math.pi) * 1.15 * intensity

			if torso:FindFirstChild("Left Hip") and defaults["Left Hip"] then
				torso["Left Hip"].C0 = defaults["Left Hip"] * CFrame.Angles(spinA, 0, math.rad(-8 * intensity))
			end
			if torso:FindFirstChild("Right Hip") and defaults["Right Hip"] then
				torso["Right Hip"].C0 = defaults["Right Hip"] * CFrame.Angles(spinB, 0, math.rad(8 * intensity))
			end
			if torso:FindFirstChild("Left Shoulder") and defaults["Left Shoulder"] then
				torso["Left Shoulder"].C0 = defaults["Left Shoulder"] * CFrame.Angles(math.rad(-120 * intensity), 0, math.rad(-35 * intensity))
			end
			if torso:FindFirstChild("Right Shoulder") and defaults["Right Shoulder"] then
				torso["Right Shoulder"].C0 = defaults["Right Shoulder"] * CFrame.Angles(math.rad(-120 * intensity), 0, math.rad(35 * intensity))
			end
			if torso:FindFirstChild("Neck") and defaults["Neck"] then
				local lookDown = math.clamp(math.abs(vy) * 0.25, 10, 28) * intensity
				torso["Neck"].C0 = defaults["Neck"] * CFrame.Angles(math.rad(-lookDown), math.sin(legSpinPhase * 0.5) * 0.18, 0)
			end
		elseif wasFalling then
			wasFalling = false
			local impact = peakFallSpeed
			peakFallSpeed = 0
			triggerSquash(char, root, hum, impact)
		end
	end)

	local ctrl = {}

	function ctrl.setWalkOnAir(enabled)
		walkOnAirEnabled = (enabled == true)
		local char = player and player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if walkOnAirEnabled and root then
			floorY = root.Position.Y - 3.3
			ensureAirPart()
		else
			floorY = nil
			destroyAirPart()
		end
	end

	function ctrl.setAnimEnabled(enabled)
		animEnabled = (enabled == true)
		local char = player and player.Character
		if not animEnabled then
			wasFalling = false
			peakFallSpeed = 0
			restoreJoints(char, 0.2)
			if pausedAnimate then
				pausedAnimate = false
				setAnimateEnabled(char, true)
			end
		end
	end

	function ctrl.setFloorSpan(newSpan)
		spanXZ = math.clamp(tonumber(newSpan) or 2048, 128, 4096)
		if airPart and airPart.Parent then
			airPart.Size = Vector3.new(spanXZ, floorThickness, spanXZ)
		end
	end

	function ctrl.wave()
		return R6CartoonFall.playWaveR6(player and player.Character)
	end

	function ctrl.destroy()
		walkOnAirEnabled = false
		animEnabled = false
		floorY = nil
		destroyAirPart()
		if stepConn and stepConn.Connected then
			stepConn:Disconnect()
		end
		local char = player and player.Character
		restoreJoints(char, 0.18)
		if pausedAnimate then
			pausedAnimate = false
			setAnimateEnabled(char, true)
		end
	end

	return ctrl
end

return R6CartoonFall
