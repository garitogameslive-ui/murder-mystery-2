local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local R6Headbop = {}

local function getNeckJoint(character)
	local torso = character and character:FindFirstChild("Torso")
	if not torso then return nil end
	local neck = torso:FindFirstChild("Neck")
	if neck and neck:IsA("Motor6D") then
		return neck
	end
	return nil
end

function R6Headbop.start(character, opts)
	opts = opts or {}

	local neck = getNeckJoint(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not neck then
		return function() end
	end

	local baseC0 = neck.C0
	local bpm = math.clamp(tonumber(opts.bpm) or 132, 40, 260)
	local beatTime = 60 / bpm
	local intensity = math.clamp(tonumber(opts.intensity) or 1.0, 0.1, 2.5)
	local swayYaw = math.clamp(tonumber(opts.swayYaw) or 10, 0, 35)
	local tiltRoll = math.clamp(tonumber(opts.tiltRoll) or 6, 0, 25)
	local bounceY = math.clamp(tonumber(opts.bounceY) or 0.14, 0, 0.45)

	local active = true
	local stopped = false
	local currentTween = nil
	local beatIndex = 0

	local function playBeat(targetC0, dur, style, dir)
		if currentTween then
			pcall(function() currentTween:Cancel() end)
			currentTween = nil
		end
		if not neck or not neck.Parent then return nil end

		local info = TweenInfo.new(dur, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
		local tw = TweenService:Create(neck, info, { C0 = targetC0 })
		currentTween = tw
		tw:Play()
		return tw
	end

	local loopThread = task.spawn(function()
		while active and character.Parent and neck.Parent do
			if humanoid and humanoid.Health <= 0 then
				break
			end

			beatIndex += 1
			local dirSign = (beatIndex % 2 == 0) and 1 or -1

			-- Batida para baixo / frente (headbop)
			local downPitch = math.rad(16 * intensity)
			local yaw = math.rad(swayYaw * intensity * dirSign * 0.5)
			local roll = math.rad(tiltRoll * intensity * dirSign)
			local downC0 = baseC0
				* CFrame.new(0, -bounceY * intensity, 0)
				* CFrame.Angles(downPitch, yaw, roll)

			local tDown = playBeat(downC0, beatTime * 0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			if tDown then
				tDown.Completed:Wait()
			else
				task.wait(beatTime * 0.42)
			end
			if not active then break end

			-- Rebote elástico para cima (slop no pescoço)
			local upPitch = math.rad(-7 * intensity)
			local upC0 = baseC0
				* CFrame.new(0, bounceY * 0.35 * intensity, 0)
				* CFrame.Angles(upPitch, -yaw * 0.4, -roll * 0.45)

			local tUp = playBeat(upC0, beatTime * 0.33, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			if tUp then
				tUp.Completed:Wait()
			else
				task.wait(beatTime * 0.33)
			end
			if not active then break end

			-- Assentamento rápido até o próximo tempo
			local restDur = math.max(0.05, beatTime * 0.25)
			local tRest = playBeat(baseC0, restDur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			if tRest then
				tRest.Completed:Wait()
			else
				task.wait(restDur)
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

		if currentTween then
			pcall(function() currentTween:Cancel() end)
			currentTween = nil
		end

		if neck and neck.Parent then
			TweenService:Create(
				neck,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ C0 = baseC0 }
			):Play()
		end
	end
end

function R6Headbop.startForLocalPlayer(opts)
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
				if torso and torso:WaitForChild("Neck", 5) then
					currentStop = R6Headbop.start(char, opts)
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

return R6Headbop
