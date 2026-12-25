-- Features/Aim.luau
-- Aplicação da mira (suavização, feedforward, snap) + Insta Flick + lógica principal do aimbot.

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local S = Valdya.Config
local State = Game.State
local Utils = Game.Utils
local Targeting = Game.Targeting

local Aim = {}

local function axisAlpha(smooth, dt)
	if smooth <= 1 then
		return 1
	end
	return math.clamp(1 - (1 - 1 / smooth) ^ (dt * 60), 0, 1)
end

-- targetModel (opcional) ativa o feedforward: a câmera acompanha o movimento angular do alvo
function Aim.Apply(aimPos, dt, instant, userSpeed, boost, pitchBias, targetModel)
	boost = math.max(boost or 1, 1)
	pitchBias = pitchBias or 0

	local cam = workspace.CurrentCamera
	local origin = cam.CFrame.Position
	local toTarget = aimPos - origin
	if toTarget.Magnitude < 0.001 then return end

	local curPitch, curYaw = Utils.getAngles(cam.CFrame.LookVector)
	local rawPitch, desYaw = Utils.getAngles(toTarget.Unit)
	local desPitch = math.clamp(rawPitch - pitchBias, -1.5, 1.5)

	local ffYaw, ffPitch = 0, 0
	if targetModel then
		local now = os.clock()
		if State.FFModel == targetModel and now - State.FFTime < 0.1 then
			ffYaw = Utils.wrapAngle(desYaw - State.FFYaw)
			ffPitch = rawPitch - State.FFPitch
			local lim = math.rad(6)
			if math.abs(ffYaw) > lim or math.abs(ffPitch) > lim then
				ffYaw, ffPitch = 0, 0
			end
		end
		State.FFModel = targetModel
		State.FFYaw = desYaw
		State.FFPitch = rawPitch
		State.FFTime = now
	end

	if instant then
		cam.CFrame = CFrame.new(origin) * CFrame.fromOrientation(desPitch, desYaw, 0)
		return
	end

	local resist = 1 - (S.MouseResist / 100) * math.clamp(userSpeed / 400, 0, 1)
	local ffScale = (S.TrackFeedforward / 100) * resist
	ffYaw *= ffScale
	ffPitch *= ffScale

	local dYaw = Utils.wrapAngle(desYaw - curYaw)
	local dPitch = desPitch - curPitch

	local totalDeg = math.deg(math.sqrt(dYaw * dYaw + dPitch * dPitch))
	if totalDeg <= S.AimDeadzone then
		if ffYaw ~= 0 or ffPitch ~= 0 then
			cam.CFrame = CFrame.new(origin) * CFrame.fromOrientation(
				math.clamp(curPitch + ffPitch, -1.5, 1.5), curYaw + ffYaw, 0)
		end
		return
	end

	local strength = (S.AimStrength / 100) * resist
	local smoothX = math.max(1, S.SmoothX / boost)
	local smoothY = math.max(1, S.SmoothY / boost)

	local stepYaw = dYaw * axisAlpha(smoothX, dt) * strength + ffYaw
	local stepPitch = dPitch * axisAlpha(smoothY, dt) * strength + ffPitch

	if S.MaxTurnSpeed > 0 then
		local stepDeg = math.deg(math.sqrt(stepYaw * stepYaw + stepPitch * stepPitch))
		local maxDeg = S.MaxTurnSpeed * boost * dt
		if stepDeg > maxDeg and stepDeg > 0 then
			local factor = maxDeg / stepDeg
			stepYaw *= factor
			stepPitch *= factor
		end
	end

	local newPitch = math.clamp(curPitch + stepPitch, -1.5, 1.5)
	cam.CFrame = CFrame.new(origin) * CFrame.fromOrientation(newPitch, curYaw + stepYaw, 0)
end

-- retorna o alvo atual (para o ESP) e a posição para o marcador de previsão
function Aim.Step(cam, dt, now, userSpeed, firing, typing)
	local targetModel, markerPos = nil, nil
	local flickActive = false

	-- Insta Flick: movimento rápido do mouse = snap no inimigo mais próximo
	if S.InstaFlick and State.LastLook and now >= State.FlickCooldownUntil and now >= State.FlickUntil then
		if userSpeed >= S.FlickThreshold then
			local model, pos = Targeting.GetNearest()
			if model and pos then
				State.FlickModel = model
				State.FlickUntil = now + S.FlickHold
				State.FlickCooldownUntil = now + S.FlickHold + 0.2
				Aim.Apply(pos, dt, true, userSpeed, 1, 0)
				targetModel = model
				markerPos = pos
				flickActive = true
			end
		end
	end

	if not flickActive and S.InstaFlick and now < State.FlickUntil and State.FlickModel then
		local ok, pos = Targeting.IsValid(State.FlickModel)
		if ok and pos then
			local predicted = Targeting.ResolveAimPoint(State.FlickModel, pos)
			Aim.Apply(predicted, dt, true, userSpeed, 1, 0)
			targetModel = State.FlickModel
			markerPos = predicted
			flickActive = true
		else
			State.FlickUntil = 0
		end
	end

	local holding = (Utils.isKeyDown(S.AimKey) or (S.RageEnabled and S.RageAutoAim)) and not typing

	if flickActive then
		State.HadTarget = true
	elseif holding then
		local model, aimPos
		if S.RageEnabled and S.RageIgnoreFOV then
			model, aimPos = Targeting.GetNearest()
		else
			model, aimPos = Targeting.GetBest()
		end
		State.LockedModel = model

		if model and aimPos then
			markerPos = aimPos
			if S.AimbotEnabled then
				local boost = 1
				local bias = 0
				if S.SprayControl and firing then
					boost = S.SprayBoost
					local descent = math.rad(S.SprayDescent) * (now - State.SprayStart)
					local pull = State.ShotKick * (S.SprayPull / 100)
					bias = math.clamp(pull + descent, 0, math.rad(S.SprayMaxOffset))
				end
				Aim.Apply(aimPos, dt, S.SnapOnReveal and not State.HadTarget, userSpeed, boost, bias, model)
			end
		end
		State.HadTarget = model ~= nil
		targetModel = model
	else
		State.LockedModel = nil
		State.HadTarget = false
	end

	return targetModel, markerPos
end

return Aim
