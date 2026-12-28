-- 개인 공간의 잔디. 건물이 보일 때만 그 자리의 풀을 걷고, 건물이 없으면 다시 깐다
local terrain = workspace.Terrain
local GRASS, AIR = Enum.Material.Grass, Enum.Material.Air
local LEVEL = 0.53 -- 땅 높이(0)의 칸이 풀로 차 있는 정도. 둘레 잔디와 같은 높이가 된다

-- 건물이 차지하는 자리(개인 공간 좌표). box는 살펴볼 범위 { x1, x2, z1, z2 }
local ZONES = {
	Stage = {
		box = { -22, 22, -42, 6 },
		inside = function(x, z)
			if math.abs(x) < 9 and z < -17 then
				return false -- 길은 늘 비워 둔다
			end
			return x * x + (z + 16) ^ 2 < 18.5 ^ 2 or math.abs(x) < 20 and z > -8 and z < 4 or math.abs(x) < 10 and z > -40 and z < -28
		end,
	},
	Pen = {
		box = { -42, -10, -106, -22 },
		inside = function(x, z)
			return x > -40.5 and x < -12.5 and z > -104.5 and z < -23.5
		end,
	},
}

local PlotGrass = {}
-- built가 true면 풀을 걷고, false면 다시 깐다
function PlotGrass.set(plot, name, built)
	local zone, origin = ZONES[name], plot:GetAttribute("Origin")
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, x in { zone.box[1], zone.box[2] } do
		for _, z in { zone.box[3], zone.box[4] } do
			local p = (origin * CFrame.new(x, 0, z)).Position
			low, high = low:Min(p), high:Max(p)
		end
	end
	low = Vector3.new(math.floor(low.X / 4) * 4, -8, math.floor(low.Z / 4) * 4)
	high = Vector3.new(math.ceil(high.X / 4) * 4, 4, math.ceil(high.Z / 4) * 4)
	local region = Region3.new(low, high)
	local materials, fill = terrain:ReadVoxels(region, 4)
	for i = 1, materials.Size.X do
		for k = 1, materials.Size.Z do
			local q = origin:PointToObjectSpace(Vector3.new(low.X + i * 4 - 2, 0, low.Z + k * 4 - 2))
			if zone.inside(q.X, q.Z) then
				for j, level in { 1, LEVEL, 0 } do
					local on = not built and level > 0
					materials[i][j][k], fill[i][j][k] = on and GRASS or AIR, on and level or 0
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, fill)
end
return PlotGrass
