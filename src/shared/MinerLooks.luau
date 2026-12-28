-- 광부 50명의 생김새. 일하는 광부, 뽑기 무대, 가방과 도감 화면이 모두 이 모양을 쓴다.
local Config = require(script.Parent:WaitForChild("MineConfig"))
local PickaxeLooks = require(script.Parent:WaitForChild("PickaxeLooks"))
local Looks = {}

local V, C, rgb, M = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material
local SKIN = rgb(236, 192, 150)
local TAN, DARK, BONE, STEEL = rgb(196, 144, 102), rgb(38, 38, 50), rgb(238, 234, 218), rgb(150, 160, 178)

-- 발밑이 0, 앞이 -Z. 팔다리는 관절(pivot)을 중심으로 돈다
local PIVOT = {
	Torso = V(0, 2, 0), Sack = V(0, 2, 0),
	LeftArm = V(-1.45, 3.9, 0), RightArm = V(1.45, 3.9, 0), LeftLeg = V(-0.5, 2, 0), RightLeg = V(0.5, 2, 0),
}

-- 순서는 MineConfig의 이름 순서와 같다
local SPECS = {
	{ shirt = rgb(214, 126, 72), hat = "helmet", hatColor = rgb(250, 204, 60) },
	{ shirt = rgb(92, 176, 214), hat = "cap", hatColor = rgb(232, 84, 72), scale = 0.86 },
	{ shirt = rgb(150, 66, 58), hat = "band", hatColor = BONE, beard = rgb(84, 58, 40), scale = 1.1 },
	{ shirt = rgb(52, 62, 96), hat = "helmet", hatColor = rgb(70, 82, 128), goggles = rgb(255, 232, 130) },
	{ shirt = rgb(94, 112, 76), hat = "helmet", hatColor = rgb(226, 226, 222), beard = rgb(214, 214, 210), belt = rgb(120, 78, 42) },

	{ shirt = rgb(72, 108, 158), hat = "helmet", hatColor = rgb(240, 138, 46), goggles = rgb(120, 220, 255), belt = rgb(92, 66, 42) },
	{ shirt = rgb(238, 190, 70), hat = "cap", hatColor = rgb(66, 150, 88), pack = rgb(150, 104, 62) },
	{ shirt = rgb(66, 128, 74), hat = "horns", hatColor = STEEL, beard = rgb(206, 98, 40), belt = rgb(226, 178, 62), scale = 0.82 },
	{ shirt = rgb(190, 172, 132), hat = "brim", hatColor = rgb(140, 104, 66), goggles = DARK, pack = rgb(96, 110, 78) },
	{ shirt = rgb(208, 58, 50), hat = "helmet", hatColor = rgb(208, 58, 50), pack = rgb(232, 72, 56), mask = DARK },

	{ shirt = rgb(70, 150, 196), hat = "hood", hatColor = rgb(56, 104, 156), orbit = rgb(130, 232, 255) },
	{ shirt = rgb(36, 38, 54), pants = rgb(28, 30, 42), hat = "band", hatColor = rgb(222, 52, 62), mask = rgb(36, 38, 54), scale = 0.94 },
	{ shirt = rgb(226, 236, 246), pants = rgb(140, 160, 184), hat = "hood", hatColor = BONE, beard = rgb(232, 240, 248), shoulders = BONE },
	{ shirt = rgb(196, 146, 60), pants = rgb(150, 108, 46), hat = "dome", hatColor = rgb(206, 156, 66), pack = STEEL },
	{ shirt = STEEL, pants = rgb(104, 112, 130), skin = rgb(178, 188, 204), hat = "antenna", hatColor = rgb(130, 140, 160), eyes = rgb(90, 220, 255), shoulders = rgb(84, 128, 196), metal = true },

	{ shirt = rgb(62, 54, 78), pants = BONE, skin = BONE, hat = "helmet", hatColor = rgb(104, 78, 150), eyes = rgb(190, 110, 255), belt = BONE },
	{ shirt = rgb(150, 40, 48), hat = "tricorn", hatColor = rgb(40, 34, 42), beard = rgb(44, 34, 30), belt = rgb(232, 184, 64), cape = rgb(40, 34, 42) },
	{ shirt = rgb(120, 126, 142), pants = rgb(92, 98, 112), skin = rgb(120, 126, 142), hat = "horns", hatColor = rgb(98, 104, 122), eyes = rgb(255, 176, 60), shoulders = rgb(154, 160, 176), cape = rgb(112, 58, 170), scale = 1.12 },
	{ shirt = rgb(94, 56, 170), pants = rgb(66, 40, 124), hat = "wizard", hatColor = rgb(94, 56, 170), beard = rgb(232, 232, 240), orbit = rgb(206, 130, 255) },
	{ shirt = rgb(244, 236, 214), pants = rgb(226, 214, 186), skin = TAN, hat = "turban", hatColor = rgb(248, 244, 232), belt = rgb(236, 180, 52), cape = rgb(186, 60, 130) },

	{ shirt = rgb(74, 44, 42), pants = rgb(54, 34, 36), skin = rgb(255, 122, 40), hat = "horns", hatColor = rgb(74, 44, 42), eyes = rgb(255, 240, 120), shoulders = rgb(255, 104, 30), glow = true, scale = 1.32 },
	{ shirt = rgb(48, 58, 110), pants = rgb(36, 42, 82), hat = "band", hatColor = rgb(255, 236, 90), eyes = rgb(255, 244, 120), wings = rgb(255, 230, 80), glow = true },
	{ shirt = rgb(250, 190, 44), pants = rgb(150, 36, 48), hat = "crown", hatColor = rgb(255, 208, 64), beard = rgb(250, 226, 150), cape = rgb(190, 36, 52), shoulders = rgb(255, 214, 90), scale = 1.12 },
	{ shirt = rgb(150, 220, 250), pants = rgb(196, 236, 255), skin = rgb(222, 240, 252), hat = "crown", hatColor = rgb(160, 236, 255), eyes = rgb(60, 150, 255), cape = rgb(210, 242, 255), orbit = rgb(170, 240, 255), glow = true },
	{ shirt = rgb(240, 242, 248), pants = rgb(220, 224, 234), hat = "bubble", hatColor = rgb(240, 242, 248), pack = rgb(206, 212, 226), shoulders = rgb(255, 130, 50), belt = rgb(70, 130, 230) },

	{ shirt = rgb(44, 40, 112), pants = rgb(32, 30, 84), skin = rgb(206, 196, 255), hat = "halo", hatColor = rgb(255, 240, 150), eyes = rgb(255, 250, 200), wings = rgb(255, 244, 180), orbit = rgb(255, 250, 210), glow = true },
	{ shirt = rgb(26, 22, 38), pants = rgb(20, 16, 30), skin = rgb(40, 32, 58), hat = "hood", hatColor = rgb(26, 22, 38), eyes = rgb(255, 50, 90), cape = rgb(60, 20, 70), orbit = rgb(170, 40, 120), glow = true },
	{ shirt = rgb(170, 34, 44), pants = rgb(110, 24, 38), skin = rgb(206, 72, 60), hat = "horns", hatColor = rgb(120, 24, 40), eyes = rgb(255, 220, 80), wings = rgb(200, 40, 50), shoulders = rgb(255, 170, 60), glow = true, scale = 1.22 },
	{ shirt = rgb(74, 58, 48), pants = rgb(54, 46, 48), hat = "brim", hatColor = rgb(74, 58, 48), goggles = rgb(90, 255, 220), belt = rgb(214, 160, 70), cape = rgb(54, 46, 48), orbit = rgb(90, 255, 220), glow = true },
	{ shirt = rgb(255, 120, 40), pants = rgb(120, 40, 30), skin = rgb(255, 196, 90), hat = "crown", hatColor = rgb(255, 80, 60), eyes = rgb(255, 255, 240), shoulders = rgb(255, 210, 90), wings = rgb(255, 120, 50), orbit = rgb(255, 180, 70), glow = true, scale = 1.35 },

	{ shirt = rgb(58, 74, 104), pants = rgb(40, 50, 74), hat = "band", hatColor = rgb(130, 220, 255), mask = rgb(40, 50, 74), eyes = rgb(150, 230, 255), cape = rgb(80, 130, 190), orbit = rgb(140, 220, 255), scale = 1.06 },
	{ shirt = rgb(70, 40, 46), pants = BONE, skin = BONE, hat = "crown", hatColor = rgb(214, 160, 60), eyes = rgb(255, 90, 40), cape = rgb(110, 24, 36), shoulders = BONE, belt = rgb(214, 160, 60), scale = 1.18 },
	{ shirt = rgb(24, 86, 110), pants = rgb(16, 58, 80), skin = rgb(90, 190, 180), hat = "horns", hatColor = rgb(20, 70, 96), eyes = rgb(255, 230, 120), beard = rgb(40, 130, 130), shoulders = rgb(60, 180, 170), orbit = rgb(90, 220, 230), scale = 1.24 },
	{ shirt = rgb(255, 214, 120), pants = rgb(236, 170, 70), skin = TAN, hat = "halo", hatColor = rgb(255, 170, 50), eyes = rgb(255, 120, 30), cape = rgb(224, 96, 36), belt = rgb(255, 240, 180), orbit = rgb(255, 170, 60) },
	{ shirt = rgb(46, 44, 80), pants = rgb(32, 30, 58), hat = "hood", hatColor = rgb(58, 56, 104), mask = rgb(32, 30, 58), eyes = rgb(214, 220, 255), cape = rgb(94, 96, 160), wings = rgb(196, 204, 255), scale = 1 },

	{ shirt = rgb(214, 232, 246), pants = rgb(150, 178, 206), hat = "helmet", hatColor = rgb(236, 246, 255), eyes = rgb(80, 190, 255), wings = rgb(240, 250, 255), shoulders = rgb(120, 200, 240), belt = rgb(236, 190, 80), scale = 1.12 },
	{ shirt = rgb(236, 244, 250), pants = rgb(206, 222, 236), hat = "turban", hatColor = rgb(250, 252, 255), beard = rgb(250, 252, 255), cape = rgb(160, 210, 240), orbit = rgb(236, 248, 255), scale = 1.04 },
	{ shirt = rgb(70, 66, 100), pants = rgb(50, 46, 76), hat = "brim", hatColor = rgb(84, 70, 110), goggles = rgb(120, 236, 255), pack = rgb(230, 120, 60), cape = rgb(255, 140, 70), orbit = rgb(255, 170, 90), scale = 1.06 },
	{ shirt = rgb(50, 60, 150), pants = rgb(36, 42, 110), hat = "wizard", hatColor = rgb(60, 74, 180), beard = rgb(200, 236, 255), eyes = rgb(160, 250, 255), cape = rgb(40, 46, 120), orbit = rgb(150, 230, 255), wings = rgb(120, 190, 255), scale = 1.1 },
	{ shirt = rgb(255, 252, 240), pants = rgb(244, 236, 214), skin = rgb(255, 232, 206), hat = "halo", hatColor = rgb(255, 236, 140), eyes = rgb(110, 220, 255), wings = rgb(255, 255, 255), shoulders = rgb(250, 214, 110), belt = rgb(250, 214, 110), orbit = rgb(190, 246, 255), scale = 1.24 },

	{ shirt = rgb(34, 28, 52), pants = rgb(24, 20, 40), hat = "bubble", hatColor = rgb(60, 50, 90), pack = rgb(120, 60, 170), eyes = rgb(255, 120, 230), shoulders = rgb(160, 70, 200), orbit = rgb(230, 110, 255), scale = 1.08 },
	{ shirt = rgb(60, 110, 180), pants = rgb(40, 74, 130), hat = "helmet", hatColor = rgb(140, 210, 255), eyes = rgb(255, 255, 255), cape = rgb(230, 240, 255), wings = rgb(150, 220, 255), shoulders = rgb(230, 244, 255), belt = rgb(255, 210, 110), scale = 1.18 },
	{ shirt = rgb(190, 80, 190), pants = rgb(130, 50, 150), skin = rgb(250, 210, 240), hat = "crown", hatColor = rgb(255, 170, 240), eyes = rgb(130, 90, 255), cape = rgb(110, 50, 170), orbit = rgb(255, 150, 240), wings = rgb(220, 130, 255), scale = 1.12 },
	{ shirt = rgb(40, 60, 70), pants = rgb(28, 42, 52), hat = "dome", hatColor = rgb(70, 100, 120), pack = rgb(90, 220, 210), goggles = rgb(255, 90, 220), shoulders = rgb(80, 210, 200), cape = rgb(200, 60, 180), orbit = rgb(90, 255, 230), scale = 1.1 },
	{ shirt = rgb(60, 36, 120), pants = rgb(42, 24, 90), hat = "crown", hatColor = rgb(255, 214, 110), beard = rgb(230, 210, 255), eyes = rgb(255, 230, 140), cape = rgb(150, 40, 160), shoulders = rgb(255, 214, 110), belt = rgb(255, 214, 110), orbit = rgb(200, 160, 255), scale = 1.3 },

	{ shirt = rgb(96, 60, 40), pants = rgb(66, 42, 32), skin = rgb(236, 170, 110), hat = "band", hatColor = rgb(255, 230, 140), beard = rgb(255, 150, 60), eyes = rgb(255, 240, 170), shoulders = rgb(255, 170, 70), belt = rgb(255, 230, 140), pack = rgb(120, 110, 110), orbit = rgb(255, 190, 90), scale = 1.36 },
	{ shirt = rgb(246, 246, 250), pants = rgb(40, 40, 50), hat = "antenna", hatColor = rgb(255, 240, 170), mask = rgb(40, 40, 50), eyes = rgb(255, 80, 130), cape = rgb(40, 40, 50), wings = rgb(255, 244, 190), shoulders = rgb(255, 240, 170), orbit = rgb(120, 255, 230), scale = 1.22 },
	{ shirt = rgb(110, 140, 90), pants = rgb(84, 104, 76), skin = rgb(150, 150, 140), hat = "horns", hatColor = rgb(96, 120, 80), eyes = rgb(190, 255, 130), beard = rgb(90, 160, 80), shoulders = rgb(140, 190, 100), belt = rgb(214, 200, 150), orbit = rgb(190, 255, 130), scale = 1.55 },
	{ shirt = rgb(50, 20, 34), pants = rgb(34, 14, 26), skin = rgb(120, 30, 50), hat = "horns", hatColor = rgb(30, 14, 24), eyes = rgb(255, 230, 90), wings = rgb(150, 24, 50), cape = rgb(70, 16, 40), shoulders = rgb(255, 120, 60), orbit = rgb(255, 90, 60), scale = 1.44 },
	{ shirt = rgb(255, 250, 226), pants = rgb(240, 206, 120), skin = rgb(255, 236, 200), hat = "halo", hatColor = rgb(255, 224, 110), beard = rgb(255, 255, 250), eyes = rgb(255, 170, 40), cape = rgb(255, 224, 130), wings = rgb(255, 250, 210), shoulders = rgb(255, 210, 90), belt = rgb(255, 210, 90), orbit = rgb(255, 244, 170), scale = 1.48 },
}

local cache = {}
local PICK_AT = 12 -- list에서 기본 곡괭이 두 조각이 시작되는 번호
-- { limb, size, pivot, offset, color, material, transparency }
function Looks.list(id)
	if cache[id] then
		return cache[id]
	end
	local s = SPECS[id]
	local list = {}
	local scale = s.scale or 1
	local plain = s.metal and M.Metal or M.SmoothPlastic
	local shine = s.glow and M.SmoothPlastic or M.SmoothPlastic
	local function add(limb, size, offset, color, material, transparency)
		table.insert(list, { limb, size * scale, PIVOT[limb] * scale, C(offset.Position * scale) * offset.Rotation, color, material or plain, transparency or 0 })
	end
	local skin, pants = s.skin or SKIN, s.pants or rgb(62, 66, 86)
	add("Torso", V(2, 2, 1), C(0, 1, 0), s.shirt)
	add("Torso", V(1.2, 1.2, 1.2), C(0, 2.6, 0), skin)
	for _, x in { -0.27, 0.27 } do
		add("Torso", V(0.17, 0.26, 0.08), C(x, 2.68, -0.6), s.eyes or DARK, s.eyes and M.Neon or nil)
	end
	add("Sack", V(1.5, 1.4, 1.1), C(0, 1.2, 1.1), rgb(120, 92, 66), M.Fabric)
	add("LeftArm", V(0.9, 1.3, 0.9), C(0, -0.55, 0), s.shirt)
	add("LeftArm", V(0.8, 0.75, 0.8), C(0, -1.55, 0), skin)
	add("RightArm", V(0.9, 1.3, 0.9), C(0, -0.55, 0), s.shirt)
	add("RightArm", V(0.8, 0.75, 0.8), C(0, -1.55, 0), skin)
	add("LeftLeg", V(0.95, 2, 0.95), C(0, -1, 0), pants)
	add("RightLeg", V(0.95, 2, 0.95), C(0, -1, 0), pants)
	-- 곡괭이: 날은 등급 색
	local grade = Config.Miners[id].grade
	add("RightArm", V(0.25, 0.25, 3), C(0, -1.8, -1), rgb(116, 78, 46), M.Wood)
	add("RightArm", V(0.35, 2.4, 0.4), C(0, -1.8, -2.4), Config.Grades[grade].color, grade >= 5 and M.SmoothPlastic or M.Metal)

	local hat, h = s.hat, s.hatColor
	if hat == "helmet" then
		add("Torso", V(1.6, 0.2, 1.8), C(0, 3.2, -0.06), h)
		add("Torso", V(1.3, 0.55, 1.35), C(0, 3.5, 0), h)
		add("Torso", V(0.45, 0.4, 0.25), C(0, 3.5, -0.75), rgb(214, 186, 130), M.Neon)
	elseif hat == "cap" then
		add("Torso", V(1.3, 0.45, 1.3), C(0, 3.35, 0), h)
		add("Torso", V(1.1, 0.12, 0.8), C(0, 3.2, -0.95), h)
	elseif hat == "band" then
		add("Torso", V(1.27, 0.25, 1.27), C(0, 3, 0), h, shine)
		add("Torso", V(0.24, 0.9, 0.12), C(0.25, 2.7, 0.72) * CFrame.Angles(0.35, 0, 0.2), h, shine)
		add("Torso", V(1.22, 0.2, 1.22), C(0, 3.25, 0), rgb(58, 42, 34))
	elseif hat == "hood" then
		add("Torso", V(1.5, 0.35, 1.45), C(0, 3.35, 0.08), h, M.Fabric)
		add("Torso", V(1.5, 1.5, 0.35), C(0, 2.6, 0.68), h, M.Fabric)
		for _, x in { -0.7, 0.7 } do
			add("Torso", V(0.22, 1.4, 1.2), C(x, 2.6, 0.05), h, M.Fabric)
		end
	elseif hat == "horns" then
		add("Torso", V(1.35, 0.55, 1.35), C(0, 3.35, 0), h, M.Metal)
		for _, x in { -1, 1 } do
			add("Torso", V(0.6, 0.32, 0.32), C(x * 0.9, 3.4, 0), BONE)
			add("Torso", V(0.28, 0.8, 0.28), C(x * 1.15, 3.8, 0) * CFrame.Angles(0, 0, -x * 0.25), BONE)
		end
	elseif hat == "brim" then
		add("Torso", V(2.2, 0.15, 2.2), C(0, 3.22, 0), h, M.Fabric)
		add("Torso", V(1.25, 0.65, 1.25), C(0, 3.6, 0), h, M.Fabric)
		add("Torso", V(1.3, 0.2, 1.3), C(0, 3.4, 0), DARK)
	elseif hat == "wizard" then
		add("Torso", V(2.2, 0.15, 2.2), C(0, 3.22, 0), h, M.Fabric)
		add("Torso", V(1.3, 0.6, 1.3), C(0, 3.55, 0), h, M.Fabric)
		add("Torso", V(0.9, 0.6, 0.9), C(0, 4.1, 0.08), h, M.Fabric)
		add("Torso", V(0.5, 0.7, 0.5), C(0, 4.65, 0.22) * CFrame.Angles(0.3, 0, 0), h, M.Fabric)
		add("Torso", V(1.34, 0.18, 1.34), C(0, 3.4, 0), rgb(214, 170, 60), M.Neon)
	elseif hat == "turban" then
		add("Torso", V(1.5, 0.4, 1.5), C(0, 3.3, 0), h, M.Fabric)
		add("Torso", V(1.25, 0.4, 1.25), C(0, 3.65, 0) * CFrame.Angles(0, 0.4, 0), h, M.Fabric)
		add("Torso", V(0.35, 0.45, 0.15), C(0, 3.45, -0.8), rgb(230, 40, 90), M.Neon)
	elseif hat == "tricorn" then
		add("Torso", V(2.3, 0.3, 1.2), C(0, 3.3, -0.1), h, M.Fabric)
		add("Torso", V(1.2, 0.6, 1.4), C(0, 3.55, 0.1), h, M.Fabric)
		add("Torso", V(0.4, 0.4, 0.1), C(0, 3.55, -0.74), BONE)
	elseif hat == "crown" then
		add("Torso", V(1.35, 0.35, 1.35), C(0, 3.3, 0), h, M.Metal)
		for i = 0, 3 do
			local turn = CFrame.Angles(0, i * math.pi / 2, 0)
			add("Torso", V(0.3, 0.5, 0.2), turn * C(0, 3.65, -0.58), h, M.Metal)
			add("Torso", V(0.28, 0.35, 0.28), turn * C(0.55, 3.6, -0.55), h, M.Metal)
		end
	elseif hat == "halo" then
		for i = 0, 3 do
			add("Torso", V(1.7, 0.16, 0.22), CFrame.Angles(0, i * math.pi / 2, 0) * C(0, 3.95, -0.75), h, M.Neon)
		end
		add("Torso", V(1.25, 0.3, 1.25), C(0, 3.25, 0), rgb(240, 236, 255))
	elseif hat == "antenna" then
		add("Torso", V(1.3, 0.25, 1.3), C(0, 3.3, 0), h, M.Metal)
		add("Torso", V(0.14, 0.8, 0.14), C(0, 3.8, 0), STEEL, M.Metal)
		add("Torso", V(0.36, 0.36, 0.36), C(0, 4.3, 0), rgb(230, 70, 70), M.Neon)
	elseif hat == "dome" or hat == "bubble" then
		add("Torso", V(1.75, 0.3, 1.75), C(0, 1.98, 0), h, M.Metal)
		add("Torso", V(1.65, 1.6, 1.65), C(0, 2.85, 0), hat == "dome" and h or rgb(170, 220, 255), hat == "dome" and M.Metal or M.Glass, hat == "bubble" and 0.6 or 0)
		if hat == "dome" then
			add("Torso", V(1.05, 0.9, 0.12), C(0, 2.85, -0.84), rgb(120, 220, 255), M.SmoothPlastic)
		else
			add("Torso", V(1.7, 0.2, 1.7), C(0, 3.7, 0), h)
		end
	end

	if s.beard then
		add("Torso", V(1.05, 0.65, 0.35), C(0, 2.12, -0.62), s.beard, M.Fabric)
		add("Torso", V(0.6, 0.45, 0.3), C(0, 1.7, -0.62), s.beard, M.Fabric)
	end
	if s.goggles then
		add("Torso", V(1.28, 0.36, 0.2), C(0, 2.72, -0.6), DARK)
		for _, x in { -0.3, 0.3 } do
			add("Torso", V(0.42, 0.28, 0.12), C(x, 2.72, -0.72), s.goggles, M.Neon)
		end
	end
	if s.mask then
		add("Torso", V(1.26, 0.5, 0.2), C(0, 2.3, -0.56), s.mask, M.Fabric)
	end
	if s.belt then
		add("Torso", V(2.06, 0.32, 1.06), C(0, 0.15, 0), s.belt)
		add("Torso", V(0.45, 0.4, 0.1), C(0, 0.15, -0.55), rgb(255, 220, 120), M.Metal)
	end
	if s.shoulders then
		for _, x in { -1.45, 1.45 } do
			add("Torso", V(1.15, 0.45, 1.2), C(x, 2.05, 0), s.shoulders, shine)
		end
	end
	if s.pack then
		for _, x in { -0.45, 0.45 } do
			add("Torso", V(0.75, 1.7, 0.75), C(x, 1.05, 0.88), s.pack)
			add("Torso", V(0.4, 0.25, 0.4), C(x, 2, 0.88), STEEL, M.Metal)
		end
	end
	if s.cape then
		add("Torso", V(2.1, 3, 0.15), C(0, 0.55, 0.75) * CFrame.Angles(-0.12, 0, 0), s.cape, M.Fabric)
	end
	if s.wings then
		for _, x in { -1, 1 } do
			for i = 0, 2 do
				add("Torso", V(0.16, 1.9 - i * 0.35, 0.55), C(x * (1 + i * 0.55), 1.75 + i * 0.25, 0.8 + i * 0.2) * CFrame.Angles(0, 0, -x * (0.45 + i * 0.3)), s.wings, shine)
			end
		end
	end
	if s.orbit then
		for i = 0, 4 do
			local turn = CFrame.Angles(0, i * math.pi * 0.4 + 0.3, 0)
			add("Torso", V(0.28, 0.5, 0.28), turn * C(0, 1 + (i % 2) * 1.5, -2.1) * CFrame.Angles(0.5, 0, 0.6), s.orbit, M.Neon)
		end
	end
	cache[id] = list
	return list
end

-- 재련한 곡괭이를 받은 광부는 그 곡괭이를 든다
local function armed(id, gear)
	local list = Looks.list(id)
	if not gear or gear == 0 or not Config.Pickaxes[gear] then
		return list
	end
	list = table.clone(list)
	table.remove(list, PICK_AT)
	table.remove(list, PICK_AT)
	local scale = SPECS[id].scale or 1
	local grip = C(0, -1.8, -1) * CFrame.Angles(math.rad(-90), 0, 0)
	for _, piece in PickaxeLooks.pieces(gear) do
		local at = grip * piece[2]
		table.insert(list, { "RightArm", piece[1] * scale, PIVOT.RightArm * scale, C(at.Position * scale) * at.Rotation, piece[3], piece[4], 0 })
	end
	return list
end

-- pose(limb)가 돌려주는 회전을 관절에 적용한 위치들
function Looks.frames(list, base, pose, out)
	out = out or {}
	for i, info in list do
		local turn = pose and pose(info[1])
		out[i] = turn and base * CFrame.new(info[3]) * turn * info[4] or base * CFrame.new(info[3]) * info[4]
	end
	return out
end

function Looks.make(id, gear)
	local list, model, parts = armed(id, gear), Instance.new("Model"), {}
	model.Name = "MinerBody"
	for i, info in list do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Transparency = info[2], info[5], info[6], info[7]
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Parent = model
		parts[i] = p
	end
	return model, parts, list
end

-- 머리 위 이름
function Looks.tag(model, head, id)
	local info = Config.Miners[id]
	local tag = Instance.new("BillboardGui")
	tag.Adornee = head
	tag.Size = UDim2.fromScale(7, 0.9)
	tag.StudsOffset = Vector3.new(0, 2.4, 0)
	tag.MaxDistance = 80
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextStrokeTransparency = 0.2
	label.Text = info.name
	label.TextColor3 = Config.Grades[info.grade].color
	label.Parent = tag
	tag.Parent = model
end

-- 화면에 넣는 모습. 아직 없는 광부는 검은 그림자로만 보인다.
function Looks.portrait(id, hidden, gear)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 170, 180)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(-1, -1.5, 2)
	view.ImageColor3 = hidden and Color3.new() or Color3.new(1, 1, 1)
	local model, parts, list = Looks.make(id, gear)
	for i, frame in Looks.frames(list, CFrame.identity, function(limb)
		return limb == "RightArm" and CFrame.Angles(0.9, 0, 0.12) or limb == "LeftArm" and CFrame.Angles(0, 0, -0.15) or nil
	end) do
		parts[i].CFrame = frame
		if list[i][1] == "Sack" then
			parts[i].Transparency = 1
		end
	end
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	-- 덩치가 큰 광부는 조금 뒤에서 찍는다. 작은 광부는 작게 보이는 대로 둔다
	local far = math.max(1, SPECS[id].scale or 1)
	camera.CFrame = CFrame.lookAt(Vector3.new(-3.6, 4.6, -11.5) * far, Vector3.new(-0.2, 3.35, 0) * far)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

return Looks
