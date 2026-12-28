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
local makeBookBar = require(ReplicatedStorage:WaitForChild("BookBar"))
local makeOre = require(ReplicatedStorage:WaitForChild("OreModels"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Forge")
while not player:GetAttribute("Plot") do
	task.wait()
end
local playerGui = player:WaitForChild("PlayerGui")

local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, BLACK, BACK, PANEL, CARD = Color3.new(1, 1, 1), Color3.new(), rgb(22, 15, 12), rgb(42, 31, 25), rgb(62, 47, 38)
local GREEN, GREY, BLUE, GOLD, RED, ORANGE = rgb(66, 168, 84), rgb(88, 74, 66), rgb(64, 124, 206), rgb(214, 158, 46), rgb(200, 74, 74), rgb(222, 110, 40)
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
-- 소리는 실제 모루 망치 소리와 종소리만 작게 쓴다
local ANVIL_SOUNDS = { 9113447467, 9113445305, 9113447422, 9113446419 }
local function sound(id, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.PlaybackSpeed, s.Volume = speed or 1, volume
	s.Parent = playerGui
	s:Play()
	task.delay(6, s.Destroy, s)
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
shade.Color = ColorSequence.new(BACK, rgb(52, 30, 20))
shade.Parent = root
-- 재련 화면의 배경: 1인칭으로 본 모루와 벽돌 벽
local scene = Instance.new("Frame")
scene.Size = UDim2.fromScale(1, 1)
scene.BackgroundColor3 = BLACK
scene.BorderSizePixel = 0
scene.ClipsDescendants = true
scene.Parent = root
local stage = Instance.new("ViewportFrame")
stage.Size = UDim2.fromScale(1, 1)
stage.BackgroundTransparency = 1
stage.Ambient, stage.LightColor, stage.LightDirection = rgb(92, 72, 60), rgb(255, 200, 146), V(-0.5, -1, -0.8)
stage.Parent = scene
local camera = Instance.new("Camera")
camera.FieldOfView = 50
camera.Parent = stage
stage.CurrentCamera = camera
-- 가장자리를 어둡게, 오른쪽 아래는 화덕 불빛
local function fade(position, size, color, rotation, from, to)
	local f = Instance.new("Frame")
	f.Position, f.Size = position, size
	f.BackgroundColor3, f.BorderSizePixel = color, 0
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Transparency = NumberSequence.new(from, to)
	g.Parent = f
	f.Parent = scene
	return f
end
local fire = fade(UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 1), rgb(255, 104, 30), 0, 1, 0.66)
fade(UDim2.new(), UDim2.fromScale(0.42, 1), BLACK, 0, 0.12, 1)
fade(UDim2.fromScale(0.72, 0), UDim2.fromScale(0.28, 1), BLACK, 0, 1, 0.3)
fade(UDim2.new(), UDim2.fromScale(1, 0.3), BLACK, 90, 0.2, 1)
fade(UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.3), BLACK, 90, 1, 0.12)
local edgeGlow = {} -- 결과 등급의 색으로 빛나는 가장자리
for i, info in { { UDim2.new(), UDim2.fromScale(0.16, 1), 0, true }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 0, false }, { UDim2.fromScale(0, 0.8), UDim2.fromScale(1, 0.2), 90, false } } do
	edgeGlow[i] = fade(info[1], info[2], WHITE, info[3], info[4] and 0.45 or 1, info[4] and 1 or 0.45)
	edgeGlow[i].BackgroundTransparency = 1
end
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
local refresh, setOpen, stopShow
for i, info in { { "Smelt", "⚒️ 재련" }, { "Gear", "⛏️ 곡괭이" }, { "Store", "📦 보관함" }, { "Book", "📖 도감" } } do
	tabs[info[1]] = button(canvas, (i - 1) * 142, 0, 134, 44, info[2], GREY, 19, function()
		if stopShow then
			stopShow()
		end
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

local mode = "Fill" -- Fill: 광물 넣기, Hit: 두드리는 중, Done: 결과
local side = Instance.new("Frame") -- 두드리는 동안 숨기는 것들
side.Size = UDim2.fromScale(1, 1)
side.BackgroundTransparency = 1
side.Parent = smelt
local shelf = frame(side, 0, 0, 296, 432, rgb(20, 14, 11), 0.28)
text(shelf, 14, 8, 150, 26, 17, CREAM, LEFT, "📦 내 보관함")
text(shelf, 120, 8, 164, 26, 12, SOFT, RIGHT, "눌러서 모루에 올리기")
local oreCells = {}
for rank, id in Config.OreOrder do
	local x, y = (rank - 1) % 3, (rank - 1) // 3
	local cell = button(shelf, 10 + x * 93, 40 + y * 130, 88, 124, "", CARD, 14, function()
		addOre(id)
	end)
	cell.BackgroundTransparency = 0.25
	local color = Config.Ores[id].color
	local stroke = outline(cell, color:Lerp(BLACK, 0.3), 1)
	local view = orePicture(id)
	view.Position, view.Size = UDim2.fromOffset(7, 2), UDim2.fromOffset(74, 72)
	view.Parent = cell
	text(cell, 0, 75, 88, 20, 13, color:Lerp(WHITE, 0.45), CENTER, Config.Ores[id].name)
	oreCells[id] = { cell = cell, stroke = stroke, view = view, count = text(cell, 0, 95, 88, 24, 17) }
end
local depositButton = button(side, 0, 440, 296, 42, "", BLUE, 16, function()
	remote:FireServer("Deposit")
end)

-- 모루 뒤에 걸린 나무판: 이름, 비용, 넣은 광물, 등급별 확률
local plank = frame(smelt, 315, 0, 470, 246, rgb(58, 40, 27), 0.06)
local grain = Instance.new("UIGradient")
grain.Rotation = 90
grain.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.49, rgb(206, 196, 186)), ColorSequenceKeypoint.new(0.5, rgb(238, 230, 222)), ColorSequenceKeypoint.new(1, rgb(176, 166, 158)) })
grain.Parent = plank
outline(plank, rgb(94, 68, 46), 3)
for _, x in { 8, 454 } do
	for _, y in { 8, 230 } do
		frame(plank, x, y, 8, 8, rgb(150, 140, 126))
	end
end
local plankTitle = text(plank, 26, 12, 290, 34, 25, WHITE, LEFT)
local plankPlus = text(plank, 290, 12, 154, 34, 24, CREAM, RIGHT)
local plankLabel = text(plank, 26, 48, 230, 34, 14, SOFT, LEFT)
local plankCost = text(plank, 200, 46, 244, 38, 30, rgb(255, 236, 196), RIGHT)
local plankStats = text(plank, 26, 92, 418, 40, 18, WHITE, LEFT)
local slotRow = Instance.new("Frame")
slotRow.Position, slotRow.Size = UDim2.fromOffset(26, 88), UDim2.fromOffset(418, 48)
slotRow.BackgroundTransparency = 1
slotRow.Parent = plank
local slotCells = {}
for i = 1, Config.ForgeSlots do
	local cell = button(slotRow, (i - 1) * 54, 0, 48, 48, "", rgb(34, 24, 17), 22, function()
		if chosen[i] and mode == "Fill" then
			table.remove(chosen, i)
			refresh()
		end
	end)
	slotCells[i] = { cell = cell, stroke = outline(cell, GREY, 2) }
end
local slotCount = text(slotRow, 280, 0, 138, 48, 18, SOFT, RIGHT)
local columns = {}
for i = 1, 5 do
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromOffset(0, 148)
	column.Parent = plank
	columns[i] = { frame = column, line = frame(column, 0, 0, 10, 3, WHITE), name = text(column, 0, 8, 10, 22, 15), chance = text(column, 0, 30, 10, 24, 17) }
end
local plankHint = text(plank, 26, 150, 418, 50, 16, SOFT, CENTER, "광물 5개를 모루에 올리면 확률이 보여요")
local strip = frame(plank, 26, 216, 418, 7, rgb(30, 21, 15))
local stripParts = {}
for i = 1, 5 do
	stripParts[i] = Instance.new("Frame")
	stripParts[i].BorderSizePixel = 0
	stripParts[i].Parent = strip
end
local needle = frame(strip, 0, -5, 5, 17, WHITE)
needle.AnchorPoint = Vector2.new(0.5, 0)
needle.Visible = false

-- 등급별 확률을 칸으로 그린다. win이 있으면 그 등급만 밝게
local ranges = {} -- [등급] = { 시작, 끝 } (0~1)
local function drawOdds(chances, win)
	local list = {}
	for grade, chance in chances do
		if chance > 0 then
			table.insert(list, grade)
		end
	end
	table.clear(ranges)
	local wide, at = 418 / math.max(1, #list), 0
	for i, column in columns do
		local grade = list[i]
		column.frame.Visible, stripParts[i].Visible = grade ~= nil, grade ~= nil
		if grade then
			local info, chance = Config.PickGrades[grade], chances[grade]
			local on = not win or win == grade
			local color = on and info.color or info.color:Lerp(BLACK, 0.65)
			column.frame.Position, column.frame.Size = UDim2.fromOffset(26 + (i - 1) * wide, 148), UDim2.fromOffset(wide - 8, 58)
			column.line.Size = UDim2.new(1, 0, 0, win == grade and 6 or 3)
			column.name.Size, column.chance.Size = UDim2.new(1, 0, 0, 22), UDim2.new(1, 0, 0, 24)
			column.line.BackgroundColor3, column.name.TextColor3, column.chance.TextColor3 = color, color, on and WHITE or rgb(110, 98, 90)
			column.name.Text, column.chance.Text = info.name, percent(chance)
			stripParts[i].Position, stripParts[i].Size = UDim2.fromScale(at / 100, 0), UDim2.fromScale(chance / 100, 1)
			stripParts[i].BackgroundColor3 = color
			ranges[grade] = { at / 100, (at + chance) / 100 }
			at += chance
		end
	end
	plankHint.Visible = #list == 0
end

-- 오른쪽 위: 섞은 광물의 보너스
local mixBox = frame(side, 804, 0, 296, 246, rgb(20, 14, 11), 0.28)
text(mixBox, 14, 8, 200, 24, 16, CREAM, LEFT, "🧪 조합 보너스")
local mixText = text(mixBox, 14, 32, 268, 34, 12, SOFT, LEFT)
mixText.TextWrapped = true
local KIND_NAMES = { "기본", "빠른 날", "망치", "넓은 날", "두 겹 날", "왕관" }
local kindRows = {}
for kind, info in Config.PickKinds do
	local y = 70 + (kind - 1) * 28
	text(mixBox, 14, y, 80, 26, 14, WHITE, LEFT, KIND_NAMES[kind])
	local plus = {}
	if info.power > 1 then
		table.insert(plus, `힘+{math.floor((info.power - 1) * 100 + 0.5)}%`)
	end
	if info.speed > 0 then
		table.insert(plus, `속도+{math.floor(info.speed * 100 + 0.5)}%`)
	end
	text(mixBox, 90, y, 120, 26, 12, SOFT, LEFT, table.concat(plus, " "))
	kindRows[kind] = text(mixBox, 204, y, 78, 26, 14, WHITE, RIGHT)
end

-- 아래 가운데: 버튼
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
button(side, 315, 484, 150, 54, "✨ 자동 올리기", rgb(132, 84, 60), 17, autoFill)
button(side, 473, 484, 78, 54, "비우기", GREY, 15, function()
	table.clear(chosen)
	refresh()
end)
local smeltButton = button(side, 559, 484, 226, 54, "", ORANGE, 23, doSmelt)
for i, words in { "🖱️  보관함의 광물 → 모루에 올리기", "🖱️  나무판의 광물 → 내려놓기", "⚒️  5개를 올리면 재련 시작" } do
	text(side, 820, 460 + i * 22, 280, 20, 13, rgb(196, 176, 160), RIGHT, words)
end

local slotShown = {}
local showOres -- 모루 위에 넣은 광물을 올려 둔다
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
		cell.count.TextColor3 = count > 0 and WHITE or rgb(130, 118, 108)
		cell.view.ImageTransparency = count > 0 and 0 or 0.65
	end
	local bag = get("BagCount")
	depositButton.Text = bag > 0 and `🎒 가방 광물 {bag}개 넣기` or "🎒 가방이 비어 있어요"
	depositButton.BackgroundColor3 = bag > 0 and BLUE or GREY
	side.Visible, slotRow.Visible, plankStats.Visible = mode == "Fill", mode ~= "Done", mode == "Done"
	if mode ~= "Fill" then
		return
	end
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
		slot.stroke.Color = id and Config.Ores[id].color or rgb(96, 74, 56)
		slot.stroke.Thickness = id and 3 or 1
	end
	showOres(chosen)
	local count = #chosen
	local full = count == Config.ForgeSlots
	local cost = count > 0 and Config.forgeCost(chosen, get) or 0
	local chances = count > 0 and Config.forgeChances(chosen) or {}
	local top = 0
	for grade, chance in chances do
		top = chance > 0 and grade or top
	end
	plankTitle.Text, plankTitle.TextColor3 = full and "재련 준비 완료" or count > 0 and "광물을 더 올려 주세요" or "빈 모루", WHITE
	plankPlus.Text = top > 0 and `최고 {Config.PickGrades[top].name}` or ""
	plankPlus.TextColor3 = top > 0 and Config.PickGrades[top].color or WHITE
	plankLabel.Text, plankLabel.TextColor3 = "재련 비용", SOFT
	plankCost.Text = Config.format(cost) .. "원"
	plankCost.TextColor3 = get("Cash") >= cost and rgb(255, 236, 196) or rgb(255, 120, 100)
	slotCount.Text = `{count} / {Config.ForgeSlots}`
	drawOdds(chances)
	needle.Visible = false
	smeltButton.Text = waiting and "두드리는 중..." or full and "⚒️ 두드리기" or `{Config.ForgeSlots - count}개 더`
	smeltButton.BackgroundColor3 = full and not waiting and get("Cash") >= cost and ORANGE or GREY
	local kinds, mixed = Config.forgeKinds(count > 0 and chosen or { "Coal" })
	mixText.Text = mixed > 1 and `서로 다른 광물 {mixed}가지! 좋은 모양이 조금 더 잘 나와요` or "서로 다른 광물을 섞으면 아래쪽의 좋은 모양이 조금 더 잘 나와요"
	mixText.TextColor3 = mixed > 1 and rgb(160, 236, 170) or SOFT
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
		name = text(row, 12, 6, 146, 24, 15, WHITE, LEFT),
		tool = text(row, 12, 31, 210, 20, 14, SOFT, LEFT),
		boost = text(row, 150, 6, 138, 24, 12, rgb(160, 236, 170), RIGHT),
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
	text(card, 0, 124, 138, 16, 12, hidden and rgb(120, 114, 124) or WHITE, CENTER, hidden and "아직 만들지 못했어요" or `💪x{info.power}  ⚡{math.floor(info.speed * 100 + 0.5)}%`).Name = "Stats"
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
			line.boost.Text = info and (slot == 0 and `💪x{info.power}` or Config.gearText(id)) or ""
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
			-- 광부를 고르면 광부가 들었을 때의 효과를 보여 준다
			local info = Config.Pickaxes[id]
			card.frame.Stats.Text = who == 0 and `💪x{info.power}  ⚡{math.floor(info.speed * 100 + 0.5)}%` or Config.gearText(id)
			card.frame.LayoutOrder = -math.floor((who == 0 and Config.pickScore(id) or Config.gearScore(id)) * 100)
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
local drawBookBar = makeBookBar(book, "Pick", UDim2.fromOffset(4, 40), 1090)
local bookList = scroller(book, 0, 132, 1100, 408, 138, 150)
local bookCards = {}
local function drawBook()
	drawBookBar(get)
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
	scene.Visible = page == "Smelt"
	for name, p in pages do
		p.Visible = name == page
		tabs[name].BackgroundColor3 = name == page and ORANGE or GREY
	end
	cashText.Text = "💰 " .. Config.format(get("Cash"))
	draw[page]()
end

---------------------------------------------------------------- 재련 연출: 모루 앞에서 망치로 두드리면 확률 막대의 바늘이 멈춘 등급이 나온다
local M = Enum.Material
local ANVIL = 3 -- 모루 윗면의 높이
local up = CFrame.Angles(0, 0, math.pi / 2)
local function part(parent, size, at, color, material, shape)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Material = size, at, color, material or M.SmoothPlastic
	p.Anchored = true
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
do
	local wall = Instance.new("Model")
	for row = 0, 11 do
		for i = -6, 6 do
			local tone = 0.8 + ((row * 7 + i * 5) % 6) * 0.06
			part(wall, V(2.14, 0.96, 0.8), CFrame.new(i * 2.22 + (row % 2) * 1.11, row * 1.03 + 0.4, -3), Color3.new(0.36 * tone, 0.25 * tone, 0.19 * tone), M.Concrete)
		end
	end
	part(wall, V(32, 13, 0.4), CFrame.new(0, 6, -3.2), rgb(26, 18, 15))
	part(wall, V(32, 0.6, 14), CFrame.new(0, -0.3, 2), rgb(48, 36, 30), M.Slate)
	local iron, dark = rgb(92, 92, 106), rgb(60, 60, 70)
	part(wall, V(2.4, 3.2, 2.6), CFrame.new(0, 0.6, 0), rgb(74, 50, 34), M.Wood)
	part(wall, V(2.2, 1.5, 1.4), CFrame.new(0, 1.8, 0), dark, M.Metal)
	part(wall, V(6.2, 0.75, 2), CFrame.new(0, ANVIL - 0.38, 0), iron, M.Metal)
	part(wall, V(6.3, 0.12, 2.1), CFrame.new(0, ANVIL - 0.06, 0), rgb(136, 136, 152), M.Metal)
	for i = 1, 4 do -- 뾰족한 뿔
		part(wall, V(0.62, 0.62 - i * 0.12, 1.6 - i * 0.33), CFrame.new(3.1 + i * 0.55, ANVIL - 0.36, 0), iron, M.Metal)
	end
	part(wall, V(1, 0.6, 1.7), CFrame.new(-3.4, ANVIL - 0.4, 0), dark, M.Metal)
	wall.Parent = stage
end
local hammer = Instance.new("Model")
do
	local grip = part(hammer, V(0.42, 0.42, 5), CFrame.new(0, 0, -2.6), rgb(96, 62, 40), M.Wood)
	for i = 0, 5 do
		part(hammer, V(0.52, 0.52, 0.16), CFrame.new(0, 0, -2.9 - i * 0.34), rgb(140, 74, 44), M.Fabric)
	end
	hammer.PrimaryPart = part(hammer, V(1.15, 2.2, 1.15), CFrame.new(), rgb(82, 84, 96), M.Metal)
	for _, y in { -1, 1 } do
		part(hammer, V(1.3, 0.36, 1.3), CFrame.new(0, y, 0), rgb(116, 118, 132), M.Metal)
	end
	hammer:ScaleTo(0.74)
	hammer.Parent = stage
end
-- 머리는 at, 손잡이 끝은 hand 쪽을 향한다
local function pose(at, hand)
	return CFrame.lookAt(at, hand)
end
local REST = pose(V(3.7, 3.9, 1.5), V(5.6, 1.9, 4.4))
local HIGH = pose(V(2.7, 6.9, 2.2), V(5, 4.6, 5))
local HIT = pose(V(0.25, ANVIL + 1.2, 0.2), V(3.6, ANVIL + 0.7, 3.8))
hammer:PivotTo(REST)
local VIEW = CFrame.lookAt(V(0, 5.6, 7.5), V(0, 4.3, 0))
camera.CFrame = VIEW

local work = Instance.new("Model") -- 모루 위에 놓인 것
work.Parent = stage
local shownOres = ""
function showOres(list)
	local key = table.concat(list, ",")
	if key == shownOres then
		return
	end
	shownOres = key
	work:ClearAllChildren()
	for i, id in list do
		local ore = makeOre(id, CFrame.new())
		ore:ScaleTo(1.05 / math.max(0.1, ore:GetExtentsSize().Magnitude))
		ore:PivotTo(CFrame.new((i - 3) * 0.86, ANVIL + 0.32, 0.1 + (i % 2) * 0.24) * CFrame.Angles(0, i * 1.3, 0))
		ore.Parent = work
	end
end

local sparkLayer = Instance.new("Frame")
sparkLayer.Size = UDim2.fromScale(1, 1)
sparkLayer.BackgroundTransparency = 1
sparkLayer.ZIndex = 12
sparkLayer.Parent = root
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 13
flash.Parent = root
local catcher = Instance.new("TextButton") -- 두드리는 동안 누르면 건너뛴다
catcher.Size = UDim2.fromScale(1, 1)
catcher.BackgroundTransparency, catcher.Text = 1, ""
catcher.ZIndex = 14
catcher.Visible = false
catcher.Parent = root
local skipHint = text(smelt, 315, 506, 470, 24, 15, SOFT, CENTER, "화면을 누르면 건너뛰어요")
skipHint.Visible = false

-- 불꽃 줄기: 튀어 올랐다가 떨어진다
local streaks = {}
local function sparks(color, count, power)
	for _ = 1, count do
		local s = Instance.new("Frame")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.BorderSizePixel = 0
		s.BackgroundColor3 = color:Lerp(rgb(255, 240, 190), math.random() * 0.7)
		s.ZIndex = 12
		s.Parent = sparkLayer
		local angle = -math.pi * (0.08 + math.random() * 0.84)
		local speed = (0.35 + math.random() * 0.9) * power
		table.insert(streaks, { s = s, x = 0.5 + (math.random() - 0.5) * 0.06, y = 0.665, vx = math.cos(angle) * speed * 0.62, vy = math.sin(angle) * speed, life = 0.45 + math.random() * 0.5, age = 0, wide = math.random(2, 4) })
	end
end
-- 늘 떠다니는 불티
local embers = {}
for i = 1, 16 do
	local e = Instance.new("Frame")
	e.BorderSizePixel = 0
	e.Size = UDim2.fromOffset(3, 3)
	e.BackgroundColor3 = rgb(255, 150 + i * 4, 70)
	e.Parent = scene
	embers[i] = { e = e, x = math.random(), y = math.random(), v = 0.04 + math.random() * 0.08, p = math.random() * 6 }
end
RunService.PreRender:Connect(function(dt)
	if not gui.Enabled or not scene.Visible then
		return
	end
	local now = os.clock()
	fire.BackgroundTransparency = 0.1 + math.noise(now * 3, 0) * 0.2
	for _, one in embers do
		one.y -= one.v * dt
		if one.y < 0.1 then
			one.x, one.y = 0.35 + math.random() * 0.65, 1
		end
		one.e.Position = UDim2.fromScale(one.x + math.sin(now + one.p) * 0.012, one.y)
		one.e.BackgroundTransparency = 0.35 + math.abs(math.sin(now * 2 + one.p)) * 0.5
	end
	local ratio = workspace.CurrentCamera.ViewportSize
	for i = #streaks, 1, -1 do
		local one = streaks[i]
		one.age += dt
		if one.age > one.life then
			one.s:Destroy()
			table.remove(streaks, i)
		else
			one.vy += 1.9 * dt
			one.x += one.vx * dt
			one.y += one.vy * dt
			local px, py = one.vx * ratio.X, one.vy * ratio.Y
			one.s.Position = UDim2.fromScale(one.x, one.y)
			one.s.Rotation = math.deg(math.atan2(py, px))
			one.s.Size = UDim2.fromOffset(math.clamp(math.sqrt(px * px + py * py) * 0.035, 3, 34), one.wide)
			one.s.BackgroundTransparency = (one.age / one.life) ^ 2
		end
	end
end)

local playing, skipping, madeId, turn = false, false, nil, 0
local done
function stopShow()
	turn += 1
	playing, mode, waiting = false, "Fill", false
	if done then
		done.Visible = false
	end
	catcher.Visible, skipHint.Visible = false, false
	hammer:PivotTo(REST)
	camera.CFrame = VIEW
	shownOres = "?"
	for _, f in edgeGlow do
		f.BackgroundTransparency = 1
	end
	refresh()
end
catcher.Activated:Connect(function()
	skipping = true
end)
done = Instance.new("Frame") -- 결과 버튼
done.Size = UDim2.fromScale(1, 1)
done.BackgroundTransparency = 1
done.Visible = false
done.Parent = smelt
local againButton = button(done, 315, 484, 150, 54, "⚒️ 한 번 더", ORANGE, 19, function()
	stopShow()
	doSmelt()
end)
button(done, 475, 484, 150, 54, "내가 들기", BLUE, 19, function()
	remote:FireServer("Wear", madeId)
	stopShow()
end)
button(done, 635, 484, 150, 54, "광부에게 주기", GREEN, 19, function()
	page = "Gear"
	stopShow()
end)

local function play(id, isNew, ores)
	turn += 1
	local my = turn
	playing, skipping, madeId, mode = true, false, id, "Hit"
	local info = Config.Pickaxes[id]
	local grade = Config.PickGrades[info.grade]
	refresh()
	catcher.Visible, skipHint.Visible = true, true
	showOres(ores)
	local chances = Config.forgeChances(ores)
	drawOdds(chances)
	needle.Visible = true
	plankTitle.Text, plankPlus.Text = "재련 중", ""
	local range = ranges[info.grade] or { 0, 1 }
	local goal = range[1] + (range[2] - range[1]) * (0.2 + math.random() * 0.6)
	local shake = 0
	-- time초 동안 매 프레임 step(0~1). 건너뛰면 바로 끝난다
	local function run(time, step)
		local start = os.clock()
		while turn == my and not skipping do
			local a = math.min(1, (os.clock() - start) / time)
			shake *= 0.86
			camera.CFrame = VIEW * CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			step(a)
			if a >= 1 then
				return
			end
			RunService.PreRender:Wait()
		end
	end
	local hits = info.grade >= 8 and 5 or info.grade >= 5 and 4 or 3
	local hot = rgb(222, 88, 24)
	local ingot
	local from = 0.5
	for hit = 1, hits do
		plankLabel.Text, plankLabel.TextColor3 = "망치질", SOFT
		plankCost.Text = `{hit} / {hits}`
		local last = hit == hits
		-- 바늘은 두드릴 때마다 튀고, 마지막에 나온 등급에서 멈춘다
		local stop = last and goal or math.random()
		run(last and info.grade >= 5 and 0.42 or 0.26, function(a)
			local ease = 1 - (1 - a) ^ 2
			hammer:PivotTo((hit == 1 and REST or HIT):Lerp(HIGH, ease))
		end)
		run(0.085, function(a)
			hammer:PivotTo(HIGH:Lerp(HIT, a * a))
		end)
		if skipping or turn ~= my then
			break
		end
		-- 쾅
		shake = 0.16 + hit * 0.05
		if not ingot then
			work:ClearAllChildren()
			ingot = part(work, V(2, 0.4, 0.8), CFrame.new(0, ANVIL + 0.3, 0.1), hot, M.Neon)
		end
		local t = hit / hits
		ingot.Size = V(1.9 + t * 1.5, 0.42 - t * 0.2, 0.85 - t * 0.2)
		ingot.CFrame = CFrame.new(0, ANVIL + ingot.Size.Y / 2, 0.1)
		ingot.Color = hot:Lerp(grade.color, last and 0.75 or t * 0.25)
		sparks(last and grade.color or hot, 12 + hit * 6, 0.9 + hit * 0.14)
		sound(ANVIL_SOUNDS[math.random(#ANVIL_SOUNDS)], 0.22 + hit * 0.03, 0.96 + math.random() * 0.08)
		local begin = from
		from = stop
		run(last and 0.5 or 0.17, function(a)
			hammer:PivotTo(HIT:Lerp(HIGH, last and 0 or a * 0.18))
			local ease = 1 - (1 - a) ^ 3
			needle.Position = UDim2.new(begin + (stop - begin) * ease, 0, 0, -5)
		end)
	end
	if turn ~= my then
		return
	end
	-- 완성: 판에 결과를 적고, 곡괭이가 모루 위로 떠오른다
	mode, playing = "Done", false
	catcher.Visible, skipHint.Visible = false, false
	drawSmelt()
	drawOdds(chances, info.grade)
	needle.Position = UDim2.new(goal, 0, 0, -5)
	plankTitle.Text, plankTitle.TextColor3 = info.name, grade.color
	plankPlus.Text, plankPlus.TextColor3 = `힘 x{info.power}`, WHITE
	plankLabel.Text = isNew and "✨ 새로운 곡괭이!" or `모두 {get("Pick" .. id)}개`
	plankLabel.TextColor3 = isNew and rgb(255, 230, 120) or SOFT
	plankCost.Text, plankCost.TextColor3 = grade.name, grade.color
	plankStats.Text = `⚡ 공격 속도 {math.floor(info.speed * 100 + 0.5)}%      ⛰️ {Config.Layers[info.tier].name}까지`
	againButton.Text = #chosen == Config.ForgeSlots and "⚒️ 한 번 더" or "⚒️ 계속 재련"
	done.Visible = true
	flash.BackgroundColor3 = grade.color:Lerp(WHITE, 0.6)
	flash.BackgroundTransparency = info.grade >= 5 and 0.25 or 0.6
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	for _, f in edgeGlow do
		f.BackgroundColor3 = grade.color
		f.BackgroundTransparency = info.grade >= 5 and 0.4 or 0.75
	end
	sound(info.grade >= 5 and 9119447936 or 9116395089, info.grade >= 5 and 0.45 or 0.3)
	sparks(grade.color, 16 + info.grade * 4, 1.2)
	work:ClearAllChildren()
	local model = Looks.make(id, true)
	local box, size = model:GetBoundingBox()
	model:ScaleTo(3.1 / math.max(size.X, size.Y, size.Z))
	box = model:GetBoundingBox()
	-- 자루가 가로로 눕고 날이 이쪽을 보게 돌려 놓는다
	local offset = CFrame.Angles(0, 0, -math.pi / 2) * CFrame.Angles(0, size.X > size.Z and math.pi / 2 or 0, 0) * box:ToObjectSpace(model:GetPivot())
	model.Parent = work
	local start = os.clock()
	while turn == my and gui.Enabled do
		local now = os.clock() - start
		local rise = 1 - (1 - math.min(1, now / 0.5)) ^ 3
		camera.CFrame = VIEW:Lerp(CFrame.lookAt(V(0, 5.3, 6.6), V(0, 4.35, 0)), rise)
		hammer:PivotTo(HIT:Lerp(REST, rise))
		model:PivotTo(CFrame.new(0, ANVIL + 0.2 + rise * 0.72 + math.sin(now * 2) * 0.04, 0.5) * CFrame.Angles(0, math.sin(now * 0.9) * 0.22 + (1 - rise) * 2.4, 0) * CFrame.Angles(rise * 0.5 + math.sin(now * 1.3) * 0.08, 0, 0) * offset)
		if info.grade >= 5 then
			for _, f in edgeGlow do
				f.BackgroundTransparency = 0.55 + math.sin(now * 3) * 0.12
			end
		end
		RunService.PreRender:Wait()
	end
end

remote.OnClientEvent:Connect(function(kind, id, isNew)
	if kind ~= "Done" or not Config.Pickaxes[id] then
		return
	end
	local ores = used
	refresh()
	if gui.Enabled and page == "Smelt" and not playing and #ores == Config.ForgeSlots then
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

-- 마을: 대장간에서는 재련, 광물 상회에서는 팔기와 보관함
local street = workspace:WaitForChild("ShopStreet")
local function shopPrompt(shop, lift, label, hold, key, pad, onPress)
	local spot = Instance.new("Part")
	spot.Name = "ShopSpot"
	spot.Size = Vector3.one
	spot.CFrame = street:WaitForChild(shop):WaitForChild("Spot").CFrame + V(0, lift, 0)
	spot.Transparency, spot.Anchored = 1, true
	spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
	spot.Parent = workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt" -- 다른 버튼과 같은 모양을 쓴다
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = label
	prompt.HoldDuration = hold
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = key, pad
	prompt.MaxActivationDistance = 17
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(onPress)
	return prompt
end
shopPrompt("Blacksmith", 0, "⚒️ 재련하기", 0, Enum.KeyCode.E, Enum.KeyCode.ButtonX, function()
	setOpen(true, "Smelt")
end)
shopPrompt("Market", 0, "💎 광물 팔기 · 보관함", 0, Enum.KeyCode.E, Enum.KeyCode.ButtonX, function()
	setOpen(true, "Store")
end)
local bagPrompt = shopPrompt("Market", 2.6, "🎒 가방 모두 판매", 0.35, Enum.KeyCode.R, Enum.KeyCode.ButtonY, function()
	remote:FireServer("SellBag")
end)
local function bagChanged()
	bagPrompt.Enabled = get("BagCount") > 0
end
player:GetAttributeChangedSignal("BagCount"):Connect(bagChanged)
bagChanged()

-- 왼쪽 버튼: 어디서든 곡괭이를 나눠 주고 보관함을 본다
local side = Instance.new("ScreenGui")
side.Name = "ForgeButton"
side.ResetOnSpawn = false
side.Parent = playerGui
local sideScale = Instance.new("UIScale")
sideScale.Parent = side
button(side, 16, 360, 110, 40, "⛏️ 곡괭이", rgb(176, 96, 44), 17, function()
	setOpen(true, "Gear")
end)
button(side, 136, 360, 110, 40, "📦 보관함", rgb(96, 104, 150), 17, function()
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
	sideScale.Scale = math.clamp(size.Y / 620, 0.6, 1)
	if gui.Enabled then
		local character = player.Character
		if not character or not openedAt or (character:GetPivot().Position - openedAt).Magnitude > 30 then
			setOpen(false)
		end
	end
end)
