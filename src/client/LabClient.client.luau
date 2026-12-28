-- 화석 연구소 화면: 인큐베이터 세 대를 정면으로 보여 주고, 하나를 고르면 다가가서 화석을 넣는다
local Players = game:GetService("Players")
local PromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("AnimalLooks"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
while not player:GetAttribute("Plot") do
	task.wait()
end
local playerGui = player:WaitForChild("PlayerGui")

local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, PANEL, CARD, DEEP = Color3.new(1, 1, 1), rgb(20, 38, 48), rgb(30, 54, 66), rgb(10, 20, 28)
local GREEN, GREY, BLUE, GOLD = rgb(66, 168, 84), rgb(78, 92, 102), rgb(54, 140, 190), rgb(214, 158, 46)
local AQUA, SOFT = rgb(130, 236, 240), rgb(170, 194, 204)
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local function get(name)
	return player:GetAttribute(name) or 0
end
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
	corner(f, 10)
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
	corner(b, 9)
	b.Activated:Connect(onClick)
	return b
end
local function picture(parent, x, y, w, h, distance)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Position, view.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	view.Ambient, view.LightColor, view.LightDirection = rgb(150, 170, 180), rgb(240, 250, 255), V(-1, -1.4, -1)
	view.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.CFrame = CFrame.lookAt(V(0, 1.7, distance), V(0, 0, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

---------------------------------------------------------------- 틀
local lab = workspace:WaitForChild("ShopStreet"):WaitForChild("Lab")
local base = lab:GetAttribute("Origin") -- +X가 연구소 앞쪽
local centers = {}
for i = 1, Config.LabStands do
	local glass = lab:WaitForChild("Stand" .. i):WaitForChild("Glass")
	centers[i] = CFrame.new(glass.Position) * base.Rotation
end
local FRONT = CFrame.lookAt((base * CFrame.new(22, 11, 0)).Position, (base * CFrame.new(-6, 9.6, 0)).Position)
local function closeView(i)
	return CFrame.lookAt((centers[i] * CFrame.new(18.5, 1.2, 0)).Position, (centers[i] * CFrame.new(0, -1.6, 0)).Position)
end

local gui = Instance.new("ScreenGui")
gui.Name = "LabGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui
local function layer(anchor, position, w, h)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = anchor, position, UDim2.fromOffset(w, h)
	f.BackgroundTransparency = 1
	f.ZIndex = 5 -- 인큐베이터를 고르는 큰 버튼보다 앞
	f.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = f
	return f, scale
end
local scales = {}
local top, middleTop, leftSide, rightSide, bottom
-- 재련 화면과 똑같은 자리와 크기: 오른쪽 위에 돈과 닫기 버튼
local topScale
top, topScale = layer(Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 20), 1100, 600)
middleTop, scales[1] = layer(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 62), 460, 54)
leftSide, scales[2] = layer(Vector2.new(0, 0.5), UDim2.new(0, 24, 0.5, 46), 312, 484)
rightSide, scales[3] = layer(Vector2.new(1, 0.5), UDim2.new(1, -24, 0.5, 46), 292, 484)
bottom, scales[4] = layer(Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -20), 440, 128)

local mode, chosen, fossil = "Front", 1, Config.FossilLayer -- mode: Front(세 대 보기), Close(한 대), Hatch(부화 연출)
local setOpen, refresh, show
-- 확대 중이면 세 대 보기로, 세 대 보기면 연구소로 돌아간다
local backButton = button(top, 1052, 0, 48, 44, "X", rgb(88, 74, 66), 20, function()
	if mode == "Close" then
		show("Front")
	else
		setOpen(false)
	end
end)
corner(backButton, 10)
local cashText = text(top, 700, 0, 330, 44, 24, rgb(150, 240, 150), RIGHT)
cashText.TextStrokeTransparency = 0.4
local titleBox = frame(middleTop, 0, 0, 460, 50, DEEP, 0.25)
local title = text(titleBox, 0, 0, 460, 50, 23, AQUA)
local toast = text(gui, 0, 0, 0, 0, 22, WHITE)
toast.Position, toast.Size = UDim2.new(0, 0, 0.2, 0), UDim2.new(1, 0, 0, 30)
toast.TextStrokeTransparency, toast.TextTransparency = 1, 1
local TOAST = { Good = rgb(150, 235, 255), Bad = rgb(255, 150, 140) }
remotes.Notice.OnClientEvent:Connect(function(message, kind)
	if gui.Enabled then
		toast.Text, toast.TextColor3 = message, TOAST[kind] or WHITE
		toast.TextTransparency, toast.TextStrokeTransparency = 0, 0.3
		TweenService:Create(toast, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end)

---------------------------------------------------------------- 인큐베이터 상태
local function researchTime(id)
	return math.ceil(Config.ResearchTime[id] * (1 - 0.04 * get("JLab")))
end
local function stateOf(i)
	local id = get("R" .. i)
	local left = id > 0 and get("T" .. i) - workspace:GetServerTimeNow() or 0
	return id > 0 and (left > 0 and "Research" or "Ready") or i > math.max(1, get("LabSlots")) and "Locked" or "Empty", id, left
end

---------------------------------------------------------------- 정면: 인큐베이터를 눌러서 고른다
local picks = {}
for i = 1, Config.LabStands do
	local b = Instance.new("TextButton")
	b.BackgroundColor3, b.BackgroundTransparency = AQUA, 1
	b.AutoButtonColor, b.Text = false, ""
	b.Parent = gui
	corner(b, 18)
	local stroke = outline(b, AQUA, 4)
	stroke.Transparency = 1
	local card, scale = layer(Vector2.new(0.5, 0), UDim2.new(), 230, 74)
	local back = frame(card, 0, 0, 230, 74, DEEP, 0.15)
	outline(back, AQUA, 2)
	picks[i] = { button = b, card = card, scale = scale, name = text(back, 0, 6, 230, 30, 20, WHITE, CENTER, `{i}번 인큐베이터`), status = text(back, 0, 37, 230, 28, 17, SOFT) }
	b.MouseEnter:Connect(function()
		stroke.Transparency, b.BackgroundTransparency = 0, 0.88
	end)
	b.MouseLeave:Connect(function()
		stroke.Transparency, b.BackgroundTransparency = 1, 1
	end)
	b.Activated:Connect(function()
		stroke.Transparency, b.BackgroundTransparency = 1, 1
		show("Close", i)
	end)
end

---------------------------------------------------------------- 클로즈업 왼쪽: 화석 인벤토리
local shelf = frame(leftSide, 0, 0, 312, 484, DEEP, 0.18)
outline(shelf, rgb(70, 130, 140), 2)
text(shelf, 16, 8, 200, 32, 20, WHITE, LEFT, "🦴 내 화석")
local fossils = {}
for id = Config.FossilLayer, #Config.Layers do
	local info = Config.Layers[id]
	local row = button(shelf, 10, 44 + (id - Config.FossilLayer) * 62, 292, 57, "", CARD, 14, function()
		fossil = id
		refresh()
	end)
	local view = picture(row, 4, 0, 72, 57, 6.4)
	local model = Looks.fossil()
	model.PrimaryPart.Color = info.color
	model:PivotTo(CFrame.Angles(0.55, 0.5, 0))
	model.Parent = view
	text(row, 84, 6, 120, 24, 17, info.color:Lerp(WHITE, 0.45), LEFT, info.name)
	fossils[id] = { row = row, view = view, stroke = outline(row, GREY, 1), time = text(row, 84, 30, 120, 20, 13, SOFT, LEFT), count = text(row, 200, 0, 80, 57, 22, WHITE, RIGHT) }
end

---------------------------------------------------------------- 클로즈업 오른쪽: 고른 화석의 확률
local odds = frame(rightSide, 0, 0, 292, 484, DEEP, 0.18)
outline(odds, rgb(70, 130, 140), 2)
local oddTitle = text(odds, 16, 8, 260, 32, 20, WHITE, LEFT)
text(odds, 16, 36, 260, 20, 13, SOFT, LEFT, "태어날 동물의 등급 확률")
local oddRows = {}
for grade, info in Config.Grades do
	local row = frame(odds, 12, 0, 268, 34, CARD)
	local bar = frame(row, 0, 0, 0, 34, info.color:Lerp(Color3.new(), 0.5))
	text(row, 12, 0, 80, 34, 16, info.color, LEFT, info.name)
	oddRows[grade] = { row = row, bar = bar, chance = text(row, 120, 0, 136, 34, 16, WHITE, RIGHT) }
end
local sizeHint = text(odds, 14, 448, 264, 28, 12, SOFT, CENTER, "📏 크기는 60~300%, 클수록 효과가 좋아요")

---------------------------------------------------------------- 클로즈업 아래: 상태와 버튼
local panel = frame(bottom, 0, 0, 440, 128, DEEP, 0.12)
outline(panel, AQUA, 2)
local status = text(panel, 0, 8, 440, 30, 18, WHITE)
local track = frame(panel, 30, 42, 380, 10, rgb(4, 10, 14))
local fill = frame(track, 0, 0, 0, 10, AQUA)
local action = button(panel, 30, 64, 380, 52, "", GREEN, 21, function()
	local state = stateOf(chosen)
	if state == "Empty" then
		remotes.Animal:FireServer("Research", { chosen, fossil })
	elseif state == "Locked" then
		remotes.Animal:FireServer("Incubator")
	elseif state == "Ready" then
		remotes.Animal:FireServer("Hatch", chosen)
	end
end)

function refresh()
	if not gui.Enabled then
		return
	end
	cashText.Text = "💰 " .. Config.format(get("Cash"))
	local front, close = mode == "Front", mode == "Close"
	top.Visible, middleTop.Visible = mode ~= "Hatch", mode ~= "Hatch"
	leftSide.Visible, rightSide.Visible, bottom.Visible = close, close, close
	title.Text = front and "🧬 인큐베이터를 골라 주세요" or `🧬 {chosen}번 인큐베이터`
	for i, pick in picks do
		local state, id, left = stateOf(i)
		pick.button.Visible, pick.card.Visible = front, front
		pick.status.Text = state == "Locked" and `🔒 잠김  💰 {Config.format(Config.LabCosts[i - 1])}` or state == "Empty" and "비어 있어요" or state == "Research" and `{Config.Layers[id].name} 화석  ⏳ {Config.clock(left)}` or "🥚 부화 준비 완료!"
		pick.status.TextColor3 = state == "Ready" and rgb(255, 220, 110) or SOFT
	end
	if not close then
		return
	end
	for id, row in fossils do
		local count = get("F" .. id)
		row.count.Text = count .. "개"
		row.count.TextColor3 = count > 0 and WHITE or rgb(108, 128, 138)
		row.time.Text = `⏳ {Config.clock(researchTime(id))}`
		row.view.ImageTransparency = count > 0 and 0 or 0.6
		row.stroke.Color, row.stroke.Thickness = id == fossil and AQUA or GREY, id == fossil and 3 or 1
		row.row.BackgroundColor3 = id == fossil and rgb(38, 82, 96) or CARD
	end
	local state, id, left = stateOf(chosen)
	-- 연구 중이거나 알이 있으면 그 화석의 확률을 보여 준다
	local shown = id > 0 and id or fossil
	oddTitle.Text = `{Config.Layers[shown].name} 화석`
	local line = 0
	for grade, chance in Config.FossilGrades[shown] do
		local row = oddRows[grade]
		row.row.Visible = chance > 0
		if chance > 0 then
			row.row.Position = UDim2.fromOffset(12, 62 + line * 38)
			row.bar.Size = UDim2.fromScale(math.max(0.05, chance / 100), 1)
			row.chance.Text = string.format("%g%%", chance)
			line += 1
		end
	end
	track.Visible = id > 0
	if state == "Research" then
		status.Text = `{Config.Layers[id].name} 화석 연구 중   ⏳ {Config.clock(left)}`
		fill.Size = UDim2.fromScale(math.clamp(1 - left / researchTime(id), 0.02, 1), 1)
		action.Text, action.BackgroundColor3 = "연구 중...", GREY
	elseif state == "Ready" then
		status.Text = "알이 깨어나려고 해요!"
		fill.Size = UDim2.fromScale(1, 1)
		action.Text, action.BackgroundColor3 = "🥚 부화시키기", GOLD
	elseif state == "Locked" then
		local cost, next = Config.LabCosts[chosen - 1], chosen == math.max(1, get("LabSlots")) + 1
		status.Text = next and "열면 화석을 하나 더 연구할 수 있어요" or `{chosen - 1}번 인큐베이터를 먼저 열어 주세요`
		action.Text = `🔓 인큐베이터 열기   💰 {Config.format(cost)}`
		action.BackgroundColor3 = next and get("Cash") >= cost and GREEN or GREY
	else
		local have = get("F" .. fossil) > 0
		status.Text = have and `{Config.Layers[fossil].name} 화석을 넣을까요?` or "왼쪽에서 가지고 있는 화석을 골라 주세요"
		action.Text, action.BackgroundColor3 = have and "⬇ 화석 넣기" or "이 화석이 없어요", have and GREEN or GREY
	end
end

---------------------------------------------------------------- 카메라
local camera = workspace.CurrentCamera
local from, goal, started = nil, nil, 0
local function moveTo(frame)
	from, goal, started = camera.CFrame, frame, os.clock()
end
function show(name, i)
	mode, chosen = name, i or chosen
	if name == "Close" then
		-- 가진 화석 중 가장 깊은 층의 것을 먼저 보여 준다
		if get("F" .. fossil) == 0 then
			for id = #Config.Layers, Config.FossilLayer, -1 do
				if get("F" .. id) > 0 then
					fossil = id
					break
				end
			end
		end
	end
	moveTo(name == "Front" and FRONT or closeView(chosen))
	refresh()
end

---------------------------------------------------------------- 열고 닫기
local hidden = {} -- 보는 동안 꺼 둔 다른 화면
local seeThrough = {} -- 카메라를 가리지 않게 숨긴 캐릭터 조각
-- 보는 동안 내 캐릭터가 걸어가지 않게 붙잡아 둔다
local function hold(on)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = on
	end
end
local openedAt
function setOpen(on)
	if gui.Enabled == on then
		return
	end
	gui.Enabled = on
	PromptService.Enabled = not on
	playerGui:SetAttribute("LabView", on or nil)
	if on then
		openedAt = player.Character and player.Character:GetPivot().Position
		playerGui:SetAttribute("OpenMenu", "Lab")
		for _, other in playerGui:GetChildren() do
			if other:IsA("ScreenGui") and other ~= gui and other.Enabled and other.Name ~= "TouchGui" then
				hidden[other] = true
				other.Enabled = false
			end
		end
		hold(true)
		camera.CameraType = Enum.CameraType.Scriptable
		show("Front")
	else
		for other in hidden do
			other.Enabled = true
		end
		table.clear(hidden)
		for part in seeThrough do
			part.LocalTransparencyModifier = 0
		end
		table.clear(seeThrough)
		hold(false)
		camera.CameraType = Enum.CameraType.Custom
	end
end
playerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if gui.Enabled and playerGui:GetAttribute("OpenMenu") ~= "Lab" then
		setOpen(false)
	end
end)
ReplicatedStorage:WaitForChild("OpenLab").Event:Connect(function()
	setOpen(true)
end)
-- 부화하는 동안은 버튼을 치우고 알을 크게 보여 준다
remotes.Animal.OnClientEvent:Connect(function(i)
	if not gui.Enabled then
		return
	end
	local animalGui = playerGui:FindFirstChild("AnimalGui")
	show("Hatch", i)
	if animalGui then
		animalGui.Enabled = true -- 결과 카드가 여기에 뜬다
	end
	task.wait(5.6)
	if gui.Enabled and mode == "Hatch" then
		if animalGui then
			animalGui.Enabled = false
		end
		show("Close", i)
	end
end)
player.CharacterAdded:Connect(function()
	setOpen(false)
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
local nextTick = 0
RunService:BindToRenderStep("LabView", Enum.RenderPriority.Camera.Value + 1, function()
	if not gui.Enabled then
		return
	end
	local size, now = camera.ViewportSize, os.clock()
	local s = math.clamp(math.min(size.Y / 660, size.X / 1120), 0.45, 1.6)
	for _, scale in scales do
		scale.Scale = s
	end
	topScale.Scale = math.max(0.3, math.min(size.X / 1140, (size.Y - 40) / 634))
	local a = math.min(1, (now - started) / 0.6)
	a = a * a * (3 - 2 * a)
	camera.FieldOfView = 50
	camera.CFrame = from:Lerp(goal, a) * CFrame.new(math.sin(now * 0.6) * 0.12, math.sin(now * 0.8) * 0.08, 0)
	if mode == "Front" then
		-- 버튼을 인큐베이터 위치에 맞춘다
		for i, pick in picks do
			local low = camera:WorldToViewportPoint((centers[i] * CFrame.new(5, -8.6, 0)).Position)
			local high = camera:WorldToViewportPoint((centers[i] * CFrame.new(0, 10, 0)).Position)
			local side = camera:WorldToViewportPoint((centers[i] * CFrame.new(3, 0, 7.2)).Position)
			local middle = camera:WorldToViewportPoint((centers[i] * CFrame.new(3, 0, 0)).Position)
			local half = math.abs(side.X - middle.X)
			pick.button.Position, pick.button.Size = UDim2.fromOffset(middle.X - half, high.Y), UDim2.fromOffset(half * 2, low.Y - high.Y)
			pick.card.Position = UDim2.fromOffset(middle.X, math.min(low.Y + 8, size.Y - 80 * s))
			pick.scale.Scale = s
		end
	end
	-- 앞에 서 있는 캐릭터는 내 화면에서만 숨긴다
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if character and (character:GetPivot().Position - base.Position).Magnitude < 60 then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 1
					seeThrough[part] = true
				end
			end
		end
	end
	if now > nextTick then
		nextTick = now + 0.25
		refresh()
	end
	local character = player.Character
	if not character or not openedAt or (character:GetPivot().Position - openedAt).Magnitude > 25 then
		setOpen(false)
	end
end)
