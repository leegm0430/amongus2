-- 강화 게시판. 내 광산의 나무 게시판에 버튼을 그리고, 누르면 바로 강화한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
while not player:GetAttribute("Plot") do
	task.wait()
end
local plot = workspace:WaitForChild("Plots"):WaitForChild(player:GetAttribute("Plot"))
local playerGui = player:WaitForChild("PlayerGui")

local rgb = Color3.fromRGB
local WHITE, CREAM = Color3.new(1, 1, 1), rgb(255, 232, 190)
local GREEN, GREY, GOLD = rgb(66, 168, 84), rgb(104, 94, 86), rgb(214, 158, 46)

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function text(parent, position, size, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextColor3 = color
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Text = ""
	l.Parent = parent
	return l
end

local function makeBoard(model, title, pixels)
	local face = model:WaitForChild("Face")
	-- 다른 사람에게 보이는 제목은 내 화면에서는 숨긴다
	local other = face:WaitForChild("Title")
	other.Enabled = false
	other:GetPropertyChangedSignal("Enabled"):Connect(function()
		if other.Enabled then
			other.Enabled = false
		end
	end)
	local gui = Instance.new("SurfaceGui")
	gui.Name = model.Name
	gui.Adornee = face
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels or 50 -- 작을수록 글씨가 크게 보인다
	gui.LightInfluence = 0.2
	gui.MaxDistance = 90
	gui.ResetOnSpawn = false
	gui.Active = true
	gui.Parent = playerGui
	text(gui, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 44), 38, CREAM, Enum.TextXAlignment.Center).Text = title
	return gui, face
end

-- 한 줄: 이름과 변화는 왼쪽, 큰 가격 버튼은 오른쪽
local function makeRow(gui, face, y, height, onClick)
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(14, y)
	row.Size = UDim2.new(1, -28, 0, height)
	row.BackgroundColor3 = rgb(40, 28, 20)
	row.BackgroundTransparency = 0.25
	row.BorderSizePixel = 0
	row.Parent = gui
	corner(row, 14)
	local name = text(row, UDim2.fromOffset(18, height * 0.12), UDim2.new(1, -230, 0, 40), 37, WHITE)
	local change = text(row, UDim2.fromOffset(18, height * 0.52), UDim2.new(1, -230, 0, 34), 28, rgb(160, 232, 170))
	local button = Instance.new("TextButton")
	button.Position = UDim2.new(1, -212, 0.5, -38)
	button.Size = UDim2.fromOffset(198, 76)
	button.Font = Enum.Font.GothamBlack
	button.TextSize = 30
	button.TextColor3 = WHITE
	button.BorderSizePixel = 0
	button.Parent = row
	corner(button, 14)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.Activated:Connect(function()
		local character = player.Character
		if character and (character:GetPivot().Position - face.Position).Magnitude <= Config.BoardReach then
			scale.Scale = 0.88
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			onClick()
		end
	end)
	return { name = name, change = change, button = button }
end

local function show(row, name, change, cost, locked)
	row.name.Text = name
	row.change.Text = change
	if locked then
		row.button.Text = locked
		row.button.BackgroundColor3 = GREY
		row.button.TextSize = 24
	elseif cost then
		row.button.Text = "💰 " .. Config.format(cost)
		row.button.BackgroundColor3 = (player:GetAttribute("Cash") or 0) >= cost and GREEN or GREY
		row.button.TextSize = 30
	else
		row.button.Text = "최대"
		row.button.BackgroundColor3 = GOLD
		row.button.TextSize = 30
	end
end

---------------------------------------------------------------- 곡괭이, 이동속도, 가방
local shopGui, shopFace = makeBoard(plot:WaitForChild("ShopBoard"), "⚒️ 강화")
local shopRows = {}
for i, kind in Config.UpgradeOrder do
	shopRows[kind] = makeRow(shopGui, shopFace, 62 + (i - 1) * 127, 118, function()
		remotes.Upgrade:FireServer(kind)
	end)
end

local pickRow = makeRow(shopGui, shopFace, 62 + #Config.UpgradeOrder * 127, 118, function()
	ReplicatedStorage.OpenPickaxeShop:Fire("Gear")
end)

---------------------------------------------------------------- 광부
local function infoRow(gui, y)
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(14, y)
	row.Size = UDim2.new(1, -28, 0, 118)
	row.BackgroundColor3 = rgb(40, 28, 20)
	row.BackgroundTransparency = 0.25
	row.BorderSizePixel = 0
	row.Parent = gui
	corner(row, 14)
	local top = text(row, UDim2.fromOffset(12, 14), UDim2.new(1, -24, 0, 40), 33, WHITE, Enum.TextXAlignment.Center)
	local under = text(row, UDim2.fromOffset(12, 62), UDim2.new(1, -24, 0, 40), 30, rgb(160, 232, 170), Enum.TextXAlignment.Center)
	top.RichText = true
	return top, under
end
local function upgradeRow(gui, face, i, kind)
	return makeRow(gui, face, 62 + (i - 1) * 127, 118, function()
		remotes.Hire:FireServer(kind)
	end)
end
local hireGui, hireFace = makeBoard(plot:WaitForChild("HireBoard"), "👷 광부")
local slotRow, speedRow = upgradeRow(hireGui, hireFace, 1, "Slots"), upgradeRow(hireGui, hireFace, 2, "Speed")
local bagRow = makeRow(hireGui, hireFace, 62 + 2 * 127, 118, function()
	ReplicatedStorage.OpenMinerMenu:Fire("Bag")
end)
local luckGui, luckFace = makeBoard(plot:WaitForChild("LuckBoard"), "🍀 뽑기 강화", 40)
local luckRow, rollsRow = upgradeRow(luckGui, luckFace, 1, "Luck"), upgradeRow(luckGui, luckFace, 2, "Rolls")
local luckTop, luckUnder = infoRow(luckGui, 62 + 2 * 127)

---------------------------------------------------------------- 뽑기
local rollGui, rollFace = makeBoard(plot:WaitForChild("RollBoard"), "🎲 뽑기 확률", 42)
local cells = {}
local cellHigh = math.floor((rollFace.Size.Y * 42 - 66) / 5) - 8
local ranges = {}
for grade, info in Config.Grades do
	local first, gone = Config.gradeRange(grade)
	ranges[grade] = { first = first, gone = gone }
	local left, line = (grade - 1) % 2, math.floor((grade - 1) / 2)
	local cell = Instance.new("Frame")
	cell.Position = UDim2.new(left * 0.5, left == 0 and 14 or 5, 0, 60 + line * (cellHigh + 8))
	cell.Size = UDim2.new(0.5, -19, 0, cellHigh)
	cell.BackgroundColor3 = rgb(40, 28, 20)
	cell.BackgroundTransparency = 0.2
	cell.BorderSizePixel = 0
	cell.Parent = rollGui
	corner(cell, 12)
	local bar = Instance.new("Frame")
	bar.Position, bar.Size = UDim2.fromOffset(9, 12), UDim2.new(0, 8, 1, -24)
	bar.BackgroundColor3, bar.BorderSizePixel = info.color, 0
	bar.Parent = cell
	corner(bar, 4)
	text(cell, UDim2.fromOffset(30, cellHigh * 0.08), UDim2.new(1, -38, 0, cellHigh * 0.5), 38, info.color).Text = info.name
	cells[grade] = {
		chance = text(cell, UDim2.fromOffset(30, cellHigh * 0.08), UDim2.new(1, -46, 0, cellHigh * 0.5), 38, WHITE, Enum.TextXAlignment.Right),
		frame = cell,
		under = text(cell, UDim2.fromOffset(30, cellHigh * 0.56), UDim2.new(1, -38, 0, cellHigh * 0.36), 25, WHITE),
	}
end
-- 뽑기 버튼은 광차 밑 판에 있다
local rollPlate = plot:WaitForChild("RollStage"):WaitForChild("RollButton")
local plateTitle = rollPlate:WaitForChild("Title")
plateTitle.Enabled = false
plateTitle:GetPropertyChangedSignal("Enabled"):Connect(function()
	if plateTitle.Enabled then
		plateTitle.Enabled = false
	end
end)
local plateGui = Instance.new("SurfaceGui")
plateGui.Name = "RollButton"
plateGui.Adornee = rollPlate
plateGui.Face = Enum.NormalId.Front
plateGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
plateGui.PixelsPerStud = 50
plateGui.LightInfluence = 0
plateGui.MaxDistance = 90
plateGui.ResetOnSpawn = false
plateGui.Active = true
plateGui.Parent = playerGui
local rollButton = Instance.new("TextButton")
rollButton.AnchorPoint = Vector2.new(0.5, 0.5)
rollButton.Position = UDim2.fromScale(0.5, 0.5)
rollButton.Size = UDim2.new(1, -20, 1, -20)
rollButton.Font = Enum.Font.GothamBlack
rollButton.TextSize = 64
rollButton.Text = "🎲 뽑기"
rollButton.TextColor3 = WHITE
rollButton.BorderSizePixel = 0
rollButton.Parent = plateGui
corner(rollButton, 18)
local rollScale = Instance.new("UIScale")
rollScale.Parent = rollButton
local refresh
local rolling = false
local function workLayer()	return Config.workLayer(function(name)
		return player:GetAttribute(name)
	end)
end
local function pressRoll()
	local character = player.Character
	if rolling or not character or (character:GetPivot().Position - rollPlate.Position).Magnitude > Config.BoardReach then
		return
	end
	rollScale.Scale = 0.9
	TweenService:Create(rollScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	remotes.Hire:FireServer("Roll")
end
rollButton.Activated:Connect(pressRoll)

-- 가까이 가면 F 키로도 뽑는다. 버튼 위에 F 표시가 뜬다
local rollSpot = Instance.new("Part")
rollSpot.Name = "RollSpot"
rollSpot.Size = Vector3.one
rollSpot.CFrame = rollPlate.CFrame
rollSpot.Transparency = 1
rollSpot.Anchored = true
rollSpot.CanCollide, rollSpot.CanQuery, rollSpot.CanTouch = false, false, false
rollSpot.Parent = workspace
local rollPrompt = Instance.new("ProximityPrompt")
rollPrompt.Name = "RollPrompt"
rollPrompt.Style = Enum.ProximityPromptStyle.Custom
rollPrompt.ActionText = "뽑기"
rollPrompt.KeyboardKeyCode = Enum.KeyCode.F
rollPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
rollPrompt.MaxActivationDistance = 14
rollPrompt.RequiresLineOfSight = false
rollPrompt.Enabled = false
rollPrompt.Parent = rollSpot
rollPrompt.Triggered:Connect(pressRoll)
local keyHint = Instance.new("BillboardGui")
keyHint.Name = "RollKey"
keyHint.Adornee = rollSpot
keyHint.AlwaysOnTop = true
keyHint.Size = UDim2.fromOffset(44, 44)
keyHint.StudsOffsetWorldSpace = Vector3.new(0, 1.9, 0)
keyHint.Enabled = false
keyHint.ResetOnSpawn = false
local keyLabel = text(keyHint, UDim2.fromOffset(3, 3), UDim2.new(1, -6, 1, -6), 24, rgb(40, 30, 24), Enum.TextXAlignment.Center)
keyLabel.BackgroundTransparency = 0
keyLabel.BackgroundColor3 = WHITE
keyLabel.Font = Enum.Font.GothamBlack
corner(keyLabel, 10)
keyHint.Parent = playerGui
rollPrompt.PromptShown:Connect(function(inputType)
	keyLabel.Text = inputType == Enum.ProximityPromptInputType.Gamepad and "Y" or "F"
	keyHint.Enabled = inputType ~= Enum.ProximityPromptInputType.Touch
end)
rollPrompt.PromptHidden:Connect(function()
	keyHint.Enabled = false
end)
remotes.Rolled.OnClientEvent:Connect(function(kind)
	if kind == "Roll" then
		rolling = true
		rollButton.BackgroundColor3 = GREY
		task.delay(Config.RollTime - 0.2, function()
			rolling = false
			refresh()
		end)
	end
end)

function refresh()
	if rolling then
		return
	end
	local function get(name, default)
		return player:GetAttribute(name) or default or 0
	end
	for kind, row in shopRows do
		local level = math.max(1, get(kind))
		local cost = Config.cost(kind, level)
		show(row, `{Config.UpgradeNames[kind]}  Lv.{level}`, cost and `{Config.describe(kind, level)} → {Config.describe(kind, level + 1)}` or Config.describe(kind, level), cost)
	end

	local pick = Config.Pickaxes[math.max(1, get("Pickaxe"))]
	show(pickRow, `⛏️ [{Config.PickGrades[pick.grade].name}] {pick.name}`, `힘 x{pick.power} · 속도 {math.floor(pick.speed * 100 + 0.5)}%`, nil, "곡괭이 보기")
	pickRow.button.BackgroundColor3 = rgb(196, 120, 44)
	pickRow.button.TextSize = 28
	pickRow.name.TextSize = 30

	local open = plot:GetAttribute("HireOpen") == true
	hireGui.Enabled, luckGui.Enabled, rollGui.Enabled, plateGui.Enabled, rollPrompt.Enabled = open, open, open, open, open
	local layer = workLayer()
	local slots, speed = math.max(1, get("MinerSlots")), math.max(1, get("MinerSpeed"))
	local slotCost, speedCost = Config.minerCost("Slots", slots), Config.minerCost("Speed", speed)
	local function percent(value)
		return math.floor(value * 100 + 0.5) .. "%"
	end
	local function chance(value)
		return (string.format(value < 0.1 and "%.3f" or "%.2f", value):gsub("%.?0+$", "")) .. "%"
	end
	local have = Config.minerSlots(slots)
	show(slotRow, `광부 자리  {have}명`, slotCost and `{have}명 → {have + 1}명` or "가장 많이 늘렸어요", slotCost)
	local base = Config.minerSpeed(1)
	show(speedRow, `이동속도  Lv.{speed}`, speedCost and `{percent(Config.minerSpeed(speed) / base)} → {percent(Config.minerSpeed(speed + 1) / base)}` or percent(Config.minerSpeed(speed) / base), speedCost)
	-- 지금 일하는 광부
	local working, income, total, kinds = 0, 0, 0, 0
	for id in Config.Miners do
		working += get("E" .. id)
		total += get("M" .. id)
		kinds += get("M" .. id) > 0 and 1 or 0
	end
	for slot = 1, Config.MaxSlots do
		if get("Slot" .. slot) > 0 then
			income += Config.minerPay(layer, get("Slot" .. slot), get("Gear" .. slot))
		end
	end
	show(bagRow, `일하는 광부  {working}/{have}명`, working > 0 and `한 바퀴에 💰 +{Config.format(income * (1 + get("BuffMoney")) * (1 + get("BookMiner")))}` or "뽑기에서 광부를 영입하세요 👈", nil, "🎒 가방 열기")
	bagRow.button.BackgroundColor3 = rgb(64, 124, 206)
	bagRow.button.TextSize = 28

	local luck, rolls = math.max(1, get("MinerLuck")), math.max(1, get("MinerRolls"))
	local luckCost, rollsCost = Config.minerCost("Luck", luck), Config.minerCost("Rolls", rolls)
	-- 지금 오르고 있는 가장 높은 등급을 보여 준다
	local chances, after = Config.gradeChances(luck), luckCost and Config.gradeChances(luck + 1)
	local change = `{Config.Grades[#chances].name} {chance(chances[#chances])}`
	for grade = #chances, 2, -1 do
		if after and after[grade] > chances[grade] then
			change = `{Config.Grades[grade].name} {chance(chances[grade])} → {chance(after[grade])}`
			break
		end
	end
	show(luckRow, `행운  Lv.{luck}`, change, luckCost)
	show(rollsRow, `한 번에 뽑기  {Config.RollCounts[rolls]}명`, rollsCost and `{Config.RollCounts[rolls]}명 → {Config.RollCounts[rolls + 1]}명` or "가장 많이 늘렸어요", rollsCost)
	-- 다음에 새로 나오는 등급과, 다음에 사라지는 등급
	local soon, away
	for grade, range in ranges do
		if range.first > luck and not soon then
			soon = grade
		end
		if range.gone and range.gone > luck and not away then
			away = grade
		end
	end
	local function tint(grade)
		return `<font color="#{Config.Grades[grade].color:ToHex()}">{Config.Grades[grade].name}</font>`
	end
	luckTop.TextSize = 28
	luckTop.Text = (soon and `Lv.{ranges[soon].first} {tint(soon)} 등장` or "모든 등급 등장!") .. (away and `  ·  Lv.{ranges[away].gone} {tint(away)} 안 나옴` or "")
	luckUnder.Text = `📖 도감 {kinds}/{#Config.Miners}  ·  가진 광부 {total}명`
	for grade, cell in cells do
		local open = chances[grade] > 0
		cell.chance.Text = chance(chances[grade])
		cell.under.Text = open and `💰 {Config.format(Config.Miners[grade * 5 - 4].price)}부터` or luck < ranges[grade].first and `행운 Lv.{ranges[grade].first}부터` or "이제 안 나와요"
		cell.under.TextColor3 = open and WHITE or rgb(170, 158, 146)
		cell.frame.BackgroundTransparency = open and 0.2 or 0.65
	end
	rollButton.BackgroundColor3 = GREEN

end

-- 속성이 한꺼번에 여러 개 바뀌어도 한 번만 다시 그린다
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
