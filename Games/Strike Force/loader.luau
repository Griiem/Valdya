-- Games/MeuJogo/loader.luau
-- Called by the main Valdya loader. Everything lives in getgenv().Valdya:
--   Valdya.Config       settings
--   Valdya.Functions    modules (Utils, Config, Adapter, Targeting, Recoil, Aim, Visuals, Movement, Rage, Trigger, Camera, Skins, Loop)
--   Valdya.State        runtime state
--   Valdya.Tabs         tabs
--   Valdya.Connections  everything disconnected on re-execute / unload
--
-- Folders:
--   Functions/  the logic (no UI)
--   Tabs/       one tab per file; this loader activates every name in TABS

local Valdya = getgenv().Valdya

-- to add a tab: create <TABS_FOLDER>/<Name>.luau and add the name here
local TABS_FOLDER = "Tabs"
local TABS = { "Aimbot", "Recoil", "Movement", "Visuals", "Skins", "Settings" }

-- order matters: each module only uses what was loaded before it
local FUNCTIONS = {
	"Utils", "Config", "Adapter", "Targeting", "Recoil", "Aim",
	"Visuals", "Movement", "Rage", "Trigger", "Camera", "Skins", "Loop",
}

local BASE = (Valdya.currentGame.url:gsub("loader%.luau$", ""))

local function load(path)
	local ok, source = pcall(function()
		return game:HttpGet(BASE .. path)
	end)
	if not ok then
		error(`[MeuJogo] could not download {path}: {source}`)
	end
	local chunk, err = loadstring(source, path)
	if not chunk then
		error(`[MeuJogo] syntax error in {path}: {err}`)
	end
	return chunk()
end

-- shared state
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
	RageSaved = nil,
}

for _, name in FUNCTIONS do
	Valdya.Functions[name] = load(`Functions/{name}.luau`)
end

local F = Valdya.Functions

-- auto-save (leaving the game, closing the game, teleport, closing the window, unloading)
F.Config.StartAutosave()

-- activate every tab
for _, name in TABS do
	local ok, err = pcall(load, `{TABS_FOLDER}/{name}.luau`)
	if not ok then
		warn(`[MeuJogo] tab {name} failed: {err}`)
	end
end

-- start features
F.Movement.Start()
F.Rage.Start()
F.Trigger.Start()
F.Camera.Start()
F.Loop.Start()

-- restore the skin unlocker if it was on when the config was saved
if Valdya.Config.SkinUnlock then
	task.spawn(F.Skins.SetEnabled, true)
end

Valdya.windUI:Notify({
	Title = Valdya.currentGame.name,
	Content = "Modules loaded.",
	Duration = 3,
})
