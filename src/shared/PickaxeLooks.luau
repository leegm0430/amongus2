-- 곡괭이 30종의 생김새. 손에 든 곡괭이, 상점 창, 가게 진열이 모두 이 모양을 쓴다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local Looks = {}

local V, C, A, M = Vector3.new, CFrame.new, CFrame.Angles, Enum.Material
local WOOD, DARKWOOD, STEEL = Color3.fromRGB(116, 78, 46), Color3.fromRGB(66, 44, 34), Color3.fromRGB(74, 78, 92)

-- { 크기, 자루 기준 위치, 색, 재질 }. 첫 번째가 자루. 층이 깊은 곡괭이일수록 크고 화려하다
local function list(id)
	local info = Config.Pickaxes[id]
	local tier, step = info.tier, id - Config.firstPickaxe(info.tier) + 1
	local color, gem = info.color, info.gem
	local metal = tier == 1 and M.Wood or (tier == 6 or tier >= 8) and M.Glass or tier == 2 and M.Slate or M.Metal
	local size = 1 + tier * 0.035 + step * 0.015
	local parts = {}
	local function add(s, at, c, material)
		table.insert(parts, { s * size, C(at.Position * size) * at.Rotation, c, material or metal })
	end
	add(V(0.28, 3.4, 0.28), C(), tier >= 5 and DARKWOOD or WOOD, M.Wood)
	add(V(0.44, 0.56, 1.3), C(0, 1.5, 0), color)
	-- 날: 두 마디로 휘어 내려간다. 둘째는 뒤쪽이 망치, 셋째부터는 날이 넓다
	for _, side in { -1, 1 } do
		local wide = step >= 3 and 0.62 or 0.42
		if side == 1 and step == 2 then
			add(V(0.62, 0.72, 0.8), C(0, 1.5, 0.95), color:Lerp(Color3.new(), 0.2))
			continue
		end
		add(V(0.34, wide, 1), C(0, 1.38, side * 1.05) * A(side * 0.28, 0, 0), color)
		add(V(0.26, wide * 0.72, 0.8), C(0, 1.05, side * 1.8) * A(side * 0.56, 0, 0), color:Lerp(Color3.new(1, 1, 1), 0.18))
		if tier >= 4 then
			add(V(0.14, 0.12, 1.5), C(0, 1.64, side * 1.2) * A(side * 0.36, 0, 0), gem, tier >= 7 and M.Neon or M.Metal)
		end
	end
	if tier >= 2 then
		add(V(0.4, 0.22, 0.4), C(0, 0.95, 0), tier >= 5 and gem or STEEL, M.Metal)
	end
	if tier >= 3 then
		add(V(0.38, 0.26, 0.38), C(0, -1.66, 0), STEEL, M.Metal)
		add(V(0.36, 0.7, 0.36), C(0, -1.1, 0), gem:Lerp(Color3.new(), 0.45), M.Fabric)
	end
	if tier >= 5 or step >= 3 then
		add(V(0.56, 0.4, 0.4), C(0, 1.5, 0) * A(math.pi / 4, 0, 0), gem, tier >= 5 and M.Neon or M.Glass)
	end
	if tier >= 6 then
		for _, z in { -0.42, 0, 0.42 } do
			add(V(0.2, z == 0 and 0.8 or 0.55, 0.2), C(0, 1.98, z) * A(z * 0.8, 0.6, 0), color:Lerp(gem, 0.5), M.Glass)
		end
	end
	if tier >= 8 then
		for _, x in { -1, 1 } do
			add(V(0.12, 0.7, 0.5), C(x * 0.38, 1.55, 0) * A(0, 0, -x * 0.5), gem, M.Neon)
		end
	end
	if tier >= 9 then
		for _, side in { -1, 1 } do
			add(V(0.16, 0.9, 0.24), C(0, 2, side * 1.15) * A(side * 0.7, 0, 0), gem, M.Neon)
			add(V(0.16, 0.6, 0.2), C(0, 0.72, side * 1.15) * A(-side * 0.6, 0, 0), color, M.Neon)
		end
	end
	return parts
end

-- anchored면 진열용, 아니면 자루에 용접해서 손에 들 수 있게 만든다
function Looks.make(id, anchored)
	local info = Config.Pickaxes[id]
	local model = Instance.new("Model")
	model.Name = "Pickaxe"
	local handle
	for i, piece in list(id) do
		local p = Instance.new("Part")
		p.Name = i == 1 and "Handle" or "Piece"
		p.Size, p.CFrame, p.Color, p.Material = piece[1], piece[2], piece[3], piece[4]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.Anchored = anchored == true
		p.Parent = model
		if i == 1 then
			handle = p
			model.PrimaryPart = p
		elseif not anchored then
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = handle, p, piece[2]
			w.Parent = p
		end
	end
	if not anchored and info.tier >= 7 then
		local head = Instance.new("Attachment")
		head.Position = V(0, 1.6, 0)
		head.Parent = handle
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = info.gem, 5 + info.tier, 0.8
		light.Parent = head
		local spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = ColorSequence.new(info.gem)
		spark.LightEmission = 0.8
		spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		spark.Lifetime = NumberRange.new(0.4, 0.8)
		spark.Speed = NumberRange.new(0.5, 1.5)
		spark.SpreadAngle = Vector2.new(180, 180)
		spark.Rate = info.tier >= 9 and 16 or 7
		spark.Parent = head
	end
	return model
end

function Looks.portrait(id)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient, view.LightColor, view.LightDirection = Color3.fromRGB(190, 190, 200), Color3.new(1, 1, 1), V(-1, -1, -0.6)
	local model = Looks.make(id, true)
	model:PivotTo(A(math.rad(-38), 0, 0))
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(V(-8.6, 1.4, 1.4), V(0, 0.5, -0.3))
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

return Looks
