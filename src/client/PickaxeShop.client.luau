-- 곡괭이 상점 창. 광산 입구 앞 가게와 내 공간의 강화 게시판에서 연다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Looks = require(ReplicatedStorage:WaitForChild("PickaxeLooks"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")
while not player:GetAttribute("Plot") do
	task.wait()
end
local playerGui = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB
local WHITE, DARK, CARD = Color3.new(1, 1, 1), rgb(28, 26, 38), rgb(46, 43, 60)
local GREEN, GREY, BLUE, GOLD = rgb(66, 168, 84), rgb(92, 88, 104), rgb(64, 124, 206), rgb(214, 158, 46)

local function get(name)
	return player:GetAttribute(name) or 0
end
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

local gui = Instance.new("ScreenGui")
gui.Name = "PickaxeShop"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = playerGui
local scale = Instance.new("UIScale")
scale.Parent = gui
local menu = Instance.new("Frame")
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position, menu.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(760, 520)
menu.BackgroundColor3, menu.BackgroundTransparency = DARK, 0.04
menu.BorderSizePixel = 0
menu.Active = true
menu.Visible = false
menu.Parent = gui
corner(menu, 12)
text(menu, UDim2.fromOffset(20, 12), UDim2.fromOffset(200, 38), 23, rgb(255, 214, 130), Enum.TextXAlignment.Left).Text = "⛏️ 곡괭이 상점"
local summary = text(menu, UDim2.fromOffset(214, 12), UDim2.new(1, -276, 0, 38), 15, rgb(206, 202, 220), Enum.TextXAlignment.Right)
local close = button(menu, UDim2.new(1, -52, 0, 12), UDim2.fromOffset(38, 38), "X", GREY, 17)
close.Activated:Connect(function()
	menu.Visible = false
end)
local page = Instance.new("ScrollingFrame")
page.Position, page.Size = UDim2.fromOffset(14, 60), UDim2.new(1, -20, 1, -70)
page.BackgroundTransparency = 1
page.BorderSizePixel = 0
page.ScrollBarThickness = 8
page.CanvasSize = UDim2.new()
page.AutomaticCanvasSize = Enum.AutomaticSize.Y
page.Parent = menu
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(136, 204)
grid.CellPadding = UDim2.fromOffset(9, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = page
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingLeft, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 8)
pad.Parent = page

local cards = {}
local function build()
	for id, info in Config.Pickaxes do
		local layer = Config.Layers[info.tier]
		local card = Instance.new("Frame")
		card.LayoutOrder = id
		card.BackgroundColor3 = layer.color:Lerp(rgb(20, 20, 30), 0.74)
		card.BorderSizePixel = 0
		card.Parent = page
		corner(card, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Thickness = layer.color:Lerp(WHITE, 0.25), 2
		stroke.Parent = card
		local view = Looks.portrait(id)
		view.Position, view.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 84)
		view.Parent = card
		text(card, UDim2.fromOffset(2, 88), UDim2.new(1, -4, 0, 20), 14, info.color:Lerp(WHITE, 0.45)).Text = info.name
		text(card, UDim2.fromOffset(2, 109), UDim2.new(1, -4, 0, 16), 12, layer.color:Lerp(WHITE, 0.5)).Text = `{layer.name}까지`
		text(card, UDim2.fromOffset(2, 126), UDim2.new(1, -4, 0, 16), 12).Text = `💪 힘 +{info.power}`
		text(card, UDim2.fromOffset(2, 143), UDim2.new(1, -4, 0, 16), 12).Text = `⚡ 공격 속도 {math.floor(info.speed * 100 + 0.5)}%`
		local buy = button(card, UDim2.new(0, 8, 1, -39), UDim2.new(1, -16, 0, 32), "", GREEN, 15)
		buy.Activated:Connect(function()
			remote:FireServer(id)
		end)
		cards[id] = { buy = buy, stroke = stroke, color = stroke.Color }
	end
end

local function refresh()
	if not menu.Visible then
		return
	end
	local using, owned, cash = get("Pickaxe"), get("PickOwned"), get("Cash")
	local count = 0
	for id, card in cards do
		local info = Config.Pickaxes[id]
		local have = bit32.band(owned, bit32.lshift(1, id - 1)) ~= 0
		count += have and 1 or 0
		card.buy.Text = id == using and "사용 중" or have and "들기" or "💰 " .. Config.format(info.cost)
		card.buy.BackgroundColor3 = id == using and GOLD or have and BLUE or cash >= info.cost and GREEN or GREY
		card.stroke.Color = id == using and GOLD or card.color
		card.stroke.Thickness = id == using and 4 or 2
	end
	summary.Text = `💰 {Config.format(cash)}   ·   모은 곡괭이 {count}/{#Config.Pickaxes}`
end

playerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if playerGui:GetAttribute("OpenMenu") ~= "Pickaxe" then
		menu.Visible = false
	end
end)
local openedAt
local function open()
	if menu.Visible then
		menu.Visible = false
		return
	end
	if not next(cards) then
		build()
	end
	openedAt = player.Character and player.Character:GetPivot().Position
	menu.Visible = true
	playerGui:SetAttribute("OpenMenu", "Pickaxe")
	refresh()
	-- 지금 쓰는 곡괭이가 보이는 줄로 내린다
	local row = (math.max(1, get("Pickaxe")) - 1) // 5
	page.CanvasPosition = Vector2.new(0, math.max(0, row - 0.5) * 214 * scale.Scale)
end
ReplicatedStorage:WaitForChild("OpenPickaxeShop").Event:Connect(open)

-- 광산 입구 앞 가게
local stall = workspace:WaitForChild("PickaxeShop")
local counter = stall:WaitForChild("Counter")
local spot = Instance.new("Part")
spot.Name = "PickaxeSpot"
spot.Size = Vector3.one
spot.CFrame = counter.CFrame * CFrame.new(0, 2.6, -2)
spot.Transparency, spot.Anchored = 1, true
spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
spot.Parent = workspace
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "BuyPrompt" -- 다른 버튼과 같은 모양을 쓴다
prompt.Style = Enum.ProximityPromptStyle.Custom
prompt.ActionText = "⛏️ 곡괭이 보기"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 14
prompt.RequiresLineOfSight = false
prompt.Parent = spot
prompt.Triggered:Connect(open)

local queued = false
player.AttributeChanged:Connect(function()
	if menu.Visible and not queued then
		queued = true
		task.defer(function()
			queued = false
			refresh()
		end)
	end
end)
RunService.Heartbeat:Connect(function()
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
	local character = player.Character
	if menu.Visible and (not character or not openedAt or (character:GetPivot().Position - openedAt).Magnitude > 25) then
		menu.Visible = false
	end
end)
