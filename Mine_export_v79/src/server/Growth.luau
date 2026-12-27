-- 힘 경험치를 더하고 레벨을 올린다. 직접 캘 때와 잠수 광산이 함께 쓴다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("MineConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Growth = {}

function Growth.gainPower(player, amount)
	local level = player:GetAttribute("Power")
	if level >= Config.MaxPower then
		return
	end
	local xp = player:GetAttribute("PowerXP") + amount
	local before = level
	while level < Config.MaxPower and xp >= Config.xpNeeded(level) do
		xp -= Config.xpNeeded(level)
		level += 1
	end
	player:SetAttribute("PowerXP", level >= Config.MaxPower and 0 or xp)
	if level > before then
		player:SetAttribute("Power", level)
		remotes.LevelUp:FireClient(player, level)
	end
end

return Growth
