-- Functions/Silent.luau
-- Silent Aim: a câmera não se mexe; os tiros do jogo é que são redirecionados para o alvo.
--
-- Como funciona:
--   * Silent.Update() roda todo frame e guarda o alvo em Valdya.State (SilentPos / SilentPart);
--   * hooks (instalados uma única vez por sessão) trocam o que o jogo lê:
--       - workspace:Raycast / FindPartOnRay*  -> a direção do raio passa a apontar para o alvo
--       - Mouse.Hit / Mouse.Target            -> retornam a posição / parte do alvo
--   * só mexe em chamadas do próprio jogo (checkcaller() == false), de raios longos que saem
--     perto da câmera ou do personagem; raios curtos (chão, etc.) passam intactos.
--
-- Requer executor com hookmetamethod, getnamecallmethod, checkcaller e newcclosure.
-- Se o jogo usar outro método para atirar (RemoteEvent com a posição calculada no cliente, por
-- exemplo), me mande o trecho do LocalScript da arma que eu adapto.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local State = Valdya.State
local Adapter = F.Adapter
local Targeting = F.Targeting

local LocalPlayer = Players.LocalPlayer
local env = getgenv()

local Silent = {}

local MIN_RAY = 80 -- raios menores que isso (chão, etc.) não são tocados

function Silent.Supported()
	return hookmetamethod ~= nil and getnamecallmethod ~= nil and checkcaller ~= nil and newcclosure ~= nil
end

-- ===== hooks (uma vez por sessão; sempre leem o getgenv().Valdya atual) =====

local function getTarget()
	local V = getgenv().Valdya
	if not V or not V.Config or not V.Config.SilentAim then return nil end
	local st = V.State
	if not st or not st.SilentPos then return nil end
	return st.SilentPos, st.SilentPart
end

local function nearShooter(origin)
	local cam = workspace.CurrentCamera
	if cam and (origin - cam.CFrame.Position).Magnitude < 20 then
		return true
	end
	local char = workspace:FindFirstChild(LocalPlayer.Name)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (origin - root.Position).Magnitude < 20
end

local function redirect(origin, direction, pos)
	local toTarget = pos - origin
	if toTarget.Magnitude < 0.001 then
		return direction
	end
	return toTarget.Unit * direction.Magnitude
end

local RAY_METHODS = {
	FindPartOnRay = true,
	FindPartOnRayWithIgnoreList = true,
	FindPartOnRayWithWhitelist = true,
}

local function install()
	if env.ValdyaSilentHooked then
		return true
	end
	if not Silent.Supported() then
		return false
	end

	local Mouse = LocalPlayer:GetMouse()

	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
		local method = getnamecallmethod()

		if self == workspace and (method == "Raycast" or RAY_METHODS[method]) and not checkcaller() then
			local pos = getTarget()
			if pos then
				local args = table.pack(...)
				if method == "Raycast" then
					local origin, direction = args[1], args[2]
					if typeof(origin) == "Vector3" and typeof(direction) == "Vector3"
						and direction.Magnitude >= MIN_RAY and nearShooter(origin) then
						args[2] = redirect(origin, direction, pos)
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end
				else
					local ray = args[1]
					if typeof(ray) == "Ray" and ray.Direction.Magnitude >= MIN_RAY and nearShooter(ray.Origin) then
						args[1] = Ray.new(ray.Origin, redirect(ray.Origin, ray.Direction, pos))
						return oldNamecall(self, table.unpack(args, 1, args.n))
					end
				end
			end
		end

		return oldNamecall(self, ...)
	end))

	local oldIndex
	oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
		if (key == "Hit" or key == "Target") and self == Mouse and not checkcaller() then
			local pos, part = getTarget()
			if pos then
				if key == "Hit" then
					return CFrame.new(pos)
				elseif part then
					return part
				end
			end
		end
		return oldIndex(self, key)
	end))

	env.ValdyaSilentHooked = true
	return true
end

local warned = false

-- chamado todo frame pelo Loop
function Silent.Update()
	State.SilentModel, State.SilentPos, State.SilentPart = nil, nil, nil

	if not S.SilentAim then return end

	if not install() then
		if not warned then
			warned = true
			F.Utils.notify("Silent Aim", "Seu executor nao suporta hookmetamethod.", 4)
		end
		return
	end

	if not Adapter.IsLocalAlive() or UserInputService:GetFocusedTextBox() then return end

	local model, pos
	if F.Aim.GetPreset().IgnoreFOV then
		model, pos = Targeting.GetNearest()
	else
		model, pos = Targeting.GetBest(true) -- sem sticky: troca de alvo livremente
	end

	if model and pos then
		State.SilentModel = model
		State.SilentPos = pos
		State.SilentPart = Adapter.GetAimPart(model)
	end
end

F.Utils.cleanup(function()
	S.SilentAim = false
	State.SilentPos = nil
	State.SilentPart = nil
	State.SilentModel = nil
end)

return Silent
