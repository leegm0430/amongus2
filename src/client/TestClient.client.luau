-- 테스트 창: 내 재화와 능력치를 올리고 초기화한다. Studio에서만 보인다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TestTools")
while not player:GetAttribute("Plot") do
	task.wait()
end
local playerGui = player:WaitForChild("PlayerGui")

local rgb = Color3.fromRGB
local WHITE, PANEL, CARD, GREY = Color3.new(1, 1, 1), rgb(30, 28, 38), rgb(48, 45, 60), rgb(92, 84, 94)
local GREEN, BLUE, RED, PURPLE = rgb(66, 168, 84), rgb(64, 124, 206), rgb(200, 74, 74), rgb(130, 84, 190)

-- amount: 칸을 비워 두면 쓰는 값
local ROWS = {
	{ key = "Cash", name = "💰 돈", amount = 100000 },
	{ key = "Coin", name = "🎫 알바 코인", amount = 1000 },
	{ key = "Power", name = "💪 힘 레벨", amount = 10 },
	{ key = "Speed", name = "👟 이동속도 레벨", amount = 5 },
	{ key = "Bag", name = "🎒 가방 레벨", amount = 5 },
	{ key = "Ores", name = "📦 보관함 광물", amount = 100 },
}
local WIDTH, HEIGHT = 560, 112 + #ROWS * 50

local gui = Instance.new("ScreenGui")
gui.Name = "TestGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 7
gui.Parent = playerGui
local scale = Instance.new("UIScale")
scale.Parent = gui

local function place(object, parent, x, y, w, h, color)
	object.Position, object.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	object.BackgroundColor3, object.BorderSizePixel = color or PANEL, 0
	object.BackgroundTransparency = color and 0 or 1
	object.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = object
	return object
end
local function write(object, words, size, align)
	object.Font, object.TextSize, object.TextColor3 = Enum.Font.GothamBold, size, WHITE
	object.Text, object.TextXAlignment = words, align or Enum.TextXAlignment.Center
	return object
end
local function button(parent, x, y, w, h, words, color, onClick)
	local b = write(place(Instance.new("TextButton"), parent, x, y, w, h, color), words, 15)
	b.Activated:Connect(onClick)
	return b
end

local panel = place(Instance.new("Frame"), gui, 0, 0, WIDTH, HEIGHT, PANEL)
panel.AnchorPoint, panel.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
panel.Active, panel.Visible = true, false
write(place(Instance.new("TextLabel"), panel, 16, 8, 440, 36), "🧪 테스트 창 (Studio 전용)", 19, Enum.TextXAlignment.Left)

local function current(key)
	if key ~= "Ores" then
		return player:GetAttribute(key) or 0
	end
	local total = 0
	for _, id in Config.OreOrder do
		total += player:GetAttribute("Ore" .. id) or 0
	end
	return total
end

local labels = {}
for i, info in ROWS do
	local row = place(Instance.new("Frame"), panel, 12, 2 + i * 50, WIDTH - 24, 44, CARD)
	labels[info.key] = write(place(Instance.new("TextLabel"), row, 12, 0, 220, 44), "", 15, Enum.TextXAlignment.Left)
	local box = write(place(Instance.new("TextBox"), row, 236, 7, 96, 30, rgb(24, 22, 30)), "", 15)
	box.PlaceholderText, box.ClearTextOnFocus = tostring(info.amount), false
	local function send(action)
		local value = box.Text == "" and info.amount or tonumber((box.Text:gsub("[,%s]", "")))
		if value then
			remote:FireServer(action, info.key, value)
		else
			box.Text = "" -- 숫자가 아니면 지운다
		end
	end
	button(row, 338, 7, 60, 30, "더하기", GREEN, function()
		send("Add")
	end)
	button(row, 402, 7, 60, 30, "맞추기", BLUE, function()
		send("Set")
	end)
	button(row, 466, 7, 64, 30, "초기화", RED, function()
		remote:FireServer("Reset", info.key)
	end)
end
button(panel, 12, HEIGHT - 52, WIDTH - 24, 40, "위의 값 모두 초기화", RED, function()
	remote:FireServer("ResetAll")
end)

local function refresh()
	for _, info in ROWS do
		labels[info.key].Text = `{info.name}  {Config.format(current(info.key))}`
	end
end
-- 다른 창과 같은 방식으로, 한 번에 창 하나만 연다
local function setOpen(on)
	panel.Visible = on
	if on then
		playerGui:SetAttribute("OpenMenu", "Test")
		refresh()
	end
end
playerGui:GetAttributeChangedSignal("OpenMenu"):Connect(function()
	if playerGui:GetAttribute("OpenMenu") ~= "Test" then
		panel.Visible = false
	end
end)
button(panel, WIDTH - 48, 8, 36, 34, "X", GREY, function()
	setOpen(false)
end)
button(gui, 16, 458, 230, 36, "🧪 테스트", PURPLE, function()
	setOpen(not panel.Visible)
end)

player.AttributeChanged:Connect(function()
	if panel.Visible then
		refresh()
	end
end)

local function fit()
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.6, 1)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
