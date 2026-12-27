-- 곡괭이 60종의 생김새. 손에 든 곡괭이, 광부의 곡괭이, 재련 화면이 모두 이 모양을 쓴다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local Looks = {}

local V, C, A, M, rgb = Vector3.new, CFrame.new, CFrame.Angles, Enum.Material, Color3.fromRGB
local WOOD, DARKWOOD, STEEL = Color3.fromRGB(116, 78, 46), Color3.fromRGB(66, 44, 34), Color3.fromRGB(74, 78, 92)

local cache = {}
-- { 크기, 자루 기준 위치, 색, 재질 }. 첫 번째가 자루. 등급이 높을수록 크고 화려하고, 종류마다 날의 모양이 다르다
-- 종류: 1 기본, 2 가늘고 긴 날, 3 뒤가 망치, 4 넓은 날, 5 두 겹 날, 6 왕관 달린 넓은 날
function Looks.pieces(id)
	if cache[id] then
		return cache[id]
	end
	local info = Config.Pickaxes[id]
	local grade, kind = info.grade, info.kind
	local color, gem = info.color, info.gem
	local metal = grade == 1 and M.Wood or (grade == 6 or grade == 8 or grade >= 9) and M.Glass or grade == 2 and M.Slate or M.Metal
	local size = 1 + grade * 0.034 + (kind == 6 and 0.06 or 0)
	local glow = gem:Lerp(Color3.new(), 0.25) -- 발광 재질은 조금 어두운 색이라야 눈부시지 않다
	local light = color:Lerp(Color3.new(1, 1, 1), 0.18)
	local parts = {}
	local function add(s, at, c, material)
		table.insert(parts, { s * size, C(at.Position * size) * at.Rotation, c, material or metal })
	end
	add(V(0.28, 3.4, 0.28), C(), grade >= 9 and rgb(52, 46, 74) or grade >= 5 and DARKWOOD or WOOD, M.Wood)
	add(V(0.44, 0.56, 1.3), C(0, 1.5, 0), color)
	local wide = kind == 2 and 0.3 or (kind == 4 or kind == 6) and 0.66 or 0.44
	local long = kind == 2 and 1.18 or 1
	for _, side in { -1, 1 } do
		if side == 1 and kind == 3 then
			add(V(0.7, 0.8, 0.9), C(0, 1.5, 0.98), color:Lerp(Color3.new(), 0.2))
			add(V(0.8, 0.9, 0.18), C(0, 1.5, 1.46), light)
		else
			-- 날: 두 마디로 휘어 내려간다
			add(V(0.34, wide, long), C(0, 1.38, side * 1.05 * long) * A(side * 0.28, 0, 0), color)
			add(V(0.26, wide * 0.72, 0.8 * long), C(0, 1.05, side * 1.8 * long) * A(side * 0.56, 0, 0), light)
			if kind == 5 then
				add(V(0.24, 0.26, 1.1), C(0, 0.86, side * 0.86) * A(side * 0.36, 0, 0), light)
				add(V(0.2, 0.2, 0.5), C(0, 0.56, side * 1.5) * A(side * 0.62, 0, 0), gem, M.Glass)
			end
			if grade >= 4 then
				add(V(0.14, 0.12, 1.5), C(0, 1.4 + wide * 0.56, side * 1.2) * A(side * 0.36, 0, 0), grade >= 7 and glow or gem, grade >= 7 and M.Neon or M.Metal)
			end
		end
	end
	if grade >= 2 then
		add(V(0.4, 0.22, 0.4), C(0, 0.95, 0), grade >= 5 and gem or STEEL, M.Metal)
	end
	if grade >= 3 then
		add(V(0.38, 0.26, 0.38), C(0, -1.66, 0), STEEL, M.Metal)
		add(V(0.36, 0.7, 0.36), C(0, -1.1, 0), gem:Lerp(Color3.new(), 0.45), M.Fabric)
	end
	if grade >= 5 or kind >= 4 then
		add(V(0.56, 0.4, 0.4), C(0, 1.5, 0) * A(math.pi / 4, 0, 0), grade >= 5 and glow or gem, grade >= 5 and M.Neon or M.Glass)
	end
	if grade >= 6 or kind == 6 then
		for _, z in { -0.42, 0, 0.42 } do
			add(V(0.2, z == 0 and 0.8 or 0.55, 0.2), C(0, 1.98, z) * A(z * 0.8, 0.6, 0), color:Lerp(gem, 0.5), M.Glass)
		end
	end
	if grade >= 8 then
		for _, x in { -1, 1 } do
			add(V(0.12, 0.7, 0.5), C(x * 0.38, 1.55, 0) * A(0, 0, -x * 0.5), glow, M.Neon)
		end
	end
	if grade >= 9 then
		for _, side in { -1, 1 } do
			add(V(0.16, 0.9, 0.24), C(0, 2, side * 1.15) * A(side * 0.7, 0, 0), glow, M.Neon)
			add(V(0.16, 0.6, 0.2), C(0, 0.72, side * 1.15) * A(-side * 0.6, 0, 0), color, M.SmoothPlastic)
		end
	end
	if grade >= 10 then
		-- 머리 둘레에 떠 있는 수정 고리
		for i = 0, 5 do
			local turn = A(i * math.pi / 3 + math.pi / 6, 0, 0)
			add(V(0.18, 0.44, 0.18), C(0, 1.5, 0) * turn * C(0, 2.15, 0) * A(0, 0.7, 0), i % 2 == 0 and glow or color, i % 2 == 0 and M.Neon or M.Glass)
		end
	end
	cache[id] = parts
	return parts
end

-- anchored면 진열용, 아니면 자루에 용접해서 손에 들 수 있게 만든다
function Looks.make(id, anchored)
	local info = Config.Pickaxes[id]
	local model = Instance.new("Model")
	model.Name = "Pickaxe"
	local handle
	for i, piece in Looks.pieces(id) do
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
	if not anchored and info.grade >= 7 then
		local head = Instance.new("Attachment")
		head.Position = V(0, 1.6, 0)
		head.Parent = handle
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = info.gem, 4 + info.grade * 0.5, 0.5
		light.Parent = head
		local spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = ColorSequence.new(info.gem)
		spark.LightEmission = 0.5
		spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		spark.Lifetime = NumberRange.new(0.4, 0.8)
		spark.Speed = NumberRange.new(0.5, 1.5)
		spark.SpreadAngle = Vector2.new(180, 180)
		spark.Rate = info.grade >= 9 and 12 or 6
		spark.Parent = head
	end
	return model
end

-- hidden이면 검은 그림자
function Looks.portrait(id, hidden)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.ImageColor3 = hidden and Color3.new() or Color3.new(1, 1, 1)
	view.Ambient, view.LightColor, view.LightDirection = Color3.fromRGB(190, 190, 200), Color3.new(1, 1, 1), V(-1, -1, -0.6)
	local model = Looks.make(id, true)
	model:PivotTo(A(math.rad(-38), 0, 0))
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(V(-9.6, 1.5, 1.5), V(0, 0.5, -0.3))
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

return Looks
