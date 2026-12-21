local TweenService = game:GetService("TweenService")

local HubAnimations = {}

function HubAnimations.startIconSlop(icon, duration)
	local dur = duration or 0.85
	local active = true

	local taskThread = task.spawn(function()
		while active and icon and icon.Parent do
			local t1 = TweenService:Create(icon, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Rotation = -11,
				Position = UDim2.new(0.5, 0, 0.5, -5),
				Size = UDim2.new(1.06, 0, 1.06, 0),
			})
			t1:Play()
			t1.Completed:Wait()
			if not active then break end

			local t2 = TweenService:Create(icon, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Rotation = 11,
				Position = UDim2.new(0.5, 0, 0.5, 5),
				Size = UDim2.new(0.96, 0, 0.96, 0),
			})
			t2:Play()
			t2.Completed:Wait()
		end
	end)

	return function()
		active = false
		if taskThread then
			pcall(task.cancel, taskThread)
		end
		if icon and icon.Parent then
			TweenService:Create(icon, TweenInfo.new(0.2), {
				Rotation = 0,
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.fromScale(1, 1),
			}):Play()
		end
	end
end

function HubAnimations.popButton(button)
	if not button then return end
	local tOut = TweenService:Create(button, TweenInfo.new(0.08), { Size = button.Size - UDim2.fromOffset(4, 2) })
	tOut:Play()
	tOut.Completed:Wait()
	if button and button.Parent then
		TweenService:Create(button, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = button.Size + UDim2.fromOffset(4, 2),
		}):Play()
	end
end

function HubAnimations.fadeOutGui(gui, duration)
	local d = duration or 0.45
	for _, obj in ipairs(gui:GetDescendants()) do
		if obj:IsA("Frame") then
			TweenService:Create(obj, TweenInfo.new(d), { BackgroundTransparency = 1 }):Play()
		elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
			TweenService:Create(obj, TweenInfo.new(d), { TextTransparency = 1 }):Play()
		elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
			TweenService:Create(obj, TweenInfo.new(d), { ImageTransparency = 1 }):Play()
		elseif obj:IsA("UIStroke") then
			TweenService:Create(obj, TweenInfo.new(d), { Transparency = 1 }):Play()
		end
	end
end

return HubAnimations
