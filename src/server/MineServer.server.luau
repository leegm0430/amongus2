-- 공용 광산. 파인 자리와 광물은 플레이어마다 따로 계산하고, 각자 화면에만 보인다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Map = require(ReplicatedStorage:WaitForChild("MineMap"))
local Grid = require(ReplicatedStorage:WaitForChild("MineGrid"))
local PickaxeLooks = require(ReplicatedStorage:WaitForChild("PickaxeLooks"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Growth = require(script.Parent:WaitForChild("Growth"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plotFolder = workspace:WaitForChild("Plots")

local random = Random.new()
local mines = {} -- [player] = { plot, origin, layers = { [층] = { cells, ores } } }
local taken = {} -- [plot] = player

local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end
local function get(player, name)
	return player:GetAttribute(name) or 0
end
local function reader(player)
	return function(name)
		return player:GetAttribute(name)
	end
end

-- progress: 지층 안에서의 위치(앞 0 ~ 끝 1). 끝으로 갈수록 다음 지층 광물이 아주 가끔 섞인다.
local function rollOre(layer, progress)
	local nextLayer = Config.Layers[layer + 1]
	if nextLayer and random:NextNumber() < Config.LuckyChance * progress ^ 2 then
		return nextLayer.ores[#nextLayer.ores][1], true
	end
	local value = random:NextNumber()
	local list = Config.Layers[layer].ores
	for _, ore in list do
		if value < ore[2] then
			return ore[1], false
		end
		value -= ore[2]
	end
	return list[#list][1], false
end

---------------------------------------------------------------- 플레이어마다 따로 있는 채굴 구간
local function fillLayer(player, mine, layer)
	local ores, tries, bins = {}, 0, {} -- bins: 가까운 광물끼리만 비교하려고 5칸씩 나눠 둔 목록
	while #ores < Config.OresPerLayer and tries < 6000 do
		tries += 1
		local at = Vector3.new(random:NextNumber(-27, 27), random:NextNumber(2, 20), random:NextNumber(5, Map.Length - 9))
		local free = math.abs(at.X) < 22 or at.Y < 14
		local bin = at.Z // 5
		for b = bin - 1, bin + 1 do
			for _, other in bins[b] or {} do
				if (other - at).Magnitude < 5 then
					free = false
				end
			end
		end
		if free then
			local id, lucky = rollOre(layer, at.Z / Map.Length)
			if layer >= Config.FossilLayer and random:NextNumber() < Config.FossilChance * (1 + 0.1 * get(player, "JFossil")) then
				id, lucky = "Fossil", false
			end
			table.insert(ores, { id = id, lucky = lucky, at = at })
			bins[bin] = bins[bin] or {}
			table.insert(bins[bin], at)
		end
	end
	mine.layers[layer] = { cells = Grid.new(layer), ores = ores }
	remotes.Field:FireClient(player, "Fill", layer, Grid.pack(ores))
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return root, humanoid, character
	end
	return nil
end

local function givePickaxe(player)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not hand then
		return
	end
	local old = character:FindFirstChild("Pickaxe")
	if old then
		old:Destroy()
	end
	local model = PickaxeLooks.make(math.max(1, get(player, "Pickaxe")))
	local arm = hand.Name == "Right Arm" and CFrame.new(0, -1, 0) or CFrame.new()
	local grip = Instance.new("Weld")
	grip.Part0, grip.Part1 = hand, model.PrimaryPart
	grip.C0 = arm * CFrame.new(0, -0.15, -0.9) * CFrame.Angles(math.rad(-90), 0, 0)
	grip.Parent = model.PrimaryPart
	model.Parent = character
end

---------------------------------------------------------------- 플레이어
local function applySpeed(player)
	local _, humanoid = rootOf(player)
	if humanoid then
		humanoid.WalkSpeed = Config.walkSpeed(player:GetAttribute("Speed")) + (player:GetAttribute("BuffSpeed") or 0)
	end
end

local function moveTo(player, frame)
	local root, _, character = rootOf(player)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(frame)
		remotes.Lift:FireClient(player, frame.LookVector)
	end
end

local function homeSpot(mine)
	return mine.origin * CFrame.new(random:NextNumber(-3, 3), 3.5, -46)
end
-- 엘리베이터 앞, 채굴 구간을 보고 선다
local function roomSpot(layer)
	return CFrame.new(Map.center(layer) + Vector3.new(random:NextNumber(-3, 3), 3.5, -11))
end

local function onCharacter(player, character)
	local mine = mines[player]
	if not mine or not character:WaitForChild("HumanoidRootPart", 10) or not character:WaitForChild("Humanoid", 10) then
		return
	end
	-- 떨어진 광물에 발이 걸리지 않게 한다
	local function group(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Player"
		end
	end
	character.DescendantAdded:Connect(group)
	for _, part in character:GetDescendants() do
		group(part)
	end
	task.wait()
	applySpeed(player)
	givePickaxe(player)
	moveTo(player, homeSpot(mine))
end

local function onPlayer(player)
	if mines[player] then
		return
	end
	local plot
	for i = 1, #plotFolder:GetChildren() do
		local candidate = plotFolder:FindFirstChild("Plot" .. i)
		if candidate and not taken[candidate] then
			plot = candidate
			break
		end
	end
	if not plot then
		player:Kick("빈 자리가 없어요. 다른 서버로 들어와 주세요.")
		return
	end
	taken[plot] = player
	local result, problem = PlayerData.load(player)
	if not player.Parent then
		taken[plot] = nil
		return
	elseif result == "locked" then
		taken[plot] = nil
		player:Kick("다른 서버에서 기록을 정리하고 있어요. 잠시 뒤에 다시 들어와 주세요.")
		return
	elseif result == "failed" then
		warn("기록을 불러오지 못해 이번 플레이는 저장되지 않습니다:", problem)
		task.delay(6, notice, player, "기록을 불러오지 못했어요. 이번 플레이는 저장되지 않아요", "Bad")
	end
	plot.NameBoard.Sign.Label.Text = player.DisplayName .. "의 공간"

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "돈"
	cash.Value = Config.format(player:GetAttribute("Cash"))
	cash.Parent = stats
	stats.Parent = player
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		cash.Value = Config.format(player:GetAttribute("Cash"))
	end)

	local mine = {
		plot = plot, origin = plot:GetAttribute("Origin"), layers = {},
		resetReady = {}, energy = 1, last = os.clock(), fullNotice = 0,
	}
	mines[player] = mine
	for layer in Config.Layers do
		fillLayer(player, mine, layer)
	end
	player:SetAttribute("Plot", plot.Name)

	player:GetAttributeChangedSignal("BuffSpeed"):Connect(function()
		applySpeed(player)
	end)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

Players.PlayerRemoving:Connect(function(player)
	task.spawn(PlayerData.leave, player)
	local mine = mines[player]
	if mine then
		mines[player] = nil
		mine.plot.NameBoard.Sign.Label.Text = "빈 공간"
		taken[mine.plot] = nil
	end
end)
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

local function onPad(root, pad)
	local p = pad.CFrame:PointToObjectSpace(root.Position)
	return math.abs(p.X) < pad.Size.X / 2 + 1 and math.abs(p.Z) < pad.Size.Z / 2 + 1 and p.Y > 0 and p.Y < 8
end

---------------------------------------------------------------- 캐기
local function validVector(v)
	return typeof(v) == "Vector3" and v == v
end

remotes.Mine.OnServerEvent:Connect(function(player, position)
	local mine = mines[player]
	local root = rootOf(player)
	if not mine or not root or not validVector(position) or (position - root.Position).Magnitude > Config.Reach + 8 then
		return
	end
	local kind, layer = Map.find(position)
	if kind == "Room" then
		-- 구간 끝의 흙은 다음 방 쪽에서도 닿는다
		local dig = Map.toDig(math.max(1, layer - 1), position)
		if layer > 1 and dig.Z < Map.Length + 2 then
			layer -= 1
		elseif Map.toDig(layer, position).Z < -2 then
			return
		end
	elseif kind ~= "Dig" then
		return
	end
	-- 너무 빠르게 보내는 요청은 무시 (통신이 몰려 와도 몇 번까지는 인정)
	local now = os.clock()
	mine.energy = math.min(6, mine.energy + (now - mine.last) / Config.swingTime(reader(player)))
	mine.last = now
	if mine.energy < 0.9 then
		return
	end
	mine.energy -= 1
	if layer > 1 and get(player, "U" .. layer) ~= 1 then
		notice(player, `🔒 {Config.Layers[layer].name}은 흙벽 앞에서 먼저 해금해 주세요`, "Bad")
		return
	elseif not Config.canDig(reader(player), layer) then
		notice(player, `너무 단단해요! {Config.subject(Config.Pickaxes[Config.firstPickaxe(layer)].name)} 필요해요`, "Bad")
		return
	end
	local removed = Grid.dig(mine.layers[layer].cells, layer, Map.toDig(layer, position), Config.totalPower(reader(player)))
	if removed >= 0.05 then
		Growth.gainPower(player, Config.Layers[layer].xp)
	end
end)

-- 떨어진 광물 줍기. 광물은 각자 화면에서 굴러다니므로 원래 자리 근처인지와 흙이 파였는지만 검사한다
local function pickUp(player, layer, index)
	local mine = mines[player]
	local root = rootOf(player)
	local field = mine and type(layer) == "number" and mine.layers[layer]
	local ore = field and type(index) == "number" and field.ores[index]
	if not root or not ore or Grid.read(field.cells, ore.at) > 0.6 or (Map.toWorld(layer, ore.at) - root.Position).Magnitude > 75 then
		return
	end
	if ore.id == "Fossil" then
		-- 화석은 가방 칸을 쓰지 않는다
		field.ores[index] = false
		player:SetAttribute("F" .. layer, player:GetAttribute("F" .. layer) + 1)
		remotes.Field:FireClient(player, "Got", layer, index, 1)
		notice(player, `🦴 {Config.Layers[layer].name}의 화석 발견! 내 공간의 화석 연구소로 가 보세요`, "Lucky")
		return
	end
	local count, space = player:GetAttribute("BagCount"), Config.capacity(player:GetAttribute("Bag")) + get(player, "BuffBag")
	if count >= space then
		if os.clock() > mine.fullNotice then
			mine.fullNotice = os.clock() + 8
			notice(player, "가방이 가득 찼어요! 판매대에서 팔아 주세요", "Bad")
		end
		return
	end
	field.ores[index] = false
	-- 동물 버프: 하나 더 나온다
	local amount = random:NextNumber() < get(player, "BuffOre") and count + 2 <= space and 2 or 1
	player:SetAttribute("BagCount", count + amount)
	player:SetAttribute("BagValue", player:GetAttribute("BagValue") + Config.Ores[ore.id].value * amount)
	remotes.Field:FireClient(player, "Got", layer, index, amount)
	if ore.lucky then
		notice(player, `행운! 다음 지층의 {Config.Ores[ore.id].name} 발견!`, "Lucky")
	end
end

local function reset(player, layer)
	local mine = mines[player]
	local root = rootOf(player)
	if not mine or not root or type(layer) ~= "number" or not Config.Layers[layer] or (Map.center(layer) - root.Position).Magnitude > Map.Room / 2 + 25 then
		return
	end
	local ready = mine.resetReady[layer] or 0
	if os.clock() < ready then
		notice(player, `{math.ceil(ready - os.clock())}초 뒤에 다시 누를 수 있어요`, "Bad")
		return
	end
	local kind, here = Map.find(root.Position)
	if kind == "Dig" and here == layer then
		notice(player, "방으로 나와서 눌러 주세요", "Bad")
		return
	end
	mine.resetReady[layer] = os.clock() + Config.ResetCooldown
	fillLayer(player, mine, layer)
	notice(player, `{Config.Layers[layer].name}이 새로 채워졌어요!`, "Good")
end

-- 가방의 광물을 모두 판다. 내 공간의 판매 발판과 층마다 있는 판매대가 함께 쓴다
local function sellBag(player)
	local count = player:GetAttribute("BagCount")
	if count < 1 then
		return
	end
	local value = math.floor(player:GetAttribute("BagValue") * (1 + get(player, "BuffMoney")))
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("Cash", player:GetAttribute("Cash") + value)
	notice(player, `+{Config.format(value)}원  광물 {count}개 판매`, "Money")
end

remotes.Field.OnServerEvent:Connect(function(player, action, layer, index)
	if action == "Pick" then
		pickUp(player, layer, index)
	elseif action == "Reset" then
		reset(player, layer)
	elseif action == "Sell" and mines[player] and type(layer) == "number" and Config.Layers[layer] then
		local root = rootOf(player)
		if root and (Map.shop(layer) - root.Position).Magnitude < 20 then
			sellBag(player)
		end
	end
end)

---------------------------------------------------------------- 강화, 엘리베이터
remotes.Upgrade.OnServerEvent:Connect(function(player, kind)
	local mine = mines[player]
	local root = rootOf(player)
	if not mine or not root or type(kind) ~= "string" or not Config.UpgradeNames[kind] or (mine.plot.ShopBoard.Face.Position - root.Position).Magnitude > Config.BoardReach + 3 then
		return
	end
	local level = player:GetAttribute(kind)
	local cost = Config.cost(kind, level)
	if not cost then
		return
	end
	local cash = player:GetAttribute("Cash")
	if cash < cost then
		notice(player, `돈이 {Config.format(cost - cash)} 모자라요`, "Bad")
		return
	end
	player:SetAttribute("Cash", cash - cost)
	player:SetAttribute(kind, level + 1)
	if kind == "Speed" then
		applySpeed(player)
	end
end)

---------------------------------------------------------------- 곡괭이 상점
-- 광산 입구 앞 가게나 내 공간의 강화 게시판 근처에서만 살 수 있다
remotes:WaitForChild("Shop").OnServerEvent:Connect(function(player, id)
	local mine = mines[player]
	local root = rootOf(player)
	local info = type(id) == "number" and Config.Pickaxes[id]
	if not mine or not root or not info or id == get(player, "Pickaxe") then
		return
	end
	local stall = workspace:FindFirstChild("PickaxeShop")
	local near = stall and (stall:GetPivot().Position - root.Position).Magnitude < 45
	if not near and (mine.plot.ShopBoard.Face.Position - root.Position).Magnitude > Config.BoardReach + 3 then
		notice(player, "곡괭이 상점이나 내 공간의 강화 게시판 앞에서 바꿀 수 있어요", "Bad")
		return
	end
	local owned, bit = get(player, "PickOwned"), bit32.lshift(1, id - 1)
	if bit32.band(owned, bit) == 0 then
		local cash = player:GetAttribute("Cash")
		if cash < info.cost then
			notice(player, `돈이 {Config.format(info.cost - cash)} 모자라요`, "Bad")
			return
		end
		player:SetAttribute("Cash", cash - info.cost)
		player:SetAttribute("PickOwned", bit32.bor(owned, bit))
		notice(player, `⛏️ {info.name} 구매! {Config.Layers[info.tier].name}까지 캘 수 있어요`, "Good")
	end
	player:SetAttribute("Pickaxe", id)
	givePickaxe(player)
end)

-- 0: 내 공간, 1~9: 각 층의 방(엘리베이터). 화면 버튼은 -1: 어디서든 내 공간으로, -2: 지상에서 광산 첫 방으로
remotes.Lift.OnServerEvent:Connect(function(player, floor)
	local mine = mines[player]
	local root = rootOf(player)
	if not mine or not root or type(floor) ~= "number" then
		return
	end
	local kind, layer = Map.find(root.Position)
	if floor == -1 then
		moveTo(player, homeSpot(mine))
	elseif floor == -2 then
		if not kind then
			moveTo(player, roomSpot(1))
		end
	elseif kind == "Room" and (Map.center(layer) - root.Position).Magnitude < 22 and floor ~= layer then
		if floor == 0 then
			moveTo(player, homeSpot(mine))
		elseif Config.Layers[floor] and floor <= player:GetAttribute("Deepest") then
			moveTo(player, roomSpot(floor))
		end
	end
end)

while true do
	task.wait(0.15)
	for player, mine in mines do
		local root = rootOf(player)
		if root then
			if onPad(root, mine.plot.SellPad) then
				sellBag(player)
			end
			local kind, layer = Map.find(root.Position)
			if kind == "Room" and layer > player:GetAttribute("Deepest") then
				player:SetAttribute("Deepest", layer)
				notice(player, `{Config.Layers[layer].name} 도착! 이제 엘리베이터로 바로 올 수 있어요`, "Good")
			end
		end
	end
end
