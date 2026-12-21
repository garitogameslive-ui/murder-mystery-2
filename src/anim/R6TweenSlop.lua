local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local R6TweenSlop = {}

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

local function setAnimateScriptEnabled(character, enabled)
	local animate = character:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then
		pcall(function()
			animate.Disabled = not enabled
		end)
	end
end

local function normalizeRootYaw(root)
	if not root or not root.Parent then return end
	local _, yRot, _ = root.CFrame:ToEulerAnglesYXZ()
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yRot, 0)
end

function R6TweenSlop.start(character, opts)
	opts = opts or {}

	local torso = character and character:FindFirstChild("Torso")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not torso or not root then
		return function() end
	end

	local defaults = captureDefaults(torso)
	local intensity = math.clamp(tonumber(opts.intensity) or 1.0, 0.1, 2.5)
	local speed = math.clamp(tonumber(opts.speed) or 0.52, 0.15, 2.0)
	local pauseAnimate = (opts.pauseAnimate ~= false)
	local moveRoot = (opts.moveRoot ~= false)

	local active = true
	local tweens = {}
	local stopped = false

	if pauseAnimate then
		setAnimateScriptEnabled(character, false)
	end

	local function playJoint(jointName, offsetCFrame, dur, style, dir)
		local joint = torso:FindFirstChild(jointName)
		local base = defaults[jointName]
		if not joint or not base then return nil end

		local info = TweenInfo.new(dur, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
		local tw = TweenService:Create(joint, info, { C0 = base * offsetCFrame })
		table.insert(tweens, tw)
		tw:Play()
		return tw
	end

	local function playRootOffset(yOffset, rollDeg, dur, style, dir)
		if not moveRoot or not root or not root.Parent then return nil end
		if humanoid and humanoid.Sit then return nil end

		local _, yRot, _ = root.CFrame:ToEulerAnglesYXZ()
		local target = CFrame.new(root.Position + Vector3.new(0, yOffset, 0))
			* CFrame.Angles(0, yRot, math.rad(rollDeg))

		local info = TweenInfo.new(dur, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
		local tw = TweenService:Create(root, info, { CFrame = target })
		table.insert(tweens, tw)
		tw:Play()
		return tw
	end

	local loopThread = task.spawn(function()
		while active and character.Parent and torso.Parent and root.Parent do
			if humanoid and humanoid.Health <= 0 then
				break
			end

			-- Fase A: puxada / inclinação elástica (TweenSlop)
			playJoint(
				"Neck",
				CFrame.Angles(math.rad(-9 * intensity), math.rad(14 * intensity), math.rad(-7 * intensity)),
				speed,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Left Shoulder",
				CFrame.Angles(math.rad(32 * intensity), math.rad(6 * intensity), math.rad(-16 * intensity)),
				speed * 1.05,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Right Shoulder",
				CFrame.Angles(math.rad(-26 * intensity), math.rad(-6 * intensity), math.rad(18 * intensity)),
				speed * 1.05,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Left Hip",
				CFrame.Angles(math.rad(-16 * intensity), 0, math.rad(-6 * intensity)),
				speed * 0.95,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)
			local tA = playJoint(
				"Right Hip",
				CFrame.Angles(math.rad(18 * intensity), 0, math.rad(6 * intensity)),
				speed * 0.95,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)

			playRootOffset(0.16 * intensity, 6 * intensity, speed, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

			if tA then
				tA.Completed:Wait()
			else
				task.wait(speed)
			end
			if not active then break end

			-- Fase B: rebote oposto
			playJoint(
				"Neck",
				CFrame.Angles(math.rad(7 * intensity), math.rad(-14 * intensity), math.rad(8 * intensity)),
				speed * 0.9,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Left Shoulder",
				CFrame.Angles(math.rad(-28 * intensity), math.rad(-5 * intensity), math.rad(14 * intensity)),
				speed,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Right Shoulder",
				CFrame.Angles(math.rad(30 * intensity), math.rad(5 * intensity), math.rad(-14 * intensity)),
				speed,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			playJoint(
				"Left Hip",
				CFrame.Angles(math.rad(14 * intensity), 0, math.rad(5 * intensity)),
				speed * 0.95,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)
			local tB = playJoint(
				"Right Hip",
				CFrame.Angles(math.rad(-16 * intensity), 0, math.rad(-5 * intensity)),
				speed * 0.95,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)

			playRootOffset(-0.12 * intensity, -6 * intensity, speed * 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

			if tB then
				tB.Completed:Wait()
			else
				task.wait(speed * 0.9)
			end
		end
	end)

	local diedConn = nil
	if humanoid then
		diedConn = humanoid.Died:Connect(function()
			active = false
		end)
	end

	return function()
		if stopped then return end
		stopped = true
		active = false

		if diedConn and diedConn.Connected then
			diedConn:Disconnect()
		end

		pcall(function()
			task.cancel(loopThread)
		end)

		for _, tw in ipairs(tweens) do
			pcall(function()
				tw:Cancel()
			end)
		end
		table.clear(tweens)

		if torso and torso.Parent then
			for name, base in pairs(defaults) do
				local joint = torso:FindFirstChild(name)
				if joint and joint:IsA("Motor6D") then
					TweenService:Create(
						joint,
						TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ C0 = base }
					):Play()
				end
			end
		end

		if moveRoot and root and root.Parent and (not humanoid or not humanoid.PlatformStand) then
			normalizeRootYaw(root)
		end

		if pauseAnimate and character and character.Parent then
			setAnimateScriptEnabled(character, true)
		end
	end
end

function R6TweenSlop.startForLocalPlayer(opts)
	local player = Players.LocalPlayer
	if not player then return function() end end

	local currentStop = nil
	local function applyToChar(char)
		if currentStop then
			currentStop()
			currentStop = nil
		end
		if char then
			task.defer(function()
				local torso = char:WaitForChild("Torso", 5)
				if torso then
					currentStop = R6TweenSlop.start(char, opts)
				end
			end)
		end
	end

	if player.Character then
		applyToChar(player.Character)
	end

	local charConn = player.CharacterAdded:Connect(applyToChar)

	return function()
		if charConn and charConn.Connected then
			charConn:Disconnect()
		end
		if currentStop then
			currentStop()
			currentStop = nil
		end
	end
end

return R6TweenSlop
