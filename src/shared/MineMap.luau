-- 공용 광산의 모양. 입구에서 -Z로 내려가고, 층마다 [정사각형 방 → 비스듬한 채굴 구간]이 반복된다.
local Map = {}

Map.Room = 96 -- 방 한 변
Map.RoomHeight = 28
Map.Half, Map.High = 30, 26 -- 채굴 구간의 반 너비와 높이
Map.Length, Map.Drop = 416, 208 -- 채굴 구간의 길이와 내려가는 깊이
Map.Pitch = Map.Room + Map.Length
Map.EntryZ, Map.EntryY = -72, -36 -- 첫 방의 앞쪽 끝과 바닥
Map.Layers = 9
Map.EntryHalf = 22 -- 입구 통로의 반 너비. 이보다 옆은 마을 동굴
Map.StreetX = 106 -- 입구 양옆 동굴의 가운데. 왼쪽(-)은 대장간, 오른쪽(+)은 마을

function Map.roomZ(layer)
	return Map.EntryZ - (layer - 1) * Map.Pitch
end
function Map.roomY(layer)
	return Map.EntryY - (layer - 1) * Map.Drop
end
-- 방 가운데 바닥
function Map.center(layer)
	return Vector3.new(0, Map.roomY(layer), Map.roomZ(layer) - Map.Room / 2)
end
function Map.afkCenter(layer)
	return Map.center(layer) + Vector3.new(-Map.Room / 2 - 26, 0, 0)
end
function Map.jobCenter(layer)
	return Map.center(layer) + Vector3.new(Map.Room / 2 + 26, 0, 0)
end

-- 판매대 앞에 서는 자리
function Map.shop(layer)
	return Map.center(layer) + Vector3.new(-35.5, 0, -32.5)
end
-- 방 안에 튀어나와 있는 광맥(광부들이 캐는 곳)의 바닥 가운데
local VEINS = {
	Vector3.new(-41, 0, -15), Vector3.new(41, 0, -15), Vector3.new(-42, 0, 15), Vector3.new(42, 0, -30),
	Vector3.new(-38, 0, 38), Vector3.new(35, 0, -41), Vector3.new(42, 0, 15), Vector3.new(38, 0, 38),
}
Map.Veins = #VEINS
function Map.vein(layer, i)
	return Map.center(layer) + VEINS[i]
end

-- 채굴 구간 좌표: X 좌우, Y 바닥에서 위로, Z 입구에서 안쪽으로
function Map.toDig(layer, p)
	local d = Map.roomZ(layer) - Map.Room - p.Z
	return Vector3.new(p.X, p.Y - (Map.roomY(layer) - d * Map.Drop / Map.Length), d)
end
function Map.toWorld(layer, v)
	return Vector3.new(v.X, Map.roomY(layer) - v.Z * Map.Drop / Map.Length + v.Y, Map.roomZ(layer) - Map.Room - v.Z)
end

-- "Entry" / "Room" / "Dig" 와 층 번호. 광산 밖이면 nil
function Map.find(p)
	if p.Z > -6 or math.abs(p.X) > 106 then
		return nil
	end
	local along = Map.EntryZ - p.Z
	if along < 0 then
		if math.abs(p.X) > Map.EntryHalf then
			return nil -- 입구 양옆을 파서 만든 마을
		end
		if p.Y > 26 + p.Z * 0.5 then
			return nil -- 입구 지붕 위
		end
		return "Entry", 1
	end
	local layer = math.clamp(along // Map.Pitch + 1, 1, Map.Layers)
	if p.Y > Map.roomY(layer) + Map.RoomHeight + 4 then
		return nil
	end
	return along - (layer - 1) * Map.Pitch < Map.Room and "Room" or "Dig", layer
end

return Map
