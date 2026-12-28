-- 파인 자리 계산. 서버와 클라이언트가 똑같은 계산을 해서, 서버는 검사하고 클라이언트는 자기 화면의 지형을 깎는다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local Map = require(script.Parent:WaitForChild("MineMap"))
local Grid = {}

local NX, NY, NZ = 18, (Map.Drop + Map.High + 10) / 4, Map.Length / 4
local CELLS = NX * NY * NZ
local CORNER = 10
Grid.X0 = -NX * 2

local function bottomY(layer)
	return Map.roomY(layer) - Map.Drop - 4
end

-- 칸 가운데의 채굴 구간 좌표
local function spot(i, j, k)
	local d = 2 + k * 4
	return Grid.X0 + 2 + i * 4, (j * 4 + 2 - Map.Drop - 4) + d * Map.Drop / Map.Length, d
end

-- 벽까지의 거리. 안쪽은 음수
local function outside(x, h)
	local qx, qy = math.abs(x) - (Map.Half - CORNER), h - (Map.High - CORNER)
	return (qx > 0 and qy > 0 and math.sqrt(qx * qx + qy * qy) or math.max(qx, qy)) - CORNER
end

-- 캘 수 없는 벽(base)과 처음 상태(full). 모양은 모든 층이 같고, 마지막 층만 끝이 막혀 있다
local shapes = {}
local function shape(last)
	if shapes[last] then
		return shapes[last]
	end
	local base, full = buffer.create(CELLS), buffer.create(CELLS)
	for k = 0, NZ - 1 do
		for j = 0, NY - 1 do
			for i = 0, NX - 1 do
				local x, h, d = spot(i, j, k)
				local out = outside(x, h)
				local wall = out < 5 and math.clamp(0.5 + out / 4, 0, 1) or 0
				if last and d > Map.Length - 8 and out < 5 then
					wall = 1
				end
				local soil = out < 0 and math.min(math.clamp(0.5 + (d - 1) / 4, 0, 1), math.clamp(0.5 + (Map.Length - 1 - d) / 4, 0, 1)) or 0
				local fill = math.max(wall, soil)
				if h < -1 and out < 0 then
					wall, fill = 0, 0
				end
				local at = (k * NY + j) * NX + i
				buffer.writeu8(base, at, math.floor(wall * 255 + 0.5))
				buffer.writeu8(full, at, math.floor(fill * 255 + 0.5))
			end
		end
	end
	shapes[last] = { base = base, full = full }
	return shapes[last]
end

function Grid.new(layer)
	local cells = buffer.create(CELLS)
	buffer.copy(cells, 0, shape(layer == Map.Layers).full)
	return cells
end

-- 그 자리에 흙이 얼마나 남았는지(0~1). v는 채굴 구간 좌표
function Grid.read(cells, v)
	local i, k = (v.X - Grid.X0) // 4, v.Z // 4
	local j = (v.Y - v.Z * Map.Drop / Map.Length + Map.Drop + 4) // 4
	if i < 0 or i >= NX or j < 0 or j >= NY or k < 0 or k >= NZ then
		return 0
	end
	return buffer.readu8(cells, (k * NY + j) * NX + i) / 255
end

-- 그 자리나 바로 둘레(두 칸 안)의 흙이 파였는지. 처음부터 비어 있던 칸은 치지 않는다.
-- 서버가 곡괭이질 한두 번을 놓쳐도 떨어진 광물은 주울 수 있게 둘레까지 본다
function Grid.opened(cells, layer, v)
	local full = shape(layer == Map.Layers).full
	local i, k = (v.X - Grid.X0) // 4, v.Z // 4
	local j = (v.Y - v.Z * Map.Drop / Map.Length + Map.Drop + 4) // 4
	for c = math.max(0, k - 2), math.min(NZ - 1, k + 2) do
		for b = math.max(0, j - 2), math.min(NY - 1, j + 2) do
			for a = math.max(0, i - 2), math.min(NX - 1, i + 2) do
				local at = (c * NY + b) * NX + a
				if buffer.readu8(full, at) - buffer.readu8(cells, at) > 100 then
					return true
				end
			end
		end
	end
	return false
end

-- aim을 중심으로 깎는다. 깎인 양과, 다시 그려야 할 칸의 범위를 돌려준다
function Grid.dig(cells, layer, aim, power)
	local radius, strength = Config.dig(power, layer)
	local base = shape(layer == Map.Layers).base
	local reach = radius + 2
	local tilt = Map.Drop / Map.Length
	local i0, i1 = math.max(0, (aim.X - reach - Grid.X0) // 4), math.min(NX - 1, (aim.X + reach - Grid.X0) // 4)
	local k0, k1 = math.max(0, (aim.Z - reach) // 4), math.min(NZ - 1, (aim.Z + reach) // 4)
	-- 낮은 곳을 캐면 발밑 바닥까지 함께 파여서 늘 걸어갈 길이 생긴다
	local bottom = aim.Y <= 14 and math.min(1.5, aim.Y) or aim.Y
	-- 바닥이 기울어 있어서 위아래는 넉넉하게 본다
	local center = -aim.Z * tilt + Map.Drop + 4
	local j0 = math.max(0, (bottom - reach * (1 + tilt) + center) // 4)
	local j1 = math.min(NY - 1, (aim.Y + reach * (1 + tilt) + center) // 4)
	local removed = 0
	for k = k0, k1 do
		for j = j0, j1 do
			for i = i0, i1 do
				local at = (k * NY + j) * NX + i
				local full, wall = buffer.readu8(cells, at), buffer.readu8(base, at)
				if full > wall then
					local x, h, d = spot(i, j, k)
					local dy = h - math.clamp(h, bottom, aim.Y)
					local distance = math.sqrt((x - aim.X) ^ 2 + dy * dy + (d - aim.Z) ^ 2)
					local falloff = math.clamp((radius - distance) / 3 + 0.35, 0, 1)
					if falloff > 0 then
						local left = full - math.ceil(strength * falloff * 255)
						-- 바닥 바로 위에는 얇은 흙이 남지 않게 한다
						if left < wall + (h < 3 and 128 or 31) then
							left = wall
						end
						buffer.writeu8(cells, at, left)
						removed += (full - left) / 255
					end
				end
			end
		end
	end
	return removed, i0, i1, j0, j1, k0, k1
end

-- 칸의 상태를 지형으로 그린다. 클라이언트에서만 부른다
local function drawAll(cells, layer)
	-- 구간이 길고 비스듬해서, 앞에서부터 잘라 흙이 있는 높이만 그린다
	local tilt = Map.Drop / Map.Length
	for k0 = 0, NZ - 1, 8 do
		local k1 = math.min(NZ - 1, k0 + 7)
		local low = (-8 - (k1 * 4 + 4) * tilt + Map.Drop + 4) // 4
		local high = (Map.High + 8 - k0 * 4 * tilt + Map.Drop + 4) // 4
		Grid.draw(cells, layer, 0, NX - 1, math.max(0, low), math.min(NY - 1, high), k0, k1)
		if k0 % 32 == 0 then
			task.wait()
		end
	end
end
function Grid.draw(cells, layer, i0, i1, j0, j1, k0, k1)
	if not i0 then
		drawAll(cells, layer)
		return
	end
	i0, i1, j0, j1, k0, k1 = i0 or 0, i1 or NX - 1, j0 or 0, j1 or NY - 1, k0 or 0, k1 or NZ - 1
	if i1 < i0 or j1 < j0 or k1 < k0 then
		return
	end
	local AIR, material = Enum.Material.Air, Config.Layers[layer].material
	local start, floorY = Map.roomZ(layer) - Map.Room, bottomY(layer)
	local region = Region3.new(
		Vector3.new(Grid.X0 + i0 * 4, floorY + j0 * 4, start - (k1 + 1) * 4),
		Vector3.new(Grid.X0 + (i1 + 1) * 4, floorY + (j1 + 1) * 4, start - k0 * 4)
	)
	local materials, amounts = {}, {}
	for i = i0, i1 do
		local mx, ax = {}, {}
		for j = j0, j1 do
			local my, ay = {}, {}
			for k = k1, k0, -1 do
				local value = buffer.readu8(cells, (k * NY + j) * NX + i) / 255
				table.insert(ay, value)
				table.insert(my, value > 0 and material or AIR)
			end
			table.insert(mx, my)
			table.insert(ax, ay)
		end
		table.insert(materials, mx)
		table.insert(amounts, ax)
	end
	workspace.Terrain:WriteVoxels(region, 4, materials, amounts)
end

---------------------------------------------------------------- 광물 목록을 짧게 주고받기
Grid.OreIds = {}
for id in Config.Ores do
	table.insert(Grid.OreIds, id)
end
table.sort(Grid.OreIds)
local SIZE = 14
function Grid.pack(ores)
	local data = buffer.create(#ores * SIZE)
	for n, ore in ores do
		local at = (n - 1) * SIZE
		buffer.writeu8(data, at, table.find(Grid.OreIds, ore.id))
		buffer.writeu8(data, at + 1, ore.lucky and 1 or 0)
		buffer.writef32(data, at + 2, ore.at.X)
		buffer.writef32(data, at + 6, ore.at.Y)
		buffer.writef32(data, at + 10, ore.at.Z)
	end
	return data
end
function Grid.unpack(data)
	local ores = {}
	for n = 1, buffer.len(data) / SIZE do
		local at = (n - 1) * SIZE
		ores[n] = {
			id = Grid.OreIds[buffer.readu8(data, at)], lucky = buffer.readu8(data, at + 1) == 1,
			at = Vector3.new(buffer.readf32(data, at + 2), buffer.readf32(data, at + 6), buffer.readf32(data, at + 10)),
		}
	end
	return ores
end

return Grid
