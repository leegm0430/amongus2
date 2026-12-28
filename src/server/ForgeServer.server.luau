-- 재련, 곡괭이 나눠 주기, 보관함
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local OreStore = require(script.Parent:WaitForChild("OreStore"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Forge")
local plots = workspace:WaitForChild("Plots")
local street = workspace:WaitForChild("ShopStreet")
local smithSpot = street:WaitForChild("Blacksmith"):WaitForChild("Spot").Position
local marketSpot = street:WaitForChild("Market"):WaitForChild("Spot").Position
local SHOP_RANGE = 26

local random = Random.new()
local nextForge = {}
Players.PlayerRemoving:Connect(function(player)
	nextForge[player] = nil
end)

local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end
local function reader(player)
	return function(name)
		return player:GetAttribute(name)
	end
end
local function near(player, position, range)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and humanoid ~= nil and humanoid.Health > 0 and (position - root.Position).Magnitude < range
end
local function pickId(id)
	return type(id) == "number" and Config.Pickaxes[id] ~= nil
end

local actions = {}

-- ores: 광물 이름 다섯 개. 보관함에서 바로 꺼내 쓴다
function actions.Smelt(player, ores)
	if type(ores) ~= "table" or #ores ~= Config.ForgeSlots or os.clock() < (nextForge[player] or 0) then
		return
	end
	local list, need = {}, {}
	for i = 1, Config.ForgeSlots do
		local id = ores[i]
		if type(id) ~= "string" or not Config.OreRank[id] then
			return
		end
		list[i] = id
		need[id] = (need[id] or 0) + 1
	end
	if not near(player, smithSpot, SHOP_RANGE) then
		notice(player, "대장간 가운데의 모루 앞에서 재련할 수 있어요", "Bad")
		return
	end
	for id, count in need do
		if player:GetAttribute("Ore" .. id) < count then
			notice(player, `보관함에 {Config.subject(Config.Ores[id].name)} 모자라요`, "Bad")
			return
		end
	end
	local cost, cash = Config.forgeCost(list, reader(player)), player:GetAttribute("Cash")
	if cash < cost then
		notice(player, `돈이 {Config.format(cost - cash)} 모자라요`, "Bad")
		return
	end
	nextForge[player] = os.clock() + 1
	player:SetAttribute("Cash", cash - cost)
	for id, count in need do
		player:SetAttribute("Ore" .. id, player:GetAttribute("Ore" .. id) - count)
	end
	local id = Config.pickForge(list, random:NextNumber(), random:NextNumber())
	local have = player:GetAttribute("Pick" .. id)
	player:SetAttribute("Pick" .. id, have + 1)
	remote:FireClient(player, "Done", id, have == 0)
	local info = Config.Pickaxes[id]
	if info.grade >= 9 then
		task.delay(4, function()
			for _, other in Players:GetPlayers() do
				notice(other, `🎉 {player.DisplayName}님이 {Config.PickGrades[info.grade].name} 등급 '{info.name}' 재련!`, "Lucky")
			end
		end)
	end
end

-- 곡괭이 하나는 한 명만 쓸 수 있다
local function free(player, id)
	if player:GetAttribute("Pick" .. id) > Config.pickUsed(reader(player), id) then
		return true
	end
	notice(player, player:GetAttribute("Pick" .. id) > 0 and "다른 사람이 쓰고 있는 곡괭이예요. 먼저 빼 주세요" or "아직 없는 곡괭이예요", "Bad")
	return false
end
function actions.Wear(player, id)
	if pickId(id) and id ~= player:GetAttribute("Pickaxe") and free(player, id) then
		player:SetAttribute("Pickaxe", id)
	end
end
-- id가 0이면 돌려받는다
function actions.Give(player, slot, id)
	if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > Config.MaxSlots or player:GetAttribute("Slot" .. slot) == 0 then
		return
	end
	if id == 0 then
		player:SetAttribute("Gear" .. slot, 0)
	elseif pickId(id) and id ~= player:GetAttribute("Gear" .. slot) and free(player, id) then
		player:SetAttribute("Gear" .. slot, id)
	end
end
-- 가장 좋은 것은 내가, 다음부터는 벌이가 좋은 광부 순서로
function actions.Auto(player)
	local picks, crew = {}, {}
	for id in Config.Pickaxes do
		for _ = 1, math.min(player:GetAttribute("Pick" .. id), Config.MaxSlots + 1) do
			table.insert(picks, id)
		end
	end
	table.sort(picks, function(a, b)
		return Config.pickScore(a) > Config.pickScore(b)
	end)
	for slot = 1, Config.MaxSlots do
		if player:GetAttribute("Slot" .. slot) > 0 then
			table.insert(crew, slot)
		end
	end
	table.sort(crew, function(a, b)
		local x, y = Config.minerValue(player:GetAttribute("Slot" .. a)), Config.minerValue(player:GetAttribute("Slot" .. b))
		return x > y or x == y and a < b
	end)
	player:SetAttribute("Pickaxe", picks[1] or 1)
	-- 나머지는 광부에게 주었을 때 벌이가 많이 오르는 순서로
	table.remove(picks, 1)
	table.sort(picks, function(a, b)
		return Config.gearScore(a) > Config.gearScore(b)
	end)
	for i, slot in crew do
		player:SetAttribute("Gear" .. slot, picks[i] or 0)
	end
	notice(player, "좋은 곡괭이부터 나눠 줬어요", "Good")
end

function actions.Deposit(player)
	local plot = plots:FindFirstChild(player:GetAttribute("Plot"))
	if near(player, smithSpot, SHOP_RANGE) or near(player, marketSpot, SHOP_RANGE) or plot and near(player, plot.Depot.Base.Position, 26) then
		OreStore.deposit(player)
	else
		notice(player, "보관함, 대장간, 마을, 층마다 있는 판매대 앞에서 넣을 수 있어요", "Bad")
	end
end
-- 광물 상회에서 가방째 팔기
function actions.SellBag(player)
	if near(player, marketSpot, SHOP_RANGE) then
		OreStore.sellBag(player)
	end
end
function actions.Sell(player, id, amount)
	if type(id) == "string" and Config.OreRank[id] and type(amount) == "number" and amount >= 1 then
		OreStore.sell(player, id, math.floor(amount))
	end
end

remote.OnServerEvent:Connect(function(player, action, a, b)
	if type(action) == "string" and actions[action] and player:GetAttribute("Plot") then
		actions[action](player, a, b)
	end
end)
