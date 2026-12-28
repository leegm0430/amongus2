-- 대장간의 움직임: 기계 망치가 모루를 내려치고 톱니바퀴가 돈다. 모습만 움직이고 게임 규칙과는 상관없다
local RunService = game:GetService("RunService")

local smith = workspace:WaitForChild("ShopStreet"):WaitForChild("Blacksmith")
local moving = smith:WaitForChild("Moving")
local ingot = smith:WaitForChild("Ingot")
local hammer = moving:WaitForChild("Hammer")
local NEAR = 230 -- 이보다 멀면 멈춘다
local CYCLE, DROP = 2.8, 9 -- 한 번 내려치는 간격(초)과 내려오는 거리

local parts, home, hammerCount = {}, {}, 0
for _, part in hammer:GetChildren() do
	table.insert(parts, part)
	table.insert(home, part.CFrame)
end
hammerCount = #parts
local gears = {} -- { 축, 빠르기, 첫 번호, 끝 번호 }
for _, model in moving:GetChildren() do
	if model.Name == "Gear" then
		local axis = model.PrimaryPart.CFrame
		local first = #parts + 1
		for _, part in model:GetChildren() do
			table.insert(parts, part)
			table.insert(home, axis:ToObjectSpace(part.CFrame))
		end
		table.insert(gears, { axis = axis, speed = model:GetAttribute("Speed"), first = first, last = #parts })
	end
end

local spark = Instance.new("ParticleEmitter")
spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
spark.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 90, 30))
spark.LightEmission = 0.8
spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
spark.Lifetime = NumberRange.new(0.4, 0.9)
spark.Speed = NumberRange.new(14, 34)
spark.SpreadAngle = Vector2.new(80, 80)
spark.Acceleration = Vector3.new(0, -50, 0)
spark.EmissionDirection = Enum.NormalId.Top
spark.Enabled = false
spark.Parent = ingot
local light = ingot:FindFirstChildOfClass("PointLight")
local calm = light.Brightness
local flash = 0

local frames = table.create(#parts)
local lastCycle = 0
RunService.PreRender:Connect(function(dt)
	if (workspace.CurrentCamera.CFrame.Position - ingot.Position).Magnitude > NEAR then
		return
	end
	local now = workspace:GetServerTimeNow() % 86400
	local cycle, a = now // CYCLE, now % CYCLE / CYCLE
	-- 잠깐 눌러 있다가 천천히 올라가고, 위에서 멈췄다가 한 번에 떨어진다
	local down
	if a < 0.12 then
		down = 1
	elseif a < 0.7 then
		local t = (a - 0.12) / 0.58
		down = 1 - t * t * (3 - 2 * t)
	elseif a < 0.92 then
		down = 0
	else
		down = ((a - 0.92) / 0.08) ^ 2
	end
	if cycle ~= lastCycle then
		lastCycle = cycle
		flash = 1
		spark:Emit(38)
	end
	flash *= math.exp(-5 * dt)
	light.Brightness = calm + flash * 1.4
	local move = Vector3.new(0, -DROP * down, 0)
	for i = 1, hammerCount do
		frames[i] = home[i] + move
	end
	for _, gear in gears do
		local turned = gear.axis * CFrame.Angles(now * gear.speed, 0, 0)
		for i = gear.first, gear.last do
			frames[i] = turned * home[i]
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
