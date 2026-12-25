-- Features/Rage.luau
-- Rage Mode (liga tudo de uma vez e restaura depois), Spinbot e Triggerbot.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local S = Valdya.Config
local State = Game.State
local Utils = Game.Utils
local Adapter = Game.Adapter

local Rage = {}

-- ===== Rage Mode =====

-- tudo que o Rage força enquanto está ligado; os valores antigos voltam ao desligar
local Overrides = {
	AimbotEnabled = true,
	SnapOnReveal = true,
	StickyLock = true,
	InstaFlick = true,
	AntiRecoil = true,
	RecoilHorizontal = true,
	SprayControl = true,
	BhopEnabled = true,
	SnapTap = true,
	CounterStrafe = true,
	PingComp = true,
	ESPEnabled = true,
	FOVEnabled = true,
	TriggerBot = true,
	InfJump = true,
	SmoothX = 1,
	SmoothY = 1,
	AimStrength = 100,
	MaxTurnSpeed = 0,
	AimDeadzone = 0,
	MouseResist = 0,
	TrackFeedforward = 100,
	MaxDistance = 5000,
}

local Saved = nil

function Rage.Set(state)
	if state and not Saved then
		Saved = {}
		for key, value in Overrides do
			Saved[key] = S[key]
			S[key] = value
		end
	elseif not state and Saved then
		for key, value in Saved do
			S[key] = value
		end
		Saved = nil
	end
	Game.RageSaved = Saved
	S.RageEnabled = state
	State.LastScan = 0
	Game.Recoil.Reset()
end

-- ===== Spinbot =====

local SpinHadControl = false

local function updateSpin(dt)
	local hum = Adapter.GetLocalHumanoid()
	local root = Adapter.GetLocalRoot()
	if not hum or not root or hum.Health <= 0 then return end

	if not (S.RageEnabled and S.RageSpin) then
		if SpinHadControl then
			hum.AutoRotate = true
			SpinHadControl = false
		end
		return
	end

	SpinHadControl = true
	hum.AutoRotate = false

	local now = os.clock()
	if S.SpinMode == "Jitter" then
		if now >= State.JitterNext then
			State.JitterFlip = not State.JitterFlip
			State.JitterNext = now + 0.03
		end
		local camYaw = select(2, Utils.getAngles(workspace.CurrentCamera.CFrame.LookVector))
		local offset = math.rad(S.JitterAngle) * (State.JitterFlip and 1 or -1)
		State.SpinAngle = camYaw + offset
	else
		local dir = S.SpinReverse and -1 or 1
		State.SpinAngle = (State.SpinAngle + math.rad(S.SpinSpeed) * dt * dir) % (2 * math.pi)
	end

	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, State.SpinAngle, 0)
	root.AssemblyAngularVelocity = Vector3.zero
end

-- ===== Triggerbot =====

local TriggerParams = RaycastParams.new()
TriggerParams.FilterType = Enum.RaycastFilterType.Exclude
TriggerParams.IgnoreWater = true

local TriggerHeld = false
local TriggerSince = 0
local LastClick = 0

local function triggerRelease()
	if TriggerHeld then
		TriggerHeld = false
		pcall(function()
			if mouse1release then
				mouse1release()
			end
		end)
	end
end

local function updateTrigger()
	if not S.TriggerBot or UserInputService:GetFocusedTextBox() then
		triggerRelease()
		TriggerSince = 0
		return
	end

	local cam = workspace.CurrentCamera
	if not cam then return end

	local ignore = { cam }
	local me = Adapter.GetLocalCharacter()
	if me then
		table.insert(ignore, me)
	end
	TriggerParams.FilterDescendantsInstances = ignore

	local result = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * S.MaxDistance, TriggerParams)
	local onEnemy = false
	if result then
		local model = Adapter.GetModelFromPart(result.Instance)
		onEnemy = model ~= nil and Adapter.IsEnemy(model) and Adapter.IsAlive(model)
	end

	local now = os.clock()
	if onEnemy then
		if TriggerSince == 0 then
			TriggerSince = now
		end
		if now - TriggerSince >= S.TriggerDelay then
			pcall(function()
				if mouse1press then
					if not TriggerHeld then
						TriggerHeld = true
						mouse1press()
					end
				elseif mouse1click and now - LastClick >= 0.08 then
					LastClick = now
					mouse1click()
				end
			end)
		end
	else
		TriggerSince = 0
		triggerRelease()
	end
end

function Rage.Start()
	Utils.connect(RunService.Heartbeat, updateSpin)
	Utils.connect(RunService.Heartbeat, updateTrigger)

	Utils.cleanup(function()
		Rage.Set(false)
		triggerRelease()
		local hum = Adapter.GetLocalHumanoid()
		if hum then
			hum.AutoRotate = true
		end
	end)
end

return Rage
