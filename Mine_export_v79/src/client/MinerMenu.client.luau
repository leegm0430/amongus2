-- 뽑기 연출과 구매, 광부 가방, 광부 도감
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("MinerLooks"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
while not player:GetAttribute("Plot") do
	task.wait()
end
local plot = workspace:WaitForChild("Plots"):WaitForChild(player:GetAttribute("Plot"))

local rgb = Color3.fromRGB
local WHITE, DARK, CARD = Color3.new(1, 1, 1), rgb(28, 26, 38), rgb(46, 43, 60)
local GREEN, GREY, BLUE, RED = rgb(66, 168, 84), rgb(92, 88, 104), rgb(64, 124, 206), rgb(200, 74, 74)

local gui = Instance.new("ScreenGui")
gui.Name = "MinerGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
scale.Parent = gui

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

local function stats(id)
	local info = Config.Miners[id]
	return `벌이 {string.format("%g", info.power)}배 · 속도 {math.floor(info.speed * 100 + 0.5)}%`
end

-- 그림, 이름, 능력치가 있는 카드. hidden이면 검은 그림자와 ???
local function makeCard(parent, order, id, size, hidden)
	local info = Config.Miners[id]
	local color = Config.Grades[info.grade].color
	local card = frame(parent, UDim2.new(), size, color:Lerp(rgb(20, 20, 30), hidden and 0.9 or 0.76))
	card.LayoutOrder = order
	local stroke = Instance.new("UIStroke")
	stroke.Color = hidden and color:Lerp(DARK, 0.6) or color
	stroke.Thickness = info.grade >= 4 and 3 or 2
	stroke.Parent = card
	local view = Looks.portrait(id, hidden)
	view.Position, view.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 86)
	view.Parent = card
	local name = text(card, UDim2.fromOffset(2, 90), UDim2.new(1, -4, 0, 20), 15, hidden and rgb(150, 146, 162) or color)
	name.Text = hidden and "???" or info.name
	local line = text(card, UDim2.fromOffset(2, 110), UDim2.new(1, -4, 0, 16), 11, hidden and rgb(120, 116, 132) or WHITE)
	line.Text = hidden and "아직 영입하지 않았어요" or stats(id)
	return card
end

---------------------------------------------------------------- 뽑기: 광차에서 나온 광부에게 다가가서 산다
local world = Instance.new("Folder")
world.Name = "MinerOffers"
world.Parent = workspace
local stages = {} -- [개인 공간] = { owner, standing = { [번호] = 무대에 서 있는 광부 }, number = 뽑기 번호 }

-- 구매 버튼: 가까이 가면 광부 앞에 뜬다. E 키를 누르거나 버튼을 직접 누르고 있으면 산다
local promptGuis = {}
local function showBuy(prompt, inputType)
	local pop = Instance.new("BillboardGui")
	pop.Name = "BuyButton"
	pop.Adornee = prompt.Parent
	pop.AlwaysOnTop = true
	pop.Active = true
	pop.Size = UDim2.fromOffset(math.max(190, 90 + utf8.len(prompt.ActionText) * 11), 52)
	pop.ResetOnSpawn = false
	local b = button(pop, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4), "", GREEN, 20)
	b.AutoButtonColor = false
	b.ClipsDescendants = true
	local fill = frame(b, UDim2.new(), UDim2.fromScale(0, 1), rgb(120, 224, 136), 0.3)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color, stroke.Thickness = WHITE, 2
	stroke.Parent = b
	local key = inputType == Enum.ProximityPromptInputType.Keyboard and `[{prompt.KeyboardKeyCode.Name}]  ` or inputType == Enum.ProximityPromptInputType.Gamepad and `[{prompt.GamepadKeyCode.Name:gsub("Button", "")}]  ` or ""
	local label = text(b, UDim2.new(), UDim2.fromScale(1, 1), 20, WHITE)
	label.Font = Enum.Font.GothamBlack
	label.Text = key .. prompt.ActionText
	label.ZIndex = 2
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldBegin()
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldEnd()
		end
	end)
	local began = prompt.PromptButtonHoldBegan:Connect(function()
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	end)
	local ended = prompt.PromptButtonHoldEnded:Connect(function()
		TweenService:Create(fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(0, 1) }):Play()
	end)
	pop.Parent = player.PlayerGui
	promptGuis[prompt] = function()
		began:Disconnect()
		ended:Disconnect()
		pop:Destroy()
	end
end
local PromptService = game:GetService("ProximityPromptService")
local function hideBuy(prompt)
	if promptGuis[prompt] then
		promptGuis[prompt]()
		promptGuis[prompt] = nil
	end
end
PromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Name == "BuyPrompt" then
		hideBuy(prompt)
		showBuy(prompt, inputType)
	end
end)
PromptService.PromptHidden:Connect(hideBuy)

local function clearOffer(stage)
	for _, one in stage.standing do
		hideBuy(one.prompt)
		one.model:Destroy()
	end
	table.clear(stage.standing)
end

local function effectPart(size, at, color)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, at, color
	p.Material = Enum.Material.Neon
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = world
	return p
end
local function burst(at, color, count)
	for _ = 1, count do
		local p = effectPart(Vector3.one * (0.25 + math.random() * 0.35), at * CFrame.new(math.random(-2, 2), 0, math.random(-1, 1)), color)
		p.AssemblyLinearVelocity = Vector3.new(math.random(-16, 16), math.random(24, 46), math.random(-16, 16))
		task.delay(0.9, p.Destroy, p)
	end
end

-- 머리 위에 이름, 능력치, 가격
local function offerTag(model, head, id)
	local info = Config.Miners[id]
	local tag = Instance.new("BillboardGui")
	tag.Adornee = head
	tag.Size = UDim2.fromScale(3.5, 1.9)
	tag.StudsOffset = Vector3.new(0, 2.9, 0)
	tag.MaxDistance = 70
	tag.LightInfluence = 0
	local back = frame(tag, UDim2.new(), UDim2.fromScale(1, 1), DARK, 0.3)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Config.Grades[info.grade].color, 2
	stroke.Parent = back
	local function line(y, height, words, color)
		local label = text(back, UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, height), 14, color)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextStrokeTransparency = 0.15
		label.Text = words
	end
	local isNew = get("M" .. id) == 0
	line(0.05, 0.33, (isNew and "✨" or "") .. info.name, Config.Grades[info.grade].color)
	line(0.38, 0.23, stats(id), WHITE)
	line(0.62, 0.33, "💰 " .. Config.format(info.price), rgb(150, 240, 150))
	tag.Parent = model
end

-- list의 0은 이미 팔린 자리. animate가 false면(나중에 들어온 사람) 연출 없이 세워 둔다
local function onRoll(stage, list, animate)
	local owner, number = stage.owner, stage.number
	clearOffer(stage)
	local rollStage = owner:FindFirstChild("RollStage")
	local cart = rollStage and rollStage:FindFirstChild("Cart")
	if not cart or not cart.PrimaryPart or not rollStage.PrimaryPart then
		return
	end
	local best = 1
	for _, miner in list do
		if miner > 0 then
			best = math.max(best, Config.Miners[miner].grade)
		end
	end
	local home = rollStage.PrimaryPart.CFrame * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.new(0, -0.4, 0)
	local rest = home * CFrame.new(0, 2.5, 0)
	if animate then
		-- 광차가 점점 세게 덜컹거린다
		local start = os.clock()
		while os.clock() - start < 0.75 and stage.number == number do
			local now = os.clock()
			local power = 0.05 + (now - start) * 0.17
			cart:PivotTo(rest * CFrame.new(math.sin(now * 47) * power * 2, math.abs(math.sin(now * 31)) * power * 3, 0) * CFrame.Angles(math.sin(now * 39) * power, 0, math.sin(now * 53) * power))
			RunService.PreRender:Wait()
		end
		cart:PivotTo(rest)
		if stage.number ~= number then
			return
		end
		local color = Config.Grades[best].color
		burst(rest * CFrame.new(0, 2.5, 0), color, 6 + best * 4)
		if best >= 4 then
			local beam = effectPart(Vector3.new(60, 5, 5), rest * CFrame.new(0, 30, 0) * CFrame.Angles(0, 0, math.rad(90)), color)
			beam.Shape = Enum.PartType.Cylinder
			beam.Anchored = true
			beam.Transparency = 0.45
			TweenService:Create(beam, TweenInfo.new(best >= 5 and 2 or 1.1), { Transparency = 1, Size = Vector3.new(60, 0.5, 0.5) }):Play()
			task.delay(2.1, beam.Destroy, beam)
		end
	end
	local mine = owner == plot
	local count = #list
	for i = 1, count do
		-- 연출하는 사이에 팔렸으면 세우지 않는다
		local miner = stage.list[i]
		if miner == 0 then
			continue
		end
		local info = Config.Miners[miner]
		local model, parts, look = Looks.make(miner)
		for k, piece in look do
			if piece[1] == "Sack" then
				parts[k].Transparency = 1
			end
		end
		offerTag(model, parts[2], miner)
		-- 다섯 명까지는 무대 위에, 더 많으면 뽑기 버튼 양옆 잔디에 늘어선다
		local radius, ground, a = 5.6, 0.95, (i - (count + 1) / 2) * 0.68
		if count > 5 then
			local side = i % 2 == 0 and 1 or -1
			radius, ground, a = 10, 0, side * (0.52 + math.floor((i - 1) / 2) * 0.36)
		end
		local spot = home * CFrame.Angles(0, -a, 0) * CFrame.new(0, ground, -radius)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuyPrompt"
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ObjectText = info.name
		prompt.HoldDuration = 0.35 -- 지나가다 실수로 사지 않게 잠깐 눌러야 한다
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		if mine then
			prompt.ActionText = `구매  💰 {Config.format(info.price)}`
		else
			-- 남의 뽑기: 로벅스를 내고, 광부 값은 가진 돈으로 낸다
			prompt.ActionText = `영입  R$ {Config.StealProducts[info.grade].robux} + 💰 {Config.format(info.price)}`
		end
		prompt.Triggered:Connect(function()
			if mine then
				remotes.Hire:FireServer("Buy", i)
			else
				remotes.Hire:FireServer("Steal", { owner = owner:GetAttribute("OwnerId"), index = i })
			end
		end)
		-- 몸은 매 프레임 움직이므로, 구매 버튼은 가만히 있는 투명한 자리에 붙인다
		local anchor = Instance.new("Part")
		anchor.Name = "BuySpot"
		anchor.Size = Vector3.one
		anchor.CFrame = spot * CFrame.new(0, 2.4, -1.2)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		anchor.Parent = model
		prompt.Parent = anchor
		model.Parent = world
		stage.standing[i] = {
			model = model, prompt = prompt, parts = parts, list = look, frames = {}, start = animate and os.clock() + (i - 1) * 0.04 or 0, phase = i, color = Config.Grades[info.grade].color,
			from = rest * CFrame.new(0, 1.5, 0), to = spot,
		}
	end
end

local function watchStage(owner)
	local stage = { owner = owner, standing = {}, list = {}, number = nil }
	stages[owner] = stage
	local function update(first)
		local text = owner:GetAttribute("Offers")
		if not text then
			stage.number, stage.list = nil, {}
			clearOffer(stage)
			return
		end
		local number, names = text:match("^(%d+)|(.*)$")
		local list = {}
		for id in names:gmatch("%d+") do
			table.insert(list, tonumber(id))
		end
		stage.list = list
		if number ~= stage.number then
			stage.number = number
			onRoll(stage, list, not first)
		else
			-- 팔린 광부는 사라진다
			for i, id in list do
				local one = stage.standing[i]
				if id == 0 and one then
					stage.standing[i] = nil
					hideBuy(one.prompt)
					burst(one.to * CFrame.new(0, 3, 0), one.color, 10)
					one.model:Destroy()
				end
			end
		end
	end
	owner:GetAttributeChangedSignal("Offers"):Connect(update)
	update(true)
end
for _, owner in workspace:WaitForChild("Plots"):GetChildren() do
	task.spawn(watchStage, owner)
end

---------------------------------------------------------------- 가방과 도감
local menu = frame(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(760, 520), DARK, 0.04)
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Active = true
menu.Visible = false
local tabs = {
	Bag = button(menu, UDim2.fromOffset(14, 12), UDim2.fromOffset(130, 38), "🎒 가방", BLUE, 18),
	Book = button(menu, UDim2.fromOffset(152, 12), UDim2.fromOffset(130, 38), "📖 도감", GREY, 18),
}
local summary = text(menu, UDim2.fromOffset(296, 12), UDim2.fromOffset(230, 38), 15, rgb(206, 202, 220), Enum.TextXAlignment.Left)
local bestButton = button(menu, UDim2.new(1, -214, 0, 12), UDim2.fromOffset(152, 38), "좋은 순으로 배치", GREEN, 15)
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
empty.Text = "아직 광부가 없어요. 뽑기에서 광부를 영입해 보세요!"

local bagCards, bookCards = {}, {}
local current = "Bag"
local function workLayer()
	return Config.workLayer(get)
end

local function refresh()
	if not menu.Visible then
		return
	end
	for name, page in pages do
		page.Visible = name == current
		tabs[name].BackgroundColor3 = name == current and BLUE or GREY
	end
	bestButton.Visible = current == "Bag"
	local slots, working, kinds = Config.minerSlots(math.max(1, get("MinerSlots"))), 0, 0
	for id in Config.Miners do
		working += get("E" .. id)
		kinds += get("M" .. id) > 0 and 1 or 0
	end
	empty.Visible = current == "Bag" and kinds == 0
	if current == "Bag" then
		summary.Text = `일하는 광부 {working}/{slots}명`
		local layer = workLayer()
		for id in Config.Miners do
			local have, busy = get("M" .. id), get("E" .. id)
			local card = bagCards[id]
			if have > 0 and not card then
				card = { frame = makeCard(pages.Bag, 1000 - math.floor(Config.minerValue(id) * 5), id, UDim2.fromOffset(136, 168), false) }
				card.income = text(card.frame, UDim2.fromOffset(8, 6), UDim2.fromOffset(100, 16), 12, rgb(150, 236, 164), Enum.TextXAlignment.Left)
				card.minus = button(card.frame, UDim2.new(0, 7, 1, -38), UDim2.fromOffset(34, 31), "-", RED, 22)
				card.count = text(card.frame, UDim2.new(0, 41, 1, -38), UDim2.new(1, -82, 0, 31), 16)
				card.plus = button(card.frame, UDim2.new(1, -41, 1, -38), UDim2.fromOffset(34, 31), "+", GREEN, 22)
				card.minus.Activated:Connect(function()
					remotes.Hire:FireServer("Unequip", id)
				end)
				card.plus.Activated:Connect(function()
					remotes.Hire:FireServer("Equip", id)
				end)
				bagCards[id] = card
			end
			if card then
				card.frame.Visible = have > 0
				card.income.Text = "+" .. Config.format(Config.minerPay(layer, id))
				card.count.Text = `{busy}/{have}`
				card.minus.BackgroundColor3 = busy > 0 and RED or GREY
				card.plus.BackgroundColor3 = busy < have and working < slots and GREEN or GREY
			end
		end
	else
		summary.Text = `모은 광부 {kinds}/{#Config.Miners}`
		for id, info in Config.Miners do
			local known = get("M" .. id) > 0
			local card = bookCards[id]
			if not card or card.known ~= known then
				if card then
					card.frame:Destroy()
				end
				card = { known = known, frame = makeCard(pages.Book, id, id, UDim2.fromOffset(136, 168), not known) }
				local grade = Config.Grades[info.grade]
				text(card.frame, UDim2.new(0, 0, 1, -34), UDim2.new(1, 0, 0, 24), 15, known and grade.color or grade.color:Lerp(DARK, 0.35)).Text = grade.name
				bookCards[id] = card
			end
		end
	end
end

player.PlayerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if player.PlayerGui:GetAttribute("OpenMenu") ~= "Miner" then
		menu.Visible = false
	end
end)

local function open(name)
	if menu.Visible and current == name then
		menu.Visible = false
		return
	end
	current = name
	menu.Visible = true
	player.PlayerGui:SetAttribute("OpenMenu", "Miner")
	refresh()
end
for name, tab in tabs do
	tab.Activated:Connect(function()
		current = name
		refresh()
	end)
end
close.Activated:Connect(function()
	menu.Visible = false
end)
bestButton.Activated:Connect(function()
	remotes.Hire:FireServer("Best")
end)
ReplicatedStorage:WaitForChild("OpenMinerMenu").Event:Connect(open)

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

-- 왼쪽 버튼. 광부가 열리기 전에는 보이지 않는다
local bagButton = button(gui, UDim2.fromOffset(16, 276), UDim2.fromOffset(110, 40), "🎒 광부", BLUE, 17)
local bookButton = button(gui, UDim2.fromOffset(136, 276), UDim2.fromOffset(110, 40), "📖 도감", rgb(150, 100, 60), 17)
bagButton.Activated:Connect(function()
	open("Bag")
end)
bookButton.Activated:Connect(function()
	open("Book")
end)
local function unlock()
	local on = plot:GetAttribute("HireOpen") == true
	bagButton.Visible, bookButton.Visible = on, on
end
plot:GetAttributeChangedSignal("HireOpen"):Connect(unlock)
unlock()

---------------------------------------------------------------- 매 프레임
RunService.PreRender:Connect(function()
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	-- 사거나 다시 뽑기 전까지는 멀리 가도 그대로 서 있다. 멀리 있을 때는 손 흔들기만 쉰다
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for _, stage in stages do
	for _, one in stage.standing do
		if one.settled and (one.to.Position - eye).Magnitude > 120 then
			continue
		end
		local a = math.clamp((now - one.start) / 0.45, 0, 1)
		one.settled = a == 1
		local base = one.from:Lerp(one.to, a) + Vector3.new(0, math.sin(a * math.pi) * 4, 0)
		local wave = math.sin(now * 5 + one.phase)
		Looks.frames(one.list, base, function(limb)
			return limb == "LeftArm" and CFrame.Angles(2.7, 0, wave * 0.25) or limb == "RightArm" and CFrame.Angles(0.5, 0, 0) or nil
		end, one.frames)
		workspace:BulkMoveTo(one.parts, one.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	end
end)
