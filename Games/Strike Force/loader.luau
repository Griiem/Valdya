-- Games/MeuJogo/loader.luau
-- Chamado pelo loader principal do Valdya (env.Valdya já existe, com Window, Tabs, Config e Connections).
-- Carrega cada módulo por HTTP, na ordem das dependências, e inicia os recursos.
--
-- Estrutura:
--   Core/      Utils, Config, Adapter (único que conhece o jogo), Loop
--   Features/  Targeting, Recoil, Aim, Visuals, Movement, Rage, Player
--   UI/        Combat (Aimbot/Ping/Flick/Recoil), Movement (Movement/Visuals), Rage, Config

local Valdya = getgenv().Valdya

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

local Game = {}
Valdya.Game = Game

-- estado compartilhado entre os módulos
Game.State = {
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
}

-- ordem importa: cada módulo só usa o que foi carregado antes dele
local Modules = {
	{ "Utils", "Core/Utils.luau" },
	{ "Config", "Core/Config.luau" },
	{ "Adapter", "Core/Adapter.luau" },
	{ "Targeting", "Features/Targeting.luau" },
	{ "Recoil", "Features/Recoil.luau" },
	{ "Aim", "Features/Aim.luau" },
	{ "Visuals", "Features/Visuals.luau" },
	{ "Movement", "Features/Movement.luau" },
	{ "Rage", "Features/Rage.luau" },
	{ "Player", "Features/Player.luau" },
	{ "Loop", "Core/Loop.luau" },
}

for _, entry in Modules do
	Game[entry[1]] = load(entry[2])
end

-- interface (cria as abas)
for _, path in { "UI/Combat.luau", "UI/Movement.luau", "UI/Rage.luau", "UI/Config.luau" } do
	load(path)
end

-- inicia os recursos
Game.Movement.Start()
Game.Rage.Start()
Game.Player.Start()
Game.Loop.Start()

Valdya.windUI:Notify({
	Title = Valdya.currentGame.name,
	Content = "Modulos carregados.",
	Duration = 3,
})
