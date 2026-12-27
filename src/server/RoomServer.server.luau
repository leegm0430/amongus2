-- 층마다 있는 방: 잠수 광산, 아르바이트, 알바 코인 강화
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Map = require(ReplicatedStorage:WaitForChild("MineMap"))
local Growth = require(script.Parent:WaitForChild("Growth"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local plots = workspace:WaitForChild("Plots")

local afkNext, jobStart = {}, {}

local function notice(player, text, kind)
	remotes.Notice:FireClient(player, text, kind)
end
local function get(player, name)
	return player:GetAttribute(name) or 0
end
local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid and humanoid.Health > 0 and root or nil
end
local function flat(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
local function inJobRoom(player, layer)
	local root = rootOf(player)
	local center = Map.jobCenter(layer)
	return root and math.abs(root.Position.X - center.X) < 26 and math.abs(root.Position.Z - center.Z) < 24 and math.abs(root.Position.Y - center.Y) < 26
end

local actions = {}

-- 문 열기. 문은 연 사람에게만 열린다
function actions.Door(player, value)
	local side, layer = type(value) == "string" and value:sub(1, 1), type(value) == "string" and tonumber(value:sub(2))
	local costs = side == "D" and Config.AfkDoors or side == "J" and Config.JobDoors or side == "U" and Config.LayerCosts
	local cost = costs and layer and costs[layer]
	local root = rootOf(player)
	if not cost or not root or get(player, side .. layer) == 1 or (Map.center(layer) - root.Position).Magnitude > Map.Room / 2 + 20 then
		return
	end
	if side == "U" and get(player, "U" .. layer - 1) ~= 1 then
		notice(player, `먼저 {Config.Layers[layer - 1].name}부터 해금해 주세요`, "Bad")
		return
	end
	local cash = get(player, "Cash")
	if cash < cost then
		notice(player, `돈이 {Config.format(cost - cash)} 모자라요`, "Bad")
		return
	end
	player:SetAttribute("Cash", cash - cost)
	player:SetAttribute(side .. layer, 1)
	if side == "U" then
		local ready = Config.canDig(function(name)
			return player:GetAttribute(name)
		end, layer)
		notice(player, ready and `⛏️ {Config.Layers[layer].name} 해금! 이제 캘 수 있어요` or `⛏️ {Config.Layers[layer].name} 해금! 캐려면 {Config.subject(Config.Pickaxes[Config.firstPickaxe(layer)].name)} 필요해요`, "Good")
		return
	end
	notice(player, side == "D" and `💤 {Config.Layers[layer].name} 잠수 광산이 열렸어요!` or `🎫 '{Config.Jobs[layer].name}' 아르바이트가 열렸어요!`, "Good")
end

function actions.JobStart(player, layer)
	if type(layer) == "number" and Config.Jobs[layer] and get(player, "J" .. layer) == 1 then
		jobStart[player] = { layer = layer, at = os.clock() }
	end
end
-- 놀이는 각자 화면에서 하고, 서버는 방 안에 있는지와 걸린 시간을 검사한다. 최소 시간보다 빨리 끝내면 그만큼 늦게 준다
function actions.JobDone(player, layer)
	local start = jobStart[player]
	local job = type(layer) == "number" and Config.Jobs[layer]
	if not start or not job or start.layer ~= layer or not inJobRoom(player, layer) then
		return
	end
	local now = os.clock()
	local due = math.max(now, start.at + job.time)
	if due - now > job.time then
		return
	end
	jobStart[player] = { layer = layer, at = due }
	if due > now then
		task.wait(due - now)
		if not player.Parent then
			return
		end
	end
	local coins = math.floor(job.pay * (1 + 0.1 * get(player, "JPay")) + 0.5)
	player:SetAttribute("Coin", get(player, "Coin") + coins)
	remotes.Rooms:FireClient(player, "Paid", coins)
end

function actions.JobUpgrade(player, index)
	local info = type(index) == "number" and Config.JobUpgrades[index]
	local plot = plots:FindFirstChild(player:GetAttribute("Plot") or "")
	local root = rootOf(player)
	if not info or not plot or not root or (plot.JobBoard.Face.Position - root.Position).Magnitude > Config.BoardReach + 3 then
		return
	end
	local level = get(player, info.key)
	local cost = Config.jobCost(info, level)
	if not cost then
		return
	end
	if get(player, "Coin") < cost then
		notice(player, `알바 코인이 {cost - get(player, "Coin")}개 모자라요`, "Bad")
		return
	end
	player:SetAttribute("Coin", get(player, "Coin") - cost)
	player:SetAttribute(info.key, level + 1)
end

remotes.Rooms.OnServerEvent:Connect(function(player, action, value)
	if type(action) == "string" and actions[action] and player:GetAttribute("Plot") then
		actions[action](player, value)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	afkNext[player], jobStart[player] = nil, nil
end)

-- 잠수 광산: 바위 근처에 서 있으면 1초에 한 번 내려친다
while true do
	task.wait(0.1)
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local kind, layer
		if root then
			kind, layer = Map.find(root.Position)
		end
		local center = layer and Map.afkCenter(layer)
		local inside = kind == "Room" and get(player, "D" .. layer) == 1 and flat(root.Position, center) < Config.AfkRange and root.Position.Y - center.Y < 22
		if not inside then
			afkNext[player] = nil
			if player:GetAttribute("Idle") then
				player:SetAttribute("Idle", nil)
			end
		elseif not afkNext[player] then
			afkNext[player] = now + Config.AfkTime
			player:SetAttribute("Idle", true)
		elseif now >= afkNext[player] then
			afkNext[player] += Config.AfkTime
			-- 휘두르기 시작하고, 곡괭이가 바위에 닿는 순간 돈과 경험치를 준다
			remotes.Income:FireClient(player, "Swing")
			task.delay(Config.AfkHit, function()
				if not player.Parent then
					return
				end
				local tier = Config.AfkTiers[layer]
				local income = math.floor(tier.pay * (1 + get(player, "BuffMoney")) + 0.5)
				player:SetAttribute("Cash", get(player, "Cash") + income)
				Growth.gainPower(player, tier.xp)
				remotes.Income:FireClient(player, "Idle", income, tier.xp)
			end)
		end
	end
end
