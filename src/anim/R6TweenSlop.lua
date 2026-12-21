local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local R6TweenSlop = {}

local JOINT_NAMES = {
	"Neck",
	"Left Shoulder",
	"Right Shoulder",
	"Left Hip",
	"Right Hip",
}

local function captureDefaults(character)
	local defaults = {}
	local torso = character:FindFirstChild("Torso")
	if not torso then return nil end

	for _, name in ipairs(JOINT_NAMES) do
		local joint = torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then
			defaults[name] = joint.C0
		end
	end
	return defaults
end

function R6TweenSlop.start(character, opts)
	opts = opts or {}
	local torso = character and character:FindFirstChild("Torso")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not torso or not root then
		return function() end
	end

	local defaults = captureDefaults(character)
	if not defaults then
		return function() end
	end

	local intensity = opts.intensity or 1.0
	local speed = opts.speed or 0.55
	local active = true
	local tweens = {}

	local function playJoint(jointName, offsetCFrame, dur, style, dir)
		local joint = torso:FindFirstChild(jointName)
		local base = defaults[jointName]
		if not joint or not base then return end

		local info = TweenInfo.new(dur, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
		local tw = TweenService:Create(joint, info, { C0 = base * offsetCFrame })
		table.insert(tweens, tw)
		tw:Play()
		return tw
	end

	local rootDefault = root.CFrame
	local loopThread = task.spawn(function()
		while active and character.Parent and torso.Parent do
			-- Fase 1: puxada / inclinação elástica (slop)
			playJoint("Neck", CFrame.Angles(math.rad(-8 * intensity), math.rad(12 * intensity), math.rad(-6 * intensity)), speed, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Left Shoulder", CFrame.Angles(math.rad(28 * intensity), 0, math.rad(-14 * intensity)), speed * 1.05, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Right Shoulder", CFrame.Angles(math.rad(-22 * intensity), 0, math.rad(16 * intensity)), speed * 1.05, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Left Hip", CFrame.Angles(math.rad(-14 * intensity), 0, math.rad(-5 * intensity)), speed * 0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local tA = playJoint("Right Hip", CFrame.Angles(math.rad(16 * intensity), 0, math.rad(5 * intensity)), speed * 0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

			local twRootA = TweenService:Create(root, TweenInfo.new(speed, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				CFrame = root.CFrame * CFrame.new(0, 0.14 * intensity, 0) * CFrame.Angles(0, 0, math.rad(5 * intensity)),
			})
			twRootA:Play()

			if tA then tA.Completed:Wait() end
			if not active then break end

			-- Fase 2: rebote oposto
			playJoint("Neck", CFrame.Angles(math.rad(6 * intensity), math.rad(-12 * intensity), math.rad(7 * intensity)), speed * 0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Left Shoulder", CFrame.Angles(math.rad(-24 * intensity), 0, math.rad(12 * intensity)), speed, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Right Shoulder", CFrame.Angles(math.rad(26 * intensity), 0, math.rad(-12 * intensity)), speed, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			playJoint("Left Hip", CFrame.Angles(math.rad(12 * intensity), 0, math.rad(4 * intensity)), speed * 0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local tB = playJoint("Right Hip", CFrame.Angles(math.rad(-14 * intensity), 0, math.rad(-4 * intensity)), speed * 0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

			local twRootB = TweenService:Create(root, TweenInfo.new(speed * 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				CFrame = root.CFrame * CFrame.new(0, -0.1 * intensity, 0) * CFrame.Angles(0, 0, math.rad(-5 * intensity)),
			})
			twRootB:Play()

			if tB then tB.Completed:Wait() end
		end
	end)

	-- Retorna função de stop para restaurar as poses originais do R6
	return function()
		active = false
		pcall(function() task.cancel(loopThread) end)
		for _, tw in ipairs(tweens) do
			pcall(function() tw:Cancel() end)
		end

		for name, base in pairs(defaults) do
			local joint = torso:FindFirstChild(name)
			if joint and joint:IsA("Motor6D") then
				TweenService:Create(joint, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					C0 = base,
				}):Play()
			end
		end

		if root and root.Parent then
			local hum = character:FindFirstChildOfClass("Humanoid")
			if not hum or hum.PlatformStand == false then
				local _, yRot, _ = root.CFrame:ToEulerAnglesYXZ()
				root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yRot, 0)
			end
		end
	end
end

return R6TweenSlop
