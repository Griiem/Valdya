-- Functions/Adapter.luau
-- ÚNICO arquivo que conhece a estrutura do jogo.
--
-- Como o jogo funciona (informado pelo dono):
--   * personagens ficam direto no workspace, com o nome do jogador;
--   * Players.<jogador>.Status (Configuration) tem:
--       - atributo "Team" = "CT" ou "T" (qualquer outro valor = main menu, ignorado)
--       - "Alive" (atributo booleano; também aceito BoolValue filho com esse nome)

local Players = game:GetService("Players")

local Valdya = getgenv().Valdya
local S = Valdya.Config
local LocalPlayer = Players.LocalPlayer

local Adapter = {}

Adapter.Container = workspace
Adapter.HeadName = "Head"
Adapter.RootNames = { "HumanoidRootPart", "UpperTorso", "Torso", "Head" }
Adapter.TorsoNames = { "UpperTorso", "Torso", "HumanoidRootPart" }
Adapter.MatchTeams = { CT = true, T = true } -- só esses valores contam como "em partida"

local characters = {}
local info = {} -- [model] = { Player, Status }

-- ===== Status (time e vida) =====

local function readTeam(status)
	if not status then return nil end
	local team = status:GetAttribute("Team")
	if team == nil then
		local value = status:FindFirstChild("Team")
		if value and value:IsA("ValueBase") then
			team = value.Value
		end
	end
	if team ~= nil then
		team = tostring(team)
		if Adapter.MatchTeams[team] then
			return team
		end
	end
	return nil -- main menu ou outro valor: ignora
end

-- true / false, ou nil se o jogo não expõe
local function readAlive(status)
	if not status then return nil end
	local attr = status:GetAttribute("Alive")
	if type(attr) == "boolean" then
		return attr
	end
	local value = status:FindFirstChild("Alive")
	if value and value:IsA("BoolValue") then
		return value.Value
	end
	return nil
end

local function localStatus()
	return LocalPlayer:FindFirstChild("Status")
end

function Adapter.MyTeam()
	return readTeam(localStatus())
end

function Adapter.IsLocalAlive()
	local alive = readAlive(localStatus())
	if alive ~= nil then
		return alive
	end
	local hum = Adapter.GetLocalHumanoid()
	return hum == nil or hum.Health > 0
end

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

local function getHeadPart(model)
	local head = model:FindFirstChild(Adapter.HeadName)
	if head and head:IsA("BasePart") then
		return head
	end
	return nil
end

local function getTorsoPart(model)
	for _, name in Adapter.TorsoNames do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return Adapter.GetRoot(model)
end

-- parte usada na mira (também usada pelo Silent Aim como Mouse.Target)
function Adapter.GetAimPart(model)
	if not model then return nil end
	if S.AimPart == "Torso" then
		return getTorsoPart(model)
	end
	return getHeadPart(model) or getTorsoPart(model)
end

function Adapter.GetAimPosition(model)
	if not model then return nil end
	if S.AimPart ~= "Torso" then
		local head = getHeadPart(model)
		if head then
			return head.Position
		end
		local upper = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
		if upper and upper:IsA("BasePart") then
			return upper.Position + Vector3.new(0, 1.35, 0)
		end
	end
	local part = getTorsoPart(model)
	return part and part.Position
end

function Adapter.GetTrackPosition(model)
	local root = Adapter.GetRoot(model)
	return root and root.Position
end

-- ===== vida / time =====

function Adapter.IsAlive(model)
	local i = info[model]
	if i and readAlive(i.Status) == false then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then
		return false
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

function Adapter.IsEnemy(model)
	local i = info[model]
	if not i then return false end

	local theirs = readTeam(i.Status)
	if not theirs then return false end -- no main menu: ignora
	if not S.TeamCheck then return true end

	local mine = Adapter.MyTeam()
	if not mine then return false end -- eu estou no menu: não há inimigo
	return mine ~= theirs
end

-- ===== lista de personagens (atualizada pelo loop a cada 0.25s) =====
-- só entram jogadores em partida (Status.Team = CT ou T) e vivos

function Adapter.Scan()
	local me = Adapter.GetLocalCharacter()
	local list = {}
	local newInfo = {}

	for _, child in Adapter.Container:GetChildren() do
		if child:IsA("Model") and child ~= me then
			local plr = Players:FindFirstChild(child.Name)
			if plr and plr ~= LocalPlayer then
				local status = plr:FindFirstChild("Status")
				if readTeam(status) and readAlive(status) ~= false and Adapter.GetRoot(child) then
					newInfo[child] = { Player = plr, Status = status }
					table.insert(list, child)
				end
			end
		end
	end

	info = newInfo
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
	if current and current:IsA("Model") and info[current] then
		return current
	end
	return nil
end

return Adapter
