-- 화석 연구소, 부화 연출, 울타리 속 동물, 동물 가방과 도감
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("AnimalLooks"))
local frames = require(ReplicatedStorage:WaitForChild("MinerLooks")).frames
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")
while not player:GetAttribute("Plot") do
	task.wait()
end
local plot = plots:WaitForChild(player:GetAttribute("Plot"))
local playerGui = player:WaitForChild("PlayerGui")

local rgb = Color3.fromRGB
local WHITE, DARK, CREAM = Color3.new(1, 1, 1), rgb(28, 26, 38), rgb(255, 232, 190)
local GREEN, GREY, BLUE, RED, GOLD = rgb(66, 168, 84), rgb(92, 88, 104), rgb(64, 124, 206), rgb(200, 74, 74), rgb(214, 158, 46)

local world = Instance.new("Folder")
world.Name = "AnimalVisuals"
world.Parent = workspace

local function get(name)
	return player:GetAttribute(name) or 0
end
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
local function button(parent, position, size, label, color, textSize)
	local b = Instance.new("TextButton")
	b.Position, b.Size = position, size
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBlack
	b.TextSize = textSize
	b.TextColor3 = WHITE
	b.Text = label
	b.Parent = parent
	corner(b, 9)
	return b
end
local function burst(at, color, count)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.one * (0.25 + math.random() * 0.4)
		p.CFrame, p.Color, p.Material = at, color, Enum.Material.Neon
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), math.random(18, 42), math.random(-20, 20))
		p.Parent = world
		task.delay(0.9, p.Destroy, p)
	end
end

---------------------------------------------------------------- 연구대: 모든 광산에 보인다
local stands = {}

local function watchStand(owner, i)
	local stand = owner:WaitForChild("FossilLab"):WaitForChild("Stand" .. i)
	local base = stand:WaitForChild("Base")
	-- 받침은 눕혀 둔 원기둥이라 방향은 광산을 기준으로 잡는다
	local center = CFrame.new(base.Position) * owner:GetAttribute("Origin").Rotation * CFrame.new(0, 2.5, 0)
	local one = { center = center, index = i, mine = owner == plot, state = "Empty" }

	local tag = Instance.new("BillboardGui")
	tag.Name = "StandTag"
	tag.Size = UDim2.fromScale(3.7, 1.15)
	tag.StudsOffsetWorldSpace = Vector3.new(2.9, -2.1, 0) -- 받침 앞(방향은 연구대 기준)
	tag.MaxDistance = 70
	tag.LightInfluence = 0
	tag.Enabled = false
	tag.ResetOnSpawn = false
	local spot = Instance.new("Part")
	spot.Name = "StandSpot"
	spot.Size = Vector3.one
	spot.CFrame = center
	spot.Transparency, spot.Anchored = 1, true
	spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
	spot.Parent = world
	tag.Adornee = spot
	tag.Parent = playerGui
	local back = frame(tag, UDim2.new(), UDim2.fromScale(1, 1), DARK, 0.3)
	one.title = text(back, UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.9, 0.4), 14, CREAM)
	one.time = text(back, UDim2.fromScale(0.05, 0.46), UDim2.fromScale(0.9, 0.48), 14, WHITE)
	one.title.TextScaled, one.time.TextScaled = true, true
	one.tag = tag

	if one.mine then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuyPrompt" -- 광부 구매와 같은 버튼 모양을 쓴다
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ActionText = "🥚 부화!"
		prompt.HoldDuration = 0.35
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = spot
		prompt.Triggered:Connect(function()
			remotes.Animal:FireServer("Hatch", i)
		end)
		one.prompt = prompt
	end

	function one.update()
		local layer = stand:GetAttribute("Layer") or 0
		local left = (stand:GetAttribute("Finish") or 0) - workspace:GetServerTimeNow()
		local state = layer == 0 and "Empty" or left > 0 and "Research" or "Ready"
		if state ~= one.state then
			one.state = state
			if one.model then
				one.model:Destroy()
				one.model = nil
			end
			if state == "Research" then
				one.model = Looks.fossil()
			elseif state == "Ready" then
				one.model = Looks.egg(Config.Layers[layer].color)
			end
			if one.model then
				one.model.Parent = world
			end
			tag.Enabled = state ~= "Empty"
			if one.prompt then
				one.prompt.Enabled = state == "Ready"
			end
		end
		if state == "Research" then
			one.title.Text = `🔬 {Config.Layers[layer].name} 화석`
			one.time.Text = Config.clock(left)
		elseif state == "Ready" then
			one.title.Text = "🥚 ???"
			one.time.Text = "부화 준비 완료!"
		end
	end
	stand:GetAttributeChangedSignal("Layer"):Connect(one.update)
	one.update()
	table.insert(stands, one)
end

---------------------------------------------------------------- 울타리 속 동물
local animals = {} -- [object] = 표시 정보
local function pose(animal, now)
	local walk = animal.walking and math.sin(now * 8 + animal.phase) * 0.5 or 0
	local breath = math.sin(now * 1.7 + animal.phase)
	return function(limb)
		if limb == "Head" then
			return CFrame.Angles(breath * 0.06, math.sin(now * 0.7 + animal.phase) * 0.12, 0)
		elseif limb == "Tail" then
			return CFrame.Angles(0, math.sin(now * 2.2 + animal.phase) * 0.2, 0)
		elseif limb == "WingL" or limb == "WingR" then
			local flap = 0.25 + math.sin(now * (animal.walking and 9 or 2.5)) * 0.3
			return CFrame.Angles(0, 0, limb == "WingL" and -flap or flap)
		elseif limb == "LFront" or limb == "RBack" then
			return CFrame.Angles(walk, 0, 0)
		elseif limb == "RFront" or limb == "LBack" then
			return CFrame.Angles(-walk, 0, 0)
		end
		return nil
	end
end

local function addAnimal(object, owner)
	local id = object:GetAttribute("Kind")
	local info = Config.Animals[id]
	local model, parts, list = Looks.make(id, Looks.fit(id, 7))
	local _, size = model:GetBoundingBox()
	local ground = owner:GetAttribute("Origin") * CFrame.new(-22, 0.2, -80)
	-- 울타리를 여섯 칸으로 나눠, 비어 있는 칸 안에서만 돌아다닌다
	local used = {}
	for _, other in animals do
		if other.owner == owner then
			used[other.cell] = true
		end
	end
	local cell = 1
	for _, i in { 2, 5, 1, 6, 3, 4 } do
		if not used[i] then
			cell = i
			break
		end
	end
	local home = Vector3.new(((cell - 1) % 3 - 1) * 7, 0, cell > 3 and 4 or -4)
	local function pick()
		return home + Vector3.new((math.random() * 2 - 1) * 1.6, 0, (math.random() * 2 - 1) * 1.8)
	end
	local animal = {
		model = model, parts = parts, list = list, frames = {}, ground = ground, pick = pick, owner = owner, cell = cell,
		at = pick(), goal = pick(), face = Vector3.zAxis, phase = math.random() * 6, rest = 0, speed = 2 + info.grade * 0.3,
	}
	local tag = Instance.new("BillboardGui")
	tag.Adornee = parts[1]
	tag.Size = UDim2.fromScale(6, 1.5)
	tag.StudsOffsetWorldSpace = Vector3.new(0, size.Y * 0.7 + 1.2, 0)
	tag.MaxDistance = 60
	tag.LightInfluence = 0
	for i, line in { { info.name, Config.Grades[info.grade].color }, { Config.buffText(info.buff, info.value), WHITE } } do
		local label = text(tag, UDim2.fromScale(0, (i - 1) * 0.52), UDim2.fromScale(1, 0.48), 14, line[2])
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextStrokeTransparency = 0.2
		label.Text = line[1]
	end
	tag.Parent = model
	model.Parent = world
	animals[object] = animal
end

local function removeAnimal(object)
	if animals[object] then
		animals[object].model:Destroy()
		animals[object] = nil
	end
end

local function watchPlot(owner)
	for i = 1, Config.LabStands do
		task.spawn(watchStand, owner, i)
	end
	local function watch(list)
		if list.Name ~= "Animals" then
			return
		end
		list.ChildAdded:Connect(function(object)
			addAnimal(object, owner)
		end)
		list.ChildRemoved:Connect(removeAnimal)
		for _, object in list:GetChildren() do
			addAnimal(object, owner)
		end
	end
	owner.ChildAdded:Connect(watch)
	owner.ChildRemoved:Connect(function(list)
		if list.Name == "Animals" then
			for _, object in list:GetChildren() do
				removeAnimal(object)
			end
		end
	end)
	local list = owner:FindFirstChild("Animals")
	if list then
		watch(list)
	end
end
for _, owner in plots:GetChildren() do
	watchPlot(owner)
end

---------------------------------------------------------------- 게시판
local function boardGui(model, title)
	local face = model:WaitForChild("Face")
	local other = face:WaitForChild("Title")
	other.Enabled = false
	other:GetPropertyChangedSignal("Enabled"):Connect(function()
		if other.Enabled then
			other.Enabled = false
		end
	end)
	local surface = Instance.new("SurfaceGui")
	surface.Name = model.Parent.Name
	surface.Adornee = face
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.LightInfluence = 0.2
	surface.MaxDistance = 90
	surface.ResetOnSpawn = false
	surface.Active = true
	surface.Parent = playerGui
	text(surface, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 44), 38, CREAM).Text = title
	return surface, face
end

local labGui, labFace = boardGui(plot:WaitForChild("FossilLab"):WaitForChild("Board"), "🦴 화석 연구소")
local labRows = {}
for layer = Config.FossilLayer, #Config.Layers do
	local row = frame(labGui, UDim2.fromOffset(14, 56 + (layer - Config.FossilLayer) * 55), UDim2.new(1, -28, 0, 51), rgb(40, 28, 20), 0.25)
	local name = text(row, UDim2.fromOffset(18, 0), UDim2.new(0, 170, 1, 0), 27, Config.Layers[layer].color:Lerp(WHITE, 0.45), Enum.TextXAlignment.Left)
	name.Text = Config.Layers[layer].name
	local under = text(row, UDim2.fromOffset(170, 0), UDim2.new(0, 130, 1, 0), 21, rgb(210, 198, 180), Enum.TextXAlignment.Left)
	under.Text = `연구 {Config.ResearchTime[layer] // 60}분`
	local count = text(row, UDim2.new(1, -320, 0, 0), UDim2.fromOffset(110, 51), 29, WHITE)
	local start = button(row, UDim2.new(1, -196, 0, 5), UDim2.fromOffset(188, 41), "연구 시작", GREEN, 23)
	start.Activated:Connect(function()
		remotes.Animal:FireServer("Research", layer)
	end)
	labRows[layer] = { count = count, start = start }
end

local penGui = boardGui(plot:WaitForChild("AnimalPen"):WaitForChild("Board"), "🦖 동물 울타리")
local penLines = {}
for i, info in Config.Buffs do
	local left, line = (i - 1) % 2, (i - 1) // 2
	local cell = frame(penGui, UDim2.new(left * 0.5, left == 0 and 14 or 5, 0, 58 + line * 88), UDim2.new(0.5, -19, 0, 82), rgb(40, 28, 20), 0.25)
	text(cell, UDim2.fromOffset(16, 0), UDim2.new(1, -20, 1, 0), 25, rgb(222, 210, 192), Enum.TextXAlignment.Left).Text = info.icon .. " " .. info.name
	penLines[i] = text(cell, UDim2.fromOffset(0, 0), UDim2.new(1, -16, 1, 0), 32, rgb(150, 236, 164), Enum.TextXAlignment.Right)
end
local penOpen = button(penGui, UDim2.new(0.5, 5, 0, 58 + 2 * 88), UDim2.new(0.5, -19, 0, 82), "🐾 동물 고르기", BLUE, 28)

---------------------------------------------------------------- 가방과 도감
local gui = Instance.new("ScreenGui")
gui.Name = "AnimalGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = playerGui
local scale = Instance.new("UIScale")
scale.Parent = gui

-- 그림, 이름, 버프가 있는 카드. hidden이면 검은 그림자와 ???
local function makeCard(parent, order, id, hidden)
	local info = Config.Animals[id]
	local color = Config.Grades[info.grade].color
	local card = frame(parent, UDim2.new(), UDim2.fromOffset(136, 168), color:Lerp(rgb(20, 20, 30), hidden and 0.9 or 0.76))
	card.LayoutOrder = order
	local stroke = Instance.new("UIStroke")
	stroke.Color = hidden and color:Lerp(DARK, 0.6) or color
	stroke.Thickness = info.grade >= 4 and 3 or 2
	stroke.Parent = card
	local view = Looks.portrait(id, hidden)
	view.Position, view.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 86)
	view.Parent = card
	local name = text(card, UDim2.fromOffset(2, 90), UDim2.new(1, -4, 0, 20), 14, hidden and rgb(150, 146, 162) or color)
	name.Text = hidden and "???" or info.name
	text(card, UDim2.fromOffset(2, 110), UDim2.new(1, -4, 0, 16), 11, hidden and rgb(120, 116, 132) or WHITE).Text = hidden and "아직 부화하지 않았어요" or Config.buffText(info.buff, info.value)
	return card
end

local menu = frame(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(760, 520), DARK, 0.04)
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Active = true
menu.Visible = false
local tabs = {
	Bag = button(menu, UDim2.fromOffset(14, 12), UDim2.fromOffset(130, 38), "🐾 동물", BLUE, 18),
	Book = button(menu, UDim2.fromOffset(152, 12), UDim2.fromOffset(130, 38), "📖 도감", GREY, 18),
}
local summary = text(menu, UDim2.fromOffset(296, 12), UDim2.fromOffset(170, 38), 15, rgb(206, 202, 220), Enum.TextXAlignment.Left)
local slotButton = button(menu, UDim2.new(1, -272, 0, 12), UDim2.fromOffset(210, 38), "", GREEN, 15)
local close = button(menu, UDim2.new(1, -52, 0, 12), UDim2.fromOffset(38, 38), "X", GREY, 17)
local pages = {}
for _, name in { "Bag", "Book" } do
	local page = Instance.new("ScrollingFrame")
	page.Position, page.Size = UDim2.fromOffset(14, 60), UDim2.new(1, -20, 1, -70)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 8
	page.CanvasSize = UDim2.new()
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Parent = menu
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(136, 168)
	layout.CellPadding = UDim2.fromOffset(9, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingLeft, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 8)
	pad.Parent = page
	pages[name] = page
end
local empty = text(menu, UDim2.fromScale(0, 0.4), UDim2.new(1, 0, 0, 60), 20, rgb(190, 186, 202))
empty.Text = "아직 동물이 없어요. 돌층부터 묻혀 있는 화석을 찾아보세요!"

slotButton.Activated:Connect(function()
	remotes.Animal:FireServer("Slots")
end)

local bagCards, bookCards = {}, {}
local current = "Bag"
local function refresh()
	local open = plot:GetAttribute("LabOpen") == true
	labGui.Enabled, penGui.Enabled = open, open
	local free = false
	for i = 1, Config.LabStands do
		free = free or get("R" .. i) == 0
	end
	for layer, row in labRows do
		local count = get("F" .. layer)
		row.count.Text = `{count}개`
		row.count.TextColor3 = count > 0 and WHITE or rgb(140, 128, 116)
		row.start.Text = count > 0 and not free and "자리 없음" or "연구 시작"
		row.start.BackgroundColor3 = count > 0 and free and GREEN or GREY
	end
	for i, info in Config.Buffs do
		local value = get(info.key)
		penLines[i].Text = "+" .. (info.percent and math.floor(value * 100 + 0.5) .. "%" or value .. (info.unit or ""))
	end
	if not menu.Visible then
		return
	end

	for name, page in pages do
		page.Visible = name == current
		tabs[name].BackgroundColor3 = name == current and BLUE or GREY
	end
	local level = math.max(1, get("AnimalSlots"))
	local slots, inside, kinds = Config.penSlots(level), 0, 0
	for id in Config.Animals do
		inside += get("P" .. id)
		kinds += get("A" .. id) > 0 and 1 or 0
	end
	slotButton.Visible = current == "Bag"
	local cost = Config.PenCosts[level]
	slotButton.Text = cost and `울타리 +1칸  💰 {Config.format(cost)}` or "울타리 최대"
	slotButton.BackgroundColor3 = not cost and GOLD or get("Cash") >= cost and GREEN or GREY
	empty.Visible = current == "Bag" and kinds == 0
	if current == "Bag" then
		summary.Text = `울타리 {inside}/{slots}마리`
		for id in Config.Animals do
			local have, busy = get("A" .. id), get("P" .. id)
			local card = bagCards[id]
			if have > 0 and not card then
				card = { frame = makeCard(pages.Bag, 100 - id, id, false) }
				card.minus = button(card.frame, UDim2.new(0, 7, 1, -38), UDim2.fromOffset(34, 31), "-", RED, 22)
				card.count = text(card.frame, UDim2.new(0, 41, 1, -38), UDim2.new(1, -82, 0, 31), 16)
				card.plus = button(card.frame, UDim2.new(1, -41, 1, -38), UDim2.fromOffset(34, 31), "+", GREEN, 22)
				card.minus.Activated:Connect(function()
					remotes.Animal:FireServer("Remove", id)
				end)
				card.plus.Activated:Connect(function()
					remotes.Animal:FireServer("Place", id)
				end)
				bagCards[id] = card
			end
			if card then
				card.frame.Visible = have > 0
				card.count.Text = `{busy}/{have}`
				card.minus.BackgroundColor3 = busy > 0 and RED or GREY
				card.plus.BackgroundColor3 = busy < have and inside < slots and GREEN or GREY
			end
		end
	else
		summary.Text = `모은 동물 {kinds}/{#Config.Animals}`
		for id, info in Config.Animals do
			local known = get("A" .. id) > 0
			local card = bookCards[id]
			if not card or card.known ~= known then
				if card then
					card.frame:Destroy()
				end
				card = { known = known, frame = makeCard(pages.Book, id, id, not known) }
				local grade = Config.Grades[info.grade]
				text(card.frame, UDim2.new(0, 0, 1, -34), UDim2.new(1, 0, 0, 24), 15, known and grade.color or grade.color:Lerp(DARK, 0.35)).Text = grade.name
				bookCards[id] = card
			end
		end
	end
end

local function openMenu()
	menu.Visible = not menu.Visible
	if menu.Visible then
		playerGui:SetAttribute("OpenMenu", "Animal")
		refresh()
	end
end
playerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if playerGui:GetAttribute("OpenMenu") ~= "Animal" then
		menu.Visible = false
	end
end)
for name, tab in tabs do
	tab.Activated:Connect(function()
		current = name
		refresh()
	end)
end
close.Activated:Connect(function()
	menu.Visible = false
end)
penOpen.Activated:Connect(openMenu)
local menuButton = button(gui, UDim2.fromOffset(16, 322), UDim2.fromOffset(230, 40), "🦖 동물 · 도감", rgb(70, 140, 100), 17)
menuButton.Activated:Connect(openMenu)
local function unlock()
	menuButton.Visible = plot:GetAttribute("LabOpen") == true
	refresh()
end
plot:GetAttributeChangedSignal("LabOpen"):Connect(unlock)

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
unlock()

---------------------------------------------------------------- 부화 연출
local function showResult(id, isNew)
	local info = Config.Animals[id]
	local grade = Config.Grades[info.grade]
	local card = frame(gui, UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(300, 214), grade.color:Lerp(rgb(20, 20, 30), 0.8), 0.05)
	card.AnchorPoint = Vector2.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = grade.color, 4
	stroke.Parent = card
	local view = Looks.portrait(id, false)
	view.Position, view.Size = UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 118)
	view.Parent = card
	text(card, UDim2.fromOffset(12, 8), UDim2.fromOffset(80, 22), 17, grade.color, Enum.TextXAlignment.Left).Text = grade.name
	if isNew then
		text(card, UDim2.new(1, -92, 0, 8), UDim2.fromOffset(80, 22), 17, rgb(255, 226, 96), Enum.TextXAlignment.Right).Text = "NEW!"
	end
	local name = text(card, UDim2.fromOffset(6, 126), UDim2.new(1, -12, 0, 38), 28, grade.color)
	name.Font = Enum.Font.GothamBlack
	name.Text = info.name
	text(card, UDim2.fromOffset(6, 166), UDim2.new(1, -12, 0, 32), 20, WHITE).Text = Config.buffText(info.buff, info.value)
	local size = Instance.new("UIScale")
	size.Scale = 0.3
	size.Parent = card
	TweenService:Create(size, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(4, card.Destroy, card)
end

remotes.Animal.OnClientEvent:Connect(function(i, id, layer, isNew)
	local center
	for _, one in stands do
		if one.mine and one.index == i then
			center = one.center
		end
	end
	if not center then
		return
	end
	local egg = Looks.egg(Config.Layers[layer].color)
	egg.Parent = world
	-- 알이 점점 세게 흔들리다가 깨진다
	local start = os.clock()
	while os.clock() - start < 1.5 do
		local a = (os.clock() - start) / 1.5
		egg:PivotTo(center * CFrame.new(0, 0.1 + math.abs(math.sin(a * 18)) * a * 0.3, 0) * CFrame.Angles(0, 0, math.sin(a * a * 60) * 0.35 * a))
		RunService.PreRender:Wait()
	end
	egg:Destroy()
	local info = Config.Animals[id]
	local color = Config.Grades[info.grade].color
	burst(center, color, 14 + info.grade * 6)
	showResult(id, isNew)
	if info.grade >= 4 then
		local beam = Instance.new("Part")
		beam.Shape = Enum.PartType.Cylinder
		beam.Size, beam.CFrame = Vector3.new(70, 6, 6), center * CFrame.new(0, 34, 0) * CFrame.Angles(0, 0, math.rad(90))
		beam.Color, beam.Material, beam.Transparency = color, Enum.Material.Neon, 0.35
		beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CastShadow = true, false, false, false
		beam.Parent = world
		TweenService:Create(beam, TweenInfo.new(2.4), { Transparency = 1, Size = Vector3.new(70, 0.5, 0.5) }):Play()
		task.delay(2.5, beam.Destroy, beam)
	end
	-- 동물이 유리관 위에서 한 바퀴 돌며 모습을 보여 준다
	local model, parts, list = Looks.make(id)
	model.Parent = world
	local shown = { phase = 0, walking = true }
	start = os.clock()
	while os.clock() - start < 3 do
		local t = os.clock() - start
		local rise = math.min(1, t / 0.4)
		local list2 = frames(list, center * CFrame.new(0, -0.5 + rise * 4, 0) * CFrame.Angles(0, math.pi / 2 + t * 2.2, 0), pose(shown, os.clock()))
		workspace:BulkMoveTo(parts, list2, Enum.BulkMoveMode.FireCFrameChanged)
		RunService.PreRender:Wait()
	end
	burst(center * CFrame.new(0, 4, 0), color, 8)
	model:Destroy()
end)

---------------------------------------------------------------- 매 프레임
local nextTick = 0
RunService.PreRender:Connect(function(dt)
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	if now > nextTick then
		nextTick = now + 0.25
		for _, one in stands do
			one.update()
		end
	end
	for _, one in stands do
		if one.model and (one.center.Position - eye).Magnitude < 130 then
			local wiggle = one.state == "Ready" and math.max(0, math.sin(now * 2.2)) * math.sin(now * 26) * 0.09 or 0
			one.model:PivotTo(one.center * CFrame.new(0, one.state == "Ready" and 0.1 or math.sin(now * 1.5) * 0.15, 0) * CFrame.Angles(0, one.state == "Research" and now * 0.7 or 0, wiggle))
		end
	end
	for _, animal in animals do
		if (animal.ground.Position - eye).Magnitude < 130 or not animal.drawn then
			animal.drawn = true
			local step = animal.goal - animal.at
			animal.walking = now > animal.rest and step.Magnitude > 0.3
			if animal.walking then
				animal.at += step.Unit * math.min(step.Magnitude, animal.speed * dt)
				animal.face = animal.face:Lerp(step.Unit, math.min(1, dt * 4))
			elseif now > animal.rest then
				animal.rest = now + 1.5 + math.random() * 4
				animal.goal = animal.pick()
			end
			local face = animal.face.Magnitude > 0.05 and animal.face or Vector3.zAxis
			local base = animal.ground * CFrame.lookAt(animal.at, animal.at + face)
			frames(animal.list, base, pose(animal, now), animal.frames)
			workspace:BulkMoveTo(animal.parts, animal.frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end)
