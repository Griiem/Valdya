-- Functions/Rage.luau
-- Rage Mode (liga tudo de uma vez e restaura depois) e Spinbot.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local State = Valdya.State
local Utils = F.Utils
local Adapter = F.Adapter

local Rage = {}

-- ===== Rage Mode =====

-- tudo que o Rage força enquanto está ligado; os valores antigos voltam ao desligar
local Overrides = {
	AimbotEnabled = true,
	AimLevel = 3,
	AimSmooth = 1,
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
	Valdya.State.RageSaved = Saved
	S.RageEnabled = state
	State.LastScan = 0
	F.Recoil.Reset()
end

-- ===== Spinbot =====

local SpinHadControl = false

local function updateSpin(dt)
	local hum = Adapter.GetLocalHumanoid()
	local root = Adapter.GetLocalRoot()
	if not hum or not root or hum.Health <= 0 then return end

	if not (S.RageEnabled and S.RageSpin) or not Adapter.IsLocalAlive() then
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

function Rage.Start()
	Utils.connect(RunService.Heartbeat, updateSpin)

	Utils.cleanup(function()
		Rage.Set(false)
		local hum = Adapter.GetLocalHumanoid()
		if hum then
			hum.AutoRotate = true
		end
	end)
end

return Rage
