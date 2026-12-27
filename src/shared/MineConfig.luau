-- 광산 게임의 모든 수치. 밸런스는 이 파일만 고치면 된다.
local Config = {}

local rgb = Color3.fromRGB

-- 갱도 모양은 MineMap에 있다
Config.Reach = 20 -- 캘 수 있는 거리
Config.SwingTime = 0.32 -- 곡괭이 한 번 휘두르는 시간(초)
Config.PickupRange = 10 -- 광물이 주워지는 거리
Config.ResetCooldown = 10 -- 광산 리셋 버튼을 다시 누를 수 있을 때까지(초)
Config.LuckyChance = 0.025 -- 다음 지층의 광물이 섞일 확률(지층 맨 끝 기준). 앞쪽은 거의 0이다
Config.OresPerLayer = 540

Config.Ores = {
	Coal = { name = "석탄", value = 14, color = rgb(44, 44, 54) },
	Copper = { name = "구리", value = 34, color = rgb(232, 124, 66) },
	Iron = { name = "철", value = 85, color = rgb(222, 204, 192) },
	Silver = { name = "은", value = 200, color = rgb(226, 238, 255), shine = true },
	Gold = { name = "금", value = 480, color = rgb(255, 176, 32), shine = true },
	Diamond = { name = "다이아몬드", value = 1200, color = rgb(80, 220, 255), shine = true },
	Ruby = { name = "루비", value = 3000, color = rgb(230, 30, 70), shine = true },
	Amethyst = { name = "자수정", value = 7500, color = rgb(176, 84, 255), shine = true },
	Fossil = { name = "화석", value = 0, color = rgb(236, 224, 196), shine = true },
	Star = { name = "별의 조각", value = 19000, color = rgb(246, 210, 104), shine = true },
}

-- need: 이 층을 한 번에 시원하게 캐는 힘(내 힘 + 곡괭이 힘). 모자라면 좁고 약하게 파인다.
-- ores: { 광물, 비율 }, 마지막이 그 지층의 대표 광물. xp: 한 번 캘 때 얻는 힘 경험치
Config.Layers = {
	{ name = "흙층", ground = "흙", material = Enum.Material.Ground, color = rgb(128, 90, 58), need = 6, xp = 1, ores = { { "Coal", 1 } } },
	{ name = "모래암층", ground = "모래암", material = Enum.Material.Sandstone, color = rgb(206, 166, 112), need = 14, xp = 2, ores = { { "Coal", 0.25 }, { "Copper", 0.75 } } },
	{ name = "돌층", ground = "돌", material = Enum.Material.Slate, color = rgb(128, 132, 144), need = 24, xp = 4, ores = { { "Copper", 0.25 }, { "Iron", 0.75 } } },
	{ name = "화강암층", ground = "화강암", material = Enum.Material.Rock, color = rgb(98, 96, 106), need = 33, xp = 7, ores = { { "Iron", 0.25 }, { "Silver", 0.75 } } },
	{ name = "현무암층", ground = "현무암", material = Enum.Material.Basalt, color = rgb(66, 56, 90), need = 43, xp = 12, ores = { { "Silver", 0.25 }, { "Gold", 0.75 } } },
	{ name = "수정층", ground = "수정암", material = Enum.Material.Glacier, color = rgb(120, 196, 232), need = 53, xp = 20, ores = { { "Gold", 0.3 }, { "Diamond", 0.7 } } },
	{ name = "용암층", ground = "굳은 용암", material = Enum.Material.CrackedLava, color = rgb(190, 82, 48), need = 63, xp = 34, ores = { { "Diamond", 0.25 }, { "Ruby", 0.75 } } },
	{ name = "흑요석층", ground = "흑요석", material = Enum.Material.Ice, color = rgb(78, 52, 124), need = 74, xp = 58, ores = { { "Ruby", 0.25 }, { "Amethyst", 0.75 } } },
	{ name = "지구핵", ground = "핵 결정", material = Enum.Material.Salt, color = rgb(164, 112, 68), need = 86, xp = 100, ores = { { "Amethyst", 0.3 }, { "Star", 0.7 } } },
}

-- 층마다 흙벽 앞에서 한 번 내는 해금 값. 첫 층은 처음부터 열려 있다
Config.LayerCosts = { 0, 400, 2500, 14000, 65000, 300000, 1300000, 6500000, 28000000 }

-- 재련 재료. 낮은 등급부터 1~9
Config.OreOrder = { "Coal", "Copper", "Iron", "Silver", "Gold", "Diamond", "Ruby", "Amethyst", "Star" }
Config.OreRank = {}
for rank, id in Config.OreOrder do
	Config.OreRank[id] = rank
end

-- 곡괭이 등급. 등급 번호만큼 깊은 층까지 캘 수 있다(9등급부터는 모든 층)
Config.PickGrades = {
	{ name = "일반", color = rgb(196, 202, 212), power = 0 },
	{ name = "고급", color = rgb(104, 214, 112), power = 6 },
	{ name = "희귀", color = rgb(84, 164, 255), power = 12 },
	{ name = "영웅", color = rgb(188, 110, 255), power = 18 },
	{ name = "전설", color = rgb(255, 190, 48), power = 24 },
	{ name = "신화", color = rgb(255, 82, 100), power = 30 },
	{ name = "초월", color = rgb(255, 128, 40), power = 36 },
	{ name = "천상", color = rgb(120, 236, 255), power = 44 },
	{ name = "우주", color = rgb(255, 120, 230), power = 52 },
	{ name = "절대", color = rgb(255, 250, 190), power = 62 },
}
-- 같은 등급 안의 여섯 종류. power, speed: 더해지는 힘과 공격 속도, weight: 나올 비율
Config.PickKinds = {
	{ power = 0, speed = 0, weight = 30 }, { power = 0, speed = 0.12, weight = 22 }, { power = 3, speed = 0, weight = 18 },
	{ power = 2, speed = 0.1, weight = 14 }, { power = 2, speed = 0.22, weight = 10 }, { power = 6, speed = 0.15, weight = 6 },
}
local PICKS = {
	{ { "나무", rgb(160, 116, 72), rgb(120, 200, 90) }, { "대나무", rgb(150, 190, 84), rgb(230, 240, 160) }, { "참나무", rgb(124, 82, 46), rgb(230, 190, 120) }, { "뼈", rgb(236, 228, 206), rgb(190, 60, 60) }, { "사슴뿔", rgb(196, 160, 116), rgb(250, 236, 200) }, { "화석", rgb(206, 190, 158), rgb(120, 210, 200) } },
	{ { "돌", rgb(140, 144, 154), rgb(90, 96, 110) }, { "조약돌", rgb(172, 178, 180), rgb(110, 180, 220) }, { "부싯돌", rgb(74, 78, 88), rgb(255, 150, 60) }, { "청동", rgb(176, 122, 66), rgb(90, 190, 160) }, { "황동", rgb(208, 170, 84), rgb(255, 240, 170) }, { "운철", rgb(92, 88, 100), rgb(255, 110, 70) } },
	{ { "구리", rgb(232, 124, 66), rgb(120, 220, 190) }, { "주석", rgb(190, 200, 210), rgb(160, 230, 255) }, { "철", rgb(206, 208, 216), rgb(120, 130, 150) }, { "강철", rgb(128, 146, 176), rgb(255, 214, 90) }, { "톱니", rgb(150, 120, 84), rgb(255, 170, 60) }, { "다마스쿠스", rgb(98, 106, 124), rgb(130, 220, 255) } },
	{ { "은", rgb(226, 238, 255), rgb(110, 170, 255) }, { "서리", rgb(176, 220, 244), rgb(240, 252, 255) }, { "백금", rgb(214, 226, 220), rgb(120, 255, 190) }, { "티타늄", rgb(120, 130, 142), rgb(255, 90, 70) }, { "월광", rgb(150, 160, 224), rgb(236, 236, 255) }, { "미스릴", rgb(110, 210, 214), rgb(200, 150, 255) } },
	{ { "금", rgb(255, 176, 32), rgb(255, 70, 80) }, { "모래폭풍", rgb(222, 184, 116), rgb(255, 140, 60) }, { "호박", rgb(236, 130, 24), rgb(255, 224, 120) }, { "장미금", rgb(240, 160, 146), rgb(255, 110, 170) }, { "태양", rgb(255, 206, 60), rgb(255, 110, 30) }, { "황제의", rgb(214, 150, 40), rgb(170, 60, 220) } },
	{ { "다이아", rgb(80, 220, 255), rgb(255, 255, 255) }, { "물결", rgb(60, 150, 236), rgb(150, 255, 240) }, { "사파이어", rgb(44, 96, 230), rgb(150, 220, 255) }, { "에메랄드", rgb(34, 190, 104), rgb(210, 255, 150) }, { "오로라", rgb(70, 220, 180), rgb(220, 120, 255) }, { "빙하", rgb(170, 226, 250), rgb(50, 120, 255) } },
	{ { "루비", rgb(230, 30, 70), rgb(255, 170, 190) }, { "불꽃질주", rgb(255, 92, 30), rgb(255, 220, 90) }, { "용암", rgb(92, 44, 36), rgb(255, 110, 20) }, { "화염", rgb(255, 120, 30), rgb(255, 236, 110) }, { "용의", rgb(150, 28, 40), rgb(120, 255, 130) }, { "불사조", rgb(255, 72, 40), rgb(255, 206, 60) } },
	{ { "자수정", rgb(176, 84, 255), rgb(240, 190, 255) }, { "바람", rgb(190, 240, 226), rgb(90, 220, 190) }, { "흑요석", rgb(44, 32, 70), rgb(170, 90, 255) }, { "그림자", rgb(24, 22, 34), rgb(255, 50, 110) }, { "천둥", rgb(80, 90, 116), rgb(110, 200, 255) }, { "번개", rgb(60, 76, 150), rgb(255, 244, 90) } },
	{ { "별의", rgb(255, 240, 170), rgb(255, 210, 80) }, { "혜성", rgb(120, 180, 240), rgb(255, 255, 255) }, { "은하", rgb(70, 50, 170), rgb(120, 230, 255) }, { "지구핵", rgb(214, 110, 40), rgb(255, 250, 200) }, { "초신성", rgb(255, 130, 200), rgb(255, 240, 130) }, { "태초의", rgb(250, 250, 255), rgb(120, 255, 240) } },
	{ { "시간의", rgb(214, 176, 90), rgb(90, 255, 220) }, { "차원", rgb(90, 40, 200), rgb(255, 90, 230) }, { "심연의", rgb(16, 20, 44), rgb(60, 130, 255) }, { "창조의", rgb(255, 255, 255), rgb(255, 200, 70) }, { "무한의", rgb(40, 220, 200), rgb(255, 80, 120) }, { "세계수", rgb(90, 170, 80), rgb(200, 255, 120) } },
}
-- id는 1~60: (등급 - 1) * 6 + 종류. tier: 캘 수 있는 가장 깊은 층
Config.Pickaxes = {}
for grade, list in PICKS do
	for kind, info in list do
		local power = Config.PickGrades[grade].power + Config.PickKinds[kind].power
		table.insert(Config.Pickaxes, {
			name = info[1] .. " 곡괭이", grade = grade, kind = kind, tier = math.min(grade, #Config.Layers), color = info[2], gem = info[3],
			power = power, speed = math.floor((1 + power * 0.0275 + Config.PickKinds[kind].speed) * 100 + 0.5) / 100,
		})
	end
end

---------------------------------------------------------------- 재련
Config.ForgeSlots = 5 -- 한 번에 넣는 광물 수
Config.ForgeCosts = { 30, 220, 1200, 6000, 28000, 120000, 660000, 2800000, 8000000 } -- 광물 하나마다 드는 돈
-- 광물 등급마다 나오는 곡괭이 등급의 확률(%)
local RESULTS = {}
for rank = 1, 7 do
	RESULTS[rank] = { [rank] = 38, [rank + 1] = 52, [rank + 2] = 10 }
end
RESULTS[8] = { [8] = 38, [9] = 57, [10] = 5 }
RESULTS[9] = { [9] = 85, [10] = 15 }

function Config.forgeCost(ores, get)
	local total = 0
	for _, id in ores do
		total += Config.ForgeCosts[Config.OreRank[id]]
	end
	return math.floor(total * (1 - 0.03 * (get("JStock") or 0)) + 0.5)
end
-- 곡괭이 등급별 확률(합계 100). 넣은 광물 등급의 평균으로 정한다
function Config.forgeChances(ores)
	local sum = 0
	for _, id in ores do
		sum += Config.OreRank[id]
	end
	local average = sum / #ores
	local low = math.floor(average)
	local part, chances = average - low, {}
	for grade = 1, #Config.PickGrades do
		local a, b = RESULTS[low][grade] or 0, RESULTS[math.min(9, low + 1)][grade] or 0
		chances[grade] = a * (1 - part) + b * part
	end
	return chances
end
-- 여섯 종류의 확률(합계 100). 서로 다른 광물을 섞을수록 뒤쪽의 좋은 종류가 잘 나온다
function Config.forgeKinds(ores)
	local seen, count = {}, 0
	for _, id in ores do
		if not seen[id] then
			seen[id] = true
			count += 1
		end
	end
	local weights, total = {}, 0
	for kind, info in Config.PickKinds do
		weights[kind] = info.weight * (1 + 0.1 * (count - 1)) ^ (kind - 1)
		total += weights[kind]
	end
	for kind in weights do
		weights[kind] *= 100 / total
	end
	return weights, count
end
-- 0~1 난수 두 개로 곡괭이 id를 고른다
function Config.pickForge(ores, a, b)
	local function choose(chances, value)
		local last = 1
		value *= 100
		for i, chance in chances do
			if chance > 0 then
				last = i
				if value < chance then
					break
				end
				value -= chance
			end
		end
		return last
	end
	local grade, kind = choose(Config.forgeChances(ores), a), choose((Config.forgeKinds(ores)), b)
	return (grade - 1) * #Config.PickKinds + kind
end
-- 곡괭이를 받은 광부: 가져오는 광물 배수와 빠르기 배수
function Config.gearBoost(id)
	local info = Config.Pickaxes[id]
	if not info then
		return 1, 1
	end
	return 1.1 + info.power * 0.03, 1 + (info.speed - 1) * 0.25
end
-- 자동 배치에서 줄 세울 때 쓰는 값
function Config.pickScore(id)
	return Config.Pickaxes[id].power + Config.Pickaxes[id].speed * 12
end
-- 이 곡괭이를 쓰고 있는 사람 수(나와 광부). 하나는 한 명만 쓸 수 있다
function Config.pickUsed(get, id)
	local used = get("Pickaxe") == id and 1 or 0
	for slot = 1, Config.MaxSlots do
		used += get("Gear" .. slot) == id and 1 or 0
	end
	return used
end
-- 예전 상점 곡괭이 30종의 번호를 새 번호로
Config.OldPickaxes = {}
for tier, count in { 3, 3, 3, 3, 3, 3, 4, 4, 4 } do
	for n = 1, count do
		table.insert(Config.OldPickaxes, (tier - 1) * 6 + ({ 1, 3, 4, 6 })[n])
	end
end
-- 그 층을 캘 수 있는 가장 낮은 등급의 첫 곡괭이
function Config.firstPickaxe(tier)
	for i, info in Config.Pickaxes do
		if info.tier >= tier then
			return i
		end
	end
end
local function pickaxe(get)
	return Config.Pickaxes[math.max(1, get("Pickaxe") or 1)]
end
-- 아래 함수들의 get은 속성 이름을 넣으면 값을 돌려주는 함수
function Config.swingTime(get)
	return Config.SwingTime / pickaxe(get).speed
end
function Config.totalPower(get)
	return math.max(1, get("Power") or 1) + (get("BuffPower") or 0) + pickaxe(get).power
end
function Config.canDig(get, layer)
	return (layer == 1 or get("U" .. layer) == 1) and pickaxe(get).tier >= layer
end
-- 지금 캘 수 있는 가장 깊은 층. 광부들이 여기서 일한다
function Config.workLayer(get)
	local layer = 1
	while Config.Layers[layer + 1] and Config.canDig(get, layer + 1) do
		layer += 1
	end
	return layer
end

-- cost: 첫 가격, growth: 단계마다 가격이 몇 배가 되는지
local GROWING = {
	-- soft단계부터는 가격이 growth2배씩만 오른다
	Speed = { cost = 60, growth = 1.7, max = 40, soft = 12, growth2 = 1.28 },
	Bag = { cost = 45, growth = 1.55, max = 20 },
}
Config.UpgradeOrder = { "Speed", "Bag" }
Config.UpgradeNames = { Speed = "이동속도", Bag = "가방" }
Config.UpgradeHints = {
	Speed = "더 빨리 움직여요",
	Bag = "한 번에 더 많이 담아요",
}

-- 광부: 흙층을 뚫고 모래암층에 닿으면 열린다. 뽑기는 무료이고, 나온 광부 중 원하는 광부를 돈으로 산다.
-- 플레이어가 캘 수 있는 가장 깊은 층에서 일한다.
Config.MinerNeedLayer = 2
Config.MinerDigTime = 12 -- 아래에서 캐는 시간(초)
Config.BoardReach = 48 -- 게시판 버튼을 누를 수 있는 거리

-- 행운이 start단계를 넘으면 그 등급이 0%에서 시작해 단계마다 step%씩 cap%까지 오른다. 나머지는 모두 일반이다.
Config.Grades = {
	{ name = "일반", power = 1, price = 300, color = rgb(196, 202, 212) },
	{ name = "고급", power = 2, price = 2500, start = 1, step = 2.5, cap = 35, color = rgb(104, 214, 112) },
	{ name = "희귀", power = 4, price = 20000, start = 9, step = 1.5, cap = 24, color = rgb(84, 164, 255) },
	{ name = "영웅", power = 9, price = 150000, start = 17, step = 0.8, cap = 12, color = rgb(188, 110, 255) },
	{ name = "전설", power = 22, price = 1200000, start = 25, step = 0.25, cap = 4, color = rgb(255, 190, 48) },
	{ name = "신화", power = 60, price = 12000000, start = 33, step = 0.05, cap = 0.4, color = rgb(255, 82, 100) },
}

-- 같은 등급 안의 다섯 광부. weight는 등급이 정해진 뒤 뽑힐 비율(%)
local KINDS = {
	{ power = 1, speed = 1, price = 1, weight = 30 },
	{ power = 0.9, speed = 1.25, price = 1.3, weight = 25 },
	{ power = 1.4, speed = 0.9, price = 1.6, weight = 20 },
	{ power = 1.2, speed = 1.2, price = 2.1, weight = 15 },
	{ power = 1.6, speed = 1.1, price = 2.8, weight = 10 },
}
local NAMES = {
	{ "신입 광부", "날쌘 견습생", "뚝심 아저씨", "야간반 광부", "베테랑 광부" },
	{ "철광 기술자", "수레 배달꾼", "털보 난쟁이", "측량 전문가", "발파 대장" },
	{ "수정 사냥꾼", "닌자 광부", "북극 광부", "심해 잠수부", "강철 로봇" },
	{ "해골 광부", "해적 선장", "바위 기사", "보석 마법사", "사막의 왕자" },
	{ "용암 거인", "천둥 질주자", "황금 임금님", "얼음 여왕", "우주 비행사" },
	{ "별의 수호자", "그림자 군주", "용의 후예", "시간 여행자", "지구핵의 주인" },
}
-- id는 1~30. power: 벌이 배수, speed: 걷고 캐는 빠르기
Config.Miners = {}
for grade, names in NAMES do
	for kind, name in names do
		local info, base = KINDS[kind], Config.Grades[grade]
		local price = base.price * info.price
		local unit = 10 ^ math.max(1, math.floor(math.log10(price)) - 1)
		table.insert(Config.Miners, {
			name = name, grade = grade, kind = kind,
			power = math.floor(base.power * info.power * 10 + 0.5) / 10,
			speed = info.speed,
			price = math.floor(price / unit + 0.5) * unit,
		})
	end
end
-- 시간당 벌이의 크기. 좋은 순으로 줄 세울 때 쓴다.
function Config.minerValue(id)
	return Config.Miners[id].power * Config.Miners[id].speed
end

Config.RollCounts = { 1, 2, 3, 5, 10 } -- 한 번에 뽑는 수
Config.RollTime = 1.8 -- 뽑기 사이의 간격(초)

-- Slots: 함께 일하는 광부 수, Speed: 걷는 속도와 엘리베이터, Luck: 높은 등급 확률, Rolls: 한 번에 뽑는 수
Config.MinerUpgrades = {
	Slots = { attribute = "MinerSlots", board = "HireBoard", costs = { 1500, 8000, 50000, 300000, 2000000, 12000000 } },
	Speed = { attribute = "MinerSpeed", board = "HireBoard", cost = 1000, growth = 2.1, max = 10 },
	Luck = { attribute = "MinerLuck", board = "LuckBoard", cost = 300, growth = 1.32, max = 41 },
	Rolls = { attribute = "MinerRolls", board = "LuckBoard", costs = { 2000, 15000, 150000, 1500000 } },
}
function Config.minerCost(kind, level)
	local info = Config.MinerUpgrades[kind]
	if info.costs then
		return info.costs[level]
	end
	return level < info.max and math.floor(info.cost * info.growth ^ (level - 1) / 10 + 0.5) * 10 or nil
end
function Config.minerSpeed(level)
	return 11 * (1 + 0.12 * (level - 1))
end
function Config.minerSlots(level)
	return level + 1
end

Config.MaxSlots = Config.minerSlots(#Config.MinerUpgrades.Slots.costs + 1)

-- 등급별 확률(합계 100)
function Config.gradeChances(luckLevel)
	local chances, rest = {}, 100
	for i = #Config.Grades, 2, -1 do
		local info = Config.Grades[i]
		chances[i] = math.clamp((luckLevel - info.start) * info.step, 0, info.cap)
		rest -= chances[i]
	end
	chances[1] = rest
	return chances
end

-- 0~1 난수 두 개로 광부 id를 고른다
function Config.pickMiner(luckLevel, a, b)
	local grade, value = 1, a * 100
	local chances = Config.gradeChances(luckLevel)
	for i = #chances, 2, -1 do
		if value < chances[i] then
			grade = i
			break
		end
		value -= chances[i]
	end
	local kind, left = #KINDS, b * 100
	for i, info in KINDS do
		if left < info.weight then
			kind = i
			break
		end
		left -= info.weight
	end
	return (grade - 1) * #KINDS + kind
end

-- 화석: FossilLayer층부터 광물 자리마다 FossilChance 확률로 묻혀 있다(한 층에 두세 개 정도)
Config.FossilLayer = 3
Config.LabLayer = 3 -- 돌층을 캘 수 있게 되면 연구소가 열린다
Config.FossilChance = 0.0135
Config.ResearchTime = { [3] = 60, [4] = 120, [5] = 180, [6] = 360, [7] = 720, [8] = 1200, [9] = 1800 } -- 연구 시간(초). 게임을 꺼도 흐른다
Config.LabStands = 3 -- 동시에 연구할 수 있는 수
-- 화석을 얻은 층마다 등급이 나올 확률(%): 일반, 고급, 희귀, 영웅, 전설, 신화
Config.FossilGrades = {
	[3] = { 85, 14, 1, 0, 0, 0 },
	[4] = { 74, 22, 4, 0, 0, 0 },
	[5] = { 62, 28, 9, 1, 0, 0 },
	[6] = { 38, 36, 20, 5.5, 0.5, 0 },
	[7] = { 18, 34, 30, 14.5, 3.3, 0.2 },
	[8] = { 5, 22, 36, 27, 9, 1 },
	[9] = { 0, 10, 30, 37, 19, 4 },
}

-- 동물 버프. 등급마다 다섯 마리가 버프 하나씩을 맡는다. values는 등급 순서
Config.Buffs = {
	{ key = "BuffOre", name = "광물 추가 확률", icon = "💎", values = { 0.05, 0.08, 0.13, 0.2, 0.32, 0.5 }, percent = true },
	{ key = "BuffSpeed", name = "이동속도", icon = "👟", values = { 1, 2, 3, 4, 6, 8 } },
	{ key = "BuffPower", name = "힘", icon = "💪", values = { 1, 2, 3, 4, 5, 7 } },
	{ key = "BuffMoney", name = "돈", icon = "💰", values = { 0.05, 0.1, 0.16, 0.25, 0.4, 0.7 }, percent = true },
	{ key = "BuffBag", name = "가방", icon = "🎒", values = { 4, 8, 14, 22, 35, 60 }, unit = "칸" },
}
local ANIMALS = {
	{ "삼엽충", "콤프소그나투스", "프로토케라톱스", "암모나이트", "디플로카울루스" },
	{ "안킬로사우루스", "갈리미무스", "파키케팔로사우루스", "파라사우롤로푸스", "글립토돈" },
	{ "테리지노사우루스", "벨로시랩터", "트리케라톱스", "딜로포사우루스", "스테고사우루스" },
	{ "바리오닉스", "프테라노돈", "스피노사우루스", "검치호랑이", "매머드" },
	{ "기가노토사우루스", "케찰코아틀루스", "티라노사우루스", "황금뿔 사슴", "브라키오사우루스" },
	{ "수정 드래곤", "번개 그리핀", "용암 드래곤", "황금 불사조", "우주 거북" },
}
Config.Animals = {} -- id는 1~30
for grade, names in ANIMALS do
	for buff, name in names do
		table.insert(Config.Animals, { name = name, grade = grade, buff = buff, value = Config.Buffs[buff].values[grade] })
	end
end
function Config.buffText(buff, value)
	local info = Config.Buffs[buff]
	return `{info.icon} {info.name} +{info.percent and math.floor(value * 100 + 0.5) .. "%" or value .. (info.unit or "")}`
end
Config.PenStart = 1 -- 울타리에 처음 넣을 수 있는 수
Config.PenCosts = { 100000, 500000, 2000000, 6000000, 15000000 } -- 한 칸씩 늘리는 값(최대 6마리)
function Config.penSlots(level)
	return Config.PenStart + level - 1
end
-- 0~1 난수 두 개로 동물 id를 고른다
function Config.pickAnimal(layer, a, b)
	local value, grade = a * 100, 1
	for i, chance in Config.FossilGrades[layer] do
		if chance > 0 then
			grade = i
			if value < chance then
				break
			end
		end
		value -= chance
	end
	return (grade - 1) * 5 + math.min(5, math.floor(b * 5) + 1)
end
function Config.clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- 잠수 광산: 곡괭이를 한 번 내려칠 때마다 pay만큼 돈, xp만큼 힘 경험치
Config.AfkTime = 1 -- 곡괭이질 간격(초)
Config.AfkRange = 16 -- 바위 가운데에서 이만큼 안에 있으면 캔다
Config.AfkHit = 0.53 -- 휘두르기 시작해서 바위에 닿을 때까지(초)
-- pay는 그 지층 광물 하나 값의 약 8%, xp는 직접 캘 때의 절반
Config.AfkTiers = {
	{ cost = 0, pay = 1, xp = 1 },
	{ cost = 500, pay = 2, xp = 1 },
	{ cost = 3000, pay = 6, xp = 2 },
	{ cost = 9000, pay = 14, xp = 4 },
	{ cost = 30000, pay = 33, xp = 6 },
	{ cost = 100000, pay = 80, xp = 10 },
	{ cost = 320000, pay = 200, xp = 17 },
	{ cost = 1000000, pay = 510, xp = 29 },
	{ cost = 3200000, pay = 1250, xp = 50 },
}

-- 광부가 한 번 올라올 때 파는 값 = 그 지층 광물 하나의 평균 값
function Config.oreMaterial(id)
	return (id == "Coal" or id == "Fossil") and Enum.Material.Slate or (id == "Star" or id == "Diamond" or id == "Ruby" or id == "Amethyst") and Enum.Material.Glass or Enum.Material.Metal
end

-- 공용 광산까지 오가는 길이 길어서 한 번에 광물 두 개 값을 가져온다
Config.MinerLoad = 2
-- gear: 광부가 든 곡괭이 번호(없으면 0)
function Config.minerPay(layer, id, gear)
	local total = 0
	for _, ore in Config.Layers[layer].ores do
		local id, chance = ore[1], ore[2]
		total += chance * Config.Ores[id].value
	end
	return math.floor(total * Config.MinerLoad * Config.Miners[id].power * (Config.gearBoost(gear)) + 0.5)
end

-- 잠수 광산과 아르바이트 방의 문을 여는 값
Config.AfkDoors = { 200, 1000, 4000, 12000, 40000, 130000, 420000, 1300000, 4200000 }
Config.JobDoors = { 300, 1500, 6000, 18000, 60000, 200000, 600000, 2000000, 6000000 }

-- 층마다 하나씩 있는 아르바이트. pay: 한 번 끝낼 때 받는 알바 코인, time: 아무리 빨라도 걸리는 시간(초, 서버 검사용)
Config.Jobs = {
	{ kind = "Carry", name = "흙 자루 나르기", pay = 2, time = 3 },
	{ kind = "Timing", name = "모래 체 치기", pay = 3, time = 2 },
	{ kind = "Sort", name = "돌 분류하기", pay = 4, time = 2 },
	{ kind = "Push", name = "광차 밀기", pay = 7, time = 4 },
	{ kind = "Lamp", name = "랜턴 켜기", pay = 11, time = 4 },
	{ kind = "Memory", name = "수정 음 따라 치기", pay = 17, time = 4 },
	{ kind = "Cool", name = "용암 식히기", pay = 25, time = 4 },
	{ kind = "Carve", name = "흑요석 다듬기", pay = 36, time = 3 },
	{ kind = "Balance", name = "핵 안정시키기", pay = 52, time = 6 },
}
-- 알바 코인으로 사는 강화
Config.JobUpgrades = {
	{ key = "JPay", name = "알바 보수", icon = "🎫", cost = 20, growth = 1.6, max = 10, step = 0.1, percent = true },
	{ key = "JStock", name = "재련 비용", icon = "⚒️", cost = 15, growth = 1.5, max = 10, step = -0.03, percent = true },
	{ key = "JLab", name = "연구 시간", icon = "🔬", cost = 30, growth = 1.6, max = 10, step = -0.04, percent = true },
	{ key = "JFossil", name = "화석 확률", icon = "🦴", cost = 40, growth = 1.65, max = 10, step = 0.1, percent = true },
	{ key = "JPick", name = "줍는 범위", icon = "🧲", cost = 15, growth = 1.5, max = 8, step = 1.5 },
}
function Config.jobCost(info, level)
	return level < info.max and math.floor(info.cost * info.growth ^ level + 0.5) or nil
end
-- 다른 사람의 뽑기에서 나온 광부를 살 때 내는 로벅스 상품. 등급 순서.
-- Creator Hub에서 개발자 상품을 만들고 그 번호를 id에 넣으면 켜진다. 0이면 준비 중. robux는 화면에 보여 줄 가격이다.
Config.StealProducts = {
	{ id = 0, robux = 9 }, { id = 0, robux = 19 }, { id = 0, robux = 39 },
	{ id = 0, robux = 79 }, { id = 0, robux = 199 }, { id = 0, robux = 499 },
}

function Config.maxLevel(kind)
	return GROWING[kind].max
end

-- 다음 단계 가격. 최대 단계면 nil
function Config.cost(kind, level)
	if level >= Config.maxLevel(kind) then
		return nil
	end
	local info = GROWING[kind]
	local step, soft = level - 1, info.soft or math.huge
	return math.floor(info.cost * info.growth ^ math.min(step, soft) * (info.growth2 or 1) ^ math.max(0, step - soft) / 5 + 0.5) * 5
end

-- 힘은 돈이 아니라 곡괭이질 경험치로 오른다
Config.MaxPower = 100
function Config.xpNeeded(level)
	-- 31레벨부터는 필요한 경험치가 천천히 늘어난다
	return math.floor(30 * 1.3 ^ math.min(level - 1, 30) * 1.06 ^ math.max(0, level - 31))
end

-- 한 번 휘두를 때 깎이는 반지름과 세기(1이면 통째로 사라짐). level은 Config.totalPower
Config.DigGrowth = 1.0667 -- 힘 1마다 넓어지는 배수
Config.BaseDig = 6.8 -- 힘이 need와 같을 때의 반지름
Config.DigSoft = 8 -- need보다 이만큼 세지면 그 뒤로는 힘 1마다 0.25씩 넓어진다
Config.MinDig, Config.MaxDig = 5, 28
function Config.dig(level, layer)
	local over = level - Config.Layers[layer].need
	local radius = Config.BaseDig * Config.DigGrowth ^ math.min(over, Config.DigSoft) + math.max(0, over - Config.DigSoft) * 0.25
	return math.clamp(radius, Config.MinDig, Config.MaxDig), math.min(1, 1.24 ^ over)
end

function Config.walkSpeed(level)
	return 16 + (level - 1)
end

function Config.capacity(level)
	return 10 + (level - 1) * 4
end

function Config.describe(kind, level)
	if kind == "Speed" then
		return tostring(Config.walkSpeed(level))
	end
	return Config.capacity(level) .. "칸"
end

-- 받침이 있으면 "이", 없으면 "가"
function Config.subject(word)
	local code = utf8.codepoint(word, utf8.offset(word, -1))
	return word .. ((code - 0xAC00) % 28 > 0 and "이" or "가")
end

function Config.format(n)
	if n < 10000 then
		return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		if n >= unit[1] then
			return string.format("%.1f%s", math.floor(n / unit[1] * 10) / 10, unit[2])
		end
	end
end

return Config
