-- 광물과 화석의 모양. 광물은 각자 화면에만 있어서 클라이언트가 만든다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local AnimalLooks = require(script.Parent:WaitForChild("AnimalLooks"))
local random = Random.new()

local function makeOre(id, frame)
	local ore = Config.Ores[id]
	local model = Instance.new("Model")
	model.Name = id
	local material = Config.oreMaterial(id)
	local function piece(size, offset, class)
		local p = Instance.new(class or "Part")
		p.Size = size
		p.Color = ore.color
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.CollisionGroup = "Ore"
		p.CustomPhysicalProperties = PhysicalProperties.new(2, 1.6, 0.12, 100, 1) -- 비탈에서 끝없이 굴러가지 않게
		p.CFrame = frame * offset
		p.Parent = model
		return p
	end
	if id == "Fossil" then
		-- 뼈가 드러난 돌판
		for _, info in AnimalLooks.Fossil do
			local p = piece(info[1], info[2])
			p.Color, p.Material = info[3], info[4]
			if model.PrimaryPart then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = model.PrimaryPart, p
				weld.Parent = p
			else
				model.PrimaryPart = p
			end
		end
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		return model
	end
	-- 깨진 원석처럼 각진 조각을 겹쳐 만든다
	model.PrimaryPart = piece(Vector3.new(1.7, 1.4, 1.9), CFrame.new())
	for i = 1, 4 do
		local turn = CFrame.Angles(0, i * 1.6 + random:NextNumber(), 0) * CFrame.Angles(random:NextNumber(0.5, 1.3), 0, 0)
		local shard = piece(Vector3.new(random:NextNumber(0.9, 1.3), random:NextNumber(1.5, 2.2), random:NextNumber(0.9, 1.3)), turn * CFrame.new(0, 0.7, 0), i % 2 == 0 and "WedgePart" or i == 1 and "CornerWedgePart" or nil)
		-- 귀한 광물은 어느 쪽에서 봐도 조각이 빛난다. 밝기를 번갈아 줘서 각이 살아 보인다
		if ore.shine then
			shard.Material = Enum.Material.Neon
			local dim = id == "Silver" and 0.25 or 0 -- 은은 거의 흰색이라 더 낮춘다
			shard.Color = ore.color:Lerp(Color3.new(), (i % 2 == 0 and 0.45 or 0.28) + dim)
		end
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = model.PrimaryPart
		weld.Part1 = shard
		weld.Parent = shard
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end


return makeOre
