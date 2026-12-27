-- 광산 안의 밝기. 들어갈수록 천천히 어두워지고, 3800K 랜턴 빛이 플레이어 주변에서 멀리까지 퍼진다.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local player = Players.LocalPlayer

local LANTERN = Color3.fromRGB(255, 206, 166) -- 약 3800K
local OUTSIDE = Lighting.Ambient
local INSIDE = Color3.fromRGB(112, 104, 104) -- 랜턴이 닿지 않는 곳. 올리면 더 밝다
local DARK_FROM, DARK_TO = 14, 60 -- 입구에서 이만큼 들어가는 동안 서서히 어두워진다

local near, far
local function addLantern(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local spot = Instance.new("Attachment")
	spot.Name = "Lantern"
	spot.Position = Vector3.new(0, 4.5, -2)
	spot.Parent = root
	local function light(range)
		local l = Instance.new("PointLight")
		l.Color = LANTERN
		l.Range = range
		l.Brightness = 0
		l.Parent = spot
		return l
	end
	near, far = light(24), light(60)
end
player.CharacterAdded:Connect(addLantern)
if player.Character then
	task.spawn(addLantern, player.Character)
end

local amount, lantern = 0, 0
RunService.PreRender:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target, lit = 0, 0
	if root then
		local p = root.Position
		if p.Z < 4 and p.Y < 26 and math.abs(p.X) < 106 then
			-- 랜턴은 동굴 입구를 지날 때부터 켜져서 갑자기 어두워지지 않는다
			lit = math.clamp((4 - p.Z) / 14, 0, 1)
			local a = math.clamp((-p.Z - DARK_FROM) / (DARK_TO - DARK_FROM), 0, 1)
			target = a * a * (3 - 2 * a)
		end
	end
	amount += (target - amount) * (1 - math.exp(-2.5 * dt))
	lantern += (lit - lantern) * (1 - math.exp(-5 * dt))
	Lighting.Ambient = OUTSIDE:Lerp(INSIDE, amount)
	if near and near.Parent then
		near.Brightness = lantern * 0.25
		far.Brightness = lantern * 0.8
	end
end)
