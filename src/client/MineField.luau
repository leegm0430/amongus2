-- 내 화면에만 있는 채굴 구간. 지형을 깎고, 광물을 드러내고, 떨어진 광물을 줍는다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local Map = require(ReplicatedStorage:WaitForChild("MineMap"))
local Grid = require(ReplicatedStorage:WaitForChild("MineGrid"))
local makeOre = require(ReplicatedStorage:WaitForChild("OreModels"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

local Field = {}
Field.folder = Instance.new("Folder")
Field.folder.Name = "MyOres"
Field.folder.Parent = workspace
-- MineClient가 채워 넣는다
Field.onLoose = function(_model) end
Field.onGot = function(_id, _position, _amount) end

function Field.get(name)
	return player:GetAttribute(name)
end

local layers = {} -- [층] = { cells, ores }
local random = Random.new()

local function clear(field)
	for _, ore in field.ores do
		if ore.model then
			ore.model:Destroy()
		end
	end
end

local function release(ore)
	ore.loose, ore.ready = true, os.clock() + 0.6
	for _, part in ore.model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CanCollide = part ~= ore.model.PrimaryPart
			part.Anchored = false
		end
	end
	ore.model.PrimaryPart.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-3, 3), random:NextNumber(-3, 3), random:NextNumber(-3, 3))
	ore.model:SetAttribute("Loose", true)
	Field.onLoose(ore.model)
end

-- 이 위치가 속한 채굴 구간의 층. 구간 끝의 흙은 다음 방 쪽에서도 캘 수 있다
function Field.layerOf(position)
	local kind, layer = Map.find(position)
	if kind == "Room" then
		if layer > 1 and Map.toDig(layer - 1, position).Z < Map.Length + 2 then
			layer -= 1
		elseif Map.toDig(layer, position).Z < -2 then
			return nil
		end
	elseif kind ~= "Dig" then
		return nil
	end
	local v = Map.toDig(layer, position)
	if math.abs(v.X) > Map.Half + 0.8 or v.Y < -2 or v.Y > Map.High + 0.8 then
		return nil
	end
	return layer
end

function Field.dig(position, layer)
	local field = layers[layer]
	if not field or not Config.canDig(Field.get, layer) then
		return
	end
	local power = Config.totalPower(Field.get)
	local aim = Map.toDig(layer, position)
	local removed, i0, i1, j0, j1, k0, k1 = Grid.dig(field.cells, layer, aim, power)
	if removed <= 0 then
		return
	end
	Grid.draw(field.cells, layer, i0, i1, j0, j1, k0, k1)
	local radius = Config.dig(power, layer)
	for _, ore in field.ores do
		local distance = (ore.at - aim).Magnitude
		if ore.taken or distance > radius + 24 then
			continue
		elseif ore.loose then
			-- 발밑이 파였을 때 공중에 멈춰 있지 않게 깨운다
			local root = ore.model.PrimaryPart
			if root and (root.Position - position).Magnitude < radius + 6 then
				root:ApplyImpulse(Vector3.new(0, 0.5, 0) * root.AssemblyMass)
			end
			continue
		end
		if not ore.model and distance < radius + 14 then
			ore.model = makeOre(ore.id, CFrame.new(Map.toWorld(layer, ore.at)) * CFrame.Angles(random:NextNumber() * 6, random:NextNumber() * 6, 0))
			ore.model.Parent = Field.folder
		end
		if ore.model and Grid.read(field.cells, ore.at) < 0.4 then
			release(ore)
		end
	end
end

-- 가까이 떨어진 광물을 줍는다
function Field.pickUp(root)
	local kind, layer = Map.find(root.Position)
	if not kind or not layer then
		return
	end
	local now = os.clock()
	local range = Config.PickupRange + 1.5 * (player:GetAttribute("JPick") or 0)
	for l = math.max(1, layer - 1), layer do
		local field = layers[l]
		if field then
			for index, ore in field.ores do
				if ore.loose and not ore.taken and now >= ore.ready then
					local body = ore.model.PrimaryPart
					if not body or not body.Parent then
						ore.taken = true
					elseif (body.Position - root.Position).Magnitude <= range then
						ore.ready = now + 1 -- 가방이 찼으면 1초 뒤에 다시 물어본다
						remotes.Field:FireServer("Pick", l, index)
					end
				end
			end
		end
	end
end

remotes.Field.OnClientEvent:Connect(function(action, layer, value, amount)
	if action == "Fill" then
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		if layers[layer] then
			clear(layers[layer])
		end
		local field = { cells = Grid.new(layer), ores = Grid.unpack(value) }
		layers[layer] = field
		Grid.draw(field.cells, layer)
	elseif action == "Got" then
		local ore = layers[layer] and layers[layer].ores[value]
		if ore and not ore.taken then
			ore.taken = true
			local at = ore.model and ore.model.PrimaryPart and ore.model.PrimaryPart.Position or Map.toWorld(layer, ore.at)
			if ore.model then
				ore.model:Destroy()
			end
			Field.onGot(ore.id, at, amount)
		end
	end
end)

return Field
