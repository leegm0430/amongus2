-- 재련 화면: 재련, 곡괭이 나눠 주기, 보관함, 도감. 화면을 꽉 채운다
local Players = game:GetService("Players")
local PromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("PickaxeLooks"))
local MinerLooks = require(ReplicatedStorage:WaitForChild("MinerLooks"))
local makeOre = require(ReplicatedStorage:WaitForChild("OreModels"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Forge")
while not player:GetAttribute("Plot") do
	task.wait()
end
local playerGui = player:WaitForChild("PlayerGui")

local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, BLACK, BACK, PANEL, CARD = Color3.new(1, 1, 1), Color3.new(), rgb(24, 20, 24), rgb(40, 33, 38), rgb(56, 47, 54)
local GREEN, GREY, BLUE, GOLD, RED, ORANGE = rgb(66, 168, 84), rgb(92, 84, 94), rgb(64, 124, 206), rgb(214, 158, 46), rgb(200, 74, 74), rgb(222, 110, 40)
local CREAM, SOFT = rgb(255, 220, 160), rgb(200, 190, 198)
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local function get(name)
	return player:GetAttribute(name) or 0
end
local function percent(value)
	return (string.format("%.1f", value):gsub("%.0$", "")) .. "%"
end

---------------------------------------------------------------- 그리기 도구
local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function outline(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness = color, thickness
	s.Parent = parent
	return s
end
local function frame(parent, x, y, w, h, color, transparency)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BackgroundTransparency = color or PANEL, transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	corner(f, 12)
	return f
end
local function text(parent, x, y, w, h, size, color, align, words)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color or WHITE
	l.TextXAlignment = align or CENTER
	l.Text = words or ""
	l.Parent = parent
	return l
end
local function button(parent, x, y, w, h, label, color, size, onClick)
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBlack
	b.TextSize = size
	b.TextColor3 = WHITE
	b.Text = label
	b.Parent = parent
	corner(b, 10)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end
local function sound(id, speed, volume)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. id
	s.PlaybackSpeed, s.Volume = speed, volume or 0.5
	s.Parent = playerGui
	s:Play()
	task.delay(3, s.Destroy, s)
end
-- 광물 그림
local function orePicture(id)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient, view.LightColor, view.LightDirection = rgb(170, 170, 180), WHITE, V(-1, -1.4, -0.8)
	local model = makeOre(id, CFrame.Angles(0.2, 0.6, 0))
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(V(4.4, 3.4, 6), V(0, 0.2, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

---------------------------------------------------------------- 틀
local gui = Instance.new("ScreenGui")
gui.Name = "ForgeGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ScreenInsets = Enum.ScreenInsets.None
gui.Enabled = false
gui.Parent = playerGui
local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = WHITE
root.BorderSizePixel = 0
root.Active = true
root.Parent = gui
local shade = Instance.new("UIGradient")
shade.Rotation = 90
shade.Color = ColorSequence.new(BACK, rgb(58, 32, 24))
shade.Parent = root
local WIDTH, HEIGHT = 1100, 600
local canvas = Instance.new("Frame")
canvas.AnchorPoint = Vector2.new(0.5, 0.5)
canvas.Position = UDim2.new(0.5, 0, 0.5, 20)
canvas.Size = UDim2.fromOffset(WIDTH, HEIGHT)
canvas.BackgroundTransparency = 1
canvas.Parent = root
local scale = Instance.new("UIScale")
scale.Parent = canvas

local page, pages, tabs = "Smelt", {}, {}
local refresh, setOpen
for i, info in { { "Smelt", "⚒️ 재련" }, { "Gear", "⛏️ 곡괭이" }, { "Store", "📦 보관함" }, { "Book", "📖 도감" } } do
	tabs[info[1]] = button(canvas, (i - 1) * 142, 0, 134, 44, info[2], GREY, 19, function()
		page = info[1]
		refresh()
	end)
	local p = Instance.new("Frame")
	p.Position, p.Size = UDim2.fromOffset(0, 58), UDim2.fromOffset(WIDTH, HEIGHT - 58)
	p.BackgroundTransparency = 1
	p.Parent = canvas
	pages[info[1]] = p
end
local cashText = text(canvas, 700, 0, 330, 44, 24, rgb(150, 240, 150), RIGHT)
button(canvas, WIDTH - 48, 0, 48, 44, "X", GREY, 20, function()
	setOpen(false)
end)
-- 이 화면이 게임 알림을 가리므로 여기에도 띄운다
local toast = text(canvas, 200, HEIGHT - 6, 700, 30, 20, WHITE)
toast.TextStrokeTransparency, toast.TextTransparency = 1, 1
toast.ZIndex = 5
local TOAST = { Good = rgb(150, 235, 255), Bad = rgb(255, 150, 140), Money = rgb(150, 240, 150), Lucky = rgb(255, 220, 90) }
remotes.Notice.OnClientEvent:Connect(function(message, kind)
	if gui.Enabled then
		toast.Text, toast.TextColor3 = message, TOAST[kind] or WHITE
		toast.TextTransparency, toast.TextStrokeTransparency = 0, 0.3
		TweenService:Create(toast, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end)

---------------------------------------------------------------- 재련
local smelt = pages.Smelt
local chosen = {} -- 넣은 광물 이름, 최대 다섯
local function left(id)
	local count = get("Ore" .. id)
	for _, other in chosen do
		count -= other == id and 1 or 0
	end
	return count
end
local function addOre(id)
	if #chosen < Config.ForgeSlots and left(id) > 0 then
		table.insert(chosen, id)
		sound("electronicpingshort.wav", 1.2 + #chosen * 0.12, 0.25)
		refresh()
	end
end
-- 가진 것 중 가장 높은 등급부터 다섯 칸을 채운다
local function autoFill()
	table.clear(chosen)
	for rank = #Config.OreOrder, 1, -1 do
		local id = Config.OreOrder[rank]
		while #chosen < Config.ForgeSlots and left(id) > 0 do
			table.insert(chosen, id)
		end
	end
	refresh()
end

local shelf = frame(smelt, 0, 0, 372, 540)
text(shelf, 18, 10, 200, 30, 20, CREAM, LEFT, "📦 내 보관함")
text(shelf, 150, 10, 206, 30, 13, SOFT, RIGHT, "눌러서 재료로 넣기")
local oreCells = {}
for rank, id in Config.OreOrder do
	local x, y = (rank - 1) % 3, (rank - 1) // 3
	local cell = button(shelf, 14 + x * 116, 48 + y * 140, 110, 132, "", CARD, 14, function()
		addOre(id)
	end)
	local color = Config.Ores[id].color
	local stroke = outline(cell, color:Lerp(BLACK, 0.15), 2)
	local view = orePicture(id)
	view.Position, view.Size = UDim2.fromOffset(12, 2), UDim2.fromOffset(86, 78)
	view.Parent = cell
	text(cell, 0, 80, 110, 20, 14, color:Lerp(WHITE, 0.45), CENTER, Config.Ores[id].name)
	oreCells[id] = { cell = cell, stroke = stroke, view = view, count = text(cell, 0, 101, 110, 24, 18) }
end
local depositButton = button(shelf, 14, 480, 344, 46, "", BLUE, 17, function()
	remote:FireServer("Deposit")
end)

local middle = frame(smelt, 384, 0, 412, 540)
text(middle, 0, 12, 412, 32, 22, CREAM, CENTER, "광물 5개를 넣어 재련해요")
local slotCells = {}
local ring = frame(middle, 146, 181, 120, 120, rgb(74, 40, 26))
ring:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
outline(ring, ORANGE, 4)
text(ring, 0, 18, 120, 80, 58, WHITE, CENTER, "🔥")
for i = 1, Config.ForgeSlots do
	local angle = math.rad(-90 + (i - 1) * 72)
	local cell = button(middle, 206 + math.cos(angle) * 148 - 44, 241 + math.sin(angle) * 138 - 44, 88, 88, "", CARD, 34, function()
		if chosen[i] then
			table.remove(chosen, i)
			refresh()
		end
	end)
	slotCells[i] = { cell = cell, stroke = outline(cell, GREY, 2) }
end
button(middle, 20, 418, 244, 42, "✨ 높은 등급 자동 넣기", rgb(150, 92, 196), 17, autoFill)
button(middle, 274, 418, 118, 42, "비우기", GREY, 17, function()
	table.clear(chosen)
	refresh()
end)
local smeltButton
local waiting = false
local used = {} -- 마지막으로 재련에 넣은 광물. 연출에 쓴다
local function doSmelt()
	if #chosen == Config.ForgeSlots and not waiting then
		waiting = true
		used = table.clone(chosen)
		remote:FireServer("Smelt", used)
		refresh()
		task.delay(1.5, function()
			waiting = false
			refresh()
		end)
	end
end
smeltButton = button(middle, 20, 470, 372, 58, "", GREEN, 24, doSmelt)

local odds = frame(smelt, 808, 0, 292, 540)
text(odds, 18, 10, 256, 30, 20, CREAM, LEFT, "나올 확률")
local oddRows = {}
for grade, info in Config.PickGrades do
	local row = frame(odds, 14, 0, 264, 38, CARD)
	local bar = frame(row, 0, 0, 0, 38, info.color:Lerp(BLACK, 0.45))
	text(row, 12, 0, 100, 38, 17, info.color, LEFT, info.name)
	oddRows[grade] = { row = row, bar = bar, chance = text(row, 120, 0, 132, 38, 17, WHITE, RIGHT) }
end
local oddHint = text(odds, 18, 60, 256, 200, 16, SOFT, CENTER, "광물을 다섯 개 넣으면\n확률이 보여요")
oddHint.TextWrapped = true
local mixBox = frame(odds, 14, 226, 264, 300, rgb(48, 40, 46))
text(mixBox, 14, 10, 236, 24, 17, CREAM, LEFT, "🧪 조합 보너스")
local mixText = text(mixBox, 14, 36, 236, 42, 14, SOFT, LEFT)
mixText.TextWrapped = true
local KIND_NAMES = { "기본", "빠른 날", "망치", "넓은 날", "두 겹 날", "왕관" }
local kindRows = {}
for kind, info in Config.PickKinds do
	local y = 84 + (kind - 1) * 35
	text(mixBox, 14, y, 80, 30, 14, WHITE, LEFT, KIND_NAMES[kind])
	local plus = {}
	if info.power > 0 then
		table.insert(plus, `힘+{info.power}`)
	end
	if info.speed > 0 then
		table.insert(plus, `속도+{math.floor(info.speed * 100 + 0.5)}%`)
	end
	text(mixBox, 82, y, 112, 30, 12, SOFT, LEFT, table.concat(plus, " "))
	kindRows[kind] = text(mixBox, 180, y, 70, 30, 14, WHITE, RIGHT)
end

local slotShown = {}
local function drawSmelt()
	-- 광물이 줄었으면 넣어 둔 재료에서도 뺀다
	for i = #chosen, 1, -1 do
		if left(chosen[i]) < 0 then
			table.remove(chosen, i)
		end
	end
	for id, cell in oreCells do
		local count = left(id)
		cell.count.Text = Config.format(count)
		cell.count.TextColor3 = count > 0 and WHITE or rgb(130, 122, 130)
		cell.view.ImageTransparency = count > 0 and 0 or 0.65
		cell.cell.BackgroundColor3 = count > 0 and CARD or PANEL
	end
	local bag = get("BagCount")
	depositButton.Text = bag > 0 and `🎒 가방 광물 {bag}개 넣기` or "🎒 가방이 비어 있어요"
	depositButton.BackgroundColor3 = bag > 0 and BLUE or GREY
	for i, slot in slotCells do
		local id = chosen[i]
		if slotShown[i] ~= id then
			slotShown[i] = id
			local old = slot.cell:FindFirstChildOfClass("ViewportFrame")
			if old then
				old:Destroy()
			end
			if id then
				local view = orePicture(id)
				view.Size = UDim2.fromScale(1, 1)
				view.Parent = slot.cell
			end
		end
		slot.cell.Text = id and "" or "+"
		slot.stroke.Color = id and Config.Ores[id].color or GREY
		slot.stroke.Thickness = id and 3 or 2
	end
	local full = #chosen == Config.ForgeSlots
	if full then
		local cost = Config.forgeCost(chosen, get)
		smeltButton.Text = waiting and "재련 중..." or `⚒️ 재련하기   💰 {Config.format(cost)}`
		smeltButton.BackgroundColor3 = not waiting and get("Cash") >= cost and GREEN or GREY
	else
		smeltButton.Text = `광물을 {Config.ForgeSlots - #chosen}개 더 넣어 주세요`
		smeltButton.BackgroundColor3 = GREY
	end
	oddHint.Visible = not full
	local chances, line = full and Config.forgeChances(chosen) or {}, 0
	for grade = #oddRows, 1, -1 do
		local row, chance = oddRows[grade], chances[grade] or 0
		row.row.Visible = chance > 0
		if chance > 0 then
			row.row.Position = UDim2.fromOffset(14, 46 + line * 43)
			row.bar.Size = UDim2.fromOffset(math.max(8, 264 * chance / 100), 38)
			row.chance.Text = percent(chance)
			line += 1
		end
	end
	local kinds, count = Config.forgeKinds(#chosen > 0 and chosen or { "Coal" })
	mixText.Text = count > 1 and `서로 다른 광물 {count}가지! 아래쪽의 좋은 모양이 더 잘 나와요` or "서로 다른 광물을 섞으면 아래쪽의 좋은 모양이 더 잘 나와요"
	mixText.TextColor3 = count > 1 and rgb(160, 236, 170) or SOFT
	for kind, label in kindRows do
		label.Text = percent(kinds[kind])
	end
end

---------------------------------------------------------------- 곡괭이 나눠 주기
local gear = pages.Gear
local who = 0 -- 0이면 나, 1~8이면 그 자리의 광부
local people = frame(gear, 0, 0, 330, 540)
text(people, 18, 10, 200, 30, 20, CREAM, LEFT, "누구에게 줄까요?")
local peopleList = Instance.new("ScrollingFrame")
peopleList.Position, peopleList.Size = UDim2.fromOffset(10, 46), UDim2.fromOffset(314, 430)
peopleList.BackgroundTransparency, peopleList.BorderSizePixel = 1, 0
peopleList.ScrollBarThickness = 6
peopleList.CanvasSize = UDim2.fromOffset(0, 9 * 66)
peopleList.Parent = people
button(people, 12, 484, 306, 44, "✨ 좋은 곡괭이 자동 배치", rgb(150, 92, 196), 17, function()
	remote:FireServer("Auto")
end)
local personRows = {}
for slot = 0, Config.MaxSlots do
	local row = button(peopleList, 2, slot * 66 + 2, 298, 60, "", CARD, 14, function()
		who = slot
		refresh()
	end)
	personRows[slot] = {
		row = row, stroke = outline(row, GREY, 2),
		name = text(row, 12, 6, 180, 24, 17, WHITE, LEFT),
		tool = text(row, 12, 31, 210, 20, 14, SOFT, LEFT),
		boost = text(row, 176, 6, 112, 24, 14, rgb(160, 236, 170), RIGHT),
	}
	if slot > 0 then
		personRows[slot].off = button(row, 236, 30, 54, 25, "빼기", RED, 13, function()
			remote:FireServer("Give", slot, 0)
		end)
	end
end

local function scroller(parent, x, y, w, h, cellW, cellH)
	local list = Instance.new("ScrollingFrame")
	list.Position, list.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = parent
	local grid = Instance.new("UIGridLayout")
	grid.CellSize, grid.CellPadding = UDim2.fromOffset(cellW, cellH), UDim2.fromOffset(9, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingLeft, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 8)
	pad.Parent = list
	return list
end
local gearTitle = text(gear, 348, 6, 740, 34, 18, WHITE, LEFT)
local gearList = scroller(gear, 342, 44, 758, 496, 138, 206)
local function pickCard(parent, id, hidden)
	local info = Config.Pickaxes[id]
	local grade = Config.PickGrades[info.grade]
	local card = frame(parent, 0, 0, 138, 206, grade.color:Lerp(rgb(20, 18, 24), hidden and 0.9 or 0.76))
	outline(card, hidden and grade.color:Lerp(BACK, 0.6) or grade.color, info.grade >= 7 and 3 or 2)
	local view = Looks.portrait(id, hidden)
	view.Position, view.Size = UDim2.fromOffset(4, 4), UDim2.fromOffset(130, 82)
	view.Parent = card
	text(card, 0, 86, 138, 20, 14, hidden and rgb(150, 144, 154) or WHITE, CENTER, hidden and "???" or info.name)
	text(card, 0, 105, 138, 18, 13, grade.color:Lerp(WHITE, 0.15), CENTER, grade.name)
	text(card, 0, 124, 138, 16, 12, hidden and rgb(120, 114, 124) or WHITE, CENTER, hidden and "아직 만들지 못했어요" or `💪+{info.power}  ⚡{math.floor(info.speed * 100 + 0.5)}%`)
	return card
end
local gearCards = {}
local function drawGear()
	if who > 0 and get("Slot" .. who) == 0 then
		who = 0
	end
	local shown = 0
	for slot = 0, Config.MaxSlots do
		local line = personRows[slot]
		local miner = slot > 0 and get("Slot" .. slot) or 0
		line.row.Visible = slot == 0 or miner > 0
		if line.row.Visible then
			line.row.Position = UDim2.fromOffset(2, shown * 66 + 2)
			shown += 1
			local id = slot == 0 and get("Pickaxe") or get("Gear" .. slot)
			local info = Config.Pickaxes[id]
			line.name.Text = slot == 0 and `🙂 {player.DisplayName} (나)` or Config.Miners[miner].name
			line.name.TextColor3 = slot == 0 and WHITE or Config.Grades[Config.Miners[miner].grade].color
			line.tool.Text = info and `⛏️ {info.name}` or "기본 곡괭이"
			line.tool.TextColor3 = info and Config.PickGrades[info.grade].color or SOFT
			line.boost.Text = info and (slot == 0 and `💪+{info.power}` or `벌이 x{string.format("%.1f", (Config.gearBoost(id)))}`) or ""
			line.row.BackgroundColor3 = slot == who and rgb(84, 66, 52) or CARD
			line.stroke.Color, line.stroke.Thickness = slot == who and GOLD or GREY, slot == who and 3 or 1
			if line.off then
				line.off.Visible = info ~= nil
			end
		end
	end
	peopleList.CanvasSize = UDim2.fromOffset(0, shown * 66)
	local using = who == 0 and get("Pickaxe") or get("Gear" .. who)
	local total = 0
	for id in Config.Pickaxes do
		local have = get("Pick" .. id)
		total += have
		local card = gearCards[id]
		if have > 0 and not card then
			card = { frame = pickCard(gearList, id) }
			card.frame.LayoutOrder = -math.floor(Config.pickScore(id) * 10)
			card.count = text(card.frame, 8, 6, 60, 18, 14, WHITE, LEFT)
			card.count.TextStrokeTransparency = 0.4
			card.use = button(card.frame, 9, 164, 120, 32, "", BLUE, 15, function()
				if who == 0 then
					remote:FireServer("Wear", id)
				else
					remote:FireServer("Give", who, id)
				end
			end)
			card.busy = text(card.frame, 0, 144, 138, 16, 12, rgb(255, 214, 130))
			gearCards[id] = card
		end
		if card then
			local used = Config.pickUsed(get, id)
			card.frame.Visible = have > 0
			card.count.Text = have > 1 and "x" .. have or ""
			card.busy.Text = used > 0 and `쓰는 중 {used}/{have}` or ""
			card.use.Text = using == id and "사용 중" or used >= have and "남은 것 없음" or who == 0 and "내가 들기" or "이 광부에게"
			card.use.BackgroundColor3 = using == id and GOLD or used >= have and GREY or BLUE
		end
	end
	local name = who == 0 and "내가" or `'{Config.Miners[get("Slot" .. who)].name}' 광부가`
	gearTitle.Text = `{name} 쓸 곡괭이를 골라 주세요   ·   가진 곡괭이 {total}개`
end

---------------------------------------------------------------- 보관함
local store = pages.Store
local storeTitle = text(store, 6, 0, 700, 40, 19, WHITE, LEFT)
local storeDeposit = button(store, 800, 0, 300, 40, "", BLUE, 16, function()
	remote:FireServer("Deposit")
end)
local storeRows = {}
for i, id in Config.OreOrder do
	-- 비싼 광물이 위로
	local line = #Config.OreOrder - i
	local info = Config.Ores[id]
	local row = frame(store, 0, 48 + line * 55, 1100, 50, CARD)
	local view = orePicture(id)
	view.Position, view.Size = UDim2.fromOffset(10, 1), UDim2.fromOffset(52, 48)
	view.Parent = row
	text(row, 72, 0, 150, 50, 19, info.color:Lerp(WHITE, 0.45), LEFT, info.name)
	local entry = { count = text(row, 220, 0, 130, 50, 20, WHITE, RIGHT), each = text(row, 366, 0, 150, 50, 14, SOFT, RIGHT), worth = text(row, 520, 0, 170, 50, 17, rgb(150, 240, 150), RIGHT), buttons = {} }
	for k, option in { { "10개 팔기", 10, 110 }, { "절반 팔기", 0.5, 110 }, { "모두 팔기", 1, 130 } } do
		local x = ({ 716, 834, 952 })[k]
		entry.buttons[k] = button(row, x, 7, option[3], 36, option[1], GREEN, 15, function()
			local have = get("Ore" .. id)
			local amount = option[2] >= 10 and 10 or math.ceil(have * option[2])
			if have > 0 then
				remote:FireServer("Sell", id, amount)
			end
		end)
	end
	storeRows[id] = entry
end
local function drawStore()
	local total, worth = 0, 0
	for id, row in storeRows do
		local have = get("Ore" .. id)
		local value = have * Config.Ores[id].value * (1 + get("BuffMoney"))
		total += have
		worth += value
		row.count.Text = `{Config.format(have)}개`
		row.count.TextColor3 = have > 0 and WHITE or rgb(130, 122, 130)
		row.each.Text = `하나에 {Config.format(Config.Ores[id].value)}원`
		row.worth.Text = have > 0 and `💰 {Config.format(value)}` or ""
		for _, b in row.buttons do
			b.BackgroundColor3 = have > 0 and GREEN or GREY
		end
	end
	storeTitle.Text = `광물 {Config.format(total)}개   ·   모두 팔면 💰 {Config.format(worth)}   ·   용량 무한`
	local bag = get("BagCount")
	storeDeposit.Text = bag > 0 and `🎒 가방 광물 {bag}개 넣기` or "🎒 가방이 비어 있어요"
	storeDeposit.BackgroundColor3 = bag > 0 and BLUE or GREY
end

---------------------------------------------------------------- 도감
local book = pages.Book
local bookTitle = text(book, 6, 0, 800, 36, 19, WHITE, LEFT)
local bookList = scroller(book, 0, 42, 1100, 498, 138, 150)
local bookCards = {}
local function drawBook()
	local known = 0
	for id in Config.Pickaxes do
		local have = get("Pick" .. id) > 0
		known += have and 1 or 0
		local card = bookCards[id]
		if not card or card.have ~= have then
			if card then
				card.frame:Destroy()
			end
			card = { have = have, frame = pickCard(bookList, id, not have) }
			card.frame.LayoutOrder = id
			bookCards[id] = card
		end
	end
	bookTitle.Text = `모은 곡괭이 {known}/{#Config.Pickaxes}   ·   등급이 높은 광물일수록 높은 등급이 나와요`
end

local draw = { Smelt = drawSmelt, Gear = drawGear, Store = drawStore, Book = drawBook }
function refresh()
	if not gui.Enabled then
		return
	end
	for name, p in pages do
		p.Visible = name == page
		tabs[name].BackgroundColor3 = name == page and ORANGE or GREY
	end
	cashText.Text = "💰 " .. Config.format(get("Cash"))
	draw[page]()
end

---------------------------------------------------------------- 재련 연출: 광물이 도가니에 녹고, 모루에서 두드리면 곡괭이가 된다
local show = Instance.new("TextButton")
show.Size = UDim2.fromScale(1, 1)
show.BackgroundColor3 = rgb(18, 13, 15)
show.AutoButtonColor, show.Text = false, ""
show.BorderSizePixel = 0
show.Visible = false
show.ZIndex = 10
show.Parent = root
local rays = Instance.new("Frame") -- 뒤에서 도는 빛줄기
rays.AnchorPoint = Vector2.new(0.5, 0.5)
rays.Position = UDim2.fromScale(0.5, 0.42)
rays.Size = UDim2.fromScale(1, 1)
rays.BackgroundTransparency = 1
rays.ZIndex = 10
rays.Parent = show
local rayBars = {}
for i = 1, 10 do
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position, bar.Size = UDim2.fromScale(0.5, 0.5), UDim2.new(0, 46, 2.4, 0)
	bar.BorderSizePixel = 0
	bar.Rotation = i * 18
	bar.ZIndex = 10
	bar.Parent = rays
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
	fade.Parent = bar
	rayBars[i] = bar
end
local stage = Instance.new("ViewportFrame")
stage.Size = UDim2.fromScale(1, 1)
stage.BackgroundTransparency = 1
stage.Ambient, stage.LightColor, stage.LightDirection = rgb(150, 130, 126), rgb(255, 226, 190), V(-0.6, -1.4, -1)
stage.ZIndex = 11
stage.Parent = show
local camera = Instance.new("Camera")
camera.FieldOfView = 46
camera.Parent = stage
stage.CurrentCamera = camera
local sparkLayer = Instance.new("Frame")
sparkLayer.Size = UDim2.fromScale(1, 1)
sparkLayer.BackgroundTransparency = 1
sparkLayer.ZIndex = 12
sparkLayer.Parent = show
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = WHITE
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 13
flash.Parent = show
local result = Instance.new("Frame")
result.AnchorPoint = Vector2.new(0.5, 1)
result.Position, result.Size = UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(700, 226)
result.BackgroundTransparency = 1
result.ZIndex = 14
result.Parent = show
local resultScale = Instance.new("UIScale")
resultScale.Parent = result
local resultNew = text(result, 0, 0, 700, 28, 22, rgb(255, 230, 120))
local resultGrade = text(result, 0, 28, 700, 34, 26)
local resultName = text(result, 0, 62, 700, 50, 42)
local resultStats = text(result, 0, 114, 700, 28, 20, SOFT)
for _, label in { resultNew, resultGrade, resultName, resultStats } do
	label.ZIndex = 14
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBlack
end
local skipHint = text(show, 0, 0, 0, 0, 16, SOFT, CENTER, "화면을 누르면 건너뛰어요")
skipHint.Position, skipHint.Size = UDim2.new(0, 0, 1, -44), UDim2.new(1, 0, 0, 24)
skipHint.ZIndex = 14

local playing, skipping, madeId = false, false, nil
local function stopShow()
	playing = false
	show.Visible = false
	stage:ClearAllChildren()
	camera = Instance.new("Camera")
	camera.FieldOfView = 46
	camera.Parent = stage
	stage.CurrentCamera = camera
	sparkLayer:ClearAllChildren()
	waiting = false
	refresh()
end
local againButton = button(result, 20, 160, 210, 54, "⚒️ 한 번 더", ORANGE, 20, function()
	stopShow()
	doSmelt()
end)
local wearButton = button(result, 245, 160, 210, 54, "내가 들기", BLUE, 20, function()
	remote:FireServer("Wear", madeId)
	stopShow()
end)
local giveButton = button(result, 470, 160, 210, 54, "광부에게 주기", GREEN, 20, function()
	page = "Gear"
	stopShow()
end)
for _, b in { againButton, wearButton, giveButton } do
	b.ZIndex = 15
end
show.Activated:Connect(function()
	skipping = true
end)

local function sparks(x, y, color, count, power)
	for _ = 1, count do
		local s = Instance.new("Frame")
		local size = math.random(4, 11)
		s.Size = UDim2.fromOffset(size, size)
		s.Position = UDim2.fromScale(x, y)
		s.Rotation = math.random(0, 90)
		s.BackgroundColor3 = color:Lerp(rgb(255, 250, 210), math.random() * 0.6)
		s.BorderSizePixel = 0
		s.ZIndex = 12
		s.Parent = sparkLayer
		local angle, far = math.random() * math.pi * 2, (0.06 + math.random() * 0.2) * power
		TweenService:Create(s, TweenInfo.new(0.35 + math.random() * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(x + math.cos(angle) * far * 0.8, y + math.sin(angle) * far + 0.05), Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 0.6,
		}):Play()
		task.delay(0.85, s.Destroy, s)
	end
end

local function play(id, isNew, ores)
	playing, skipping, madeId = true, false, id
	local info = Config.Pickaxes[id]
	local grade = Config.PickGrades[info.grade]
	show.Visible, result.Visible, skipHint.Visible, rays.Visible = true, false, true, false
	local M = Enum.Material
	local function part(size, at, color, material, shape)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material = size, at, color, material or M.SmoothPlastic
		p.Anchored = true
		if shape then
			p.Shape = shape
		end
		p.Parent = stage
		return p
	end
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local cylinder = Enum.PartType.Cylinder
	-- 섞인 쇳물 색
	local r, g, b = 0, 0, 0
	for _, ore in ores do
		local c = Config.Ores[ore].color
		r, g, b = r + c.R / #ores, g + c.G / #ores, b + c.B / #ores
	end
	-- 발광 재질은 밝은 색이 하얗게 날아가서 어둡게 낮춘다
	local mix = Color3.new(r, g, b):Lerp(rgb(255, 120, 30), 0.4):Lerp(BLACK, 0.35)
	-- 바닥, 도가니(왼쪽), 모루(오른쪽)
	part(V(60, 1, 60), CFrame.new(0, -0.5, 0), rgb(58, 46, 44), M.Cobblestone)
	part(V(60, 30, 1), CFrame.new(0, 14, -9), rgb(66, 44, 38), M.Brick)
	local POT = V(-5, 0, 0)
	part(V(3.6, 4.6, 4.6), CFrame.new(POT + V(0, 1.8, 0)) * up, rgb(62, 58, 66), M.Metal, cylinder)
	part(V(0.4, 5, 5), CFrame.new(POT + V(0, 3.6, 0)) * up, rgb(84, 80, 90), M.Metal, cylinder)
	local molten = part(V(0.3, 4.1, 4.1), CFrame.new(POT + V(0, 3.7, 0)) * up, rgb(120, 50, 24), M.Neon, cylinder)
	local ANVIL = V(5, 0, 0)
	part(V(1.6, 3.4, 3.4), CFrame.new(ANVIL + V(0, 0.8, 0)) * up, rgb(104, 72, 46), M.Wood, cylinder)
	part(V(2.4, 1.2, 1.6), CFrame.new(ANVIL + V(0, 2.1, 0)), rgb(66, 66, 76), M.Metal)
	part(V(4.4, 0.9, 2), CFrame.new(ANVIL + V(0, 3.1, 0)), rgb(92, 92, 104), M.Metal)
	part(V(1.6, 0.5, 1), CFrame.new(ANVIL + V(-2.8, 3.2, 0)), rgb(92, 92, 104), M.Metal)
	local ingot = part(V(2.2, 0.6, 1), CFrame.new(ANVIL + V(0, 3.85, 0)), mix, M.Neon)
	ingot.Transparency = 1
	local hammer = { part(V(0.4, 0.4, 4), CFrame.new(0, -50, 0), rgb(122, 84, 52), M.Wood), part(V(1.8, 1.3, 1.2), CFrame.new(0, -50, 0), rgb(124, 128, 142), M.Metal) }
	local models = {}
	for i, ore in ores do
		models[i] = makeOre(ore, CFrame.new(0, -50, 0))
		models[i].Parent = stage
	end

	local shake = 0
	-- time초 동안 매 프레임 step(0~1). 건너뛰면 바로 끝난다
	local function run(time, step)
		local start = os.clock()
		while playing and not skipping do
			local a = math.min(1, (os.clock() - start) / time)
			step(a, os.clock() - start)
			local jolt = V(math.random() - 0.5, math.random() - 0.5, 0) * shake
			camera.CFrame = camera.CFrame + jolt
			shake *= 0.86
			if a >= 1 then
				return
			end
			RunService.PreRender:Wait()
		end
	end
	local potView, anvilView = CFrame.lookAt(V(-3.4, 10, 15.5), POT + V(0, 4.6, 0)), CFrame.lookAt(V(3.6, 7.6, 11), ANVIL + V(0, 3.4, 0))

	-- 1. 광물이 돌면서 하나씩 도가니로 떨어진다
	local fallen = 0
	run(1.9, function(a, now)
		camera.CFrame = potView * CFrame.new(0, 0, 2 - a * 2)
		for i, model in models do
			if i <= fallen then
				continue -- 이미 녹았다
			end
			local fall = math.clamp((now - 0.5 - i * 0.2) / 0.3, 0, 1)
			local angle = now * 3.4 + i * math.pi * 2 / #models
			local wide, height = 3 * (1 - fall * 0.8), 7.6 - fall * fall * 4.4
			model:PivotTo(CFrame.new(POT + V(math.cos(angle) * wide, height, math.sin(angle) * wide)) * CFrame.Angles(now * 3 + i, now * 4, 0))
			if fall >= 1 and i > fallen then
				fallen = i
				model:PivotTo(CFrame.new(0, -50, 0))
				shake = 0.18
				molten.Color = rgb(120, 50, 24):Lerp(mix, i / #models)
				sparks(0.5, 0.56, Config.Ores[ores[i]].color, 14, 1)
				sound("electronicpingshort.wav", 0.7 + i * 0.1, 0.35)
			end
		end
	end)
	-- 2. 쇳물이 끓어오른다
	run(0.55, function(a, now)
		camera.CFrame = potView
		molten.Color = mix:Lerp(rgb(230, 150, 60), math.abs(math.sin(now * 14)) * 0.5)
		molten.CFrame = CFrame.new(POT + V(0, 3.7 + a * 0.35, 0)) * up
		shake = 0.05 + a * 0.08
	end)
	-- 3. 모루로 옮긴다
	run(0.4, function(a)
		camera.CFrame = potView:Lerp(anvilView, a * a * (3 - 2 * a))
		ingot.Transparency = 1 - a
	end)
	-- 4. 세 번 두드린다. 마지막에 등급 색이 비친다
	for hit = 1, 3 do
		run(0.46, function(a)
			camera.CFrame = anvilView * CFrame.new(0, 0, 1 - hit * 0.6)
			local swing = a < 0.6 and 1.15 * math.sin(a / 0.6 * math.pi / 2) or 1.15 * (1 - ((a - 0.6) / 0.4) ^ 2)
			local hold = CFrame.new(ANVIL + V(0, 4.75, 4.2)) * CFrame.Angles(swing, 0, 0)
			hammer[1].CFrame = hold * CFrame.new(0, 0, -2)
			hammer[2].CFrame = hold * CFrame.new(0, 0, -4.2)
		end)
		if skipping or not playing then
			break
		end
		shake = 0.35 + hit * 0.12
		ingot.Size = V(2.2 + hit * 0.7, 0.6 - hit * 0.12, 1 + hit * 0.1)
		ingot.Color = hit == 3 and grade.color:Lerp(BLACK, 0.3) or mix:Lerp(grade.color, hit * 0.15)
		sparks(0.5, 0.5, hit == 3 and grade.color or rgb(255, 170, 60), 20 + hit * 10, 1 + hit * 0.35)
		sound("snap.mp3", 0.55 + hit * 0.08, 0.8)
		sound("electronicpingshort.wav", 0.45 + hit * 0.12, 0.45)
	end
	if not playing then
		return
	end
	-- 5. 번쩍이고 곡괭이가 나타난다
	skipping = false
	skipHint.Visible = false
	for _, child in stage:GetChildren() do
		if child ~= camera then
			child:Destroy()
		end
	end
	flash.BackgroundColor3 = grade.color:Lerp(WHITE, 0.75)
	flash.BackgroundTransparency = 0.1
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	sound("electronicpingshort.wav", 1.5, 0.5)
	if info.grade >= 5 then
		sound("electronicpingshort.wav", 2, 0.5)
	end
	rays.Visible = true
	for i, bar in rayBars do
		bar.Visible = i % 2 == 1 or info.grade >= 5
		bar.BackgroundColor3 = grade.color
	end
	resultNew.Text = isNew and "✨ 새로운 곡괭이!" or `또 나왔어요 (모두 {get("Pick" .. id)}개)`
	resultNew.TextColor3 = isNew and rgb(255, 230, 120) or SOFT
	resultGrade.Text, resultGrade.TextColor3 = `[ {grade.name} ]`, grade.color
	resultName.Text = info.name
	resultStats.Text = `💪 힘 +{info.power}   ⚡ 공격 속도 {math.floor(info.speed * 100 + 0.5)}%   ⛰️ {Config.Layers[info.tier].name}까지`
	result.Visible = true
	againButton.Text = #chosen == Config.ForgeSlots and "⚒️ 한 번 더" or "⚒️ 계속 재련"
	sparks(0.5, 0.42, grade.color, 30 + info.grade * 6, 2)
	local model = Looks.make(id, true)
	model.Parent = stage
	local start = os.clock()
	while playing and show.Visible and gui.Enabled do
		local now = os.clock() - start
		local pop = math.min(1, now / 0.35)
		local grow = 1 + (1 - pop) ^ 2 * 1.6
		camera.CFrame = CFrame.lookAt(V(0, 2.3, 11 / grow), V(0, -1.1, 0))
		model:PivotTo(CFrame.new(0, math.sin(now * 2) * 0.12, 0) * CFrame.Angles(0, math.pi / 2 + now * 1.3 + (1 - pop) * 6, 0) * CFrame.Angles(math.rad(-30), 0, 0))
		rays.Rotation = now * 14
		RunService.PreRender:Wait()
	end
end

remote.OnClientEvent:Connect(function(kind, id, isNew)
	if kind ~= "Done" or not Config.Pickaxes[id] then
		return
	end
	local ores = used
	refresh()
	if gui.Enabled and not playing then
		play(id, isNew, ores)
	end
end)

---------------------------------------------------------------- 열고 닫기
local openedAt
function setOpen(on, name)
	if on and playing then
		return
	end
	if not on then
		stopShow()
	end
	page = name or page
	gui.Enabled = on
	PromptService.Enabled = not on
	if on then
		openedAt = player.Character and player.Character:GetPivot().Position
		playerGui:SetAttribute("OpenMenu", "Forge")
		refresh()
	end
end
playerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if gui.Enabled and playerGui:GetAttribute("OpenMenu") ~= "Forge" then
		setOpen(false)
	end
end)
ReplicatedStorage:WaitForChild("OpenPickaxeShop").Event:Connect(function(name)
	setOpen(true, name or "Gear")
end)

-- 재련소 앞의 버튼. 앞뒤 어느 쪽에서든 뜬다
local forge = workspace:WaitForChild("Forge")
for _, side in { -1, 1 } do
	local spot = Instance.new("Part")
	spot.Name = "ForgeSpot"
	spot.Size = Vector3.one
	spot.CFrame = CFrame.new(forge:GetPivot().Position + V(1.5, 5.5, side * 7))
	spot.Transparency, spot.Anchored = 1, true
	spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
	spot.Parent = workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt" -- 다른 버튼과 같은 모양을 쓴다
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = "⚒️ 재련하기"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 15
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function()
		setOpen(true, "Smelt")
	end)
end

-- 왼쪽 버튼: 어디서든 곡괭이를 나눠 주고 보관함을 본다
local side = Instance.new("ScreenGui")
side.Name = "ForgeButton"
side.ResetOnSpawn = false
side.Parent = playerGui
local sideScale = Instance.new("UIScale")
sideScale.Parent = side
button(side, 16, 408, 110, 40, "⛏️ 곡괭이", rgb(176, 96, 44), 17, function()
	setOpen(true, "Gear")
end)
button(side, 136, 408, 110, 40, "📦 보관함", rgb(96, 104, 150), 17, function()
	setOpen(true, "Store")
end)

local queued = false
player.AttributeChanged:Connect(function()
	if gui.Enabled and not queued then
		queued = true
		task.defer(function()
			queued = false
			refresh()
		end)
	end
end)
RunService.PreRender:Connect(function()
	local size = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.max(0.3, math.min(size.X / (WIDTH + 40), (size.Y - 40) / (HEIGHT + 34)))
	resultScale.Scale = math.clamp(size.Y / 700, 0.5, 1.3)
	sideScale.Scale = math.clamp(size.Y / 620, 0.6, 1)
	if gui.Enabled then
		local character = player.Character
		if not character or not openedAt or (character:GetPivot().Position - openedAt).Magnitude > 30 then
			setOpen(false)
		end
	end
end)
