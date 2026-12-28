-- 광산 안의 밝기. 들어갈수록 천천히 어두워진다. 전체 밝기는 고르게 깔고, 플레이어 랜턴은 3800K 빛을 살짝만 더한다.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local player = Players.LocalPlayer

local LANTERN = Color3.fromRGB(255, 206, 166) -- 약 3800K
local OUTSIDE = Lighting.Ambient
local INSIDE = Color3.fromRGB(148, 138, 134) -- 랜턴이 닿지 않는 곳. 올리면 더 밝다
local DARK_FROM, DARK_TO = 14, 60 -- 입구에서 이만큼 들어가는 동안 서서히 어두워진다

local lamp
local function addLantern(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local spot = Instance.new("Attachment")
	spot.Name = "Lantern"
	spot.Position = Vector3.new(0, 5, 0) -- 몸 가운데 위. 돌아서도 빛이 흔들리지 않고 얼굴이 하얗게 뜨지 않는다
	spot.Parent = root
	lamp = Instance.new("PointLight")
	lamp.Color = LANTERN
	lamp.Range = 60
	lamp.Brightness = 0
	lamp.Shadows = true -- 켜야 픽셀 단위로 계산돼서 걸을 때 빛이 뚝뚝 끊기지 않는다
	lamp.Parent = spot
end
player.CharacterAdded:Connect(addLantern)
if player.Character then
	task.spawn(addLantern, player.Character)
end

-- 깊은 곳에서는 햇빛과 하늘빛을 끈다. 켜 두면 먼 층에 막 도착했을 때 엔진이 그늘을 계산하는 동안 바깥 빛이 잠깐 비친다
local SUN, SKY = Lighting.Brightness, Lighting.OutdoorAmbient
local DIFFUSE, SPECULAR = Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale
local DEEP_FROM, DEEP_TO = 50, 85

-- 멀리 순간이동하면 화면을 짧게 어둡게 했다가 부드럽게 연다
local HOLD, OPEN = 0.15, 0.45
local cover = Instance.new("ScreenGui")
cover.Name = "TravelFade"
cover.DisplayOrder = -10 -- 돈과 버튼은 가리지 않는다
cover.ScreenInsets = Enum.ScreenInsets.None
cover.ResetOnSpawn = false
cover.Enabled = false
local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(18, 15, 14)
shade.BorderSizePixel = 0
shade.Parent = cover
cover.Parent = player:WaitForChild("PlayerGui")
local coverTime = 0

-- 대장간 동굴은 어둡고 불그스름하게 해서 불빛이 돋보이게 한다
local FORGE = Color3.fromRGB(122, 94, 82)
local hot = 0

local amount, lantern, deep = 0, 0, 0
local lastPosition
-- 랜턴이 자기 몸 그림자를 크게 드리우지 않게, 광산 안에서는 내 캐릭터의 그림자를 끈다
task.spawn(function()
	while true do
		task.wait(0.5)
		local character = player.Character
		if character then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					part.CastShadow = lantern < 0.5
				end
			end
		end
	end
end)

RunService.PreRender:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target, lit, under, warm = 0, 0, 0, 0
	local jumped = false
	if root then
		local p = root.Position
		-- 텔레포트나 엘리베이터로 멀리 옮기면 서서히 바꾸지 않고 바로 맞춘다
		jumped = lastPosition == nil or (p - lastPosition).Magnitude > 60
		if jumped and lastPosition then
			coverTime = HOLD + OPEN
		end
		lastPosition = p
		if p.X < -26 and p.X > -190 and p.Y > -4 and p.Y < 70 then
			warm = math.clamp((-10 - p.Z) / 24, 0, 1)
		end
		if p.Z < 4 and p.Y < 26 and (p.Z > -60 or p.Y < -4) and math.abs(p.X) < (p.Z > -60 and 22 or 106) then -- 입구 양옆은 마을라 어두워지지 않는다
			-- 랜턴은 동굴 입구를 지날 때부터 켜져서 갑자기 어두워지지 않는다
			lit = math.clamp((4 - p.Z) / 14, 0, 1)
			local a = math.clamp((-p.Z - DARK_FROM) / (DARK_TO - DARK_FROM), 0, 1)
			target = a * a * (3 - 2 * a)
			local b = math.clamp((-p.Z - DEEP_FROM) / (DEEP_TO - DEEP_FROM), 0, 1)
			under = b * b * (3 - 2 * b)
		end
	end
	coverTime = math.max(coverTime - dt, 0)
	cover.Enabled = coverTime > 0
	shade.BackgroundTransparency = 1 - math.min(coverTime / OPEN, 1)
	amount += (target - amount) * (jumped and 1 or 1 - math.exp(-2.5 * dt))
	lantern += (lit - lantern) * (jumped and 1 or 1 - math.exp(-5 * dt))
	deep += (under - deep) * (jumped and 1 or 1 - math.exp(-3 * dt))
	hot += (warm - hot) * (jumped and 1 or 1 - math.exp(-2.5 * dt))
	local ambient = OUTSIDE:Lerp(INSIDE, amount):Lerp(FORGE, hot)
	Lighting.Ambient = ambient
	Lighting.OutdoorAmbient = SKY:Lerp(ambient, deep)
	Lighting.Brightness = SUN * (1 - deep)
	Lighting.EnvironmentDiffuseScale = DIFFUSE * (1 - deep)
	Lighting.EnvironmentSpecularScale = SPECULAR * (1 - deep * 0.6)
	if lamp and lamp.Parent then
		lamp.Brightness = lantern * 0.45
	end
end)
