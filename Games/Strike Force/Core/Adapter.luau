-- Core/Adapter.luau
-- ÚNICO arquivo que conhece a estrutura do jogo. Se algo não funcionar no jogo novo
-- (jogadores, time, vida, partes do corpo), o ajuste é feito aqui e só aqui.

local Players = game:GetService("Players")

local Valdya = getgenv().Valdya
local S = Valdya.Config
local LocalPlayer = Players.LocalPlayer

local Adapter = {}

-- onde ficam os personagens (aqui: direto no workspace)
Adapter.Container = workspace
Adapter.HeadName = "Head"
Adapter.RootNames = { "HumanoidRootPart", "UpperTorso", "Torso", "Head" }
Adapter.TorsoNames = { "UpperTorso", "Torso", "HumanoidRootPart" }

local characters = {}

-- ===== personagem local =====

function Adapter.GetLocalCharacter()
	local char = LocalPlayer.Character
	if char and char.Parent then
		return char
	end
	local model = Adapter.Container:FindFirstChild(LocalPlayer.Name)
	if model and model:IsA("Model") then
		return model
	end
	return nil
end

function Adapter.GetLocalHumanoid()
	local char = Adapter.GetLocalCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

function Adapter.GetLocalRoot()
	local char = Adapter.GetLocalCharacter()
	return char and Adapter.GetRoot(char)
end

-- ===== partes =====

function Adapter.GetRoot(model)
	if not model then return nil end
	for _, name in Adapter.RootNames do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return model:FindFirstChildWhichIsA("BasePart")
end

local function getHeadPosition(model)
	local head = model:FindFirstChild(Adapter.HeadName)
	if head and head:IsA("BasePart") then
		return head.Position
	end
	local upper = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	if upper and upper:IsA("BasePart") then
		return upper.Position + Vector3.new(0, 1.35, 0)
	end
	local root = Adapter.GetRoot(model)
	return root and (root.Position + Vector3.new(0, 0.45, 0))
end

local function getTorsoPosition(model)
	for _, name in Adapter.TorsoNames do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part.Position
		end
	end
	local root = Adapter.GetRoot(model)
	return root and root.Position
end

function Adapter.GetAimPosition(model)
	if not model then return nil end
	if S.AimPart == "Torso" then
		return getTorsoPosition(model)
	end
	return getHeadPosition(model)
end

function Adapter.GetTrackPosition(model)
	local root = Adapter.GetRoot(model)
	return root and root.Position
end

-- ===== vida =====

function Adapter.IsAlive(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		return hum.Health > 0
	end
	local hp = model:GetAttribute("Health")
	if type(hp) == "number" then
		return hp > 0
	end
	return true
end

-- retorna vida atual e máxima (ou nil, nil se o jogo não expõe)
function Adapter.GetHealth(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		return hum.Health, hum.MaxHealth > 0 and hum.MaxHealth or 100
	end
	local hp = model:GetAttribute("Health")
	if type(hp) == "number" then
		local maxHp = model:GetAttribute("MaxHealth")
		return hp, type(maxHp) == "number" and maxHp or 100
	end
	return nil, nil
end

-- ===== time =====

local function teamFrom(inst)
	if not inst then return nil end
	for _, name in { "Team", "TeamId", "Side", "TeamName" } do
		local attr = inst:GetAttribute(name)
		if attr ~= nil and tostring(attr) ~= "" then
			return tostring(attr)
		end
	end
	for _, name in { "TeamValue", "Team", "Side" } do
		local value = inst:FindFirstChild(name)
		if value and value:IsA("ValueBase") then
			local v = value.Value
			if typeof(v) == "Instance" then
				return v.Name
			elseif v ~= nil and tostring(v) ~= "" then
				return tostring(v)
			end
		end
	end
	return nil
end

function Adapter.GetPlayer(model)
	return Players:FindFirstChild(model.Name)
end

function Adapter.TeamOf(model)
	local team = teamFrom(model)
	if team then return team end
	local plr = Adapter.GetPlayer(model)
	if plr then
		team = teamFrom(plr)
		if team then return team end
		if plr.Team then return plr.Team.Name end
	end
	return nil
end

function Adapter.MyTeam()
	local team = teamFrom(LocalPlayer) or teamFrom(Adapter.GetLocalCharacter())
	if team then return team end
	if LocalPlayer.Team then return LocalPlayer.Team.Name end
	return nil
end

function Adapter.IsEnemy(model)
	if not S.TeamCheck then return true end
	local mine = Adapter.MyTeam()
	local theirs = Adapter.TeamOf(model)
	if mine ~= nil and theirs ~= nil then
		return mine ~= theirs
	end
	return true
end

-- ===== lista de personagens (atualizada pelo loop a cada 0.25s) =====

function Adapter.Scan()
	local me = Adapter.GetLocalCharacter()
	local list = {}
	for _, child in Adapter.Container:GetChildren() do
		if child:IsA("Model") and child ~= me then
			if (child:FindFirstChildOfClass("Humanoid") or child:FindFirstChild(Adapter.HeadName)) and Adapter.GetRoot(child) then
				table.insert(list, child)
			end
		end
	end
	characters = list
end

function Adapter.GetCharacters()
	return characters
end

-- sobe do part acertado até o personagem (filho direto do Container)
function Adapter.GetModelFromPart(part)
	local current = part
	while current and current.Parent and current.Parent ~= Adapter.Container do
		current = current.Parent
	end
	if current and current:IsA("Model") and table.find(characters, current) then
		return current
	end
	return nil
end

return Adapter
