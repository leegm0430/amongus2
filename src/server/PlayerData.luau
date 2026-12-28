-- 플레이어 기록 저장. 값은 플레이어 속성(Attribute)에 두고 여기서 불러오고 저장한다.
-- 두 서버가 같은 기록을 동시에 고치지 못하도록 잠금(lock)을 건다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("MineConfig"))

local PlayerData = {}
local LOCK_TIME = 600
local AUTOSAVE = 120
local SERVER = RunService:IsStudio() and "studio" or game.JobId

PlayerData.Defaults = {
	Cash = 0, BagCount = 0, BagValue = 0, Pickaxe = 1, Power = 1, PowerXP = 0,
	Speed = 1, Bag = 1, Deepest = 1, AfkTier = 1,
	MinerSpeed = 1, MinerSlots = 1, MinerLuck = 1, MinerRolls = 1,
}
-- D층/J층: 잠수 광산과 아르바이트 문을 열었는지, Coin: 알바 코인, Stock: 창고에 쌓인 값, StockCount: 상자 수
-- S등급: 결제했지만 광부를 받지 못했을 때 쌓이는 영입권
-- Pickaxe: 들고 있는 곡괭이 번호, Pick번호: 가진 수, U층: 층 해금
-- Bag광물: 가방에 든 수, Ore광물: 보관함에 든 수
-- Slot자리: 그 자리에서 일하는 광부 번호, Gear자리: 그 광부가 든 곡괭이 번호
PlayerData.Defaults.Coin = 0
PlayerData.Defaults.RollV = 2 -- 뽑기 개편 뒤의 기록이라는 표시
for id in Config.Pickaxes do
	PlayerData.Defaults["Pick" .. id] = id == 1 and 1 or 0
end
for _, id in Config.OreOrder do
	PlayerData.Defaults["Bag" .. id] = 0
	PlayerData.Defaults["Ore" .. id] = 0
end
for slot = 1, Config.MaxSlots do
	PlayerData.Defaults["Slot" .. slot] = 0
	PlayerData.Defaults["Gear" .. slot] = 0
end
for layer in Config.Layers do
	PlayerData.Defaults["D" .. layer] = 0
	PlayerData.Defaults["J" .. layer] = 0
	PlayerData.Defaults["U" .. layer] = layer == 1 and 1 or 0
end
for _, info in Config.JobUpgrades do
	PlayerData.Defaults[info.key] = 0
end
for grade in Config.StealProducts do
	PlayerData.Defaults["S" .. grade] = 0
end
-- F층: 연구 전 화석 수, R자리/T자리: 연구 중인 화석의 층과 끝나는 시각, LabSlots: 인큐베이터 수
-- A번호: 지금까지 부화한 수(도감), Zoo: 가진 동물 목록(Config.readZoo)
PlayerData.Defaults.LabSlots = 1
PlayerData.Defaults.Zoo = ""
PlayerData.Defaults.AnimalSlots = 1
for layer in Config.ResearchTime do
	PlayerData.Defaults["F" .. layer] = 0
end
for i = 1, Config.LabStands do
	PlayerData.Defaults["R" .. i] = 0
	PlayerData.Defaults["T" .. i] = 0
end
for id in Config.Animals do
	PlayerData.Defaults["A" .. id] = 0
end
-- M번호: 가진 수, E번호: 그중 일하러 보낸 수
for id in Config.Miners do
	PlayerData.Defaults["M" .. id] = 0
	PlayerData.Defaults["E" .. id] = 0
end

local ready = {} -- [player] = true: 불러오기에 성공해서 저장해도 되는 사람
local saving = {}
local receipts = setmetatable({}, { __mode = "k" }) -- [player] = 이미 처리한 결제 번호 목록
local storeOk, store = pcall(function()
	-- 스튜디오에서 시험한 기록이 실제 게임 기록과 섞이지 않게 나눈다
	return DataStoreService:GetDataStore(RunService:IsStudio() and "MinePlayer_Studio" or "MinePlayer")
end)

local function key(player)
	return "User_" .. player.UserId
end

local OLD_FIRST = { 1, 4, 7, 10, 13, 16, 19, 23, 27 } -- 예전 30종에서 층마다 첫 곡괭이의 번호
local function apply(player, data)
	receipts[player] = data and data.Receipts or {}
	-- 예전 잠수 광산 단계는 그 층까지의 문을 연 것으로 친다
	if data and data.D1 == nil and (data.AfkTier or 1) > 1 then
		data = table.clone(data)
		for layer = 1, data.AfkTier do
			data["D" .. layer] = 1
		end
	end
	-- 강화하던 9단계 곡괭이는 같은 층을 캐는 새 곡괭이로 바꾸고, 이미 캐던 층은 열어 둔다
	if data and data.PickOwned == nil and data.Pick1 == nil and data.Pickaxe then
		data = table.clone(data)
		local old, owned = math.clamp(data.Pickaxe, 1, #Config.Layers), 0
		for tier = 1, old do
			owned = bit32.bor(owned, bit32.lshift(1, OLD_FIRST[tier] - 1))
			if tier <= (data.Deepest or 1) then
				data["U" .. tier] = 1
			end
		end
		data.PickOwned, data.Pickaxe = owned, OLD_FIRST[old]
	end
	-- 상점에서 산 곡괭이는 재련 곡괭이로 옮기고, 종류를 모르는 예전 가방과 창고의 광물은 값을 돈으로 준다
	if data and data.Pick1 == nil then
		data = table.clone(data)
		local owned = data.PickOwned or 1
		for old, id in Config.OldPickaxes do
			data["Pick" .. id] = bit32.band(owned, bit32.lshift(1, old - 1)) ~= 0 and 1 or 0
		end
		data.Pickaxe = Config.OldPickaxes[data.Pickaxe or 1] or 1
		data["Pick" .. data.Pickaxe] = 1
		data.Cash = (data.Cash or 0) + (data.BagValue or 0) + (data.Stock or 0)
		data.BagCount, data.BagValue = 0, 0
	end
	-- 뽑기 개편: 걷는 속도는 예전 빠르기보다 느려지지 않는 단계로, 한 번에 뽑는 수는 가장 가까운 단계로 옮긴다
	if data and data.RollV == nil and data.MinerSpeed then
		data = table.clone(data)
		local speed, level = 11 * (1 + 0.12 * (data.MinerSpeed - 1)), 1
		while level < Config.MinerUpgrades.Speed.max and Config.minerSpeed(level) < speed - 0.001 do
			level += 1
		end
		data.MinerSpeed = level
		data.MinerRolls = ({ 1, 2, 3, 5, 5 })[data.MinerRolls or 1] or 5
		data.RollV = 2
	end
	-- 크기가 없던 동물은 모두 100% 크기로 옮기고, 쓰고 있던 인큐베이터는 그대로 둔다
	if data and data.Zoo == nil and data.A1 ~= nil then
		data = table.clone(data)
		local list = {}
		for id in Config.Animals do
			for n = 1, data["A" .. id] or 0 do
				if #list < Config.MaxAnimals then
					table.insert(list, { key = #list + 1, id = id, size = 100, placed = n <= (data["P" .. id] or 0) })
				end
			end
		end
		data.Zoo = Config.writeZoo(list)
		data.LabSlots = (data.R3 or 0) > 0 and 3 or (data.R2 or 0) > 0 and 2 or 1
	end
	-- 뽑기가 생기기 전에 고용한 광부는 일반 등급으로 옮긴다
	if data and data.Own1 == nil and type(data.Miners) == "number" then
		data = table.clone(data)
		data.Own1 = data.Miners
		data.MinerSlots = math.max(1, data.Miners - 1)
	end
	-- 등급별로만 세던 광부는 그 등급의 첫 번째 광부로 옮긴다
	if data and data.Own1 and data.M1 == nil then
		data = table.clone(data)
		local free = Config.minerSlots(data.MinerSlots or 1)
		for grade = #Config.Grades, 1, -1 do
			local id, count = (grade - 1) * 5 + 1, data["Own" .. grade] or 0
			data["M" .. id] = count
			data["E" .. id] = math.min(count, free)
			free -= data["E" .. id]
		end
	end
	for name, default in PlayerData.Defaults do
		local value = data and data[name]
		player:SetAttribute(name, type(value) == type(default) and value == value and value or default)
	end
end

local function snapshot(player)
	local data = {}
	for name, default in PlayerData.Defaults do
		local value = player:GetAttribute(name)
		data[name] = value == nil and default or value
	end
	data.Receipts = receipts[player] or {}
	return data
end

-- "ok" / "locked"(다른 서버에서 접속 중) / "failed"(저장 없이 진행)
function PlayerData.load(player)
	if RunService:IsStudio() and workspace:GetAttribute("TestNoSave") then
		apply(player, nil)
		return "failed", "TestNoSave"
	end
	if not storeOk then
		apply(player, nil)
		return "failed", store
	end
	local problem
	for attempt = 1, 5 do
		local locked = false
		local data
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(old)
				old = old or {}
				local lock = old.Lock
				locked = lock ~= nil and lock.server ~= SERVER and os.time() - lock.time < LOCK_TIME
				if locked then
					return nil
				end
				old.Lock = { server = SERVER, time = os.time() }
				data = old
				return old, { player.UserId }
			end)
		end)
		if ok and not locked then
			apply(player, data)
			ready[player] = true
			return "ok"
		end
		problem = locked and "locked" or err
		if not player.Parent then
			return "failed", "left"
		end
		if not locked and tostring(err):find("403") then
			break -- 스튜디오에서 저장소 사용이 꺼져 있음
		end
		task.wait(attempt * 2)
	end
	apply(player, nil)
	return problem == "locked" and "locked" or "failed", problem
end

function PlayerData.save(player, release)
	if not ready[player] or saving[player] then
		return false
	end
	local done = false
	saving[player] = true
	local data = snapshot(player)
	if release then
		ready[player] = nil
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(old)
				if old and old.Lock and old.Lock.server ~= SERVER then
					return nil -- 다른 서버가 이어받았으면 덮어쓰지 않는다
				end
				data.Lock = not release and { server = SERVER, time = os.time() } or nil
				return data, { player.UserId }
			end)
		end)
		if ok then
			done = true
			break
		end
		warn("저장 실패:", err)
		task.wait(attempt)
	end
	saving[player] = nil
	return done
end

-- 결제 기록. 같은 결제를 두 번 주지 않는다
function PlayerData.hasReceipt(player, id)
	return table.find(receipts[player] or {}, id) ~= nil
end
function PlayerData.addReceipt(player, id)
	local list = receipts[player]
	table.insert(list, id)
	while #list > 60 do
		table.remove(list, 1)
	end
end
function PlayerData.canSave(player)
	return ready[player] == true
end

function PlayerData.leave(player)
	while saving[player] do
		task.wait()
	end
	PlayerData.save(player, true)
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerData.save, player, false)
		end
	end
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(PlayerData.leave, player)
	end
	local start = os.clock()
	repeat
		task.wait()
	until not next(saving) or os.clock() - start > 25
end)

return PlayerData
