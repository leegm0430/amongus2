-- 도감 보너스: 새 광부, 곡괭이, 동물을 얻을 때마다 다시 세어 속성에 적는다. 저장하지 않고 가진 기록에서 계산한다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function watch(player)
	local function get(name)
		return player:GetAttribute(name)
	end
	local before = {}
	local function count(name)
		local _, bonus, reached = Config.bookState(get, name)
		player:SetAttribute(Config.Books[name].key, bonus)
		if before[name] and reached > before[name] then
			local book = Config.Books[name]
			task.delay(name == "Miner" and 0.5 or 5, function() -- 부화와 재련은 연출이 끝난 뒤에 알린다
				remotes.Notice:FireClient(player, `{book.icon} {book.title} {book.steps[reached][1]}종 달성! {Config.bookText(name, bonus)}`, "Lucky")
			end)
		end
		before[name] = reached
	end
	local function start()
		if not player:GetAttribute("Plot") or before.Miner then
			return
		end
		for name in Config.Books do
			count(name)
		end
		player.AttributeChanged:Connect(function(attribute)
			local head = attribute:match("^(%a+)%d+$")
			for name, book in Config.Books do
				if book.owned == head then
					count(name)
				end
			end
		end)
	end
	player:GetAttributeChangedSignal("Plot"):Connect(start)
	start()
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end
