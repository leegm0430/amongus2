-- 가방과 보관함의 광물. 파는 값과 넣고 빼는 일을 한곳에서 한다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local OreStore = {}

local function add(player, name, amount)
	player:SetAttribute(name, (player:GetAttribute(name) or 0) + amount)
end
local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end
local function emptyBag(player)
	for _, id in Config.OreOrder do
		player:SetAttribute("Bag" .. id, 0)
	end
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagValue", 0)
end

function OreStore.total(player)
	local total = 0
	for _, id in Config.OreOrder do
		total += player:GetAttribute("Ore" .. id) or 0
	end
	return total
end

-- 캔 광물을 가방에 넣는다. 자리가 있는지는 부르는 쪽에서 본다
function OreStore.pick(player, id, amount)
	add(player, "Bag" .. id, amount)
	add(player, "BagCount", amount)
	add(player, "BagValue", Config.Ores[id].value * amount)
end

local function earn(player, value, words)
	value = math.floor(value * (1 + (player:GetAttribute("BuffMoney") or 0)))
	add(player, "Cash", value)
	notice(player, `+{Config.format(value)}원  {words} 판매`, "Money")
end

-- 가방의 광물을 모두 판다. 내 공간의 판매 발판과 층마다 있는 판매대가 함께 쓴다
function OreStore.sellBag(player)
	local count, value = player:GetAttribute("BagCount"), player:GetAttribute("BagValue")
	if count > 0 then
		emptyBag(player)
		earn(player, value, `광물 {count}개`)
	end
end

-- 가방의 광물을 모두 보관함으로 보낸다
function OreStore.deposit(player)
	local count = player:GetAttribute("BagCount")
	if count < 1 then
		notice(player, "가방이 비어 있어요", "Bad")
		return
	end
	for _, id in Config.OreOrder do
		local have = player:GetAttribute("Bag" .. id)
		if have > 0 then
			add(player, "Ore" .. id, have)
		end
	end
	emptyBag(player)
	notice(player, `📦 광물 {count}개를 보관함에 넣었어요`, "Good")
end

function OreStore.sell(player, id, amount)
	local have = player:GetAttribute("Ore" .. id)
	amount = math.min(have, amount)
	if amount > 0 then
		player:SetAttribute("Ore" .. id, have - amount)
		earn(player, Config.Ores[id].value * amount, `{Config.Ores[id].name} {Config.format(amount)}개`)
	end
end

return OreStore
