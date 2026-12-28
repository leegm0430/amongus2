-- 도감 위쪽에 붙는 보너스 막대. 단계마다 몇 종을 모으면 무엇을 받는지 보여 준다
local Config = require(script.Parent:WaitForChild("MineConfig"))
local rgb = Color3.fromRGB
local GOLD, DIM, WHITE = rgb(255, 206, 90), rgb(150, 144, 160), Color3.new(1, 1, 1)

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function text(parent, position, size, textSize, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextColor3 = WHITE
	l.TextXAlignment = align
	l.Text = ""
	l.Parent = parent
	return l
end
-- update(get)을 부르면 다시 그린다. 높이는 84
return function(parent, name, position, width)
	local book = Config.Books[name]
	local back = Instance.new("Frame")
	back.Name = "BookBar"
	back.Position, back.Size = position, UDim2.fromOffset(width, 84)
	back.BackgroundColor3, back.BackgroundTransparency = rgb(18, 16, 24), 0.25
	back.BorderSizePixel = 0
	back.Parent = parent
	corner(back, 10)
	local now = text(back, UDim2.fromOffset(14, 4), UDim2.new(0.6, 0, 0, 24), 16, Enum.TextXAlignment.Left)
	local after = text(back, UDim2.new(0.5, 0, 0, 4), UDim2.new(0.5, -14, 0, 24), 13, Enum.TextXAlignment.Right)
	after.TextColor3 = rgb(200, 194, 210)
	local track = Instance.new("Frame")
	track.Position, track.Size = UDim2.fromOffset(20, 36), UDim2.new(1, -64, 0, 8)
	track.BackgroundColor3, track.BorderSizePixel = rgb(70, 64, 80), 0
	track.Parent = back
	corner(track, 4)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3, fill.BorderSizePixel = GOLD, 0
	fill.Parent = track
	corner(fill, 4)
	local marks = {}
	for i, step in book.steps do
		local at = step[1] / book.total
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position, dot.Size = UDim2.fromScale(at, 0.5), UDim2.fromOffset(16, 16)
		dot.BorderSizePixel = 0
		dot.ZIndex = 2
		dot.Parent = track
		corner(dot, 8)
		local count = text(track, UDim2.new(at, -40, 0, 11), UDim2.fromOffset(80, 16), 12, Enum.TextXAlignment.Center)
		count.Text = step[1] .. "종"
		local gift = text(track, UDim2.new(at, -40, 0, 26), UDim2.fromOffset(80, 16), 12, Enum.TextXAlignment.Center)
		gift.Text = book.percent and `+{math.floor(step[2] * 100 + 0.5)}%` or `+{step[2]}`
		marks[i] = { dot = dot, count = count, gift = gift }
	end
	return function(get)
		local count, bonus, reached = Config.bookState(get, name)
		now.Text = `{book.icon} 도감 보너스   {bonus > 0 and Config.bookText(name, bonus) or "아직 없어요"}`
		now.TextColor3 = bonus > 0 and GOLD or WHITE
		local next = book.steps[reached + 1]
		after.Text = next and `{next[1] - count}종 더 모으면 {Config.bookText(name, next[2])}` or "모든 보너스를 받았어요!"
		fill.Size = UDim2.fromScale(math.clamp(count / book.total, 0, 1), 1)
		for i, mark in marks do
			local on = i <= reached
			mark.dot.BackgroundColor3 = on and GOLD or rgb(96, 90, 106)
			mark.count.TextColor3, mark.gift.TextColor3 = on and WHITE or DIM, on and GOLD or DIM
		end
	end
end
