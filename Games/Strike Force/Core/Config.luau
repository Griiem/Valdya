-- Core/Config.luau
-- Valores padrão das settings (guardadas em Valdya.Config) + salvar/carregar/apagar.

local HttpService = game:GetService("HttpService")

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local Utils = Game.Utils
local Settings = Valdya.Config

local FILE_NAME = "Valdya_Rage_Config.json"

local Defaults = {
	-- Aimbot
	AimbotEnabled = false,
	AimKey = "LeftShift",
	AimPart = "Head",
	SnapOnReveal = true,
	StickyLock = true,
	TeamCheck = true,
	MaxDistance = 1500,

	SmoothX = 8,
	SmoothY = 10,
	AimStrength = 70,
	MaxTurnSpeed = 720,
	AimDeadzone = 0.3,
	MouseResist = 40,
	TrackFeedforward = 100,

	WallCheck = true,
	WallIgnoreNonCollide = true,
	WallIgnoreTransparent = false,
	WallTransparency = 0.9,
	WallPoints = 3,
	WallSpread = 0.5,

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

	-- Insta Flick
	InstaFlick = false,
	FlickKey = "H",
	FlickThreshold = 700,
	FlickHold = 0.12,

	-- Recoil
	AntiRecoil = false,
	FireKey = "MouseButton1",
	RecoilStrength = 100,
	RecoilHorizontal = false,
	RecoilGiveBack = true,

	SprayControl = true,
	SprayBoost = 2.5,
	SprayPull = 50,
	SprayDescent = 0,
	SprayMaxOffset = 6,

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

	-- FOV circle
	FOVEnabled = true,
	FOV = 180,
	FOVColor = Color3.fromRGB(220, 195, 35),
	FOVThickness = 2,

	-- ESP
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

	-- Rage
	RageEnabled = false,
	RageAutoAim = true,
	RageIgnoreFOV = true,
	RageSpin = true,
	SpinMode = "Spin",
	SpinSpeed = 1080,
	SpinReverse = false,
	JitterAngle = 120,

	TriggerBot = false,
	TriggerDelay = 0.05,

	-- Câmera / personagem
	ThirdPerson = false,
	ThirdPersonMode = "Roblox",
	ThirdPersonDistance = 12,
	ThirdPersonKey = "V",
	CamFOVEnabled = false,
	CamFOV = 90,

	SpeedEnabled = false,
	SpeedValue = 40,
	JumpEnabled = false,
	JumpPower = 100,
	InfJump = false,
	Noclip = false,
	Fly = false,
	FlySpeed = 70,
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

	for _, key in KeySettings do
		if not Utils.isValidKey(Settings[key]) then
			Settings[key] = Defaults[key]
		end
	end
end

function Config.Save()
	Utils.syncKeybinds()

	-- se o Rage está ligado, salva os valores de antes dele
	local base = Game.RageSaved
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
