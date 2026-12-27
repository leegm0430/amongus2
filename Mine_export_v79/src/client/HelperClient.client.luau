-- 광부가 오가는 모습, 잠수 광산 표시
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local MinerPath = require(ReplicatedStorage:WaitForChild("MinerPath"))
local Looks = require(ReplicatedStorage:WaitForChild("MinerLooks"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")
while not player:GetAttribute("Plot") do
	task.wait()
end
local plot = plots:WaitForChild(player:GetAttribute("Plot"))

local folder = Instance.new("Folder")
folder.Name = "HelperVisuals"
folder.Parent = workspace

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local function rootPart()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

---------------------------------------------------------------- 광부 모습
local miners = {} -- [object] = 표시 정보

local addMiner
local function removeMiner(object)
	local miner = miners[object]
	if miner then
		miner.start:Disconnect()
		miner.gear:Disconnect()
		miner.model:Destroy()
		miners[object] = nil
	end
end

function addMiner(object, owner)
	local id = object:GetAttribute("Kind") or 1
	local index = object:GetAttribute("Index") or 1
	local model, parts, list = Looks.make(id, object:GetAttribute("Gear"))
	local miner = { object = object, plot = owner, model = model, parts = parts, list = list, frames = {}, facing = owner:GetAttribute("Origin").LookVector }
	Looks.tag(model, parts[2], id)
	local function newTrip()
		local layer = object:GetAttribute("Layer")
		if layer then
			miner.steps, miner.total = MinerPath.build(owner:GetAttribute("Origin"), layer, index, object:GetAttribute("Speed"), object:GetAttribute("Dig"))
		end
	end
	miner.start = object:GetAttributeChangedSignal("Start"):Connect(newTrip)
	miner.gear = object:GetAttributeChangedSignal("Gear"):Once(function()
		-- 곡괭이가 바뀌면 새 모습으로 다시 만든다
		if miners[object] == miner then
			removeMiner(object)
			addMiner(object, owner)
		end
	end)
	newTrip()
	miner.model.Parent = folder
	miners[object] = miner
end

local function watchPlot(owner)
	local function watch(list)
		if list.Name ~= "Miners" then
			return
		end
		list.ChildAdded:Connect(function(object)
			addMiner(object, owner)
		end)
		list.ChildRemoved:Connect(removeMiner)
		for _, object in list:GetChildren() do
			addMiner(object, owner)
		end
	end
	owner.ChildAdded:Connect(watch)
	owner.ChildRemoved:Connect(function(list)
		if list.Name == "Miners" then
			for _, object in list:GetChildren() do
				removeMiner(object)
			end
		end
	end)
	local list = owner:FindFirstChild("Miners")
	if list then
		watch(list)
	end
end
for _, owner in plots:GetChildren() do
	watchPlot(owner)
end

local FLAT = Vector3.new(1, 0, 1)
local function poseMiner(miner, now, dt)
	local passed = math.max(0, now - (miner.object:GetAttribute("Start") or now))
	local step, nextStep = miner.steps[1], miner.steps[2]
	local loaded, dug = false, false
	for i, s in miner.steps do
		step, nextStep = s, miner.steps[i + 1] or miner.steps[1]
		if passed < s.time or i == #miner.steps then
			break
		end
		passed -= s.time
		dug = dug or s.kind == "Dig"
		if s.kind == "Sell" then
			dug = false
		end
	end
	loaded = dug
	local a = math.clamp(passed / step.time, 0, 1)
	local position, wanted = step.from, (step.to - step.from) * FLAT
	local swing, arm, lean = 0, 0, 0
	if step.kind == "Walk" then
		position = step.from:Lerp(step.to, a)
		swing = math.sin(now * 9) * 0.65
	elseif step.kind == "Ride" then
		position = a < 0.5 and step.from or step.to
		wanted = (nextStep.to - nextStep.from) * FLAT
	elseif step.kind == "Dig" then
		local beat = (passed % 0.9) / 0.9
		arm = beat < 0.6 and math.rad(150) * (beat / 0.6) or math.rad(150) * (1 - (beat - 0.6) / 0.15)
		arm = math.max(arm, math.rad(20))
		lean = beat > 0.6 and -0.2 or 0.05
		if beat > 0.72 and not miner.struck then
			miner.struck = true
			miner.hit = true
		elseif beat < 0.5 then
			miner.struck = false
		end
	end
	if wanted.Magnitude > 0.1 then
		miner.facing = miner.facing:Lerp(wanted.Unit, math.min(1, dt * 10))
	end
	-- 멀리 있는 광부는 그리지 않는다
	local far = (position - workspace.CurrentCamera.CFrame.Position).Magnitude > 230
	if far ~= (miner.far == true) then
		miner.far = far
		miner.model.Parent = not far and folder or nil
	end
	if far then
		miner.hit = false
		return
	end
	local look = miner.facing.Magnitude > 0.05 and miner.facing or Vector3.zAxis
	local base = CFrame.lookAt(position, position + look)
	Looks.frames(miner.list, base, function(limb)
		if limb == "Torso" or limb == "Sack" then
			return CFrame.Angles(lean, 0, 0)
		elseif limb == "RightArm" then
			return CFrame.Angles(arm + (step.kind == "Dig" and 0 or 0.35) - swing * 0.4, 0, 0)
		elseif limb == "LeftArm" then
			return CFrame.Angles(step.kind == "Dig" and arm * 0.8 or swing, 0, 0)
		elseif limb == "LeftLeg" then
			return CFrame.Angles(-swing, 0, 0)
		end
		return CFrame.Angles(swing, 0, 0)
	end, miner.frames)
	for i, info in miner.list do
		if info[1] == "Sack" then
			miner.parts[i].Transparency = loaded and 0 or 1
		end
	end
	workspace:BulkMoveTo(miner.parts, miner.frames, Enum.BulkMoveMode.FireCFrameChanged)
	if miner.hit then
		miner.hit = false
		local layer = Config.Layers[miner.object:GetAttribute("Layer") or 1]
		local ore = Config.Ores[layer.ores[#layer.ores][1]].color
		for i = 1, 4 do
			local p = Instance.new("Part")
			p.Size = Vector3.one * (0.3 + math.random() * 0.4)
			p.Color = i % 2 == 0 and ore or layer.color
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Position = (base * CFrame.new(0.6, 2.2, -3)).Position
			p.AssemblyLinearVelocity = Vector3.new(math.random(-8, 8), math.random(8, 16), math.random(-8, 8))
			p.Parent = folder
			task.delay(0.5, p.Destroy, p)
		end
	end
end

---------------------------------------------------------------- 화면 표시
local gui = Instance.new("ScreenGui")
gui.Name = "HelperGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
scale.Parent = gui

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function text(parent, position, size, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextColor3 = color or WHITE
	l.TextWrapped = true
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Text = ""
	l.Parent = parent
	return l
end

---------------------------------------------------------------- 돈이 들어올 때
local function popup(adornee, message, size, color)
	local pop = Instance.new("BillboardGui")
	pop.Adornee = adornee
	pop.AlwaysOnTop = true
	pop.MaxDistance = 160
	pop.Size = UDim2.fromOffset(180, 30)
	pop.StudsOffset = Vector3.new(math.random(-10, 10) / 10, 3.5, 0)
	local label = text(pop, UDim2.new(), UDim2.fromScale(1, 1), size, color, Enum.TextXAlignment.Center)
	label.Text = message
	label.TextStrokeTransparency = 0.3
	pop.Parent = gui
	TweenService:Create(pop, TweenInfo.new(1), { StudsOffset = pop.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.05, pop.Destroy, pop)
end

-- 잠수 광산의 곡괭이질
local track, trackOwner
local function idleSwing()
	local _, humanoid = rootPart()
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if trackOwner ~= animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = humanoid.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://522635514" or "rbxassetid://129967390"
		local ok, result = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			return
		end
		track, trackOwner = result, animator
		track.Priority = Enum.AnimationPriority.Action
	end
	track:Play(0.05, 1, 1.2)
end

remotes.Income.OnClientEvent:Connect(function(kind, amount, xp)
	if kind == "Swing" then
		idleSwing()
		return
	end
	if kind == "Miner" then
		popup(plot.Depot.Base, `📦 광물 +{Config.format(amount)}`, 22, rgb(170, 205, 255))
	else
		local root = rootPart()
		if root then
			popup(root, `💰+{Config.format(amount)}  💪+{Config.format(xp)}`, 18, rgb(140, 240, 150))
		end
	end
end)

---------------------------------------------------------------- 매 프레임
RunService.PreRender:Connect(function(dt)
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	local now = workspace:GetServerTimeNow()
	for _, miner in miners do
		if miner.steps then
			poseMiner(miner, now, dt)
		end
	end

end)
