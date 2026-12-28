-- 광부 뽑기, 일하는 광부가 벌어 오는 돈, 보관함 모습
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local MinerPath = require(ReplicatedStorage:WaitForChild("MinerPath"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local OreStore = require(script.Parent:WaitForChild("OreStore"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")

local crews = {} -- [player] = { folder, plot, list }

local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end

local function plotOf(player)
	local name = player:GetAttribute("Plot")
	return name and plots:FindFirstChild(name)
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid and humanoid.Health > 0 and root or nil
end

-- 플레이어가 캘 수 있는 가장 깊은 층
local function bestLayer(player)
	return Config.workLayer(function(name)
		return player:GetAttribute(name)
	end)
end

local function crewOpen(player)
	if player:GetAttribute("Deepest") >= Config.MinerNeedLayer then
		return true
	end
	for id in Config.Miners do
		if player:GetAttribute("M" .. id) > 0 then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- 광부
local function startTrip(player, crew, miner, start)
	local layer = math.max(1, bestLayer(player))
	local kind = Config.Miners[miner.id]
	local _, quick = Config.gearBoost(player:GetAttribute("Gear" .. miner.index))
	local speed = Config.minerSpeed(player:GetAttribute("MinerSpeed")) * kind.speed * quick
	local digTime = Config.MinerDigTime / (kind.speed * quick)
	local _, total, sellAt = MinerPath.build(crew.plot:GetAttribute("Origin"), layer, miner.index, speed, digTime)
	miner.start, miner.total, miner.sellAt, miner.layer, miner.paid = start, total, sellAt, layer, false
	miner.object:SetAttribute("Layer", layer)
	miner.object:SetAttribute("Speed", speed)
	miner.object:SetAttribute("Dig", digTime)
	miner.object:SetAttribute("Start", start)
end

local function addMiner(player, crew, index, id, delay)
	local object = Instance.new("Configuration")
	object.Name = "Miner" .. index
	object:SetAttribute("Index", index)
	object:SetAttribute("Kind", id)
	object:SetAttribute("Gear", player:GetAttribute("Gear" .. index))
	local miner = { index = index, object = object, id = id }
	startTrip(player, crew, miner, workspace:GetServerTimeNow() + delay)
	object.Parent = crew.folder
	table.insert(crew.list, miner)
end

-- 자리마다 누가 일하는지는 Slot에 적어 둔다. 빠진 광부의 곡괭이는 돌아온다.
-- 일하는 광부를 E 속성에 맞춘다. 계속 일하는 광부는 그대로 두고, 빠진 광부는 보내고, 새 광부는 출발시킨다.
local function fillCrew(player, crew)
	local wanted = {}
	for id in Config.Miners do
		wanted[id] = player:GetAttribute("E" .. id)
	end
	local used = {}
	for i = #crew.list, 1, -1 do
		local miner = crew.list[i]
		if wanted[miner.id] > 0 then
			wanted[miner.id] -= 1
			used[miner.index] = true
		else
			miner.object:Destroy()
			table.remove(crew.list, i)
		end
	end
	for slot = 1, Config.MaxSlots do
		local id = player:GetAttribute("Slot" .. slot)
		if not used[slot] and id > 0 then
			if (wanted[id] or 0) > 0 then
				-- 다시 들어왔을 때: 전에 일하던 자리로
				wanted[id] -= 1
				used[slot] = true
				addMiner(player, crew, slot, id, slot * 2.5 - 2)
			else
				player:SetAttribute("Slot" .. slot, 0)
				player:SetAttribute("Gear" .. slot, 0)
			end
		end
	end
	local index, added = 1, 0
	for id = #Config.Miners, 1, -1 do
		for _ = 1, wanted[id] do
			while used[index] do
				index += 1
			end
			used[index] = true
			player:SetAttribute("Gear" .. index, 0)
			player:SetAttribute("Slot" .. index, id)
			addMiner(player, crew, index, id, 0.5 + added * 2.5)
			added += 1
		end
	end
end

local function working(player)
	local total = 0
	for id in Config.Miners do
		total += player:GetAttribute("E" .. id)
	end
	return total
end

-- 보관함에 쌓인 만큼 상자를 보여 준다(열 배마다 두 상자쯤)
local function showStock(player, plot)
	local boxes = player and math.ceil(math.log10(OreStore.total(player) + 1) * 2) or 0
	for i = 1, 8 do
		local on = boxes >= i
		plot.Depot["Pile" .. i].Transparency = on and 0 or 1
		plot.Depot["Ore" .. i].Transparency = on and 0 or 1
	end
end

local PlotGrass = require(script.Parent:WaitForChild("PlotGrass"))
local function setHireVisible(plot, open)
	PlotGrass.set(plot, "Stage", open)
	for _, name in { "HireBoard", "LuckBoard", "RollBoard", "RollStage" } do
		local model = plot[name]
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Transparency = open and 0 or 1
				part.CanCollide = open
			elseif part:IsA("SurfaceGui") or part:IsA("Light") or part:IsA("ParticleEmitter") then
				part.Enabled = open
			end
		end
	end
	plot:SetAttribute("HireOpen", open)
end

local function setup(player)
	if crews[player] then
		return
	end
	local plot = plotOf(player)
	if not plot then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Miners"
	folder.Parent = plot
	local crew = { folder = folder, plot = plot, list = {} }
	showStock(player, plot)
	plot:SetAttribute("OwnerId", player.UserId)
	crews[player] = crew
	fillCrew(player, crew)
end

local function onPlayer(player)
	player:GetAttributeChangedSignal("Plot"):Connect(function()
		setup(player)
	end)
	for slot = 1, Config.MaxSlots do
		player:GetAttributeChangedSignal("Gear" .. slot):Connect(function()
			for _, miner in crews[player] and crews[player].list or {} do
				if miner.index == slot then
					miner.object:SetAttribute("Gear", player:GetAttribute("Gear" .. slot))
				end
			end
		end)
	end
	for _, id in Config.OreOrder do
		player:GetAttributeChangedSignal("Ore" .. id):Connect(function()
			if crews[player] then
				showStock(player, crews[player].plot)
			end
		end)
	end
	setup(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	if crews[player] then
		local old = crews[player].plot
		setHireVisible(old, false)
		showStock(nil, old)
		old:SetAttribute("Offers", nil)
		old:SetAttribute("OwnerId", nil)
		crews[player].folder:Destroy()
		crews[player] = nil
	end
end)

local function pay(player, cost)
	local cash = player:GetAttribute("Cash")
	if cash < cost then
		notice(player, `돈이 {Config.format(cost - cash)} 모자라요`, "Bad")
		return false
	end
	player:SetAttribute("Cash", cash - cost)
	return true
end

local function near(player, board)
	local root = rootOf(player)
	return root ~= nil and (board.Face.Position - root.Position).Magnitude <= Config.BoardReach + 3
end

-- 뽑기와 구매는 소환 무대 가운데에서 잰다
local function nearStage(player, plot)
	local root = rootOf(player)
	return root ~= nil and (plot.RollStage.Stage.Position - root.Position).Magnitude <= Config.BoardReach + 6
end

local actions = {}

local function add(player, name, amount)
	player:SetAttribute(name, player:GetAttribute(name) + amount)
end

local random = Random.new()
local nextRoll = {}
local offers = {} -- [player] = 지금 살 수 있는 광부 id 목록. 산 자리는 false
local rollCount = 0
local held = {} -- [구매자] = { owner, list, index, id, till }: 결제하는 동안 잡아 둔 광부

-- 뽑힌 광부를 모두에게 보여 준다. "뽑기 번호|광부,광부,0" (0은 팔린 자리)
local function shareOffers(player, plot)
	local list = offers[player]
	local text = {}
	for i = 1, #list do
		text[i] = tostring(list[i] or 0)
	end
	plot:SetAttribute("Offers", list.number .. "|" .. table.concat(text, ","))
end

local function holder(list, index)
	for buyer, hold in held do
		if hold.list == list and hold.index == index and os.clock() < hold.till then
			return buyer
		end
	end
	return nil
end
function actions.Roll(player, crew)
	if not crewOpen(player) or not nearStage(player, crew.plot) or os.clock() < (nextRoll[player] or 0) then
		return
	end
	nextRoll[player] = os.clock() + Config.RollTime - 0.2
	local list = {}
	for i = 1, Config.RollCounts[player:GetAttribute("MinerRolls")] do
		list[i] = Config.pickMiner(player:GetAttribute("MinerLuck"), random:NextNumber(), random:NextNumber())
	end
	-- 좋은 순서로 세우지 않고 나온 그대로 둔다. 누가 좋은지는 직접 찾아본다
	rollCount += 1
	list.number = rollCount
	offers[player] = list
	shareOffers(player, crew.plot)
	remotes.Rolled:FireClient(player, "Roll")
end

-- 광부를 넘겨준다
local function giveMiner(player, crew, id)
	local info = Config.Miners[id]
	local first = player:GetAttribute("M" .. id) == 0
	add(player, "M" .. id, 1)
	-- 자리가 남아 있으면 바로 일을 시작한다
	local started = working(player) < Config.minerSlots(player:GetAttribute("MinerSlots"))
	if started then
		add(player, "E" .. id, 1)
		fillCrew(player, crew)
	end
	if info.grade >= 7 then
		for _, other in Players:GetPlayers() do
			notice(other, `🎉 {player.DisplayName}님이 {Config.Grades[info.grade].name} 광부 '{info.name}' 영입!`, "Good")
		end
	elseif first then
		notice(player, `📖 도감에 '{info.name}' 등록!`, "Good")
	elseif not started then
		notice(player, "광부 가방에 넣어 뒀어요. 자리가 다 찼어요", "Good")
	else
		notice(player, `'{info.name}' 영입! 바로 일하러 가요`, "Good")
	end
end

function actions.Buy(player, crew, index)
	local list = offers[player]
	local id = list and type(index) == "number" and list[index]
	if not id or not nearStage(player, crew.plot) then
		return
	end
	if holder(list, index) then
		notice(player, "다른 플레이어가 이 광부를 결제하고 있어요", "Bad")
		return
	end
	local info = Config.Miners[id]
	if not pay(player, info.price) then
		return
	end
	list[index] = false
	shareOffers(player, crew.plot)
	giveMiner(player, crew, id)
end

---------------------------------------------------------------- 다른 사람의 뽑기에서 나온 광부를 로벅스로 영입
local function completeSteal(player, hold)
	local crew, info = crews[player], Config.Miners[hold.id]
	if not crew or hold.list[hold.index] ~= hold.id or player:GetAttribute("Cash") < info.price then
		return false
	end
	add(player, "Cash", -info.price)
	hold.list[hold.index] = false
	if offers[hold.owner] == hold.list and crews[hold.owner] then
		shareOffers(hold.owner, crews[hold.owner].plot)
		notice(hold.owner, `{player.DisplayName}님이 내 뽑기의 '{info.name}' 광부를 데려갔어요`, "Bad")
	end
	giveMiner(player, crew, hold.id)
	return true
end

function actions.Steal(player, crew, value)
	local owner = type(value) == "table" and type(value.owner) == "number" and Players:GetPlayerByUserId(value.owner)
	local list = owner and owner ~= player and offers[owner]
	local id = list and type(value.index) == "number" and list[value.index]
	if not id or not crews[owner] or not nearStage(player, crews[owner].plot) then
		return
	end
	local info = Config.Miners[id]
	local product = Config.StealProducts[info.grade]
	if not crewOpen(player) then
		notice(player, "먼저 모래암층까지 내려가서 광부를 해금해 주세요", "Bad")
		return
	elseif player:GetAttribute("Cash") < info.price then
		notice(player, `광부 값 {Config.format(info.price)}원도 있어야 해요. 돈이 모자라요`, "Bad")
		return
	elseif holder(list, value.index) then
		notice(player, "다른 플레이어가 먼저 결제하고 있어요", "Bad")
		return
	end
	local hold = { owner = owner, list = list, index = value.index, id = id, till = os.clock() + 120 }
	if player:GetAttribute("S" .. info.grade) > 0 then
		-- 전에 결제하고 받지 못한 영입권이 있으면 그것부터 쓴다
		if completeSteal(player, hold) then
			add(player, "S" .. info.grade, -1)
		end
		return
	elseif product.id == 0 then
		notice(player, "로벅스 영입은 아직 준비 중이에요", "Bad")
		return
	elseif not PlayerData.canSave(player) then
		notice(player, "기록이 저장되지 않는 상태라 결제할 수 없어요", "Bad")
		return
	end
	held[player] = hold
	MarketplaceService:PromptProductPurchase(player, product.id)
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, bought)
	local player = Players:GetPlayerByUserId(userId)
	if player and not bought then
		held[player] = nil
	end
end)

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local wait = Enum.ProductPurchaseDecision.NotProcessedYet
	if not player or not crews[player] or not PlayerData.canSave(player) then
		return wait
	end
	if not PlayerData.hasReceipt(player, receipt.PurchaseId) then
		local grade
		for i, product in Config.StealProducts do
			if product.id == receipt.ProductId and product.id ~= 0 then
				grade = i
			end
		end
		if not grade then
			return wait
		end
		local hold = held[player]
		held[player] = nil
		if not (hold and Config.Miners[hold.id].grade == grade and completeSteal(player, hold)) then
			-- 그사이 광부가 없어졌으면 같은 등급에 쓸 수 있는 영입권으로 돌려준다
			add(player, "S" .. grade, 1)
			notice(player, `광부를 데려오지 못해서 {Config.Grades[grade].name} 영입권을 드렸어요. 다음에 그냥 쓸 수 있어요`, "Good")
		end
		PlayerData.addReceipt(player, receipt.PurchaseId)
	end
	return PlayerData.save(player) and Enum.ProductPurchaseDecision.PurchaseGranted or wait
end
Players.PlayerRemoving:Connect(function(player)
	nextRoll[player] = nil
	offers[player] = nil
	held[player] = nil
end)

local function validId(id)
	return type(id) == "number" and Config.Miners[id] ~= nil
end
function actions.Equip(player, crew, id)
	if not validId(id) or player:GetAttribute("E" .. id) >= player:GetAttribute("M" .. id) then
		return
	end
	if working(player) >= Config.minerSlots(player:GetAttribute("MinerSlots")) then
		notice(player, "자리가 다 찼어요. 다른 광부를 먼저 빼 주세요", "Bad")
		return
	end
	add(player, "E" .. id, 1)
	fillCrew(player, crew)
end
function actions.Unequip(player, crew, id)
	if validId(id) and player:GetAttribute("E" .. id) > 0 then
		add(player, "E" .. id, -1)
		fillCrew(player, crew)
	end
end
-- 벌이가 좋은 순서로 자리를 채운다
function actions.Best(player, crew)
	local order = {}
	for id in Config.Miners do
		order[id] = id
	end
	table.sort(order, function(a, b)
		return Config.minerValue(a) > Config.minerValue(b)
	end)
	local free = Config.minerSlots(player:GetAttribute("MinerSlots"))
	for _, id in order do
		local count = math.min(free, player:GetAttribute("M" .. id))
		player:SetAttribute("E" .. id, count)
		free -= count
	end
	fillCrew(player, crew)
end

-- 빨라진 걸음은 각 광부의 다음 바퀴부터 적용된다
for kind, info in Config.MinerUpgrades do
	actions[kind] = function(player, crew)
		local level = player:GetAttribute(info.attribute)
		local cost = Config.minerCost(kind, level)
		if cost and crewOpen(player) and near(player, crew.plot[info.board]) and pay(player, cost) then
			player:SetAttribute(info.attribute, level + 1)
		end
	end
end

remotes.Hire.OnServerEvent:Connect(function(player, action, value)
	local crew = crews[player]
	if crew and type(action) == "string" and actions[action] then
		actions[action](player, crew, value)
	end
end)

-- 게시판과 뽑기 공간은 모래암층에 닿기 전에는 보이지 않는다
local function updatePad(player, crew)
	local open = crewOpen(player)
	if crew.open == open then
		return
	end
	if open and crew.open == false then
		notice(player, "이제 광부를 뽑을 수 있어요! 지상의 광부 뽑기로 가 보세요", "Good")
	end
	crew.open = open
	setHireVisible(crew.plot, open)
end

while true do
	task.wait(0.1)
	local now = workspace:GetServerTimeNow()
	for player, crew in crews do
		updatePad(player, crew)
		for _, miner in crew.list do
			local passed = now - miner.start
			if not miner.paid and passed >= miner.sellAt then
				miner.paid = true
				-- 캔 광물을 팔아 바로 돈으로 가져온다
				local income = Config.minerPay(miner.layer, miner.id, player:GetAttribute("Gear" .. miner.index))
				income = math.floor(income * (1 + (player:GetAttribute("BuffMoney") or 0)) * (1 + (player:GetAttribute("BookMiner") or 0)))
				add(player, "Cash", income)
				remotes.Income:FireClient(player, "Miner", income)
			end
			if passed >= miner.total then
				startTrip(player, crew, miner, miner.start + miner.total)
			end
		end
	end
end
