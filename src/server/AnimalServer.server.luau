-- 화석 연구, 부화, 울타리 버프
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")
local lab = workspace:WaitForChild("ShopStreet"):WaitForChild("Lab") -- 마을 연구소. 인큐베이터 안은 각자 자기 것만 보인다
local LAB_RANGE = 40
local random = Random.new()
local farms = {} -- [player] = { plot, folder, zoo, objects, open }. zoo: 가진 동물 목록 { key, id, size, placed }

local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end

local function near(player, part, range)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and humanoid ~= nil and humanoid.Health > 0 and (part.Position - root.Position).Magnitude <= range
end

local function add(player, name, amount)
	player:SetAttribute(name, player:GetAttribute(name) + amount)
end

local function pay(player, cost)
	local cash = player:GetAttribute("Cash")
	if cash < cost then
		notice(player, `돈이 {Config.format(cost - cash)} 모자라요`, "Bad")
		return false
	end
	player:SetAttribute("Cash", cash - cost)
	return true
end

-- 울타리에 넣은 동물의 버프를 더한다. 크기가 클수록 많이 준다
local function updateBuffs(player, farm)
	local sum = { 0, 0, 0, 0, 0 }
	for _, one in farm.zoo do
		if one.placed then
			sum[Config.Animals[one.id].buff] += Config.animalValue(one.id, one.size)
		end
	end
	for i, info in Config.Buffs do
		local value = math.min(sum[i] * (1 + (player:GetAttribute("BookAnimal") or 0)), info.max or math.huge)
		player:SetAttribute(info.key, info.percent and value or math.floor(value + 0.5))
	end
end

-- 울타리 안에 보이는 동물. 그대로 있는 동물은 건드리지 않는다
local function fillPen(farm)
	local wanted = {}
	for _, one in farm.zoo do
		if one.placed then
			wanted[one.key] = one
		end
	end
	for key, object in farm.objects do
		if not wanted[key] then
			object:Destroy()
			farm.objects[key] = nil
		end
	end
	for key, one in wanted do
		if not farm.objects[key] then
			local object = Instance.new("Configuration")
			object.Name = "Animal"
			object:SetAttribute("Kind", one.id)
			object:SetAttribute("Size", one.size)
			object.Parent = farm.folder
			farm.objects[key] = object
		end
	end
end
local function saveZoo(player, farm)
	player:SetAttribute("Zoo", Config.writeZoo(farm.zoo))
	updateBuffs(player, farm)
end

local function placed(farm)
	local total = 0
	for _, one in farm.zoo do
		total += one.placed and 1 or 0
	end
	return total
end
local function findAnimal(farm, key)
	for i, one in farm.zoo do
		if one.key == key then
			return one, i
		end
	end
	return nil
end

-- 자리보다 많이 들어 있으면 등급이 높은 동물부터 남기고 가방으로 돌려보낸다
local function trimPen(player, farm)
	local list = {}
	for _, one in farm.zoo do
		if one.placed then
			table.insert(list, one)
		end
	end
	table.sort(list, function(a, b)
		return a.id > b.id or a.id == b.id and a.key < b.key
	end)
	for i, one in list do
		one.placed = i <= Config.penSlots(player:GetAttribute("AnimalSlots"))
	end
end

local PlotGrass = require(script.Parent:WaitForChild("PlotGrass"))
local function setOpen(plot, open)
	PlotGrass.set(plot, "Pen", open)
	for _, name in { "AnimalPen" } do
		for _, part in plot[name]:GetDescendants() do
			if part:IsA("BasePart") then
				part.Transparency = open and part:GetAttribute("Shown") or 1
				part.CanCollide = open
			elseif part:IsA("SurfaceGui") or part:IsA("Light") then
				part.Enabled = open
			end
		end
	end
	plot:SetAttribute("LabOpen", open)
end

local function updateOpen(player, farm)
	local open = Config.workLayer(function(name)
		return player:GetAttribute(name)
	end) >= Config.LabLayer
	if farm.open == open then
		return
	end
	if open and farm.open == false then
		notice(player, "🦴 마을의 화석 연구소와 내 공간의 동물 울타리가 열렸어요!", "Good")
	end
	farm.open = open
	setOpen(farm.plot, open)
end

local function setup(player)
	local plot = player:GetAttribute("Plot") and plots:FindFirstChild(player:GetAttribute("Plot"))
	if farms[player] or not plot then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Animals"
	folder.Parent = plot
	local farm = { plot = plot, folder = folder, objects = {}, zoo = Config.readZoo(player:GetAttribute("Zoo")) }
	farms[player] = farm
	trimPen(player, farm)
	saveZoo(player, farm)
	fillPen(farm)
	player:GetAttributeChangedSignal("BookAnimal"):Connect(function()
		if farms[player] == farm then
			updateBuffs(player, farm)
		end
	end)
	updateOpen(player, farm)
	for _, name in { "Pickaxe", "U2", "U" .. Config.LabLayer } do
		player:GetAttributeChangedSignal(name):Connect(function()
			updateOpen(player, farm)
		end)
	end
end

local function onPlayer(player)
	player:GetAttributeChangedSignal("Plot"):Connect(function()
		setup(player)
	end)
	setup(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	local farm = farms[player]
	if farm then
		farms[player] = nil
		farm.folder:Destroy()
		setOpen(farm.plot, false)
	end
end)

---------------------------------------------------------------- 요청
local actions = {}

-- value: { 인큐베이터 번호, 화석의 층 }
function actions.Research(player, farm, value)
	local i, layer = nil, nil
	if type(value) == "table" then
		i, layer = value[1], value[2]
	end
	local time = Config.ResearchTime[layer or 0]
	if not time or type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > player:GetAttribute("LabSlots") or player:GetAttribute("F" .. layer) < 1 or player:GetAttribute("R" .. i) ~= 0 or not near(player, lab.Stand2.Base, LAB_RANGE) then
		return
	end
	time = math.ceil(time * (1 - 0.04 * player:GetAttribute("JLab")))
	add(player, "F" .. layer, -1)
	player:SetAttribute("T" .. i, os.time() + time)
	player:SetAttribute("R" .. i, layer)
	notice(player, `연구 시작! {Config.clock(time)} 뒤에 부화시킬 수 있어요`, "Good")
end

-- 인큐베이터 한 개 더
function actions.Incubator(player, farm)
	local count = player:GetAttribute("LabSlots")
	local cost = Config.LabCosts[count]
	if cost and count < Config.LabStands and near(player, lab.Stand2.Base, LAB_RANGE) and pay(player, cost) then
		player:SetAttribute("LabSlots", count + 1)
		notice(player, `{count + 1}번 인큐베이터를 열었어요!`, "Good")
	end
end

function actions.Hatch(player, farm, i)
	if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > Config.LabStands then
		return
	end
	local layer = player:GetAttribute("R" .. i)
	if layer == 0 or os.time() < player:GetAttribute("T" .. i) or not near(player, lab["Stand" .. i].Base, LAB_RANGE) then
		return
	end
	if #farm.zoo >= Config.MaxAnimals then
		notice(player, "동물이 너무 많아요. 동물 가방에서 몇 마리를 놓아주세요", "Bad")
		return
	end
	-- 무엇이 나올지는 부화하는 순간에 정해진다
	local id = Config.pickAnimal(layer, random:NextNumber(), random:NextNumber())
	local info = Config.Animals[id]
	player:SetAttribute("R" .. i, 0)
	player:SetAttribute("T" .. i, 0)
	local size, key = Config.pickSize(random:NextNumber(), random:NextNumber(), random:NextNumber()), 1
	for _, one in farm.zoo do
		key = math.max(key, one.key + 1)
	end
	remotes.Animal:FireClient(player, i, id, layer, player:GetAttribute("A" .. id) == 0, size)
	add(player, "A" .. id, 1)
	local free = placed(farm) < Config.penSlots(player:GetAttribute("AnimalSlots"))
	table.insert(farm.zoo, { key = key, id = id, size = size, placed = free })
	saveZoo(player, farm)
	-- 알에서 나오는 연출이 끝난 뒤에 알린다
	task.delay(4.5, function()
		if farms[player] ~= farm then
			return
		end
		fillPen(farm)
		if not free then
			notice(player, "울타리가 가득 차서 동물 가방에 넣어 뒀어요", "Good")
		end
	end)
	if info.grade >= 7 then
		task.delay(2, function()
			for _, other in Players:GetPlayers() do
				notice(other, `🎉 {player.DisplayName}님이 {Config.Grades[info.grade].name} 동물 '{info.name}' 부화!`, "Good")
			end
		end)
	end
end

-- key: 동물의 고유번호
function actions.Place(player, farm, key)
	local one = findAnimal(farm, key)
	if not one or one.placed then
		return
	end
	if placed(farm) >= Config.penSlots(player:GetAttribute("AnimalSlots")) then
		notice(player, "울타리가 가득 찼어요. 다른 동물을 먼저 빼 주세요", "Bad")
		return
	end
	one.placed = true
	saveZoo(player, farm)
	fillPen(farm)
end
function actions.Remove(player, farm, key)
	local one = findAnimal(farm, key)
	if one and one.placed then
		one.placed = false
		saveZoo(player, farm)
		fillPen(farm)
	end
end
-- 놓아주기: 목록에서 지운다. 도감에는 남는다
function actions.Release(player, farm, key)
	local one, i = findAnimal(farm, key)
	if one and not one.placed then
		table.remove(farm.zoo, i)
		saveZoo(player, farm)
	end
end
function actions.Slots(player)
	local level = player:GetAttribute("AnimalSlots")
	local cost = Config.PenCosts[level]
	if cost and pay(player, cost) then
		player:SetAttribute("AnimalSlots", level + 1)
	end
end

remotes.Animal.OnServerEvent:Connect(function(player, action, value)
	local farm = farms[player]
	if farm and farm.open and type(action) == "string" and actions[action] then
		actions[action](player, farm, value)
	end
end)
