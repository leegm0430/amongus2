-- 광부 한 명이 한 바퀴 도는 길. 서버는 언제 광물을 쌓을지, 클라이언트는 어디에 그릴지 여기서 똑같이 계산한다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local Map = require(script.Parent:WaitForChild("MineMap"))
local MinerPath = {}
local WALK = 13 -- 지상에서 엘리베이터까지 걷는 시간(초). 개인 공간의 위치와 상관없이 모두 같다

-- { kind, 시간, 시작, 끝 }  kind: Walk / Ride / Dig / Sell
function MinerPath.build(origin, layer, index, speed, digTime)
	speed = speed or 11
	-- 여덟 줄로 걷는다. 아홉 번째부터는 같은 줄에서 뒤따라간다
	local row = (index - 1) // 8
	local spread = ((index - 1) % 8 - 3.5) * 1.5
	local store = (origin * CFrame.new(16.5, 0.1, -83 + spread * 1.4)).Position
	local road = {
		store,
		(origin * CFrame.new(5 + spread * 0.5, 0.1, -96)).Position,
		(origin * CFrame.new(spread * 0.6, 0.1, -118)).Position,
		Vector3.new(spread, 0.1, 2),
		Vector3.new(spread, Map.EntryY + 0.1, Map.EntryZ - 1),
		Map.center(1) + Vector3.new(spread * 0.4, 0.7, 3),
	}
	local long = 0
	for i = 2, #road do
		long += (road[i] - road[i - 1]).Magnitude
	end
	local pace = long / (WALK * 11 / speed)
	local steps, total, sellAt = {}, 0, 0
	local function add(kind, time, from, to)
		table.insert(steps, { kind = kind, time = time, from = from, to = to })
		total += time
	end
	local function walk(from, to, v)
		add("Walk", (to - from).Magnitude / (v or speed), from, to)
	end
	local ride = layer > 1 and 1.6 * 11 / speed or 0.05
	local cab, deep = road[#road], Map.center(layer) + Vector3.new(spread * 0.4, 0.7, -3)
	-- 광맥마다 나눠 서고, 같은 광맥에서는 개인 공간마다 다른 각도로 둘러선다
	local number = math.round(math.deg(math.atan2(origin.Position.X, origin.Position.Z - 3)) / 29.4 + 2.5) -- 반원에서 왼쪽부터 0~5
	local which = (index - 1 + number * 3) % Map.Veins + 1
	local vein = Map.vein(layer, which)
	local out = CFrame.lookAt(vein, Map.center(layer)) * CFrame.Angles(0, (number - 2.5) * 0.36, 0)
	local spot = (out * CFrame.new(row * 1.3, 0.1, -6.3 - row * 2)).Position
	local face = (out * CFrame.new(row * 1.3, 0.1, -5.3 - row * 2)).Position
	local gate = Map.center(layer) + Vector3.new(spread * 0.4, 0.1, vein.Z > Map.center(layer).Z and 8 or -8)
	for i = 2, #road do
		walk(road[i - 1], road[i], pace)
	end
	add("Ride", ride, cab, deep)
	local inside = (gate - deep).Magnitude + (spot - gate).Magnitude
	local stride = inside / (32 / speed) -- 어느 광맥이든 걷는 시간은 같다
	walk(deep, gate, stride)
	walk(gate, spot, stride)
	add("Dig", digTime or Config.MinerDigTime, spot, face)
	walk(spot, gate, stride)
	walk(gate, deep, stride)
	add("Ride", ride, deep, cab)
	for i = #road, 2, -1 do
		walk(road[i], road[i - 1], pace)
	end
	sellAt = total
	add("Sell", 0.9, store, store + origin.RightVector)
	return steps, total, sellAt
end

return MinerPath
