-- Games/MeuJogo/loader.luau
-- Chamado pelo loader principal do Valdya. Tudo vive em getgenv().Valdya:
--   Valdya.Config     settings
--   Valdya.Functions  modulos (Utils, Config, Adapter, Targeting, Recoil, Aim, Silent, Visuals, Movement, Rage, Player, Loop)
--   Valdya.State      estado em tempo de execucao
--   Valdya.Tabs       abas (Aimbot, Recoil, Movement, Visuals, Settings)
--   Valdya.Connections tudo que precisa ser desconectado ao reexecutar / descarregar
--
-- Pastas:
--   Functions/  a logica (sem interface)
--   Tabs/       uma aba por arquivo; este loader ativa todas as que estao na lista TABS

local Valdya = getgenv().Valdya

-- para adicionar uma aba nova: crie Tabs/<Nome>.luau e coloque o nome aqui
local TABS = { "Aimbot", "Recoil", "Movement", "Visuals", "Settings" }

-- ordem importa: cada modulo so usa o que foi carregado antes dele
local FUNCTIONS = {
	"Utils", "Config", "Adapter", "Targeting", "Recoil", "Aim",
	"Silent", "Visuals", "Movement", "Rage", "Player", "Loop",
}

local BASE = (Valdya.currentGame.url:gsub("loader%.luau$", ""))

local function load(path)
	local ok, source = pcall(function()
		return game:HttpGet(BASE .. path)
	end)
	if not ok then
		error(`[MeuJogo] nao foi possivel baixar {path}: {source}`)
	end
	local chunk, err = loadstring(source, path)
	if not chunk then
		error(`[MeuJogo] erro de sintaxe em {path}: {err}`)
	end
	return chunk()
end

-- estado compartilhado
Valdya.State = {
	Tracks = {},
	LockedModel = nil,
	LastScan = 0,
	HadTarget = false,
	LastLook = nil,
	LastPitch = nil,
	LastYaw = nil,
	FlickModel = nil,
	FlickUntil = 0,
	FlickCooldownUntil = 0,
	MouseDX = 0,
	MouseDY = 0,
	LastFireTime = 0,
	WasFiring = false,
	SprayStart = 0,
	ShotKick = 0,
	Ping = 0,
	FFModel = nil,
	FFYaw = 0,
	FFPitch = 0,
	FFTime = 0,
	SpinAngle = 0,
	JitterFlip = false,
	JitterNext = 0,
	SilentModel = nil,
	SilentPos = nil,
	SilentPart = nil,
	RageSaved = nil,
}

for _, name in FUNCTIONS do
	Valdya.Functions[name] = load(`Functions/{name}.luau`)
end

-- ativa todas as abas
for _, name in TABS do
	local ok, err = pcall(load, `Tabs/{name}.luau`)
	if not ok then
		warn(`[MeuJogo] aba {name} falhou: {err}`)
	end
end

-- inicia os recursos
Valdya.Functions.Movement.Start()
Valdya.Functions.Rage.Start()
Valdya.Functions.Player.Start()
Valdya.Functions.Loop.Start()

Valdya.windUI:Notify({
	Title = Valdya.currentGame.name,
	Content = "Modulos carregados.",
	Duration = 3,
})
