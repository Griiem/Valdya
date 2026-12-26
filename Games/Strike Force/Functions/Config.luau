-- Functions/Config.luau
-- Valores padrão (guardados em Valdya.Config) + salvar/carregar/apagar.
-- O aimbot usa níveis (Legit/Normal/Rage), então quase não há ajuste fino aqui.

local HttpService = game:GetService("HttpService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils
local Settings = Valdya.Config

local FILE_NAME = "Valdya_MeuJogo_Config.json"

local Defaults = {
	-- Aimbot
	AimbotEnabled = false,
	AimKey = "LeftShift",
	AimPart = "Head",
	AimLevel = 2, -- 1 = Legit, 2 = Normal, 3 = Rage
	TeamCheck = true,
	WallCheck = true,
	SilentAim = false,
	FOVEnabled = true,
	FOV = 180,
	FOVColor = Color3.fromRGB(220, 195, 35),
	FOVThickness = 2,
	InstaFlick = false,
	FlickKey = "H",

	-- parâmetros do wall check (sem interface)
	WallIgnoreNonCollide = true,
	WallIgnoreTransparent = false,
	WallTransparency = 0.9,
	WallPoints = 3,
	WallSpread = 0.5,

	-- Recoil
	AntiRecoil = false,
	SprayControl = true,
	RecoilStrength = 100,
	FireKey = "MouseButton1",
	RecoilHorizontal = false,
	RecoilGiveBack = true,
	SprayPull = 50,
	SprayDescent = 0,
	SprayMaxOffset = 6,

	-- Ping
	PingComp = true,
	AutoPing = true,
	ManualPing = 80,
	PredictionStrength = 100,
	ExtraLead = 0,
	MaxLead = 300,
	VerticalPrediction = false,
	ShowPrediction = false,
	PredWindow = 0.15,
	PredMinSpeed = 1.5,
	PredTurnDamping = true,

	-- Movimento
	BhopEnabled = false,
	BhopKey = "Space",
	SnapTap = false,
	CounterStrafe = false,
	CounterStrafeTime = 60,
	CounterStrafeStrength = 0.6,
	MoveForwardKey = "W",
	MoveBackKey = "S",
	MoveLeftKey = "A",
	MoveRightKey = "D",

	SpeedEnabled = false,
	SpeedValue = 40,
	JumpEnabled = false,
	JumpPower = 100,
	InfJump = false,
	Noclip = false,
	Fly = false,
	FlySpeed = 70,

	-- Visuals
	ESPEnabled = true,
	ESPShowNames = true,
	ESPShowHealth = true,
	ESPShowDistance = true,
	ESPFillColor = Color3.fromRGB(220, 195, 35),
	ESPOutlineColor = Color3.fromRGB(220, 195, 35),
	ESPTargetColor = Color3.fromRGB(255, 45, 45),
	ESPFillTransparency = 0.55,
	ESPOutlineTransparency = 0,
	HealthColor = Color3.fromRGB(0, 255, 110),

	ThirdPerson = false,
	ThirdPersonMode = "Roblox",
	ThirdPersonDistance = 12,
	ThirdPersonKey = "V",
	CamFOVEnabled = false,
	CamFOV = 90,

	-- Rage
	RageEnabled = false,
	RageSpin = true,
	SpinMode = "Spin",
	SpinSpeed = 1080,
	SpinReverse = false,
	JitterAngle = 120,
	TriggerBot = false,
	TriggerDelay = 0.05,
}

local KeySettings = {
	"AimKey", "FlickKey", "FireKey", "BhopKey",
	"MoveForwardKey", "MoveBackKey", "MoveLeftKey", "MoveRightKey",
	"ThirdPersonKey",
}

local Config = {
	Defaults = Defaults,
	FileName = FILE_NAME,
}

for key, value in Defaults do
	Settings[key] = value
end

function Config.Load()
	pcall(function()
		if readfile and isfile and isfile(FILE_NAME) then
			local decoded = HttpService:JSONDecode(readfile(FILE_NAME))
			if typeof(decoded) == "table" then
				for key, value in decoded do
					local default = Defaults[key]
					if default ~= nil then
						if typeof(default) == "Color3" and type(value) == "table" and #value >= 3 then
							Settings[key] = Color3.new(value[1], value[2], value[3])
						elseif type(value) == type(default) then
							Settings[key] = value
						end
					end
				end
			end
		end
	end)

	-- o Rage nunca começa ligado vindo do arquivo
	Settings.RageEnabled = false
	Settings.AimLevel = math.clamp(math.floor(Settings.AimLevel), 1, 3)

	for _, key in KeySettings do
		if not Utils.isValidKey(Settings[key]) then
			Settings[key] = Defaults[key]
		end
	end
end

function Config.Save()
	Utils.syncKeybinds()

	-- se o Rage Mode está ligado, salva os valores de antes dele
	local base = Valdya.State.RageSaved
	local data = {}
	for key in Defaults do
		local value = Settings[key]
		if base and base[key] ~= nil then
			value = base[key]
		end
		if typeof(value) == "Color3" then
			data[key] = { value.R, value.G, value.B }
		elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
			data[key] = value
		end
	end
	data.RageEnabled = false

	local ok = pcall(function()
		if not writefile then
			error("no writefile")
		end
		writefile(FILE_NAME, HttpService:JSONEncode(data))
	end)
	return ok
end

function Config.Delete()
	local ok = pcall(function()
		if not (delfile and isfile and isfile(FILE_NAME)) then
			error("nothing to delete")
		end
		delfile(FILE_NAME)
	end)
	return ok
end

Config.Load()

return Config
