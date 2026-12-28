-- 광산 방의 문과 리셋 버튼, 광물 창고, 알바 코인 강화소, 층마다 다른 아르바이트
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Map = require(ReplicatedStorage:WaitForChild("MineMap"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
while not player:GetAttribute("Plot") do
	task.wait()
end
local plot = workspace:WaitForChild("Plots"):WaitForChild(player:GetAttribute("Plot"))
local mine = workspace:WaitForChild("Mine")
local playerGui = player:WaitForChild("PlayerGui")

local V, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local WHITE, DARK, CREAM = Color3.new(1, 1, 1), rgb(28, 26, 38), rgb(255, 232, 190)
local GREEN, GREY, GOLD, RED = rgb(66, 168, 84), rgb(92, 88, 104), rgb(214, 158, 46), rgb(214, 74, 74)

local function get(name)
	return player:GetAttribute(name) or 0
end
local function rootPart()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") or nil
end

local world = Instance.new("Folder")
world.Name = "RoomVisuals"
world.Parent = workspace

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function frame(parent, position, size, color, transparency)
	local f = Instance.new("Frame")
	f.Position, f.Size = position, size
	f.BackgroundColor3, f.BackgroundTransparency = color, transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	corner(f, 12)
	return f
end
local function text(parent, position, size, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextColor3 = color or WHITE
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Text = ""
	l.Parent = parent
	return l
end

local function newPart(parent, name, size, at, color, material, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, at, color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
-- 광부 구매와 같은 초록 버튼. MinerMenu가 이름을 보고 그려 준다
local function newPrompt(parent, position, label, hold, distance, onPress)
	local spot = newPart(parent, "Spot", Vector3.one, CFrame.new(position), WHITE)
	spot.Transparency = 1
	spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = label
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(onPress)
	return prompt, spot
end
-- 버튼 글자를 바꾸면 껐다 켜서 다시 그리게 한다
local function relabel(prompt, label)
	if prompt.ActionText ~= label then
		prompt.ActionText = label
		if prompt.Enabled then
			prompt.Enabled = false
			task.defer(function()
				prompt.Enabled = true
			end)
		end
	end
end

---------------------------------------------------------------- 문과 리셋 버튼
local doors, shops, stores = {}, {}, {}
for layer = 1, #Config.Layers do
	local room = mine:WaitForChild("Room" .. layer)
	for side, name in { D = "Afk", J = "Job" } do
		local model = room:WaitForChild(name)
		local sign = side == "D" and -1 or 1
		local cost = (side == "D" and Config.AfkDoors or Config.JobDoors)[layer]
		local prompt = newPrompt(world, Map.center(layer) + V(sign * (Map.Room / 2 - 1.5), 4.5, 0), `🔓 문 열기  💰 {Config.format(cost)}`, 0.35, 13, function()
			remotes.Rooms:FireServer("Door", side .. layer)
		end)
		table.insert(doors, { model = model, prompt = prompt, key = side .. layer })
	end
	-- 흙벽 앞의 해금 문
	if layer > 1 then
		local prompt = newPrompt(world, Map.center(layer) + V(0, 5, 5.5 - Map.Room / 2), `🔓 {Config.Layers[layer].name} 해금  💰 {Config.format(Config.LayerCosts[layer])}  (권장 힘 {Config.format(Config.Layers[layer].need)})`, 0.35, 17, function()
			remotes.Rooms:FireServer("Door", "U" .. layer)
		end)
		table.insert(doors, { model = room:WaitForChild("Gate"), prompt = prompt, key = "U" .. layer })
	end
	newPrompt(world, room:WaitForChild("ResetButton").Position + V(0, 1.5, 0), "🔄 이 층 다시 채우기", 0.35, 9, function()
		remotes.Field:FireServer("Reset", layer)
	end)
	-- 판매대
	shops[layer] = newPrompt(world, Map.shop(layer) + V(-1.5, 4, -1.5), "💰 모두 판매", 0.35, 12, function()
		remotes.Field:FireServer("Sell", layer)
	end)
	shops[layer].Enabled = false
	stores[layer] = newPrompt(world, Map.shop(layer) + V(-1.5, 6.6, -1.5), "📦 보관함으로 보내기", 0.35, 12, function()
		remotes.Field:FireServer("Store", layer)
	end)
	stores[layer].KeyboardKeyCode, stores[layer].GamepadKeyCode = Enum.KeyCode.R, Enum.KeyCode.ButtonY
	stores[layer].Enabled = false
end
local function updateDoors()
	for _, door in doors do
		local open = get(door.key) == 1
		if open ~= door.open then
			door.open = open
			door.prompt.Enabled = not open
			for _, part in door.model:GetChildren() do
				if part.Name == "Door" or part.Name == "DoorBand" then
					part.CanCollide = not open
					part.CanQuery = not open
					TweenService:Create(part, TweenInfo.new(0.5), { Transparency = open and 1 or 0 }):Play()
					local sign = part:FindFirstChildOfClass("SurfaceGui")
					if sign then
						sign.Enabled = not open
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- 보관함
local depot = plot:WaitForChild("Depot"):WaitForChild("Base")
local stockPrompt, stockSpot = newPrompt(world, depot.Position + V(0, 3.5, 0), "📦 보관함 열기", 0, 18, function()
	ReplicatedStorage.OpenPickaxeShop:Fire("Store")
end)
local depositPrompt = newPrompt(world, depot.Position + V(0, 6, 0), "🎒 가방 광물 넣기", 0.35, 18, function()
	remotes.Forge:FireServer("Deposit")
end)
depositPrompt.KeyboardKeyCode, depositPrompt.GamepadKeyCode = Enum.KeyCode.R, Enum.KeyCode.ButtonY
depositPrompt.Enabled = false
local stockTag = Instance.new("BillboardGui")
stockTag.Name = "StockTag"
stockTag.Adornee = stockSpot
stockTag.Size = UDim2.fromScale(11, 2.8)
stockTag.StudsOffsetWorldSpace = V(0, 6.2, 0)
stockTag.MaxDistance = 130
stockTag.LightInfluence = 0
stockTag.ResetOnSpawn = false
stockTag.Parent = playerGui
local stockBack = frame(stockTag, UDim2.new(), UDim2.fromScale(1, 1), DARK, 0.3)
local stockTitle = text(stockBack, UDim2.fromScale(0.04, 0.06), UDim2.fromScale(0.92, 0.42), 14, CREAM)
local stockValue = text(stockBack, UDim2.fromScale(0.04, 0.5), UDim2.fromScale(0.92, 0.44), 14, rgb(150, 240, 150))
stockTitle.TextScaled, stockValue.TextScaled = true, true

---------------------------------------------------------------- 알바 코인 강화소
local board = plot:WaitForChild("JobBoard"):WaitForChild("Face")
local other = board:WaitForChild("Title")
other.Enabled = false
local boardGui = Instance.new("SurfaceGui")
boardGui.Name = "JobBoard"
boardGui.Adornee = board
boardGui.Face = Enum.NormalId.Front
boardGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
boardGui.PixelsPerStud = 50
boardGui.LightInfluence = 0.2
boardGui.MaxDistance = 90
boardGui.ResetOnSpawn = false
boardGui.Active = true
boardGui.Parent = playerGui
local boardTitle = text(boardGui, UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 42), 34, CREAM)
local rows = {}
for i, info in Config.JobUpgrades do
	local row = frame(boardGui, UDim2.fromOffset(14, 52 + (i - 1) * 73), UDim2.new(1, -28, 0, 67), rgb(40, 28, 20), 0.25)
	local name = text(row, UDim2.fromOffset(16, 4), UDim2.new(1, -230, 0, 32), 27, WHITE, Enum.TextXAlignment.Left)
	local change = text(row, UDim2.fromOffset(16, 36), UDim2.new(1, -230, 0, 26), 21, rgb(160, 232, 170), Enum.TextXAlignment.Left)
	local button = Instance.new("TextButton")
	button.Position, button.Size = UDim2.new(1, -206, 0, 8), UDim2.fromOffset(194, 51)
	button.Font = Enum.Font.GothamBlack
	button.TextSize = 27
	button.TextColor3 = WHITE
	button.BorderSizePixel = 0
	button.Parent = row
	corner(button, 12)
	button.Activated:Connect(function()
		remotes.Rooms:FireServer("JobUpgrade", i)
	end)
	rows[i] = { name = name, change = change, button = button }
end
local function describe(info, level)
	if info.key == "JPick" then
		return tostring(Config.PickupRange + info.step * level)
	end
	return string.format("%d%%", math.floor(100 * (1 + info.step * level) + 0.5))
end

---------------------------------------------------------------- 화면
local gui = Instance.new("ScreenGui")
gui.Name = "RoomGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local scale = Instance.new("UIScale")
scale.Parent = gui
local coinBox = frame(gui, UDim2.fromOffset(16, 318), UDim2.fromOffset(230, 34), DARK, 0.15)
local coinText = text(coinBox, UDim2.fromOffset(14, 0), UDim2.new(1, -20, 1, 0), 16, rgb(255, 214, 130), Enum.TextXAlignment.Left)

-- 아르바이트 안내판: 제목, 설명, 막대(초록 구역과 표시)
local hud = frame(gui, UDim2.new(0.5, 0, 1, -128), UDim2.fromOffset(430, 112), DARK, 0.12)
hud.AnchorPoint = Vector2.new(0.5, 0)
hud.Visible = false
local hudTitle = text(hud, UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 28), 21, rgb(255, 214, 130))
local hudHint = text(hud, UDim2.fromOffset(10, 34), UDim2.new(1, -20, 0, 26), 17, WHITE)
local bar = frame(hud, UDim2.fromOffset(24, 70), UDim2.new(1, -48, 0, 26), rgb(60, 58, 74))
local zone = frame(bar, UDim2.new(), UDim2.fromScale(0.2, 1), GREEN)
local marker = frame(bar, UDim2.new(), UDim2.new(0, 6, 1, 8), WHITE)
marker.AnchorPoint = Vector2.new(0.5, 0)

local function refresh()
	updateDoors()
	for _, prompt in shops do
		prompt.Enabled = get("BagCount") > 0
		prompt.ActionText = `💰 {Config.format(math.floor(get("BagValue") * (1 + get("BuffMoney"))))}원에 모두 판매`
	end
	for _, prompt in stores do
		prompt.Enabled = get("BagCount") > 0
	end
	depositPrompt.Enabled = get("BagCount") > 0
	coinText.Text = `🎫 알바 코인  {Config.format(get("Coin"))}`
	coinBox.Visible = get("Coin") > 0 or get("J1") == 1
	local count, value = 0, 0
	for _, id in Config.OreOrder do
		count += get("Ore" .. id)
		value += get("Ore" .. id) * Config.Ores[id].value
	end
	stockTitle.Text = `📦 보관함  {Config.format(count)}개`
	stockValue.Text = count > 0 and `💰 {Config.format(math.floor(value * (1 + get("BuffMoney"))))}원어치` or "광물을 모아 재련에 써요"
	boardTitle.Text = `🎫 알바 강화소   코인 {Config.format(get("Coin"))}`
	for i, info in Config.JobUpgrades do
		local row, level = rows[i], get(info.key)
		local cost = Config.jobCost(info, level)
		row.name.Text = `{info.icon} {info.name}  Lv.{level}`
		row.change.Text = cost and `{describe(info, level)} → {describe(info, level + 1)}` or describe(info, level)
		row.button.Text = cost and `🎫 {Config.format(cost)}` or "최대"
		row.button.BackgroundColor3 = not cost and GOLD or get("Coin") >= cost and GREEN or GREY
	end
end
local queued = false
player.AttributeChanged:Connect(function()
	if not queued then
		queued = true
		task.defer(function()
			queued = false
			refresh()
		end)
	end
end)
plot:GetAttributeChangedSignal("HireOpen"):Connect(refresh)
refresh()

---------------------------------------------------------------- 아르바이트
local function ping(speed)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	sound.Volume = 0.35
	sound.PlaybackSpeed = speed
	sound.Parent = gui
	sound:Play()
	task.delay(1.5, sound.Destroy, sound)
end
local function flash(part, color, time)
	local before = part.Color
	part.Color = color
	task.delay(time or 0.25, function()
		if part.Parent then
			part.Color = before
		end
	end)
end

local job -- { layer, folder, step }
local function hint(message, showBar)
	hudHint.Text = message
	bar.Visible = showBar == true
	hud.Size = UDim2.fromOffset(430, showBar and 112 or 70)
end

-- 각 놀이는 소품을 만들고 매 프레임 함수를 돌려준다. c: 방 가운데, make: 소품, prompt: 버튼, done: 한 번 끝
local Games = {}

-- 짐을 들고 옮긴다. leak이 있으면 그 시간 안에 부어야 한다
local function carryGame(options)
	return function(c, make, prompt, done)
		local held, till
		local source, targets, live = nil, {}, 1
		make("Source", V(6, 3, 6), V(-10, 1.5, -13), options.sourceColor, options.sourceMaterial)
		for i, offset in options.targets do
			local base = make("Target", V(5, 1.4, 5), offset + V(0, 0.7, 0), options.targetColor, M.Metal)
			local glow = make("Glow", V(4, 0.3, 4), offset + V(0, 1.5, 0), options.glow:Lerp(Color3.new(), 0.3), M.Neon)
			local p = prompt(offset + V(0, 3, 0), options.dropText, 0, 7, function()
				if held and live == i then
					held:Destroy()
					held = nil
					flash(base, WHITE)
					ping(1.5)
					live = math.random(#options.targets)
					done()
				end
			end)
			targets[i] = { glow = glow, prompt = p }
		end
		source = prompt(V(-10, 4.5, -13), options.takeText, 0, 8, function()
			if not held then
				held = make("Held", options.itemSize, V(0, 0, 0), options.itemColor, options.itemMaterial)
				held.CanCollide = false
				till = os.clock() + (options.leak or 1e9)
				ping(1)
			end
		end)
		return function()
			local root = rootPart()
			if held and root then
				held.CFrame = root.CFrame * CFrame.new(0, 0.6, -1.9)
				if os.clock() > till then
					held:Destroy()
					held = nil
					ping(0.6)
				end
			end
			source.Enabled = held == nil
			for i, target in targets do
				target.prompt.Enabled = held ~= nil and i == live
				target.glow.Transparency = i == live and 0 or 1
			end
			local left = held and options.leak and `  남은 시간 {math.ceil(till - os.clock())}초` or ""
			hint(held and options.dropHint .. left or options.takeHint)
		end
	end
end
Games.Carry = carryGame({
	sourceColor = rgb(128, 90, 58), sourceMaterial = M.Ground, itemSize = V(2.2, 2, 1.6), itemColor = rgb(168, 128, 84), itemMaterial = M.Fabric,
	targets = { V(10, 0, 12) }, targetColor = rgb(92, 98, 114), glow = rgb(140, 240, 150),
	takeText = "🎒 흙 자루 들기", dropText = "⬇️ 내려놓기", takeHint = "흙더미에서 자루를 들어 주세요", dropHint = "빛나는 받침까지 옮겨 주세요",
})
Games.Cool = carryGame({
	sourceColor = rgb(80, 170, 240), sourceMaterial = M.Glacier, itemSize = V(1.8, 1.8, 1.8), itemColor = rgb(90, 180, 250), itemMaterial = M.Glass, leak = 7,
	targets = { V(12, 0, 13), V(13, 0, -2), V(0, 0, 14) }, targetColor = rgb(70, 44, 40), glow = rgb(255, 100, 30),
	takeText = "🪣 물 뜨기", dropText = "💧 붓기", takeHint = "물통에서 물을 떠 주세요", dropHint = "끓는 용암에 부어 주세요!",
})

-- 움직이는 표시가 초록 구역에 있을 때 누른다
local function timingGame(options)
	return function(_, make, prompt, done)
		make("Table", V(7, 3, 4), V(0, 1.5, 0), rgb(110, 78, 50), M.WoodPlanks)
		local item = make("Item", V(3, 1, 2.4), V(0, 3.5, 0), options.color, options.material)
		local hits, at, zoneAt, width = 0, 0, 0.5, options.width
		local function newZone()
			width = options.width * (1 - hits * options.shrink)
			zoneAt = 0.12 + width / 2 + math.random() * (0.76 - width)
		end
		newZone()
		prompt(V(0, 5, 2.5), options.action, 0, 9, function()
			if math.abs(at - zoneAt) <= width / 2 + 0.015 then
				hits += 1
				ping(1 + hits * 0.2)
				flash(item, WHITE)
				item.Size *= V(options.wear, 1, options.wear)
				if hits >= options.need then
					hits = 0
					item.Size = V(3, 1, 2.4)
					done()
				end
			else
				hits = math.max(0, hits - 1)
				ping(0.6)
				flash(item, RED)
			end
			newZone()
		end)
		local clock = 0
		return function(dt)
			clock += dt * (options.speed + hits * options.faster)
			at = 0.5 - 0.5 * math.cos(clock)
			hint(`{options.hint}  ({hits}/{options.need})`, true)
			zone.Position, zone.Size = UDim2.fromScale(zoneAt - width / 2, 0), UDim2.fromScale(width, 1)
			marker.Position = UDim2.new(at, 0, 0, -4)
		end
	end
end
Games.Timing = timingGame({ color = rgb(222, 184, 128), material = M.Sand, action = "🥣 체 치기!", hint = "초록 구역에서 눌러 주세요", need = 3, width = 0.24, shrink = 0, wear = 1, speed = 2.6, faster = 0 })
Games.Carve = timingGame({ color = rgb(78, 52, 124), material = M.Glass, action = "🔨 다듬기!", hint = "점점 좁아지고 빨라져요", need = 4, width = 0.2, shrink = 0.18, wear = 0.88, speed = 3, faster = 0.7 })

-- 나온 돌과 같은 색 통에 넣는다
function Games.Sort(_, make, prompt, done)
	local kinds = { { "붉은 돌", rgb(206, 84, 66) }, { "푸른 돌", rgb(74, 128, 210) }, { "노란 돌", rgb(228, 182, 62) } }
	make("Belt", V(16, 1.6, 4), V(0, 0.8, -8), rgb(74, 78, 90), M.DiamondPlate)
	local stone = make("Stone", V(2.4, 2.2, 2.4), V(0, 2.8, -8), WHITE, M.Slate)
	local want, count = math.random(3), 0
	stone.Color = kinds[want][2]
	for i, kind in kinds do
		local x = (i - 2) * 11
		local bin = make("Bin", V(6, 3, 6), V(x, 1.5, 8), kind[2]:Lerp(DARK, 0.25), M.Metal)
		prompt(V(x, 4.5, 6), `⬇️ {kind[1]} 통`, 0, 6.5, function()
			if i == want then
				count += 1
				ping(1 + count * 0.2)
				flash(bin, WHITE)
				if count >= 3 then
					count = 0
					done()
				end
			else
				count = math.max(0, count - 1)
				ping(0.6)
				flash(bin, RED)
			end
			want = (want + math.random(2) - 1) % 3 + 1
			stone.Color = kinds[want][2]
		end)
	end
	return function(dt)
		stone.CFrame *= CFrame.Angles(0, dt, 0)
		hint(`{kinds[want][1]}이에요. 같은 색 통에 넣어 주세요  ({count}/3)`)
	end
end

-- 광차 뒤에 붙어 서면 앞으로 굴러간다. 끝에 닿으면 반대로 민다
function Games.Push(c, make, _, done)
	for _, x in { -1.6, 1.6 } do
		make("Rail", V(0.3, 0.3, 36), V(x, 0.2, 0), rgb(120, 124, 136), M.Metal)
	end
	for i = -8, 8 do
		make("Tie", V(5, 0.15, 0.8), V(0, 0.1, i * 2.1), rgb(96, 66, 42), M.Wood)
	end
	local cart = make("Cart", V(4.4, 3, 6), V(0, 2, -13), rgb(134, 92, 56), M.WoodPlanks)
	local ore = make("Ore", V(3.6, 1.2, 5), V(0, 3.9, -13), rgb(226, 238, 255), M.Slate)
	local z, way = -13, 1
	return function(dt)
		local root = rootPart()
		local pushing = false
		if root then
			local p = root.Position - c
			local behind = (z - p.Z) * way
			if math.abs(p.X) < 3.4 and behind > 2.5 and behind < 6.5 then
				pushing = true
				z += way * 6.5 * dt
			end
		end
		cart.CFrame, ore.CFrame = CFrame.new(c + V(0, 2 + (pushing and math.sin(os.clock() * 30) * 0.05 or 0), z)), CFrame.new(c + V(0, 3.9, z))
		if z * way > 13 then
			way = -way
			ping(1.4)
			done()
		end
		hint(pushing and "좋아요, 계속 밀어 주세요!" or "광차 뒤에 서서 레일을 따라 밀어 주세요")
	end
end

-- 꺼진 랜턴을 찾아 켠다
function Games.Lamp(_, make, prompt, done)
	local lamps, left = {}, 0
	local function darken()
		local order = {}
		for i in lamps do
			table.insert(order, math.random(#order + 1), i)
		end
		for n, i in order do
			lamps[i].on = n > 5
		end
		left = 5
	end
	for i = 1, 8 do
		local a = i * math.pi / 4
		local at = V(math.cos(a) * 15, 0, math.sin(a) * 15)
		make("Post", V(0.8, 5, 0.8), at + V(0, 2.5, 0), rgb(86, 58, 38), M.Wood)
		local lamp = { on = true, light = make("Light", V(1.8, 1.8, 1.8), at + V(0, 5.6, 0), WHITE, M.Neon) }
		lamp.prompt = prompt(at + V(0, 4, 0), "🔥 켜기", 0.2, 6.5, function()
			if not lamp.on then
				lamp.on = true
				left -= 1
				ping(1 + (5 - left) * 0.12)
				if left == 0 then
					done()
					darken()
				end
			end
		end)
		lamps[i] = lamp
	end
	darken()
	return function()
		for _, lamp in lamps do
			lamp.prompt.Enabled = not lamp.on
			lamp.light.Color = lamp.on and rgb(214, 168, 100) or rgb(46, 44, 56)
			lamp.light.Material = lamp.on and M.Neon or M.SmoothPlastic
		end
		hint(`꺼진 랜턴을 모두 켜 주세요  (남은 {left}개)`)
	end
end

-- 수정이 울린 순서대로 친다
function Games.Memory(_, make, prompt, done)
	local colors, tones = { rgb(255, 110, 130), rgb(255, 210, 90), rgb(110, 230, 150), rgb(110, 180, 255) }, { 0.8, 1, 1.2, 1.6 }
	local crystals, order, at, playing, length = {}, {}, 1, true, 3
	local function glow(i)
		ping(tones[i])
		crystals[i].Material = M.Neon
		task.delay(0.35, function()
			crystals[i].Material = M.Glass
		end)
	end
	local alive = true
	local function play(fresh)
		playing = true
		if fresh then
			order = {}
			for n = 1, length do
				order[n] = math.random(4)
			end
		end
		at = 1
		task.delay(0.7, function()
			for _, i in order do
				if not alive or not crystals[1].Parent then
					return
				end
				glow(i)
				task.wait(0.55)
			end
			playing = false
		end)
	end
	for i = 1, 4 do
		local x = (i - 2.5) * 9
		crystals[i] = make("Crystal", V(2.6, 5 + i * 0.7, 2.6), V(x, 2.5 + i * 0.35, 4), colors[i], M.Glass)
		crystals[i].CFrame *= CFrame.Angles(0, math.pi / 4, 0)
		prompt(V(x, 4, 1.5), "🔔 치기", 0, 6, function()
			if playing then
				return
			end
			glow(i)
			if order[at] ~= i then
				ping(0.5)
				length = math.max(3, length - 1)
				play(true)
			elseif at == #order then
				length = math.min(6, length + 1)
				done()
				play(true)
			else
				at += 1
			end
		end)
	end
	play(true)
	return function()
		hint(playing and "잘 들어 보세요…" or `들은 순서대로 쳐 주세요  ({at - 1}/{#order})`)
	end, function()
		alive = false
	end
end

-- 발판을 밟아 게이지를 초록 구역에 6초 동안 유지한다
function Games.Balance(c, make, _, done)
	local core = make("Core", V(7, 7, 7), V(0, 7, 0), rgb(255, 170, 70), M.Neon, Enum.PartType.Ball)
	make("Ring", V(1, 9, 9), V(0, 0.5, 0), rgb(82, 88, 106), M.Metal, Enum.PartType.Cylinder).CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	make("Cold", V(8, 0.4, 8), V(-13, 0.2, 6), rgb(60, 124, 184), M.Neon)
	make("Hot", V(8, 0.4, 8), V(13, 0.2, 6), rgb(188, 82, 48), M.Neon)
	local value, drift, good, nextDrift = 0.5, 0.05, 0, 0
	return function(dt)
		local root = rootPart()
		local push = 0
		if root then
			local p = root.Position - c
			if math.abs(p.Z - 6) < 5 then
				push = math.abs(p.X + 13) < 5 and -0.34 or math.abs(p.X - 13) < 5 and 0.34 or 0
			end
		end
		if os.clock() > nextDrift then
			nextDrift = os.clock() + 1.2 + math.random() * 1.5
			drift = (math.random() < 0.5 and -1 or 1) * (0.07 + math.random() * 0.1)
		end
		value = math.clamp(value + (drift + push) * dt, 0, 1)
		local fine = math.abs(value - 0.5) < 0.17
		good = fine and good + dt or math.max(0, good - dt * 1.5)
		core.Color = fine and rgb(92, 176, 96) or value > 0.5 and rgb(196, 70, 40) or rgb(64, 126, 196)
		zone.Position, zone.Size = UDim2.fromScale(0.33, 0), UDim2.fromScale(0.34, 1)
		marker.Position = UDim2.new(value, 0, 0, -4)
		hint(`발판을 밟아 초록 구역을 지켜 주세요  ({string.format("%.1f", math.min(6, good))}/6초)`, true)
		if good >= 6 then
			good = 0
			ping(1.5)
			done()
		end
	end
end

local function stopJob()
	if job then
		if job.stop then
			job.stop()
		end
		job.folder:Destroy()
		job = nil
	end
	hud.Visible = false
end
local function startJob(layer)
	stopJob()
	local info, c = Config.Jobs[layer], Map.jobCenter(layer)
	local folder = Instance.new("Folder")
	folder.Name = "Job"
	folder.Parent = world
	local function make(name, size, offset, color, material, shape)
		return newPart(folder, name, size, CFrame.new(c + offset), color, material, shape)
	end
	local function prompt(offset, label, hold, distance, onPress)
		return (newPrompt(folder, c + offset, label, hold, distance, onPress))
	end
	job = { layer = layer, folder = folder }
	hudTitle.Text = `🎫 {info.name}   한 번에 {math.floor(info.pay * (1 + 0.1 * get("JPay")) + 0.5)}코인`
	hud.Visible = true
	remotes.Rooms:FireServer("JobStart", layer)
	job.step, job.stop = Games[info.kind](c, make, prompt, function()
		remotes.Rooms:FireServer("JobDone", layer)
	end)
end

remotes.Rooms.OnClientEvent:Connect(function(action, coins)
	local root = rootPart()
	if action ~= "Paid" or not root then
		return
	end
	local pop = Instance.new("BillboardGui")
	pop.Adornee = root
	pop.AlwaysOnTop = true
	pop.Size = UDim2.fromOffset(200, 40)
	pop.StudsOffset = V(0, 4, 0)
	local label = text(pop, UDim2.new(), UDim2.fromScale(1, 1), 28, rgb(255, 214, 130))
	label.Text = `🎫 +{coins}`
	label.TextStrokeTransparency = 0.2
	pop.Parent = gui
	TweenService:Create(pop, TweenInfo.new(1.2), { StudsOffset = V(0, 7, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.25, pop.Destroy, pop)
end)

RunService.PreRender:Connect(function(dt)
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	-- 문을 연 아르바이트 방에 들어가면 시작하고, 나가면 멈춘다
	local root = rootPart()
	local here
	if root then
		local kind, layer = Map.find(root.Position)
		if kind == "Room" and get("J" .. layer) == 1 then
			local p = root.Position - Map.jobCenter(layer)
			if math.abs(p.X) < 20 and math.abs(p.Z) < 21 then
				here = layer
			end
		end
	end
	if here ~= (job and job.layer or nil) then
		if here then
			startJob(here)
		else
			stopJob()
		end
	end
	if job then
		job.step(dt)
	end
end)
