-- 화석 연구, 부화, 울타리 버프
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")
local random = Random.new()
local farms = {} -- [player] = { plot, folder, list, open }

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

-- 울타리에 넣은 동물의 버프를 더한다
local function updateBuffs(player)
	local sum = { 0, 0, 0, 0, 0 }
	for id, info in Config.Animals do
		sum[info.buff] += info.value * player:GetAttribute("P" .. id)
	end
	for i, info in Config.Buffs do
		player:SetAttribute(info.key, sum[i])
	end
end

-- 울타리 안에 보이는 동물. 그대로 있는 동물은 건드리지 않는다
local function fillPen(player, farm)
	local wanted = {}
	for id in Config.Animals do
		wanted[id] = player:GetAttribute("P" .. id)
	end
	for i = #farm.list, 1, -1 do
		local object = farm.list[i]
		local id = object:GetAttribute("Kind")
		if wanted[id] > 0 then
			wanted[id] -= 1
		else
			object:Destroy()
			table.remove(farm.list, i)
		end
	end
	for id, count in wanted do
		for _ = 1, count do
			local object = Instance.new("Configuration")
			object.Name = "Animal"
			object:SetAttribute("Kind", id)
			object.Parent = farm.folder
			table.insert(farm.list, object)
		end
	end
end

local function placed(player)
	local total = 0
	for id in Config.Animals do
		total += player:GetAttribute("P" .. id)
	end
	return total
end

-- 자리보다 많이 들어 있으면 등급이 높은 동물부터 남기고 가방으로 돌려보낸다
local function trimPen(player)
	local free = Config.penSlots(player:GetAttribute("AnimalSlots"))
	for id = #Config.Animals, 1, -1 do
		local count = math.min(free, player:GetAttribute("P" .. id))
		player:SetAttribute("P" .. id, count)
		free -= count
	end
end

-- 다른 사람에게도 연구 중인 화석과 알이 보이게 한다
local function showStands(player, farm)
	for i = 1, Config.LabStands do
		local stand = farm.plot.FossilLab["Stand" .. i]
		stand:SetAttribute("Finish", player and player:GetAttribute("T" .. i) or 0)
		stand:SetAttribute("Layer", player and player:GetAttribute("R" .. i) or 0)
	end
end

local function setOpen(plot, open)
	for _, name in { "FossilLab", "AnimalPen" } do
		for _, part in plot[name]:GetDescendants() do
			if part:IsA("BasePart") then
				part.Transparency = open and part:GetAttribute("Shown") or 1
				part.CanCollide = open
			elseif part:IsA("SurfaceGui") then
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
		notice(player, "🦴 화석 연구소와 동물 울타리가 열렸어요!", "Good")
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
	local farm = { plot = plot, folder = folder, list = {} }
	farms[player] = farm
	trimPen(player)
	updateBuffs(player)
	fillPen(player, farm)
	showStands(player, farm)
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
		showStands(nil, farm)
		setOpen(farm.plot, false)
	end
end)

---------------------------------------------------------------- 요청
local actions = {}

function actions.Research(player, farm, layer)
	local time = Config.ResearchTime[layer]
	if not time or player:GetAttribute("F" .. layer) < 1 or not near(player, farm.plot.FossilLab.Board.Face, 32) then
		return
	end
	time = math.ceil(time * (1 - 0.04 * player:GetAttribute("JLab")))
	for i = 1, Config.LabStands do
		if player:GetAttribute("R" .. i) == 0 then
			add(player, "F" .. layer, -1)
			player:SetAttribute("T" .. i, os.time() + time)
			player:SetAttribute("R" .. i, layer)
			showStands(player, farm)
			notice(player, `연구 시작! {Config.clock(time)} 뒤에 부화시킬 수 있어요`, "Good")
			return
		end
	end
	notice(player, "연구대가 모두 차 있어요", "Bad")
end

function actions.Hatch(player, farm, i)
	if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > Config.LabStands then
		return
	end
	local layer = player:GetAttribute("R" .. i)
	if layer == 0 or os.time() < player:GetAttribute("T" .. i) or not near(player, farm.plot.FossilLab["Stand" .. i].Base, 16) then
		return
	end
	-- 무엇이 나올지는 부화하는 순간에 정해진다
	local id = Config.pickAnimal(layer, random:NextNumber(), random:NextNumber())
	local info = Config.Animals[id]
	player:SetAttribute("R" .. i, 0)
	player:SetAttribute("T" .. i, 0)
	showStands(player, farm)
	remotes.Animal:FireClient(player, i, id, layer, player:GetAttribute("A" .. id) == 0)
	add(player, "A" .. id, 1)
	local free = placed(player) < Config.penSlots(player:GetAttribute("AnimalSlots"))
	if free then
		add(player, "P" .. id, 1)
		updateBuffs(player)
	end
	-- 알에서 나오는 연출이 끝난 뒤에 알린다
	task.delay(4.5, function()
		if farms[player] ~= farm then
			return
		end
		fillPen(player, farm)
		if not free then
			notice(player, "울타리가 가득 차서 동물 가방에 넣어 뒀어요", "Good")
		end
	end)
	if info.grade >= 5 then
		task.delay(2, function()
			for _, other in Players:GetPlayers() do
				notice(other, `🎉 {player.DisplayName}님이 {Config.Grades[info.grade].name} 동물 '{info.name}' 부화!`, "Good")
			end
		end)
	end
end

local function validId(id)
	return type(id) == "number" and Config.Animals[id] ~= nil
end
function actions.Place(player, farm, id)
	if not validId(id) or player:GetAttribute("P" .. id) >= player:GetAttribute("A" .. id) then
		return
	end
	if placed(player) >= Config.penSlots(player:GetAttribute("AnimalSlots")) then
		notice(player, "울타리가 가득 찼어요. 다른 동물을 먼저 빼 주세요", "Bad")
		return
	end
	add(player, "P" .. id, 1)
	updateBuffs(player)
	fillPen(player, farm)
end
function actions.Remove(player, farm, id)
	if validId(id) and player:GetAttribute("P" .. id) > 0 then
		add(player, "P" .. id, -1)
		updateBuffs(player)
		fillPen(player, farm)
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
