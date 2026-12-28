-- 조준, 휘두르기, 손맛 효과, 떨어지는 광물, 화면 UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local mineAction = ReplicatedStorage:WaitForChild("MineContext"):WaitForChild("Mine")
while not player:GetAttribute("Plot") do
	task.wait()
end
local Map = require(ReplicatedStorage:WaitForChild("MineMap"))
local Field = require(script.Parent:WaitForChild("MineField"))

local effects = Instance.new("Folder")
effects.Name = "MineEffects"
effects.Parent = workspace

---------------------------------------------------------------- UI 도구
local gui = Instance.new("ScreenGui")
gui.Name = "MineGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
scale.Parent = gui

local DARK = Color3.fromRGB(28, 26, 38)
local WHITE = Color3.new(1, 1, 1)

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function frame(parent, position, size, color, transparency)
	local f = Instance.new("Frame")
	f.Position = position
	f.Size = size
	f.BackgroundColor3 = color or DARK
	f.BackgroundTransparency = transparency or 0.15
	f.BorderSizePixel = 0
	f.Parent = parent
	corner(f, 12)
	return f
end

local function text(parent, position, size, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = position
	l.Size = size
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextColor3 = color or WHITE
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Text = ""
	l.Parent = parent
	return l
end

local function button(parent, position, size, label, color, textSize)
	local b = Instance.new("TextButton")
	b.Position = position
	b.Size = size
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextSize = textSize or 18
	b.TextColor3 = WHITE
	b.Text = label
	b.Parent = parent
	corner(b, 10)
	return b
end

---------------------------------------------------------------- 왼쪽 위: 돈, 가방, 깊이
local wallet = frame(gui, UDim2.fromOffset(16, 60), UDim2.fromOffset(230, 156))
local cashText = text(wallet, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 34), 28, Color3.fromRGB(140, 240, 150))
local bagText = text(wallet, UDim2.fromOffset(16, 44), UDim2.new(1, -32, 0, 20), 15)
local bagBack = frame(wallet, UDim2.fromOffset(16, 67), UDim2.new(1, -32, 0, 10), Color3.fromRGB(60, 58, 74), 0)
local bagFill = frame(bagBack, UDim2.new(), UDim2.fromScale(0, 1), Color3.fromRGB(255, 190, 80), 0)
local depthText = text(wallet, UDim2.fromOffset(16, 83), UDim2.new(1, -32, 0, 20), 15, Color3.fromRGB(170, 200, 255))

local powerText = text(wallet, UDim2.fromOffset(16, 107), UDim2.new(1, -32, 0, 20), 15, Color3.fromRGB(255, 170, 140))
local powerBack = frame(wallet, UDim2.fromOffset(16, 131), UDim2.new(1, -32, 0, 10), Color3.fromRGB(60, 58, 74), 0)
local powerFill = frame(powerBack, UDim2.new(), UDim2.fromScale(0, 1), Color3.fromRGB(255, 120, 90), 0)

-- 화면 위 가운데: 순간이동 버튼. 어디에 있든 항상 보이고, 지금 있는 곳은 하얀 테두리로 표시한다
local travel = Instance.new("Frame")
travel.AnchorPoint = Vector2.new(0.5, 0)
travel.Position = UDim2.new(0.5, 0, 0, 6)
travel.Size = UDim2.fromOffset(4 * 172 + 3 * 12, 62)
travel.BackgroundTransparency = 1
travel.Parent = gui
local travelScale = Instance.new("UIScale")
travelScale.Parent = travel
local travelButtons = {}
for i, info in {
	{ "Home", "🏠 내 공간", Color3.fromRGB(64, 140, 230), -1 },
	{ "Mine", "⛏️ 광산", Color3.fromRGB(196, 120, 44), -2 },
	{ "Smith", "⚒️ 대장간", Color3.fromRGB(176, 66, 44), -4 },
	{ "Street", "🏘️ 마을", Color3.fromRGB(150, 84, 160), -3 },
} do
	local b = button(travel, UDim2.fromOffset((i - 1) * 184, 0), UDim2.fromOffset(172, 58), info[2], info[3], 25)
	b.Font = Enum.Font.GothamBlack
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color, stroke.Thickness = info[3]:Lerp(Color3.new(), 0.45), 3
	stroke.Parent = b
	b.Activated:Connect(function()
		remotes.Lift:FireServer(info[4])
	end)
	travelButtons[info[1]] = { stroke = stroke, dark = stroke.Color }
end
local myPlace = workspace:WaitForChild("Plots"):WaitForChild(player:GetAttribute("Plot")):GetAttribute("Origin")

---------------------------------------------------------------- 엘리베이터 층 고르기
local liftMenu = frame(gui, UDim2.new(0.5, -140, 0.5, -234), UDim2.fromOffset(280, 58 + (#Config.Layers + 1) * 41), DARK, 0.08)
liftMenu.Visible = false
liftMenu.Active = true
text(liftMenu, UDim2.fromOffset(18, 10), UDim2.new(1, -70, 0, 30), 21).Text = "엘리베이터"
local closeButton = button(liftMenu, UDim2.new(1, -44, 0, 10), UDim2.fromOffset(32, 30), "X", Color3.fromRGB(96, 92, 108), 16)
closeButton.Activated:Connect(function()
	liftMenu.Visible = false
end)
local liftPanel -- 지금 이용 중인 엘리베이터의 조작판
local floorButtons = {}
local floors = { 0 }
for layer = 1, #Config.Layers do
	table.insert(floors, layer)
end
for i, layer in floors do
	local b = button(liftMenu, UDim2.fromOffset(16, 50 + (i - 1) * 41), UDim2.new(1, -32, 0, 36), "", Color3.fromRGB(64, 140, 230), 18)
	b.Activated:Connect(function()
		if liftPanel and liftPanel:GetAttribute("Layer") ~= layer and layer <= (player:GetAttribute("Deepest") or 1) then
			liftMenu.Visible = false
			remotes.Lift:FireServer(layer)
		end
	end)
	floorButtons[layer] = b
end

local function openLift(panel)
	liftPanel = panel
	for layer, b in floorButtons do
		local name = layer == 0 and "🏠 내 공간" or Config.Layers[layer].name .. (layer == 1 and " (입구)" or "")
		local here = panel:GetAttribute("Layer") == layer
		local open = layer <= (player:GetAttribute("Deepest") or 1)
		b.Text = here and name .. " (현재 층)" or (open and name or name .. " 🔒") .. (layer > 0 and `   💪{Config.format(Config.Layers[layer].need)}` or "")
		b.BackgroundColor3 = (here or not open) and Color3.fromRGB(70, 67, 82) or layer == 0 and Color3.fromRGB(64, 140, 230) or Config.Layers[layer].color:Lerp(Color3.new(0, 0, 0), 0.15)
	end
	liftMenu.Visible = true
end

-- 층마다 방 가운데에 있는 엘리베이터
for layer = 1, #Config.Layers do
	local panel = workspace:WaitForChild("Mine"):WaitForChild("Room" .. layer):WaitForChild("Elevator"):WaitForChild("Panel")
	panel:WaitForChild("ProximityPrompt").Triggered:Connect(function()
		openLift(panel)
	end)
end

local function get(name)
	return player:GetAttribute(name) or 0
end

local function refresh()
	local cash = get("Cash")
	cashText.Text = "💰 " .. Config.format(cash)
	local capacity = Config.capacity(math.max(1, get("Bag"))) + get("BuffBag")
	local count = get("BagCount")
	bagText.Text = `가방 {count}/{capacity}   ({Config.format(get("BagValue") * (1 + get("BuffMoney")))}원)`
	bagFill.Size = UDim2.fromScale(math.clamp(count / capacity, 0, 1), 1)
	bagFill.BackgroundColor3 = count >= capacity and Color3.fromRGB(240, 80, 80) or Color3.fromRGB(255, 190, 80)
	local power = math.max(1, get("Power"))
	local extra = get("BuffPower") + get("BookPower")
	local total = Config.format(Config.totalPower(get))
	local plus = extra > 0 and ` +{extra}` or ""
	if power >= Config.MaxPower then
		powerText.Text = `💪 힘 {total}   Lv.{power}{plus} 최대`
		powerFill.Size = UDim2.fromScale(1, 1)
	else
		local need = Config.xpNeeded(power)
		powerText.Text = `💪 힘 {total}   Lv.{power}{plus}  {math.floor(get("PowerXP") / need * 100)}%`
		powerFill.Size = UDim2.fromScale(math.clamp(get("PowerXP") / need, 0, 1), 1)
	end
end
player.AttributeChanged:Connect(refresh)
refresh()

---------------------------------------------------------------- 알림
local noticeText = text(gui, UDim2.new(0, 0, 0.2, 0), UDim2.new(1, 0, 0, 34), 24, WHITE, Enum.TextXAlignment.Center)
noticeText.TextStrokeTransparency = 1
noticeText.TextTransparency = 1
local NOTICE = { Good = Color3.fromRGB(150, 235, 255), Bad = Color3.fromRGB(255, 140, 130), Money = Color3.fromRGB(140, 240, 150), Lucky = Color3.fromRGB(255, 220, 90) }
remotes.Notice.OnClientEvent:Connect(function(message, kind)
	noticeText.Text = message
	noticeText.TextColor3 = NOTICE[kind] or WHITE
	noticeText.TextTransparency, noticeText.TextStrokeTransparency = 0, 0.3
	TweenService:Create(noticeText, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1.5), {
		TextTransparency = 1, TextStrokeTransparency = 1,
	}):Play()
end)

---------------------------------------------------------------- 조준
local marker = Instance.new("Part")
marker.Shape = Enum.PartType.Ball
marker.Material = Enum.Material.ForceField
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.CastShadow = false
local board = Instance.new("BillboardGui")
board.Size = UDim2.fromOffset(240, 22)
board.AlwaysOnTop = true
board.Adornee = marker
board.Parent = gui
local groundText = text(board, UDim2.new(), UDim2.fromScale(1, 1), 15, WHITE, Enum.TextXAlignment.Center)
groundText.TextStrokeTransparency = 0.3

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain, Field.folder }

local function rootPart()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

-- 내 갱도 안의 흙이나 돌이면 위치와 지층 번호를 돌려준다
local function checkHit(hit, root)
	if not hit or (hit.Position - root.Position).Magnitude > Config.Reach then
		return nil
	end
	local inside = hit.Position - hit.Normal * 0.8
	local layer = Field.layerOf(inside)
	return layer and inside or nil, layer
end

local function findTarget(root)
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 200, rayParams)
		-- 캐릭터 뒤쪽, 카메라 바로 앞의 천장이나 벽은 조준하지 않는다
		if hit and (hit.Position - ray.Origin).Magnitude < (root.Position - ray.Origin).Magnitude - 4 then
			return nil
		end
		return checkHit(hit, root)
	end
	-- 터치, 게임패드: 보는 방향 앞, 비스듬히 아래, 비스듬히 위, 발밑 순서로 찾는다
	local look = root.CFrame.LookVector
	for _, tilt in { -0.2, -0.7, 0.4, 0.9 } do
		local position, layer = checkHit(workspace:Raycast(root.Position, (look + Vector3.yAxis * tilt).Unit * 10, rayParams), root)
		if position then
			return position, layer
		end
	end
	return checkHit(workspace:Raycast(root.Position, Vector3.yAxis * -6, rayParams), root)
end

---------------------------------------------------------------- 손맛
local function debris(position, color, count, power)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.4 + math.random() * 0.6, 0.3 + math.random() * 0.4, 0.4 + math.random() * 0.6)
		p.Color = color:Lerp(Color3.new(0, 0, 0), math.random() * 0.25)
		p.Material = Enum.Material.Slate
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(8, 24), math.random(-12, 12)) * (power or 1)
		p.Parent = effects
		TweenService:Create(p, TweenInfo.new(0.6), { Size = Vector3.one * 0.05 }):Play()
		task.delay(0.6, p.Destroy, p)
	end
end

local swingTrack, swingOwner
local function swing(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if swingOwner ~= animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = humanoid.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://522635514" or "rbxassetid://129967390"
		local ok, track = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			return
		end
		track.Priority = Enum.AnimationPriority.Action
		swingTrack, swingOwner = track, animator
	end
	swingTrack:Play(0.05, 1, 1.5 * Config.SwingTime / Config.swingTime(Field.get))
end

---------------------------------------------------------------- 빠져나온 광물: 떨어지는 순간 부스러기와 은은한 빛
-- 빛은 가까운 광물 몇 개만 켜고 서서히 밝아졌다 어두워진다. 많이 쌓일수록 하나하나는 약해져서 눈부시지 않다
local glows = {} -- [PointLight] = 목표 밝기
local GLOW_COUNT = 12
task.spawn(function()
	while true do
		task.wait(0.2)
		local eye = workspace.CurrentCamera.CFrame.Position
		local list = {}
		for light in glows do
			local body = light.Parent
			if not body or not body:IsDescendantOf(workspace) then
				glows[light] = nil
			else
				table.insert(list, { light = light, far = (body.Position - eye).Magnitude })
			end
		end
		table.sort(list, function(a, b)
			return a.far < b.far
		end)
		local count = math.min(#list, GLOW_COUNT)
		for i, one in list do
			glows[one.light] = i <= GLOW_COUNT and one.far < 90 and 1.3 / (1 + count * 0.12) or 0
		end
	end
end)
RunService.PreRender:Connect(function(dt)
	local a = 1 - math.exp(-4 * dt)
	for light, goal in glows do
		light.Brightness += (goal - light.Brightness) * a
		light.Enabled = light.Brightness > 0.01
	end
end)

local function watchOre(model)
	local function onLoose()
		local body = model.PrimaryPart
		if not body or not model.Parent then
			return
		end
		local ore = Config.Ores[model.Name]
		local color = ore.color
		local glow = Instance.new("PointLight")
		glow.Color = color:Lerp(WHITE, 0.3)
		glow.Range = ore.shine and 10 or 7
		glow.Brightness = 0
		glow.Parent = body
		glows[glow] = 0
		if ore.shine then
			local spark = Instance.new("ParticleEmitter")
			spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			spark.Color = ColorSequence.new(color:Lerp(WHITE, 0.45))
			spark.LightEmission = 0.6
			spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 0) })
			spark.Lifetime = NumberRange.new(0.7, 1.2)
			spark.Speed = NumberRange.new(0.3, 1.2)
			spark.SpreadAngle = Vector2.new(180, 180)
			spark.Rate = 2.5
			spark.Parent = body
		end
		debris(body.Position, color, 5, 0.6)
	end
	if model:GetAttribute("Loose") then
		onLoose()
	else
		model:GetAttributeChangedSignal("Loose"):Once(onLoose)
	end
end

Field.onLoose = watchOre

-- 힘 레벨이 오르면 몸에서 빛이 퍼진다
remotes.LevelUp.OnClientEvent:Connect(function(level)
	local root = rootPart()
	if not root then
		return
	end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Material = Enum.Material.ForceField
	ring.Color = Color3.fromRGB(255, 140, 90)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Size = Vector3.one * 2
	ring.Position = root.Position
	ring.Parent = effects
	TweenService:Create(ring, TweenInfo.new(0.5), { Size = Vector3.one * 14, Transparency = 1 }):Play()
	task.delay(0.5, ring.Destroy, ring)
	local pop = Instance.new("BillboardGui")
	pop.Adornee = root
	pop.AlwaysOnTop = true
	pop.Size = UDim2.fromOffset(220, 40)
	pop.StudsOffset = Vector3.new(0, 4, 0)
	local label = text(pop, UDim2.new(), UDim2.fromScale(1, 1), 26, Color3.fromRGB(255, 170, 120), Enum.TextXAlignment.Center)
	label.Text = `힘 레벨 {level}!`
	label.TextStrokeTransparency = 0.2
	pop.Parent = gui
	TweenService:Create(pop, TweenInfo.new(1.2), { StudsOffset = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.25, pop.Destroy, pop)
end)

-- 주운 광물이 몸으로 빨려 들어간다
Field.onGot = function(id, position, amount)
	local ore = Config.Ores[id]
	local p = Instance.new("Part")
	p.Size = Vector3.one * 1.6
	p.Color = ore.color
	p.Material = Enum.Material.Metal
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Position = position
	p.Parent = effects
	local pop = Instance.new("BillboardGui")
	pop.Adornee = p
	pop.AlwaysOnTop = true
	pop.Size = UDim2.fromOffset(180, 30)
	pop.StudsOffset = Vector3.new(0, 3, 0)
	local label = text(pop, UDim2.new(), UDim2.fromScale(1, 1), ore.shine and 24 or 18, ore.color:Lerp(WHITE, 0.45), Enum.TextXAlignment.Center)
	label.Text = amount > 1 and `+{ore.name} x{amount}` or `+{ore.name}`
	label.TextStrokeTransparency = 0.3
	pop.Parent = gui
	local start = os.clock()
	while os.clock() - start < 0.22 do
		local root = rootPart()
		if root then
			local a = (os.clock() - start) / 0.22
			p.Position = position:Lerp(root.Position, a * a)
			p.Size = Vector3.one * (1.8 - a * 1.4)
		end
		RunService.PreRender:Wait()
	end
	p.Transparency = 1
	TweenService:Create(pop, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.wait(0.75)
	pop:Destroy()
	p:Destroy()
end

---------------------------------------------------------------- 휴대폰용 캐기 버튼
local touchButton = button(gui, UDim2.new(1, -190, 1, -190), UDim2.fromOffset(84, 84), "⛏️", Color3.fromRGB(236, 150, 40), 38)
mineAction:WaitForChild("Touch").UIButton = touchButton

local function layout()
	touchButton.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local size = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(size.Y / 620, 0.6, 1)
	-- 큰 화면에서는 더 크게, 좁은 화면에서는 왼쪽 정보창과 겹치지 않게
	local room = (size.X - 2 * 262 * scale.Scale) / (724 * scale.Scale)
	travelScale.Scale = math.clamp(math.min(size.Y / 760, room), 0.5, 1.25)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()

-- 순간이동하면 카메라도 도착한 방향을 보게 한다
remotes.Lift.OnClientEvent:Connect(function(look)
	task.wait(0.1)
	local root = rootPart()
	if root then
		local focus = root.Position + Vector3.new(0, 1.5, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(focus - look * 12 + Vector3.new(0, 5, 0), focus)
	end
end)

---------------------------------------------------------------- 매 프레임
local nextSwing, nextPick = 0, 0
local punch = 0
RunService.PreRender:Connect(function(dt)
	local now = os.clock()
	local root, humanoid = rootPart()
	local position, layer
	if root then
		position, layer = findTarget(root)
	end
	marker.Parent = position and effects or nil
	board.Enabled = position ~= nil
	punch *= math.exp(-14 * dt)
	if not root then
		return
	end

	if position then
		local info = Config.Layers[layer]
		local strong = Config.canDig(get, layer)
		local locked = layer > 1 and get("U" .. layer) ~= 1
		local total = Config.totalPower(get)
		local radius, strength = Config.dig(total, layer)
		marker.Color = strong and Color3.fromRGB(255, 235, 150) or Color3.fromRGB(255, 80, 80)
		marker.Position = position
		marker.Size = Vector3.one * radius * (0.8 - punch * 0.3)
		groundText.Text = strong and `{info.ground}  💪{Config.format(total)}/{Config.format(info.need)}` or locked and `🔒 {info.name} 해금 필요` or `{info.ground} 🔒 곡괭이가 약해요`
		groundText.TextColor3 = strong and (strength > 0.6 and WHITE or strength > 0.15 and Color3.fromRGB(255, 214, 110) or Color3.fromRGB(255, 150, 80)) or Color3.fromRGB(255, 110, 100)
		if mineAction:GetState() and now >= nextSwing then
			nextSwing = now + Config.swingTime(get)
			punch = 1
			remotes.Mine:FireServer(position)
			Field.dig(position, layer)
			swing(humanoid)
			debris(position + (root.Position - position).Unit * 1.5, info.color, strong and math.clamp(math.floor(radius * 1.5 * math.sqrt(strength)), 3, 12) or 2)
		end
	end

	if now >= nextPick then
		nextPick = now + 0.1
		Field.pickUp(root)
	end
	local kind, place = Map.find(root.Position)
	local below = kind ~= nil
	depthText.Text = below and `{math.max(0, math.floor(3 - root.Position.Y))}m  {kind == "Entry" and "광산 입구" or Config.Layers[place].name .. (kind == "Room" and " 방" or "")}{kind ~= "Entry" and `  권장 💪{Config.format(Config.Layers[place].need)}` or ""}` or "지상"
	-- 지금 있는 곳의 순간이동 버튼에 하얀 테두리를 두른다
	local spot = myPlace:PointToObjectSpace(root.Position)
	local home = not below and math.abs(spot.X) < 52 and spot.Z > -108
	local side = not below and root.Position.Z < 0 and math.abs(root.Position.X) > Map.EntryHalf and math.abs(root.Position.X) < 190
	local here = below and "Mine" or home and "Home" or side and (root.Position.X > 0 and "Street" or "Smith")
	for name, one in travelButtons do
		one.stroke.Color = name == here and WHITE or one.dark
	end

	if liftMenu.Visible and (not liftPanel or not liftPanel.Parent or (liftPanel.Position - root.Position).Magnitude > 17) then
		liftMenu.Visible = false
	end
end)
