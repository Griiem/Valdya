-- Functions/Recoil.luau
-- Anti-recoil (cancela o movimento de câmera que não veio do mouse) e medição do kick para o spray control.

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local State = Valdya.State
local Utils = F.Utils

local Recoil = {}

local KPitch = 0.003
local KYaw = 0.003
local PitchOffset = 0
local YawOffset = 0
local KickAccum = 0
local KickActive = false

local function compensate(u, offset, strength, giveBack, deadband, positiveOnly, allowCounter)
	if offset ~= 0 and giveBack and u * offset < 0 then
		local give = math.min(math.abs(offset), math.abs(u))
		local signed = offset > 0 and give or -give
		return signed, offset - signed
	end
	if allowCounter and math.abs(u) > deadband and (not positiveOnly or u > 0) then
		local counter = u * strength
		return -counter, offset + counter
	end
	return 0, offset
end

function Recoil.ResetOffsets()
	PitchOffset = 0
	YawOffset = 0
end

function Recoil.ResetSpray()
	KickAccum = 0
	KickActive = false
end

function Recoil.ResetCalibration()
	KPitch = 0.003
	KYaw = 0.003
end

function Recoil.Reset()
	Recoil.ResetOffsets()
	Recoil.ResetSpray()
end

function Recoil.Step(cam, now, dt, firing)
	local pitch, yaw = Utils.getAngles(cam.CFrame.LookVector)
	local trackRecoil = S.AntiRecoil or S.SprayControl

	if State.LastPitch and State.LastYaw and trackRecoil then
		local dPitch = pitch - State.LastPitch
		local dYaw = Utils.wrapAngle(yaw - State.LastYaw)
		local mdx = State.MouseDX
		local mdy = State.MouseDY
		local uPitch = dPitch + mdy * KPitch
		local uYaw = dYaw + mdx * KYaw
		local inWindow = now - State.LastFireTime < 0.6

		if firing or inWindow then
			if S.SprayControl and firing then
				local remaining = S.AntiRecoil and (1 - S.RecoilStrength / 100) or 1
				if uPitch > 0.0009 then
					KickAccum += uPitch * remaining
					KickActive = true
				elseif KickActive then
					local kick = math.min(KickAccum, math.rad(5))
					State.ShotKick += (kick - State.ShotKick) * 0.4
					KickAccum = 0
					KickActive = false
				end
			end

			if S.AntiRecoil then
				local strength = S.RecoilStrength / 100
				local adjPitch, newPitchOffset = compensate(
					uPitch, PitchOffset, strength, S.RecoilGiveBack, 0.0009, true, firing
				)
				PitchOffset = newPitchOffset

				local adjYaw = 0
				if S.RecoilHorizontal then
					local a, newYawOffset = compensate(
						uYaw, YawOffset, strength, S.RecoilGiveBack, 0.0009, false, firing
					)
					adjYaw = a
					YawOffset = newYawOffset
				end

				if adjPitch ~= 0 or adjYaw ~= 0 then
					pitch = math.clamp(pitch + adjPitch, -1.5, 1.5)
					yaw += adjYaw
					cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromOrientation(pitch, yaw, 0)
				end
			end
		else
			Recoil.Reset()

			-- aprende a sensibilidade do mouse enquanto você mexe sem atirar
			if math.abs(mdy) >= 3 then
				local sample = dPitch / (-mdy)
				if sample > 0.0003 and sample < 0.02 then
					KPitch += (sample - KPitch) * 0.1
				end
			end
			if math.abs(mdx) >= 3 then
				local sample = (-dYaw) / mdx
				if sample > 0.0003 and sample < 0.02 then
					KYaw += (sample - KYaw) * 0.1
				end
			end
		end
	end

	if not firing then
		State.ShotKick *= 0.5 ^ (dt / 4)
	end
end

return Recoil
