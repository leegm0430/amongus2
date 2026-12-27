-- 테스트 창의 요청을 받아 내 재화와 능력치를 바꾼다. Studio에서만 작동한다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return -- 출시된 게임에는 통로 자체를 만들지 않는다
end

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remote = Instance.new("RemoteEvent")
remote.Name = "TestTools"
remote.Parent = ReplicatedStorage:WaitForChild("Remotes")

local MAX_MONEY, MAX_ORE = 1e12, 1e6
local LIMITS = { -- { 처음 값, 가장 큰 값 }
	Cash = { 0, MAX_MONEY },
	Coin = { 0, MAX_MONEY },
	Power = { 1, Config.MaxPower },
	Speed = { 1, Config.maxLevel("Speed") },
	Bag = { 1, Config.maxLevel("Bag") },
}
for _, id in Config.OreOrder do
	LIMITS["Ore" .. id] = { 0, MAX_ORE }
end

local function set(player, key, value)
	local limit = LIMITS[key]
	player:SetAttribute(key, math.clamp(math.floor(value), limit[1], limit[2]))
	if key == "Power" then
		player:SetAttribute("PowerXP", 0)
	elseif key == "Speed" then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = Config.walkSpeed(player:GetAttribute("Speed")) + (player:GetAttribute("BuffSpeed") or 0)
		end
	end
end

-- "Ores"는 광물 아홉 가지를 한꺼번에 뜻한다
local function keysOf(key)
	if key ~= "Ores" then
		return LIMITS[key] and { key } or {}
	end
	local keys = {}
	for _, id in Config.OreOrder do
		table.insert(keys, "Ore" .. id)
	end
	return keys
end

remote.OnServerEvent:Connect(function(player, action, key, value)
	if not player:GetAttribute("Plot") then
		return -- 아직 기록을 불러오는 중
	end
	if action == "ResetAll" then
		for name, limit in LIMITS do
			set(player, name, limit[1])
		end
		return
	end
	if type(key) ~= "string" then
		return
	end
	local valid = type(value) == "number" and value == value and math.abs(value) <= MAX_MONEY
	for _, name in keysOf(key) do
		if action == "Reset" then
			set(player, name, LIMITS[name][1])
		elseif action == "Add" and valid then
			set(player, name, player:GetAttribute(name) + value)
		elseif action == "Set" and valid then
			set(player, name, value)
		end
	end
end)
