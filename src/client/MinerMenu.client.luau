-- 뽑기 연출과 구매, 광부 가방, 광부 도감
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("MinerLooks"))
local makeBookBar = require(ReplicatedStorage:WaitForChild("BookBar"))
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

---------------------------------------------------------------- 뽑기: 소환문에서 나온 광부를 가리켜서 산다
local world = Instance.new("Folder")
world.Name = "MinerOffers"
world.Parent = workspace
local stages = {} -- [개인 공간] = { owner, standing = { [번호] = 무대에 서 있는 광부 }, number = 뽑기 번호 }

-- 구매 버튼: 마우스로 가리킨 광부(없으면 가장 가까운 광부) 앞에 뜬다. 버튼을 한 번 누르거나 E 키를 잠깐 누르면 산다
local promptGuis = {}
local buyOf = {} -- [prompt] = 사는 함수
local overButton = false -- 마우스가 구매 버튼 위에 있는지
local buyGui = Instance.new("ScreenGui")
buyGui.Name = "BuyGui"
buyGui.IgnoreGuiInset = true
buyGui.ResetOnSpawn = false
buyGui.DisplayOrder = 2 -- 가방과 도감 창보다 뒤
buyGui.Parent = player.PlayerGui
local function showBuy(prompt, inputType)
	local pop = Instance.new("Frame")
	pop.Name = "BuyButton"
	pop.BackgroundTransparency = 1
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Size = UDim2.fromOffset(math.max(200, 90 + utf8.len(prompt.ActionText) * 11), 60)
	local function place()
		local at, seen = workspace.CurrentCamera:WorldToViewportPoint(prompt.Parent.Position)
		pop.Position = UDim2.fromOffset(at.X, at.Y)
		pop.Visible = seen
	end
	place()
	local follow = RunService.PreRender:Connect(place)
	local b = button(pop, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4), "", get("Cash") >= (prompt:GetAttribute("Price") or 0) and GREEN or RED, 20)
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
	local renamed = prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		label.Text = key .. prompt.ActionText
	end)
	label.ZIndex = 2
	b.Activated:Connect(function()
		if buyOf[prompt] then
			buyOf[prompt]()
		else -- 광부가 아닌 버튼(재련, 연구소 등)은 키를 누른 것처럼 처리한다
			prompt:InputHoldBegin()
			task.delay(prompt.HoldDuration + 0.05, prompt.InputHoldEnd, prompt)
		end
	end)
	b.MouseEnter:Connect(function()
		overButton = true
	end)
	b.MouseLeave:Connect(function()
		overButton = false
	end)
	local began = prompt.PromptButtonHoldBegan:Connect(function()
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	end)
	local ended = prompt.PromptButtonHoldEnded:Connect(function()
		TweenService:Create(fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(0, 1) }):Play()
	end)
	pop.Parent = buyGui
	promptGuis[prompt] = function()
		follow:Disconnect()
		renamed:Disconnect()
		began:Disconnect()
		ended:Disconnect()
		pop:Destroy()
		overButton = false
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
		buyOf[one.prompt] = nil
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

-- 소환문의 움직이는 부분. 모습은 각자 화면에서만 바꾼다
local BLACK = Color3.new()
local CENTER = CFrame.new(0, 0, -16) -- 무대 가운데(개인 공간 좌표)
local function gateOf(stage)
	if stage.gate then
		return stage.gate
	end
	local model = stage.owner:WaitForChild("RollStage", 10)
	local origin = stage.owner:GetAttribute("Origin")
	if not model or not origin then
		return nil
	end
	local gate = {
		origin = origin, model = model, crystals = {}, lit = 0, spin = 0.25, angle = 0,
		left = model:WaitForChild("DoorL"), right = model:WaitForChild("DoorR"), gear = model:WaitForChild("GateGear"),
		portal = model:WaitForChild("Portal"), core = model:WaitForChild("Core"),
	}
	gate.leftHome, gate.rightHome, gate.gearHome = gate.left:GetPivot(), gate.right:GetPivot(), gate.gear:GetPivot()
	gate.portalColor, gate.coreColor = gate.portal.Color, gate.core.Color
	for grade in Config.Grades do
		gate.crystals[grade] = model:WaitForChild("Crystal" .. grade)
	end
	local light = Instance.new("PointLight")
	light.Range, light.Brightness = 45, 0
	light.Parent = gate.core
	gate.light = light
	stage.gate = gate
	return gate
end
-- 등급 기둥을 1부터 grade까지 켠다
local function lightUp(gate, grade)
	gate.lit = grade
	for i, crystal in gate.crystals do
		local on = i <= grade
		local color = Config.Grades[i].color
		crystal.Material = on and Enum.Material.Neon or Enum.Material.Glass
		crystal.Color = color:Lerp(BLACK, on and 0.3 or 0.55)
	end
end
local function setDoors(gate, open)
	local slide = 7.6 * open
	gate.left:PivotTo(gate.leftHome * CFrame.new(-slide, 0, 0))
	gate.right:PivotTo(gate.rightHome * CFrame.new(slide, 0, 0))
end
local function setPortal(gate, color)
	gate.portal.Material = color and Enum.Material.Neon or Enum.Material.SmoothPlastic
	gate.portal.Color = color and color:Lerp(BLACK, 0.45) or gate.portalColor
	gate.core.Material = color and Enum.Material.Neon or Enum.Material.Glass
	gate.core.Color = color and color:Lerp(BLACK, 0.25) or gate.coreColor
	gate.light.Color = color or Color3.new(1, 1, 1)
	gate.light.Brightness = color and 1.4 or 0
end
-- 소리: 문이 열릴 때 돌이 살짝 밀리고, 광부가 나올 때 등급에 맞는 종소리가 한 번 울린다
local function play(id, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = volume
	sound.Parent = gui
	sound:Play()
	task.delay(6, sound.Destroy, sound)
end
-- 바닥을 따라 퍼지는 빛 고리
local function wave(at, color, size, time)
	local ring = effectPart(Vector3.new(0.3, 4, 4), at * CFrame.Angles(0, 0, math.rad(90)), color:Lerp(BLACK, 0.2))
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.Transparency = 0.3
	TweenService:Create(ring, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, size, size), Transparency = 1 }):Play()
	task.delay(time, ring.Destroy, ring)
end

-- list의 0은 이미 팔린 자리. animate가 false면(나중에 들어온 사람) 연출 없이 세워 둔다
local function onRoll(stage, list, animate)
	local owner, number = stage.owner, stage.number
	clearOffer(stage)
	local gate = gateOf(stage)
	if not gate or stage.number ~= number then
		return
	end
	local best = 1
	for _, miner in list do
		if miner > 0 then
			best = math.max(best, Config.Miners[miner].grade)
		end
	end
	local mine = owner == plot
	local base = gate.origin * CENTER
	local door = gate.origin * CFrame.new(0, 1.6, 0)
	local color = Config.Grades[best].color
	local near = (workspace.CurrentCamera.CFrame.Position - base.Position).Magnitude < 160
	setDoors(gate, 0)
	setPortal(gate, nil)
	if animate and near then
		-- 1. 등급 기둥이 하나씩 켜지고 톱니가 빨라진다
		lightUp(gate, 0)
		for grade = 1, best do
			lightUp(gate, grade)
			gate.spin = 1 + grade * 0.9
			setPortal(gate, Config.Grades[grade].color)
			gate.light.Brightness = 0.4
			task.wait(0.07 + 0.05 * (grade / best) ^ 2 + (grade == best and 0.22 or 0))
			if stage.number ~= number then
				return
			end
		end
		-- 2. 문이 열리며 그 등급의 빛이 쏟아진다
		setPortal(gate, color)
		wave(base * CFrame.new(0, 1.9, 0), color, 34, 0.7)
		burst(door * CFrame.new(0, 6, -2), color, 6 + best * 3)
		if mine then
			play(9118691958, 0.12)
			play(best >= 5 and 9119447936 or 9116395089, best >= 5 and 0.45 or 0.3)
		end
		if best >= 6 then
			local beam = effectPart(Vector3.new(120, 11, 11), base * CFrame.new(0, 60, 0) * CFrame.Angles(0, 0, math.rad(90)), color:Lerp(BLACK, 0.2))
			beam.Shape = Enum.PartType.Cylinder
			beam.Anchored = true
			beam.Transparency = 0.5
			TweenService:Create(beam, TweenInfo.new(1.1 + best * 0.15), { Transparency = 1, Size = Vector3.new(120, 1, 1) }):Play()
			task.delay(2.8, beam.Destroy, beam)
		end
		if best >= 8 then
			for k = 1, 3 do
				task.delay(k * 0.22, wave, base * CFrame.new(0, 2 + k * 5, 0), color, 26 + k * 6, 0.9)
			end
		end
		local start = os.clock()
		while os.clock() - start < 0.32 and stage.number == number do
			local a = (os.clock() - start) / 0.32
			setDoors(gate, 1 - (1 - a) ^ 3)
			RunService.PreRender:Wait()
		end
		if stage.number ~= number then
			return
		end
		setDoors(gate, 1)
		-- 광부가 다 나오면 문을 닫는다
		task.delay(1.1, function()
			local closing = os.clock()
			while stage.number == number and os.clock() - closing < 0.5 do
				setDoors(gate, 1 - ((os.clock() - closing) / 0.5) ^ 2)
				RunService.PreRender:Wait()
			end
			if stage.number == number then
				setDoors(gate, 0)
				setPortal(gate, nil)
				gate.core.Material, gate.core.Color = Enum.Material.Neon, color:Lerp(BLACK, 0.4)
				gate.spin = 0.25
			end
		end)
	else
		lightUp(gate, best)
	end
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
		-- 뽑기 버튼 바로 앞에 한 줄로 나란히 서서 플레이어를 본다
		local k = i - (count + 1) / 2
		local spot = base * CFrame.new(k * 4.5, 1.7, -11.2 + k * k * 0.6)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuyPrompt"
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ObjectText = info.name
		prompt.HoldDuration = 0.35 -- 지나가다 실수로 사지 않게 잠깐 눌러야 한다
		prompt.MaxActivationDistance = 45 -- 어느 광부의 버튼을 띄울지는 아래 '고르기'에서 정한다
		prompt.Enabled = false
		prompt:SetAttribute("Price", info.price)
		prompt.RequiresLineOfSight = false
		if mine then
			prompt.ActionText = `구매  💰 {Config.format(info.price)}`
		else
			-- 남의 뽑기: 로벅스를 내고, 광부 값은 가진 돈으로 낸다
			prompt.ActionText = `영입  R$ {Config.StealProducts[info.grade].robux} + 💰 {Config.format(info.price)}`
		end
		local function buy()
			if mine then
				remotes.Hire:FireServer("Buy", i)
			else
				remotes.Hire:FireServer("Steal", { owner = owner:GetAttribute("OwnerId"), index = i })
			end
		end
		buyOf[prompt] = buy
		prompt.Triggered:Connect(buy)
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
			model = model, prompt = prompt, parts = parts, list = look, frames = {}, start = animate and near and os.clock() + (i - 1) * 0.13 or 0, phase = i, color = Config.Grades[info.grade].color,
			from = door, to = spot,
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
					buyOf[one.prompt] = nil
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
	task.spawn(function()
		gateOf(stages[owner])
	end)
end

---------------------------------------------------------------- 고르기: 마우스로 가리킨 광부에게 구매 버튼을 띄운다
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local glow = Instance.new("Highlight")
glow.FillColor = WHITE
glow.FillTransparency = 0.85
glow.OutlineColor = WHITE
glow.Enabled = false
glow.Parent = world
local chosen, tapped, leftAt = nil, nil, 0

-- 화면의 한 점이 가리키는 광부. 몸과 머리 위 이름표까지 넉넉하게 잡는다
local function minerAt(x, y)
	local ray = workspace.CurrentCamera:ViewportPointToRay(x, y)
	local found, best = nil, 2.1
	for _, stage in stages do
		for _, one in stage.standing do
			if one.settled and (one.to.Position - ray.Origin).Magnitude < 90 then
				for _, high in { 0.8, 2.6, 4.4, 6.2, 7.8 } do
					local offset = one.to.Position + Vector3.new(0, high, 0) - ray.Origin
					local along = offset:Dot(ray.Direction)
					local gap = (offset - ray.Direction * along).Magnitude
					if along > 0 and gap < best then
						found, best = one, gap
					end
				end
			end
		end
	end
	return found
end
-- 다른 화면(가방, 도감, 버튼)이 마우스를 가리고 있는지
local function covered(x, y)
	local inset = GuiService:GetGuiInset()
	for _, object in player.PlayerGui:GetGuiObjectsAtPosition(x - inset.X, y - inset.Y) do
		if object:IsA("GuiButton") or object.Active then
			return true
		end
	end
	return false
end
local function alive(one)
	return one ~= nil and buyOf[one.prompt] ~= nil
end
local function choose()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local function reach(one)
		return (one.to.Position - root.Position).Magnitude < 43
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		if overButton and alive(chosen) then
			return chosen
		end
		local mouse = UserInputService:GetMouseLocation()
		local one = minerAt(mouse.X, mouse.Y)
		if one and reach(one) and not covered(mouse.X, mouse.Y) then
			leftAt = os.clock()
			return one, true
		elseif alive(chosen) and glow.Enabled and os.clock() - leftAt < 0.35 and reach(chosen) then
			return chosen, true -- 버튼으로 옮겨 가는 동안 바로 사라지지 않게
		end
	elseif alive(tapped) and reach(tapped) then
		return tapped, true
	end
	-- 가리킨 광부가 없으면 가까이 있는 광부
	local found, best = nil, 13
	for _, stage in stages do
		for _, one in stage.standing do
			local far = (one.to.Position - root.Position).Magnitude
			if one.settled and far < best then
				found, best = one, far
			end
		end
	end
	return found, false
end
UserInputService.TouchTapInWorld:Connect(function(at, processed)
	if not processed then
		tapped = minerAt(at.X, at.Y)
	end
end)
RunService.Heartbeat:Connect(function()
	local one, pointed = choose()
	if one ~= chosen then
		if alive(chosen) then
			chosen.prompt.Enabled = false
		end
		chosen = one
		if one then
			one.prompt.Enabled = true
		end
	end
	if pointed ~= nil or not one then
		glow.Enabled = pointed == true
	end
	glow.Adornee = one and one.model or nil
end)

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
-- 도감 위쪽의 보너스 막대
pages.Book.Position, pages.Book.Size = UDim2.fromOffset(14, 150), UDim2.new(1, -20, 1, -160)
local drawBookBar = makeBookBar(pages.Book.Parent, "Miner", UDim2.fromOffset(16, 58), 728)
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
	menu.BookBar.Visible = current == "Book"
	drawBookBar(get)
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
				card.income.Text = "+" .. Config.format(Config.minerPay(layer, id) * (1 + get("BookMiner")))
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
local bagButton = button(gui, UDim2.fromOffset(16, 226), UDim2.fromOffset(110, 40), "🎒 광부", BLUE, 17)
local bookButton = button(gui, UDim2.fromOffset(136, 226), UDim2.fromOffset(110, 40), "📖 도감", rgb(150, 100, 60), 17)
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
RunService.PreRender:Connect(function(dt)
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	-- 사거나 다시 뽑기 전까지는 멀리 가도 그대로 서 있다. 멀리 있을 때는 손 흔들기만 쉰다
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for _, stage in stages do
	local gate = stage.gate
	if gate and (gate.origin.Position - eye).Magnitude < 130 then
		gate.angle += dt * gate.spin
		gate.gear:PivotTo(gate.gearHome * CFrame.Angles(gate.angle, 0, 0))
	end
	for _, one in stage.standing do
		if one.settled and (one.to.Position - eye).Magnitude > 120 then
			continue
		end
		local a = math.clamp((now - one.start) / 0.5, 0, 1)
		if a == 1 and not one.settled and one.start > 0 then
			wave(one.to * CFrame.new(0, 0.2, 0), one.color, 9, 0.45)
		end
		one.settled = a == 1
		local base = one.from:Lerp(one.to, a) + Vector3.new(0, math.sin(a * math.pi) * 6, 0)
		local wave = math.sin(now * 5 + one.phase)
		Looks.frames(one.list, base, function(limb)
			return limb == "LeftArm" and CFrame.Angles(2.7, 0, wave * 0.25) or limb == "RightArm" and CFrame.Angles(0.5, 0, 0) or nil
		end, one.frames)
		workspace:BulkMoveTo(one.parts, one.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	end
end)
