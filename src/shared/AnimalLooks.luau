-- 동물 50마리와 화석, 알의 생김새. 울타리, 부화 연출, 도감이 함께 쓴다.
local Looks = {}
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local BONE, DARK, WHITE = rgb(238, 228, 204), rgb(34, 32, 42), rgb(250, 250, 250)
local NEON = M.Neon

-- { 크기, 위치, 색, 재질 }
Looks.Fossil = {
	{ V(2.7, 0.9, 2.2), C(), rgb(112, 98, 84), M.Slate },
	{ V(0.8, 0.4, 0.75), C(-0.8, 0.55, 0), BONE, M.SmoothPlastic },
	{ V(0.35, 0.3, 0.45), C(-1.2, 0.5, 0), BONE, M.SmoothPlastic },
	{ V(1.5, 0.2, 0.2), C(0.35, 0.55, 0), BONE, M.SmoothPlastic },
	{ V(0.16, 0.2, 1.3), C(-0.1, 0.52, 0) * A(0, 0.2, 0), BONE, M.SmoothPlastic },
	{ V(0.16, 0.2, 1.1), C(0.3, 0.52, 0) * A(0, 0.2, 0), BONE, M.SmoothPlastic },
	{ V(0.16, 0.2, 0.8), C(0.7, 0.52, 0) * A(0, 0.2, 0), BONE, M.SmoothPlastic },
}

-- 부위(limb)는 pivot을 중심으로 돈다. 발밑이 0, 앞이 -Z
local function builder(scale)
	local list, pivots = {}, {}
	local function add(limb, size, at, color, material, transparency)
		local pivot = pivots[limb] or V(0, 0, 0)
		local offset = C(-pivot) * at
		table.insert(list, { limb, size * scale, pivot * scale, C(offset.Position * scale) * offset.Rotation, color, material or M.SmoothPlastic, transparency or 0 })
	end
	return list, pivots, add
end

local function headOn(add, o, at, size)
	add("Head", size, C(at), o.color)
	local snout = o.snout or 0.7
	if snout > 0 then
		add("Head", V(size.X * (o.beak and 0.4 or 0.75), size.Y * 0.5, size.Z * snout), C(at + V(0, -size.Y * 0.17, -size.Z * (0.5 + snout / 2))), o.beak or o.belly or o.color)
	end
	for _, x in { -1, 1 } do
		add("Head", V(0.12, size.Y * 0.28, size.Y * 0.28), C(at + V(x * size.X / 2, size.Y * 0.15, -size.Z * 0.2)), o.eyes or DARK, o.eyes and NEON or nil)
	end
end

local function tailOn(add, o, from, length, thick)
	local at, step = from, length / 3
	for i = 1, 3 do
		local t = thick * (1.15 - i * 0.28)
		add("Tail", V(t, t, step + 0.15), C(at + V(0, -0.08 * i, step / 2)), o.color)
		at += V(0, -0.1, step)
	end
	return at
end

local function wingsOn(add, pivots, y, z, span, color, material)
	for _, x in { -1, 1 } do
		local limb = x < 0 and "WingL" or "WingR"
		pivots[limb] = V(x * 0.6, y, z)
		for i = 0, 2 do
			add(limb, V(span / 3 + 0.1, 0.16, 2 - i * 0.45), C(x * (0.8 + span / 6 + i * span / 3), y + i * 0.22, z + i * 0.2) * A(0, 0, x * 0.25), color, material)
		end
	end
end

-- 네 발 동물
local function quad(o)
	local list, pivots, add = builder(o.scale or 1)
	local w, h, l, leg = o.w or 2, o.h or 1.7, o.l or 3.2, o.leg or 1.3
	local y, size = leg + h / 2, o.head or V(1.2, 1.1, 1.2)
	local dark = o.dark or o.color:Lerp(DARK, 0.25)
	add("Body", V(w, h, l), C(0, y, 0), o.color, o.skin)
	add("Body", V(w * 0.8, 0.3, l * 0.9), C(0, y - h / 2, 0), o.belly or dark)
	local t = o.legw or 0.65
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local limb = (x < 0 and "L" or "R") .. (z < 0 and "Front" or "Back")
			local at = V(x * (w / 2 - t / 3), leg + 0.2, z * (l / 2 - t / 2 - 0.1))
			pivots[limb] = at
			add(limb, V(t, leg + 0.2, t), C(at.X, (leg + 0.2) / 2, at.Z), dark)
		end
	end
	local from, up, neck = V(0, y + h * 0.2, -l / 2 + 0.2), o.up or 0.5, o.neck or 0.4
	local dir = V(0, math.sin(up), -math.cos(up))
	pivots.Head, pivots.Tail = from, V(0, y + h * 0.15, l / 2)
	local pieces = math.ceil(neck / 0.9)
	for i = 1, pieces do
		local at = from + dir * neck * (i - 0.5) / pieces
		local thick = (o.neckw or size.X * 0.8) * (1 - i / pieces * 0.25)
		add("Head", V(thick, thick, neck / pieces + 0.25), CFrame.lookAt(at, at + dir), o.color)
	end
	local head = from + dir * neck + V(0, 0, -size.Z * 0.35)
	headOn(add, o, head, size)
	local tip = tailOn(add, o, pivots.Tail, o.tail or 1.3, o.tailw or 0.6)
	if o.extra then
		o.extra(add, { head = head, size = size, y = y, w = w, h = h, l = l, top = y + h / 2, tip = tip, pivots = pivots })
	end
	return list
end

-- 두 발 공룡
local function biped(o)
	local list, pivots, add = builder(o.scale or 1)
	local w, h, l, leg = o.w or 1.4, o.h or 1.5, o.l or 2.4, o.leg or 1.7
	local y, size = leg + h * 0.35, o.head or V(1, 1, 1.3)
	local dark = o.dark or o.color:Lerp(DARK, 0.25)
	add("Body", V(w, h, l), C(0, y, 0) * A(0.15, 0, 0), o.color)
	add("Body", V(w * 0.8, h * 0.4, l * 0.85), C(0, y - h * 0.38, -0.05) * A(0.15, 0, 0), o.belly or dark)
	for _, x in { -1, 1 } do
		local limb = x < 0 and "LFront" or "RFront"
		pivots[limb] = V(x * (w / 2), y, 0.3)
		add(limb, V(0.7, 1.1, 1), C(x * (w / 2 + 0.1), y - 0.3, 0.3), o.color)
		add(limb, V(0.42, leg - 0.4, 0.42), C(x * (w / 2 + 0.1), (leg - 0.4) / 2, 0.45), dark)
		add(limb, V(0.6, 0.22, 0.95), C(x * (w / 2 + 0.1), 0.11, 0.15), dark)
		add("Body", V(0.24, 0.24, o.arm or 0.7), C(x * (w / 2 + 0.05), y - 0.1, -l / 2 - 0.05) * A(-0.5, 0, 0), dark)
	end
	local from, neck = V(0, y + h * 0.3, -l / 2 + 0.2), o.neck or 0.8
	local dir = V(0, 0.8, -0.6)
	pivots.Head, pivots.Tail = from, V(0, y + 0.15, l / 2)
	add("Head", V(size.X * 0.7, size.X * 0.7, neck + 0.5), CFrame.lookAt(from + dir * neck / 2, from + dir * neck), o.color)
	local head = from + dir * neck + V(0, 0.1, -size.Z * 0.25)
	headOn(add, o, head, size)
	if o.teeth then
		add("Head", V(size.X * 0.68, 0.16, size.Z * (o.snout or 0.7)), C(head + V(0, -size.Y * 0.45, -size.Z * 0.8)), WHITE)
	end
	local tip = tailOn(add, o, pivots.Tail, o.tail or 2.4, o.tailw or 0.8)
	if o.extra then
		o.extra(add, { head = head, size = size, y = y, w = w, h = h, l = l, top = y + h / 2, tip = tip, pivots = pivots })
	end
	return list
end

-- 날개 달린 동물
local function flyer(o)
	o.arm, o.w, o.h, o.l, o.leg = 0.1, o.w or 1.1, o.h or 1.1, o.l or 1.8, o.leg or 1.2
	local more = o.extra
	o.extra = function(add, c)
		wingsOn(add, c.pivots, c.y + 0.3, -0.2, o.span or 3, o.wing or o.color, o.wingMaterial)
		if more then
			more(add, c)
		end
	end
	return biped(o)
end

local function row(count, func)
	for i = 1, count do
		func(i, (i - 0.5) / count)
	end
end
local function sides(func)
	func(-1)
	func(1)
end
-- 등에 세우는 판
local function plates(count, high, color, material)
	return function(add, c)
		row(count, function(_, a)
			local tall = high * math.sin(math.pi * (a * 0.8 + 0.1))
			add("Body", V(0.18, tall, c.l / count * 0.85), C(0, c.top + tall * 0.35, (a - 0.5) * c.l) * A(0.25, 0, 0), color, material)
		end)
	end
end
local function shell(color, spot, material)
	return function(add, c)
		add("Body", V(c.w * 1.35, c.h * 0.75, c.l * 1.05), C(0, c.top, 0), color, material)
		add("Body", V(c.w * 1.05, c.h * 0.5, c.l * 0.8), C(0, c.top + c.h * 0.5, 0), color:Lerp(WHITE, 0.12), material)
		for _, x in { -0.35, 0.35 } do
			for _, z in { -0.3, 0, 0.3 } do
				add("Body", V(c.w * 0.36, 0.14, c.l * 0.2), C(x * c.w * 0.75, c.top + c.h * 0.77, z * c.l * 0.75), spot, material == NEON and NEON or nil)
			end
		end
	end
end
local function dragon(horn, wing, glow)
	return function(add, c)
		plates(6, 0.8, glow, NEON)(add, c)
		wingsOn(add, c.pivots, c.top, -0.4, 4, wing, M.Glass)
		sides(function(x)
			add("Head", V(0.25, 0.25, 1.2), C(c.head + V(x * 0.4, c.size.Y * 0.6, 0.5)) * A(0.5, 0, 0), horn, NEON)
		end)
		add("Tail", V(0.9, 0.2, 0.9), C(c.tip) * A(0, math.pi / 4, 0), glow, NEON)
	end
end

-- 높은 등급에 쓰는 장식들
local function all(...)
	local list = { ... }
	return function(add, c)
		for _, extra in list do
			extra(add, c)
		end
	end
end
local function halo(color, wide) -- 머리 위에 뜬 고리
	return function(add, c)
		row(8, function(i)
			add("Head", V(wide * 0.8, 0.16, 0.16), C(c.head + V(0, c.size.Y * 0.95 + 0.3, 0)) * A(0, i * math.pi / 4, 0) * C(0, 0, wide), color, NEON)
		end)
	end
end
local function orbit(count, wide, high, a, b, size) -- 몸 둘레를 도는 별
	return function(add, c)
		row(count, function(i)
			add("Body", V(size, size, size), C(0, c.y + high + (i % 2) * 0.6, 0) * A(0, i * math.pi * 2 / count, 0) * C(0, 0, -wide) * A(0.7, 0.7, 0), i % 2 == 0 and a or b, NEON)
		end)
	end
end
local function stripes(count, color, high) -- 옆구리의 빛나는 무늬
	return function(add, c)
		sides(function(x)
			row(count, function(i, a)
				add("Body", V(0.1, high, 0.2), C(x * (c.w / 2 + 0.04), c.y, (a - 0.5) * c.l * 0.85) * A(i % 2 == 0 and 0.45 or -0.45, 0, 0), color, NEON)
			end)
		end)
	end
end
local function wings(span, color, material)
	return function(add, c)
		wingsOn(add, c.pivots, c.top, -0.3, span, color, material)
	end
end
local function horns(color, long, lean)
	return function(add, c)
		sides(function(x)
			add("Head", V(0.26, long, 0.26), C(c.head + V(x * c.size.X * 0.4, c.size.Y * 0.4 + long * 0.45, 0.1)) * A(lean, 0, -x * 0.4), color, NEON)
		end)
	end
end
local function mane(color, wide, material) -- 갈기
	return function(add, c)
		row(9, function(i)
			local t = (i - 5) * 0.42
			add("Head", V(0.5, wide, 0.7), C(c.head + V(0, 0, c.size.Z * 0.45)) * A(0, 0, t) * C(0, c.size.Y * 0.35 + wide * 0.35, 0), color, material)
		end)
	end
end
local function crown(color)
	return function(add, c)
		row(5, function(i)
			add("Head", V(0.22, 0.55 + (i % 2) * 0.35, 0.22), C(c.head + V((i - 3) * c.size.X * 0.2, c.size.Y * 0.5 + 0.3, 0)), color, NEON)
		end)
	end
end
-- 떠다니는 바다 동물의 다리
local function tentacles(count, long, color, tip)
	return function(add, _, y)
		row(count, function(i)
			local turn = A(0, i * math.pi * 2 / count, 0)
			local limb = i % 2 == 0 and "LFront" or "RFront"
			for n = 1, 3 do
				local t = 0.5 - n * 0.1
				add(limb, V(t, long / 3 + 0.1, t), C(0, y - (n - 0.5) * long / 3, 0) * turn * C(0, 0, -0.9 - n * 0.22) * A(-0.25, 0, 0), n == 3 and tip or color, n == 3 and NEON or nil)
			end
		end)
	end
end

local SPECS = {
	-- 일반
	function() -- 삼엽충
		local list, _, add = builder(1)
		row(6, function(i, a)
			local w = 2.2 - math.abs(a - 0.35) * 1.8
			add(i > 4 and "Tail" or "Body", V(w, 0.55, 0.5), C(0, 0.55, (a - 0.5) * 3), i % 2 == 0 and rgb(150, 112, 72) or rgb(176, 136, 88))
			add("Body", V(0.5, 0.25, 0.42), C(0, 0.92, (a - 0.5) * 3), rgb(118, 86, 56))
			sides(function(x)
				add(x < 0 and "LFront" or "RFront", V(0.5, 0.14, 0.14), C(x * (w / 2 + 0.15), 0.25, (a - 0.5) * 3) * A(0, 0, x * 0.5), rgb(96, 70, 46))
			end)
		end)
		add("Head", V(2.3, 0.7, 0.8), C(0, 0.6, -1.6), rgb(176, 136, 88))
		sides(function(x)
			add("Head", V(0.4, 0.4, 0.4), C(x * 0.6, 1, -1.65), DARK)
			add("Head", V(0.1, 0.1, 1.2), C(x * 0.7, 0.75, -2.4) * A(0.2, -x * 0.3, 0), rgb(96, 70, 46))
		end)
		return list
	end,
	{ biped, color = rgb(122, 188, 96), belly = rgb(226, 232, 176), scale = 0.75, w = 1, h = 1.1, head = V(0.8, 0.7, 0.9) },
	{ quad, color = rgb(214, 158, 96), belly = rgb(240, 214, 164), scale = 0.8, beak = rgb(120, 90, 62), extra = function(add, c)
		add("Head", V(2.3, 1.9, 0.25), C(c.head + V(0, 0.7, 0.5)) * A(-0.35, 0, 0), rgb(196, 108, 72))
		add("Head", V(1.5, 1.2, 0.27), C(c.head + V(0, 0.65, 0.49)) * A(-0.35, 0, 0), rgb(232, 178, 110))
	end },
	function() -- 암모나이트
		local list, _, add = builder(1)
		local color, light = rgb(210, 128, 84), rgb(244, 198, 146)
		row(12, function(i, a)
			local t = a * math.pi * 3.2
			local r = 1.35 - a * 1.1
			add("Body", V(1.1 - a * 0.5, 0.95 - a * 0.45, 0.95 - a * 0.4), C(0, 1.75 - math.cos(t) * r, 0.4 - math.sin(t) * r) * A(-t, 0, 0), i % 2 == 0 and color or light)
		end)
		add("Head", V(0.95, 0.8, 0.7), C(0, 0.6, -0.7), rgb(240, 190, 170))
		sides(function(x)
			add("Head", V(0.12, 0.3, 0.3), C(x * 0.5, 0.75, -0.75), DARK)
		end)
		for _, x in { -0.36, -0.12, 0.12, 0.36 } do
			add("LFront", V(0.17, 0.17, 1), C(x, 0.35, -1.4) * A(-0.2, -x * 0.6, 0), rgb(226, 150, 136))
		end
		return list
	end,
	{ quad, color = rgb(96, 150, 140), belly = rgb(196, 224, 190), scale = 0.85, h = 0.9, leg = 0.6, l = 3, neck = 0.2, up = 0.1, snout = 0, tail = 2, head = V(1.2, 0.7, 1), extra = function(add, c)
		sides(function(x)
			add("Head", V(1.5, 0.35, 0.7), C(c.head + V(x * 1.1, -0.05, 0.25)) * A(0, -x * 0.45, 0), rgb(72, 122, 116))
			add("Body", V(0.4, 0.12, 0.5), C(x * 0.5, c.top + 0.02, x * 0.6), rgb(232, 196, 90))
		end)
	end },
	-- 고급
	{ quad, color = rgb(150, 128, 84), belly = rgb(214, 194, 142), w = 2.6, h = 1.3, leg = 0.9, tail = 2.2, neck = 0.3, up = 0.1, head = V(1.3, 0.9, 1), extra = function(add, c)
		for _, x in { -0.9, 0, 0.9 } do
			for _, z in { -1, 0, 1 } do
				add("Body", V(0.55, 0.45, 0.55), C(x, c.top + 0.15, z) * A(0, 0.78, 0), rgb(98, 82, 58))
			end
		end
		sides(function(x)
			row(3, function(_, a)
				add("Body", V(0.6, 0.25, 0.35), C(x * 1.5, c.y, (a - 0.5) * 3), BONE)
			end)
		end)
		add("Tail", V(1.4, 0.8, 0.9), C(c.tip + V(0, 0, 0.2)), rgb(98, 82, 58))
	end },
	{ biped, color = rgb(232, 176, 90), belly = rgb(250, 230, 180), beak = rgb(110, 84, 60), leg = 2.2, neck = 1.8, w = 1.1, h = 1.2, l = 2, head = V(0.7, 0.65, 0.8), extra = function(add, c)
		row(3, function(_, a)
			add("Tail", V(0.9, 0.12, 0.5), C(c.tip + V(0, 0.15, -a * 1.4)), rgb(96, 156, 190))
		end)
	end },
	{ biped, color = rgb(168, 112, 150), belly = rgb(230, 200, 210), head = V(1.2, 0.9, 1.1), snout = 0.5, extra = function(add, c)
		add("Head", V(1.05, 0.7, 1), C(c.head + V(0, 0.65, 0.1)), rgb(232, 206, 150))
		row(5, function(i)
			add("Head", V(0.24, 0.24, 0.24), C(c.head + V(-0.66 + i * 0.22, 0.4, 0.65)), BONE)
		end)
	end },
	{ quad, color = rgb(92, 170, 130), belly = rgb(224, 234, 180), neck = 1.5, up = 0.9, w = 1.7, l = 3, tail = 2.4, tailw = 0.9, beak = rgb(196, 160, 90), snout = 0.9, head = V(0.9, 0.85, 1.1), extra = function(add, c)
		row(3, function(i)
			add("Head", V(0.4, 0.42, 0.9), C(c.head + V(0, 0.35 + i * 0.26, 0.1 + i * 0.62)) * A(0.42, 0, 0), rgb(232, 100, 70))
		end)
	end },
	{ quad, color = rgb(188, 150, 112), belly = rgb(222, 194, 156), w = 2, h = 1.3, leg = 0.8, neck = 0.3, up = 0, tail = 1.4, tailw = 0.8, extra = shell(rgb(140, 108, 78), rgb(206, 174, 126)) },
	-- 희귀
	{ biped, color = rgb(84, 140, 168), belly = rgb(214, 226, 206), w = 1.8, h = 1.9, leg = 2, neck = 1.6, arm = 1.4, head = V(0.8, 0.7, 0.9), extra = function(add, c)
		sides(function(x)
			row(3, function(i)
				add("Body", V(0.14, 0.14, 1.7), C(x * 0.95 + (i - 2) * 0.25, c.y - 0.75, -c.l / 2 - 1.4) * A(-0.35, 0, 0), BONE)
			end)
		end)
		plates(5, 0.6, rgb(240, 150, 80))(add, c)
	end },
	{ biped, color = rgb(70, 116, 206), belly = rgb(228, 226, 236), scale = 0.92, eyes = rgb(255, 214, 60), teeth = true, extra = function(add, c)
		row(4, function(_, a)
			add("Head", V(0.16, 0.6, 0.3), C(c.head + V(0, 0.55, -0.4 + a * 1.2)) * A(0.5, 0, 0), rgb(240, 84, 70))
			add("Body", V(c.w + 0.04, 0.35, 0.18), C(0, c.y + 0.4, (a - 0.5) * 2) * A(0.15, 0, 0), rgb(40, 66, 140))
		end)
		sides(function(x)
			add("Body", V(0.12, 0.9, 1.1), C(x * 0.9, c.y - 0.1, -0.5) * A(0, 0, x * 0.4), rgb(240, 84, 70))
		end)
	end },
	{ quad, color = rgb(106, 142, 176), belly = rgb(214, 220, 214), w = 2.4, h = 2, l = 3.6, legw = 0.85, beak = rgb(224, 190, 110), neck = 0.3, head = V(1.5, 1.3, 1.4), extra = function(add, c)
		add("Head", V(3.1, 2.4, 0.3), C(c.head + V(0, 1, 0.7)) * A(-0.35, 0, 0), rgb(214, 92, 72))
		add("Head", V(2.2, 1.6, 0.32), C(c.head + V(0, 0.9, 0.69)) * A(-0.35, 0, 0), rgb(248, 184, 96))
		sides(function(x)
			add("Head", V(0.28, 0.28, 1.9), C(c.head + V(x * 0.5, 0.95, -1)) * A(0.35, 0, 0), BONE)
		end)
		add("Head", V(0.3, 0.7, 0.3), C(c.head + V(0, 0.4, -1.4)) * A(-0.3, 0, 0), BONE)
	end },
	{ biped, color = rgb(118, 178, 78), belly = rgb(240, 224, 130), teeth = true, head = V(0.95, 0.9, 1.4), extra = function(add, c)
		sides(function(x)
			add("Head", V(0.12, 0.7, 1.2), C(c.head + V(x * 0.28, 0.75, 0)) * A(0, 0, -x * 0.25), rgb(240, 70, 80))
			add("Head", V(1.5, 1.7, 0.12), C(c.head + V(x * 0.9, -0.3, 0.6)) * A(0, -x * 0.3, 0), rgb(255, 170, 50))
			add("Head", V(0.7, 0.9, 0.14), C(c.head + V(x * 0.95, -0.3, 0.58)) * A(0, -x * 0.3, 0), rgb(226, 70, 96))
		end)
	end },
	{ quad, color = rgb(170, 122, 70), belly = rgb(230, 204, 142), w = 2, h = 2, l = 3.8, tail = 2.4, neck = 0.6, up = -0.1, head = V(0.8, 0.8, 1), extra = function(add, c)
		plates(6, 1.9, rgb(232, 96, 60))(add, c)
		sides(function(x)
			row(2, function(i)
				add("Tail", V(0.2, 1.1, 0.2), C(c.tip + V(x * 0.4, 0.4, -i * 0.5)) * A(0, 0, -x * 0.7), BONE)
			end)
		end)
	end },
	-- 영웅
	{ biped, color = rgb(60, 128, 132), belly = rgb(222, 206, 160), w = 1.7, h = 1.8, l = 3, leg = 1.9, arm = 1.2, snout = 1.4, teeth = true, eyes = rgb(255, 190, 60), head = V(0.95, 0.9, 1.3), extra = function(add, c)
		sides(function(x)
			add("Body", V(0.24, 0.24, 1.1), C(x * 0.8, c.y - 0.7, -c.l / 2 - 0.8) * A(-0.7, 0, 0), BONE)
		end)
		plates(6, 0.6, rgb(230, 120, 70))(add, c)
	end },
	{ flyer, color = rgb(196, 112, 74), belly = rgb(248, 226, 186), beak = rgb(246, 190, 74), snout = 1.6, span = 4, wing = rgb(228, 160, 104), tail = 0.7, tailw = 0.4, head = V(0.7, 0.7, 0.9), extra = function(add, c)
		add("Head", V(0.2, 0.55, 1.8), C(c.head + V(0, 0.6, 0.9)) * A(0.45, 0, 0), rgb(214, 66, 60))
	end },
	{ biped, color = rgb(156, 70, 66), belly = rgb(236, 196, 142), w = 1.9, h = 1.9, l = 3.4, leg = 1.9, snout = 1.3, teeth = true, eyes = rgb(255, 214, 70), head = V(1, 1, 1.4), tail = 3, extra = plates(8, 2.9, rgb(240, 134, 54)) },
	{ quad, color = rgb(232, 172, 78), belly = rgb(252, 238, 206), w = 1.7, h = 1.6, l = 3.4, leg = 1.7, neck = 0.4, snout = 0.45, tail = 1, tailw = 0.4, eyes = rgb(110, 230, 120), head = V(1.4, 1.3, 1.1), extra = function(add, c)
		sides(function(x)
			add("Head", V(0.22, 1.2, 0.26), C(c.head + V(x * 0.32, -0.85, -0.85)), WHITE)
			add("Head", V(0.4, 0.45, 0.2), C(c.head + V(x * 0.5, 0.8, 0)), rgb(190, 124, 54))
			row(4, function(_, a)
				add("Body", V(0.1, 0.8, 0.22), C(x * 0.86, c.y + 0.25, (a - 0.5) * 3) * A(0.2, 0, 0), rgb(150, 84, 44))
			end)
		end)
		add("Head", V(1.7, 1.6, 0.5), C(c.head + V(0, -0.1, 0.6)), rgb(206, 138, 58))
	end },
	{ quad, color = rgb(122, 78, 52), w = 2.8, h = 2.8, l = 4, leg = 1.8, legw = 1, neck = 0.3, up = 0.7, snout = 0, tail = 0.8, tailw = 0.3, skin = M.Fabric, head = V(1.8, 1.9, 1.5), extra = function(add, c)
		add("Head", V(1.4, 0.8, 1.2), C(c.head + V(0, 1.2, 0.1)), rgb(96, 58, 38), M.Fabric)
		for i, p in { V(0, -0.3, -1), V(0, -1.1, -1.2), V(0, -1.9, -1.3), V(0, -2.5, -1.7) } do
			add("Head", V(0.75 - i * 0.09, 0.95, 0.75 - i * 0.09), C(c.head + p) * A(i == 4 and 0.9 or 0.15, 0, 0), rgb(134, 88, 60))
		end
		sides(function(x)
			add("Head", V(0.3, 0.3, 1.6), C(c.head + V(x * 0.7, -1.1, -1.3)) * A(-0.35, 0, 0), WHITE)
			add("Head", V(0.3, 0.3, 1.1), C(c.head + V(x * 0.7, -1.05, -2.4)) * A(0.55, 0, 0), WHITE)
			add("Head", V(0.2, 1.2, 0.9), C(c.head + V(x * 1.05, 0.1, 0.3)), rgb(96, 58, 38))
			add("Body", V(0.3, 1.1, 3.4), C(x * 1.35, c.y - 1.1, 0), rgb(96, 58, 38), M.Fabric)
		end)
	end },
	-- 전설
	{ biped, color = rgb(86, 78, 112), belly = rgb(236, 176, 92), w = 2.2, h = 2.3, l = 3.6, leg = 2.3, snout = 0.95, teeth = true, eyes = rgb(255, 90, 60), head = V(1.5, 1.4, 1.7), tail = 3.4, tailw = 1.2, extra = function(add, c)
		plates(7, 0.8, rgb(255, 176, 60), NEON)(add, c)
		sides(function(x)
			add("Head", V(0.25, 0.4, 1.2), C(c.head + V(x * 0.5, 0.85, 0)), rgb(255, 176, 60), NEON)
		end)
	end },
	{ flyer, color = rgb(238, 226, 200), belly = rgb(255, 250, 236), beak = rgb(255, 150, 50), snout = 2, span = 5.4, wing = rgb(70, 130, 216), leg = 2.2, neck = 1.8, tail = 0.8, tailw = 0.4, eyes = rgb(255, 214, 60), head = V(0.8, 0.8, 1), extra = function(add, c)
		add("Head", V(0.2, 0.9, 1.1), C(c.head + V(0, 0.75, 0.3)) * A(0.3, 0, 0), rgb(255, 176, 60), NEON)
	end },
	{ biped, color = rgb(140, 92, 56), belly = rgb(232, 206, 150), dark = rgb(98, 62, 40), w = 2.4, h = 2.5, l = 3.6, leg = 2.3, arm = 0.5, snout = 0.85, teeth = true, eyes = rgb(255, 200, 40), head = V(1.9, 1.7, 1.8), tail = 3.4, tailw = 1.4, extra = function(add, c)
		row(5, function(_, a)
			add("Body", V(c.w + 0.05, 1.1, 0.24), C(0, c.y + 0.7, (a - 0.5) * 3.2) * A(0.15, 0, 0), rgb(92, 56, 36))
		end)
		sides(function(x)
			add("Head", V(0.5, 0.25, 0.8), C(c.head + V(x * 0.7, 0.95, -0.2)), rgb(98, 62, 40))
		end)
	end },
	{ quad, color = rgb(250, 238, 206), belly = rgb(255, 250, 236), dark = rgb(226, 184, 96), w = 1.6, h = 1.7, l = 3.2, leg = 2.3, legw = 0.45, neck = 1.4, up = 1, snout = 0.6, tail = 0.5, tailw = 0.4, eyes = rgb(255, 170, 40), head = V(0.9, 0.9, 1), extra = function(add, c)
		local gold = rgb(255, 200, 60)
		sides(function(x)
			for i, p in { { 0.5, 0.9, 0.25, 1.4 }, { 1.15, 1.8, 0.5, 1.5 }, { 1.9, 2.6, 0.7, 1.4 } } do
				add("Head", V(0.22, p[4], 0.22), C(c.head + V(x * p[1], p[2], p[3])) * A(0, 0, -x * 0.65), gold, NEON)
				add("Head", V(0.18, 1, 0.18), C(c.head + V(x * p[1], p[2] + 0.5, p[3] - 0.3)) * A(-0.3, 0, x * 0.1), gold, i == 2 and M.Metal or NEON)
			end
		end)
		add("Body", V(c.w + 0.1, 0.3, 1.4), C(0, c.top, 0), gold, M.Metal)
	end },
	{ quad, color = rgb(104, 152, 122), belly = rgb(226, 226, 176), w = 2.4, h = 2.3, l = 3.8, leg = 2.1, legw = 0.85, neck = 5, neckw = 1.1, up = 1.15, tail = 3.2, tailw = 1, eyes = rgb(255, 224, 90), head = V(1, 0.9, 1.1), extra = function(add, c)
		row(4, function(_, a)
			add("Body", V(0.7, 0.14, 0.6), C((a - 0.5) * 2, c.top + 0.03, (a - 0.5) * 2.6), rgb(255, 206, 90), NEON)
		end)
		add("Head", V(0.5, 0.5, 0.6), C(c.head + V(0, 0.6, 0.15)), rgb(255, 206, 90), NEON)
	end },
	-- 신화
	{ quad, color = rgb(110, 214, 246), belly = rgb(226, 250, 255), dark = rgb(66, 150, 206), w = 2, h = 1.9, l = 3.6, leg = 1.6, neck = 1.9, up = 0.95, tail = 3.2, tailw = 0.9, snout = 0.8, eyes = rgb(255, 255, 255), head = V(1.2, 1.1, 1.3), extra = function(add, c)
		dragon(rgb(240, 252, 255), rgb(150, 236, 255), rgb(140, 244, 255))(add, c)
		sides(function(x)
			add("Body", V(0.5, 1.5, 0.5), C(x * 1, c.top + 0.4, 1) * A(0.2, 0.5, -x * 0.5), rgb(190, 246, 255), M.Glass, 0.15)
		end)
	end },
	{ quad, color = rgb(238, 226, 196), belly = WHITE, dark = rgb(228, 170, 60), w = 1.8, h = 1.8, l = 3.4, leg = 1.8, neck = 1.2, up = 0.9, beak = rgb(255, 176, 40), snout = 0.7, tail = 2.4, tailw = 0.4, eyes = rgb(90, 220, 255), head = V(1.1, 1.1, 1.1), extra = function(add, c)
		wingsOn(add, c.pivots, c.top, -0.3, 4.4, rgb(255, 232, 110), NEON)
		add("Tail", V(0.8, 0.8, 0.8), C(c.tip) * A(0.6, 0.6, 0), rgb(255, 240, 120), NEON)
		sides(function(x)
			add("Head", V(0.2, 0.8, 0.3), C(c.head + V(x * 0.4, 0.8, 0.3)) * A(0.3, 0, 0), rgb(255, 232, 110), NEON)
			add("Body", V(0.12, 0.2, 1.1), C(x * 1, c.y + 0.4, -0.3) * A(0.5, 0, 0), rgb(120, 230, 255), NEON)
			add("Body", V(0.12, 0.2, 1.1), C(x * 1, c.y, 0.3) * A(-0.5, 0, 0), rgb(120, 230, 255), NEON)
		end)
	end },
	{ quad, color = rgb(66, 38, 40), belly = rgb(255, 120, 40), dark = rgb(46, 28, 32), skin = M.Basalt, w = 2.3, h = 2.1, l = 3.8, leg = 1.7, legw = 0.85, neck = 1.8, up = 0.85, tail = 3.2, tailw = 1, snout = 0.85, eyes = rgb(255, 230, 90), head = V(1.4, 1.2, 1.4), extra = function(add, c)
		dragon(rgb(255, 150, 50), rgb(255, 84, 40), rgb(255, 104, 36))(add, c)
		sides(function(x)
			row(3, function(i, a)
				add("Body", V(0.1, 1.2, 0.18), C(x * 1.17, c.y, (a - 0.5) * 3) * A(i % 2 == 0 and 0.5 or -0.5, 0, 0), rgb(255, 140, 50), NEON)
			end)
		end)
	end },
	{ flyer, color = rgb(255, 176, 50), belly = rgb(255, 232, 130), beak = rgb(255, 110, 50), snout = 0.7, span = 4.6, wing = rgb(255, 206, 80), wingMaterial = NEON, w = 1.4, h = 1.5, l = 2.2, leg = 1.6, neck = 1.4, tail = 0.8, tailw = 0.6, eyes = rgb(255, 255, 255), head = V(0.9, 0.9, 1), extra = function(add, c)
		for _, x in { -0.7, -0.35, 0, 0.35, 0.7 } do
			add("Tail", V(0.35, 0.14, 3.2), C(c.tip + V(x, -0.2, 1.3)) * A(-0.25, x * 0.45, 0), x == 0 and rgb(255, 240, 150) or rgb(255, 120, 50), NEON)
			add("Tail", V(0.5, 0.2, 0.5), C(c.tip + V(x * 2.8, -0.6, 2.8)), rgb(255, 220, 90), NEON)
		end
		row(3, function(i)
			add("Head", V(0.16, 0.9, 0.2), C(c.head + V(0, 0.8, -0.3 + i * 0.3)) * A(0.3 * i, 0, 0), rgb(255, 236, 130), NEON)
		end)
	end },
	{ quad, color = rgb(70, 74, 150), belly = rgb(150, 160, 230), dark = rgb(50, 52, 112), w = 2.8, h = 1.8, l = 3.8, leg = 1.2, legw = 0.9, neck = 0.9, up = 0.5, tail = 0.9, tailw = 0.6, snout = 0.4, eyes = rgb(150, 255, 240), head = V(1.4, 1.3, 1.4), extra = function(add, c)
		shell(rgb(40, 30, 84), rgb(150, 110, 255), NEON)(add, c)
		add("Body", V(c.w * 1.36, c.h * 0.76, c.l * 1.06), C(0, c.top, 0), rgb(34, 26, 72))
		row(6, function(i)
			local turn = A(0, i * math.pi / 3, 0)
			add("Body", V(0.35, 0.35, 0.35), C(0, c.top + 1 + (i % 2) * 0.7, 0) * turn * C(0, 0, -3) * A(0.7, 0.7, 0), i % 2 == 0 and rgb(255, 236, 150) or rgb(150, 220, 255), NEON)
		end)
	end },
	-- 초월
	function() -- 폭풍 고래
		local list, pivots, add = builder(1)
		local color, light, glow = rgb(52, 84, 136), rgb(206, 222, 236), rgb(120, 220, 255)
		row(6, function(_, a)
			local w = 2.9 * math.sin(math.pi * (0.22 + a * 0.68))
			add(a > 0.8 and "Tail" or "Body", V(w, w * 0.85, 0.95), C(0, 1.9 + a * 0.3, (a - 0.5) * 5.4), color)
			add(a > 0.8 and "Tail" or "Body", V(w * 0.8, 0.3, 0.9), C(0, 1.9 + a * 0.3 - w * 0.42, (a - 0.5) * 5.4), light)
		end)
		pivots.Tail = V(0, 2.1, 2)
		sides(function(x)
			add("Tail", V(1.7, 0.2, 0.9), C(x * 0.8, 2.3, 3.1) * A(0, x * 0.4, 0), color)
			add(x < 0 and "LFront" or "RFront", V(1.9, 0.2, 0.9), C(x * 2, 1.2, -0.8) * A(0, -x * 0.3, x * -0.3), color)
			add("Body", V(0.16, 0.3, 0.3), C(x * 1.15, 1.8, -2.2), glow, NEON)
			row(4, function(i, a)
				add("Body", V(0.12, 0.7, 0.2), C(x * 1.4, 2.2, (a - 0.5) * 3) * A(i % 2 == 0 and 0.6 or -0.6, 0, 0), glow, NEON)
			end)
		end)
		row(5, function(i)
			add("Body", V(0.3, 0.7, 0.3), C((i - 3) * 0.35, 3.7 + (i % 2) * 0.4, -0.9), glow, NEON)
		end)
		return list
	end,
	{ quad, color = rgb(38, 36, 52), belly = rgb(70, 62, 96), w = 1.5, h = 1.6, l = 3.2, leg = 1.9, legw = 0.5, neck = 0.8, up = 0.7, snout = 0.95, tail = 2.2, tailw = 0.8, eyes = rgb(255, 60, 120), head = V(1.1, 1, 1.1), extra = all(horns(rgb(120, 60, 220), 0.9, 0.2), stripes(4, rgb(150, 70, 255), 0.9), plates(6, 0.8, rgb(120, 60, 220), NEON)) },
	{ quad, color = rgb(222, 128, 48), belly = rgb(255, 214, 140), w = 1.9, h = 1.8, l = 3.3, leg = 1.7, legw = 0.7, neck = 0.5, snout = 0.5, tail = 2, tailw = 0.35, eyes = rgb(255, 255, 255), head = V(1.4, 1.3, 1.1), extra = all(mane(rgb(214, 70, 24), 1.5, NEON), mane(rgb(255, 170, 50), 0.9), function(add, c)
		add("Tail", V(0.8, 0.8, 0.9), C(c.tip) * A(0.6, 0.6, 0), rgb(255, 110, 30), NEON)
	end) },
	function() -- 비취 이무기
		local list, pivots, add = builder(1)
		local color, light, gold = rgb(44, 150, 112), rgb(190, 240, 206), rgb(240, 190, 70)
		pivots.Head, pivots.Tail = V(0, 2.6, -2), V(0, 1, 2)
		row(13, function(i, a)
			local z, y = (a - 0.5) * 6.4, 1.5 + math.sin(a * 9) * 0.75 + (1 - a) * 0.9
			local t = 1.15 - a * 0.7
			local limb = i < 4 and "Head" or i > 10 and "Tail" or "Body"
			add(limb, V(t, t, 0.72), C(math.sin(a * 7) * 0.5, y, z), i % 2 == 0 and color or color:Lerp(light, 0.25))
			add(limb, V(0.16, 0.55, 0.5), C(math.sin(a * 7) * 0.5, y + t * 0.6, z), gold, NEON)
		end)
		add("Head", V(1.3, 1, 1.4), C(0, 3.2, -3.5), color)
		add("Head", V(0.9, 0.5, 0.8), C(0, 3, -4.4), light)
		sides(function(x)
			add("Head", V(0.14, 0.32, 0.36), C(x * 0.66, 3.4, -3.8), gold, NEON)
			add("Head", V(0.2, 1.2, 0.2), C(x * 0.45, 4.1, -3.1) * A(0.5, 0, -x * 0.3), gold, NEON)
			add("Head", V(0.1, 0.1, 1.6), C(x * 0.7, 2.9, -4.7) * A(0.3, x * 0.7, 0), light)
		end)
		return list
	end,
	{ quad, color = rgb(122, 130, 146), belly = rgb(86, 92, 106), skin = M.Metal, w = 2.6, h = 2.2, l = 3.8, leg = 1.3, legw = 1, neck = 0.4, up = 0, snout = 0.7, tail = 0.8, tailw = 0.3, eyes = rgb(255, 110, 50), head = V(1.5, 1.4, 1.5), extra = all(stripes(3, rgb(255, 110, 40), 1.2), function(add, c)
		add("Head", V(0.45, 1.8, 0.45), C(c.head + V(0, 0.9, -1.4)) * A(-0.5, 0, 0), rgb(255, 130, 50), NEON)
		add("Head", V(0.35, 0.9, 0.35), C(c.head + V(0, 0.8, -0.6)) * A(-0.3, 0, 0), rgb(200, 206, 220), M.Metal)
		row(4, function(_, a)
			add("Body", V(c.w + 0.25, 0.3, 0.6), C(0, c.top, (a - 0.5) * 3.4), rgb(70, 76, 90), M.Metal)
		end)
	end) },
	-- 천상
	function() -- 천공 해파리
		local list, _, add = builder(1)
		local color, glow = rgb(130, 214, 250), rgb(226, 250, 255)
		for i, s in { { 3.4, 0.7, 3.6 }, { 2.9, 0.7, 4.2 }, { 2, 0.6, 4.7 } } do
			add("Body", V(s[1], s[2], s[1]), C(0, s[3], 0), color:Lerp(WHITE, i * 0.15), M.Glass, 0.15)
			add("Body", V(s[1], s[2], s[1]), C(0, s[3], 0) * A(0, math.pi / 4, 0), color:Lerp(WHITE, i * 0.15), M.Glass, 0.15)
		end
		add("Body", V(1.4, 1.1, 1.4), C(0, 3.8, 0), rgb(255, 214, 120), NEON)
		tentacles(8, 3.2, color, glow)(add, nil, 3.4)
		sides(function(x)
			add("Head", V(0.3, 0.42, 0.14), C(x * 0.7, 3.7, -1.74), DARK)
		end)
		return list
	end,
	{ quad, color = rgb(240, 246, 255), belly = rgb(214, 228, 250), dark = rgb(188, 206, 236), w = 1.5, h = 1.6, l = 3.1, leg = 2.2, legw = 0.5, neck = 1.6, up = 1, snout = 0.8, tail = 1.8, tailw = 0.7, eyes = rgb(90, 200, 255), head = V(0.9, 0.9, 1.1), extra = all(wings(4.8, rgb(196, 232, 255), M.Glass), halo(rgb(255, 214, 110), 0.7), function(add, c)
		add("Head", V(0.2, 1.4, 0.2), C(c.head + V(0, 1, -0.4)) * A(-0.45, 0, 0), rgb(255, 206, 90), NEON)
		row(4, function(i)
			add("Head", V(0.3, 0.7, 0.6), C(c.head + V(0, 0.5 - i * 0.45, 0.5 + i * 0.12)), rgb(150, 210, 255), NEON)
		end)
	end) },
	{ quad, color = rgb(250, 240, 214), belly = WHITE, dark = rgb(226, 206, 160), w = 2.6, h = 2.5, l = 3.6, leg = 1.6, legw = 1, neck = 0.4, up = 0.5, snout = 0.5, tail = 0.5, tailw = 0.5, eyes = rgb(255, 190, 60), head = V(1.7, 1.5, 1.4), extra = all(halo(rgb(255, 214, 90), 1), stripes(3, rgb(255, 206, 90), 1.4), function(add, c)
		sides(function(x)
			add("Head", V(0.55, 0.55, 0.3), C(c.head + V(x * 0.65, 0.85, 0.2)), rgb(226, 206, 160))
			add("Body", V(0.7, 0.7, 1.5), C(x * 1.4, c.top - 0.1, -0.9), rgb(255, 206, 90), M.Metal)
		end)
	end) },
	{ quad, color = rgb(92, 206, 190), belly = rgb(226, 250, 246), w = 1.4, h = 1.4, l = 2.7, leg = 1.5, legw = 0.45, neck = 0.6, up = 0.7, snout = 0.8, tail = 0.9, tailw = 0.5, eyes = rgb(190, 110, 255), head = V(1.1, 0.95, 1), extra = function(add, c)
		sides(function(x)
			add("Head", V(0.45, 0.9, 0.2), C(c.head + V(x * 0.38, 0.8, 0.1)) * A(0, 0, -x * 0.15), rgb(92, 206, 190))
			add("Head", V(0.22, 0.5, 0.22), C(c.head + V(x * 0.38, 0.75, 0.05)), rgb(190, 110, 255), NEON)
		end)
		for i, color in { rgb(90, 255, 190), rgb(80, 210, 255), rgb(130, 130, 255), rgb(200, 100, 255), rgb(255, 110, 200) } do
			local t = (i - 3) * 0.42
			add("Tail", V(0.55, 0.45, 2.6), C(c.tip) * A(-0.7, 0, 0) * A(0, t, 0) * C(0, 0, 1.2), color, NEON)
		end
	end },
	{ quad, color = rgb(70, 130, 190), belly = rgb(190, 226, 246), w = 2.6, h = 1.6, l = 3.6, leg = 1, legw = 0.9, neck = 0.8, up = 0.5, tail = 0.8, tailw = 0.5, snout = 0.4, eyes = rgb(255, 240, 160), head = V(1.3, 1.2, 1.3), extra = all(shell(rgb(236, 206, 226), rgb(255, 170, 200)), function(add, c)
		for i, p in { { -0.8, 0.6, 1.5 }, { 0.1, -0.7, 2 }, { 0.9, 0.5, 1.3 }, { -0.4, 1.2, 1.1 } } do
			add("Body", V(0.35, p[3], 0.35), C(p[1], c.top + c.h * 0.7 + p[3] / 2, p[2]), i % 2 == 0 and rgb(255, 120, 160) or rgb(120, 226, 255), NEON)
			add("Body", V(0.25, p[3] * 0.6, 0.25), C(p[1] + 0.35, c.top + c.h * 0.9 + p[3] / 2, p[2]) * A(0, 0, -0.6), i % 2 == 0 and rgb(255, 170, 190) or rgb(170, 240, 255), NEON)
		end
	end) },
	-- 우주
	function() -- 블랙홀 문어
		local list, _, add = builder(1.05)
		local color, glow = rgb(40, 26, 74), rgb(255, 130, 60)
		add("Body", V(2.6, 2.4, 2.6), C(0, 4, 0), color)
		add("Body", V(2.2, 2.9, 2.2), C(0, 4.1, 0) * A(0, math.pi / 4, 0), color:Lerp(rgb(120, 70, 200), 0.25))
		row(14, function(i)
			add("Body", V(1.15, 0.12, 0.6), C(0, 3.9, 0) * A(0.25, 0, 0.2) * A(0, i * math.pi / 7, 0) * C(0, 0, 2.4), i % 2 == 0 and glow or rgb(255, 214, 130), NEON)
		end)
		tentacles(8, 3, color, rgb(170, 90, 255))(add, nil, 3)
		sides(function(x)
			add("Head", V(0.55, 0.65, 0.16), C(x * 0.65, 4.5, -1.32), rgb(255, 190, 90), NEON)
			add("Head", V(0.2, 0.45, 0.18), C(x * 0.65, 4.5, -1.38), DARK)
		end)
		return list
	end,
	{ quad, color = rgb(64, 96, 190), belly = rgb(214, 230, 255), w = 1.3, h = 1.4, l = 3.6, leg = 2, legw = 0.45, neck = 0.6, up = 0.6, snout = 0.5, tail = 3, tailw = 0.4, eyes = rgb(255, 255, 255), head = V(1, 0.9, 1), extra = all(stripes(5, rgb(180, 230, 255), 0.7), function(add, c)
		for i = 1, 5 do
			add("Tail", V(0.7 - i * 0.08, 0.7 - i * 0.08, 0.9), C(c.tip + V(0, i * 0.18, i * 0.6)) * A(0, 0, i * 0.5), i < 3 and rgb(255, 255, 255) or rgb(110, 180, 255), NEON)
		end
	end) },
	{ quad, color = rgb(46, 38, 110), belly = rgb(150, 110, 230), dark = rgb(32, 26, 80), w = 2.1, h = 2, l = 3.9, leg = 1.7, legw = 0.8, neck = 2.2, up = 0.95, tail = 3.6, tailw = 1, snout = 0.85, eyes = rgb(130, 255, 250), head = V(1.3, 1.2, 1.4), extra = all(dragon(rgb(255, 150, 240), rgb(130, 90, 255), rgb(110, 230, 255)), orbit(8, 3.2, 0.6, rgb(255, 230, 150), rgb(255, 130, 230), 0.32), stripes(4, rgb(255, 130, 230), 0.9)) },
	{ flyer, color = rgb(70, 60, 170), belly = rgb(200, 180, 255), beak = rgb(255, 206, 90), snout = 0.5, span = 2.8, wing = rgb(110, 90, 220), w = 1.3, h = 1.4, l = 2.2, leg = 1.7, neck = 1.8, tail = 0.5, tailw = 0.5, eyes = rgb(255, 240, 160), head = V(0.8, 0.8, 0.9), extra = all(crown(rgb(255, 170, 240)), function(add, c)
		row(9, function(i)
			local t = (i - 5) * 0.3
			local base = C(0, c.y + 0.2, c.l / 2) * A(-0.35, 0, 0) * A(0, 0, t)
			add("Tail", V(0.4, 3.4, 0.14), base * C(0, 1.9, 0), i % 2 == 0 and rgb(130, 90, 240) or rgb(90, 130, 255))
			add("Tail", V(0.75, 0.75, 0.2), base * C(0, 3.7, 0) * A(0, 0, math.pi / 4), i % 2 == 0 and rgb(255, 130, 230) or rgb(120, 236, 255), NEON)
		end)
	end) },
	{ quad, color = rgb(84, 116, 150), belly = rgb(170, 196, 214), w = 3, h = 2.8, l = 4, leg = 1.8, legw = 1.1, neck = 0.3, up = 0.7, snout = 0, tail = 0.8, tailw = 0.3, eyes = rgb(150, 255, 200), head = V(1.8, 1.8, 1.5), extra = all(orbit(10, 3.4, 1.4, rgb(255, 214, 140), rgb(200, 160, 110), 0.45), function(add, c)
		for i, p in { V(0, -0.3, -1), V(0, -1.1, -1.2), V(0, -1.9, -1.3), V(0, -2.5, -1.7) } do
			add("Head", V(0.75 - i * 0.09, 0.95, 0.75 - i * 0.09), C(c.head + p) * A(i == 4 and 0.9 or 0.15, 0, 0), rgb(100, 134, 168))
		end
		sides(function(x)
			add("Head", V(0.3, 0.3, 1.9), C(c.head + V(x * 0.7, -1, -1.5)) * A(0.1, 0, 0), rgb(150, 255, 220), NEON)
			add("Head", V(0.25, 1.9, 1.5), C(c.head + V(x * 1.15, 0.1, 0.4)) * A(0, x * 0.4, 0), rgb(64, 92, 124))
		end)
		add("Body", V(2, 1.4, 2), C(0, c.top + 0.7, 0), rgb(70, 170, 110))
		add("Body", V(1.7, 1.75, 1.7), C(0, c.top + 0.75, 0) * A(0, 0.7, 0), rgb(60, 130, 220))
	end) },
	-- 절대
	{ quad, color = rgb(250, 246, 226), belly = rgb(255, 224, 140), dark = rgb(230, 200, 120), w = 2.3, h = 2.1, l = 4.1, leg = 1.8, legw = 0.85, neck = 2.4, up = 0.95, tail = 3.8, tailw = 1.1, snout = 0.85, eyes = rgb(120, 230, 255), head = V(1.5, 1.3, 1.5), extra = all(dragon(rgb(255, 206, 80), rgb(255, 236, 170), rgb(255, 214, 90)), halo(rgb(255, 214, 90), 1.1), horns(rgb(255, 190, 60), 1.6, 0.6), stripes(4, rgb(255, 200, 80), 1.1)) },
	{ quad, color = rgb(226, 188, 110), belly = rgb(255, 240, 200), dark = rgb(150, 110, 60), w = 1.7, h = 1.7, l = 3.3, leg = 2.4, legw = 0.55, neck = 3.4, neckw = 0.8, up = 1.2, snout = 0.6, tail = 1.6, tailw = 0.35, eyes = rgb(90, 255, 220), head = V(1, 0.9, 1.1), extra = all(horns(rgb(90, 255, 220), 1.1, 0.1), orbit(12, 2.6, 0.9, rgb(255, 214, 100), rgb(90, 255, 220), 0.3), function(add, c)
		-- 등에 진 시계
		row(12, function(i)
			add("Body", V(0.25, 0.7, 0.25), C(0, c.top + 1.5, 0.3) * A(i * math.pi / 6, 0, 0) * C(0, 1.4, 0), rgb(255, 206, 90), M.Metal)
		end)
		add("Body", V(0.2, 1.2, 0.16), C(0, c.top + 1.9, 0.3), rgb(90, 255, 220), NEON)
		add("Body", V(0.2, 0.16, 0.9), C(0, c.top + 1.5, 0.7), rgb(90, 255, 220), NEON)
	end) },
	{ quad, color = rgb(40, 30, 36), belly = rgb(150, 30, 40), dark = rgb(26, 20, 26), skin = M.Basalt, w = 3, h = 2.7, l = 4, leg = 1.7, legw = 1.2, neck = 0.6, up = 0.3, snout = 0.6, tail = 2.6, tailw = 1.2, eyes = rgb(255, 60, 50), head = V(1.8, 1.5, 1.6), extra = all(horns(rgb(255, 70, 40), 1.9, -0.4), plates(6, 1.6, rgb(255, 60, 40), NEON), stripes(4, rgb(255, 90, 40), 1.6), function(add, c)
		sides(function(x)
			add("Head", V(0.3, 1, 0.3), C(c.head + V(x * 0.6, -0.5, -1.5)), WHITE)
			add("Body", V(1, 1.1, 1.3), C(x * 1.6, c.top - 0.2, -1.1) * A(0, 0, -x * 0.5), rgb(70, 40, 44), M.Basalt)
		end)
		add("Tail", V(1.6, 0.9, 1.2), C(c.tip), rgb(255, 70, 40), NEON)
	end) },
	{ flyer, color = rgb(255, 200, 60), belly = rgb(255, 246, 200), beak = rgb(255, 120, 60), snout = 0.7, span = 5.4, wing = rgb(255, 180, 50), wingMaterial = NEON, w = 1.6, h = 1.7, l = 2.5, leg = 1.8, neck = 1.7, tail = 0.8, tailw = 0.7, eyes = rgb(90, 220, 255), head = V(1, 1, 1.1), extra = all(crown(rgb(255, 90, 90)), halo(rgb(255, 230, 130), 0.9), function(add, c)
		local colors = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 236, 130), rgb(120, 236, 190), rgb(110, 170, 255) }
		for i, color in colors do
			local x = (i - 3) * 0.4
			add("Tail", V(0.4, 0.14, 4), C(c.tip + V(x, -0.2, 1.7)) * A(-0.2, x * 0.5, 0), color, NEON)
			add("Tail", V(0.7, 0.2, 0.7), C(c.tip + V(x * 3.2, -0.6, 3.6)) * A(0, math.pi / 4, 0), color, NEON)
		end
	end) },
	{ quad, color = rgb(80, 120, 90), belly = rgb(226, 214, 160), dark = rgb(56, 88, 66), w = 3, h = 1.9, l = 4.2, leg = 1.3, legw = 1.1, neck = 1.2, up = 0.6, tail = 1, tailw = 0.7, snout = 0.5, eyes = rgb(255, 230, 120), head = V(1.6, 1.4, 1.5), extra = all(shell(rgb(110, 84, 60), rgb(255, 214, 100), NEON), halo(rgb(255, 230, 130), 1), function(add, c)
		local top = c.top + c.h * 0.75
		add("Body", V(3, 0.5, 3.2), C(0, top + 0.2, 0), rgb(90, 180, 84))
		add("Body", V(1.3, 1.6, 1.3), C(0.6, top + 1, 0.6) * A(0, 0.6, 0), rgb(140, 144, 156))
		add("Body", V(0.7, 0.6, 0.7), C(0.6, top + 2, 0.6) * A(0, 0.6, 0), WHITE)
		add("Body", V(0.35, 1.3, 0.35), C(-0.7, top + 0.9, -0.6), rgb(122, 84, 52))
		add("Body", V(1.3, 1, 1.3), C(-0.7, top + 1.8, -0.6) * A(0, 0.5, 0), rgb(255, 170, 200))
		add("Body", V(0.7, 0.1, 1.4), C(-0.7, top + 0.47, 0.9), rgb(90, 200, 255), NEON)
	end) },
}

local cache = {}
-- { limb, size, pivot, offset, color, material, transparency }: MinerLooks.frames에 그대로 넣을 수 있다
function Looks.list(id)
	if not cache[id] then
		local spec = SPECS[id]
		cache[id] = type(spec) == "function" and spec() or spec[1](spec)
	end
	return cache[id]
end

local function place(list, i, base)
	return base * C(list[i][3]) * list[i][4]
end
-- 울타리에서는 긴 쪽이 limit을 넘지 않게 줄인 다음 size배로 키운다
function Looks.fit(id, limit, scale)
	local model = Looks.make(id)
	local _, size = model:GetBoundingBox()
	model:Destroy()
	local k = math.min(1, limit / math.max(size.X, size.Z)) * (scale or 1)
	local list = {}
	for i, info in Looks.list(id) do
		list[i] = { info[1], info[2] * k, info[3] * k, C(info[4].Position * k) * info[4].Rotation, info[5], info[6], info[7] }
	end
	return list
end
function Looks.make(id, list)
	list = list or Looks.list(id)
	local model, parts = Instance.new("Model"), {}
	model.Name = "Animal"
	for i, info in list do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Transparency = info[2], info[5], info[6], info[7]
		p.CFrame = place(list, i, CFrame.identity)
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Parent = model
		parts[i] = p
	end
	return model, parts, list
end

function Looks.portrait(id, hidden)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient = rgb(170, 170, 180)
	view.LightColor = rgb(255, 250, 240)
	view.LightDirection = V(-1, -1.5, 2)
	view.ImageColor3 = hidden and Color3.new() or WHITE
	local model = Looks.make(id)
	local frame, size = model:GetBoundingBox()
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local center = frame.Position
	camera.CFrame = CFrame.lookAt(center + V(-0.75, 0.35, -1).Unit * size.Magnitude * 1.32, center)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

local function ball(size, at, color, material, parent)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Material = size, at, color, material or M.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Parent = parent
	return p
end
-- 알은 화석을 얻은 층의 색만 띤다. 안에 무엇이 있는지는 부화할 때까지 알 수 없다
function Looks.egg(color)
	local model = Instance.new("Model")
	model.Name = "Egg"
	model.PrimaryPart = ball(V(2, 2.7, 2), C(), color:Lerp(WHITE, 0.55), nil, model)
	-- 표면에 고르게 흩은 점무늬
	for i = 1, 26 do
		local y = 1 - 2 * (i - 0.5) / 26
		local r, t = math.sqrt(1 - y * y), i * 2.4
		local s = 0.34 + (i * 7 % 5) * 0.07
		ball(V(s, s, s), C(math.cos(t) * r * 0.93, y * 1.26, math.sin(t) * r * 0.93), color, nil, model)
	end
	return model
end
function Looks.fossil()
	local model = Instance.new("Model")
	model.Name = "Fossil"
	for i, info in Looks.Fossil do
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material = info[1], info[2], info[3], info[4]
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Parent = model
		if i == 1 then
			model.PrimaryPart = p
		end
	end
	return model
end

return Looks
