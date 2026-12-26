-- Functions/Targeting.luau
-- Escolha de alvo: validade, wall check, rastreio de velocidade e previsão (ping compensation).

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local State = Valdya.State
local Adapter = F.Adapter

local Targeting = {}

local WallParams = RaycastParams.new()
WallParams.FilterType = Enum.RaycastFilterType.Exclude
WallParams.IgnoreWater = true

-- ===== lead (ping) =====

function Targeting.GetLeadTime()
	if not S.PingComp then
		return 0
	end
	local rtt = S.AutoPing and State.Ping or S.ManualPing
	local lead = (rtt / 2000) * (S.PredictionStrength / 100) + S.ExtraLead / 1000
	return math.clamp(lead, 0, S.MaxLead / 1000)
end

-- ===== wall check =====

local function castRay(model, origin, targetPos, ignore)
	for _ = 1, 10 do
		WallParams.FilterDescendantsInstances = ignore
		local result = workspace:Raycast(origin, targetPos - origin, WallParams)
		if not result then
			return true
		end
		local hit = result.Instance
		if hit:IsDescendantOf(model) then
			return true
		end
		local skip = false
		if S.WallIgnoreNonCollide and not hit.CanCollide then
			skip = true
		elseif S.WallIgnoreTransparent and hit.Transparency >= S.WallTransparency then
			skip = true
		end
		if skip then
			table.insert(ignore, hit)
		else
			return false
		end
	end
	return false
end

function Targeting.IsVisible(model, targetPos, single)
	local cam = workspace.CurrentCamera
	local origin = cam.CFrame.Position
	local ignore = { cam }
	local me = Adapter.GetLocalCharacter()
	if me then
		table.insert(ignore, me)
	end

	if not castRay(model, origin, targetPos, ignore) then
		return false
	end

	local needed = single and 1 or math.clamp(math.floor(S.WallPoints), 1, 5)
	if needed <= 1 then
		return true
	end

	local look = targetPos - origin
	if look.Magnitude < 0.01 then
		return true
	end
	local lookUnit = look.Unit
	local right = lookUnit:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.01 then
		return true
	end
	right = right.Unit
	local up = right:Cross(lookUnit)
	local spread = S.WallSpread

	local offsets = { right * spread, -right * spread, up * spread, -up * spread }
	local visibleCount = 1

	for i = 1, #offsets do
		if visibleCount >= needed then
			break
		end
		if visibleCount + (#offsets - i + 1) < needed then
			break
		end
		if castRay(model, origin, targetPos + offsets[i], ignore) then
			visibleCount += 1
		end
	end

	return visibleCount >= needed
end

-- ===== rastreio de velocidade =====
-- Vel = janela inteira (estável); VelShort = parte recente (detecta frenagem e troca de direção)

local function updateTrack(model, pos, now)
	local t = State.Tracks[model]
	if not t then
		State.Tracks[model] = {
			Samples = { { P = pos, T = now } },
			Vel = Vector3.zero,
			VelShort = Vector3.zero,
		}
		return
	end

	local samples = t.Samples
	local last = samples[#samples]
	if (pos - last.P).Magnitude > 20 then
		t.Samples = { { P = pos, T = now } }
		t.Vel = Vector3.zero
		t.VelShort = Vector3.zero
		return
	end
	if now - last.T < 1 / 120 then
		return
	end

	table.insert(samples, { P = pos, T = now })

	local window = S.PredWindow
	while #samples > 2 and now - samples[1].T > window do
		table.remove(samples, 1)
	end

	local first = samples[1]
	local span = now - first.T
	if span > 0.02 then
		t.Vel = (pos - first.P) / span
	end

	for i = #samples, 1, -1 do
		local sample = samples[i]
		if now - sample.T >= window * 0.4 then
			t.VelShort = (pos - sample.P) / (now - sample.T)
			break
		end
	end
end

function Targeting.UpdateTracks(now)
	for _, model in Adapter.GetCharacters() do
		local pos = Adapter.GetTrackPosition(model)
		if pos then
			updateTrack(model, pos, now)
		end
	end
end

function Targeting.Prune()
	for model in State.Tracks do
		if not model.Parent then
			State.Tracks[model] = nil
		end
	end
end

-- ===== previsão =====

local function predictPosition(model, aimPos)
	local lead = Targeting.GetLeadTime()
	if lead <= 0 then
		return aimPos
	end

	local track = State.Tracks[model]
	local vel = Vector3.zero

	if track then
		local long, short = track.Vel, track.VelShort
		local lm, sm = long.Magnitude, short.Magnitude
		if lm > 0.01 then
			local speed = math.min(lm, sm * 1.25)
			local conf = 1
			if S.PredTurnDamping and sm > 0.01 then
				local cosA = long:Dot(short) / (lm * sm)
				conf = math.clamp((cosA + 0.25) / 1.25, 0, 1)
			end
			vel = long.Unit * speed * conf
		end
	end

	local root = Adapter.GetRoot(model)
	if root then
		local rv = root.AssemblyLinearVelocity
		if not track or #track.Samples < 3 then
			vel = rv
		elseif rv.Magnitude > 0.1 and vel.Magnitude > 0.1 and rv:Dot(vel) > 0 then
			vel = (vel + rv) * 0.5
		end
	end

	if not S.VerticalPrediction then
		vel = Vector3.new(vel.X, 0, vel.Z)
	end

	if vel.Magnitude < S.PredMinSpeed then
		return aimPos
	end
	if vel.Magnitude > 60 then
		vel = vel.Unit * 60
	end

	return aimPos + vel * lead
end

function Targeting.ResolveAimPoint(model, actualPos)
	local predicted = predictPosition(model, actualPos)
	if predicted == actualPos then
		return actualPos
	end
	if S.WallCheck and not Targeting.IsVisible(model, predicted, true) then
		return actualPos
	end
	return predicted
end

-- ===== validade e seleção =====

function Targeting.IsValid(model)
	if not model or not model.Parent then return false end
	if not Adapter.IsEnemy(model) then return false end
	if not Adapter.IsAlive(model) then return false end
	local aimPos = Adapter.GetAimPosition(model)
	if not aimPos then return false end
	local cam = workspace.CurrentCamera
	if (aimPos - cam.CFrame.Position).Magnitude > F.Aim.GetPreset().MaxDistance then return false end
	return true, aimPos
end

function Targeting.GetBest(noSticky)
	local cam = workspace.CurrentCamera

	if not noSticky and F.Aim.GetPreset().Sticky and State.LockedModel then
		local ok, lockedPos = Targeting.IsValid(State.LockedModel)
		if ok and lockedPos and (not S.WallCheck or Targeting.IsVisible(State.LockedModel, lockedPos)) then
			return State.LockedModel, Targeting.ResolveAimPoint(State.LockedModel, lockedPos)
		end
		State.LockedModel = nil
	end

	local center = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	local bestModel, bestPos = nil, nil
	local bestDist = math.huge

	for _, model in Adapter.GetCharacters() do
		local ok, aimPos = Targeting.IsValid(model)
		if ok and aimPos then
			local screenPos, onScreen = cam:WorldToScreenPoint(aimPos)
			if onScreen then
				local fovDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
				if fovDist <= S.FOV and fovDist < bestDist then
					if not S.WallCheck or Targeting.IsVisible(model, aimPos) then
						bestDist = fovDist
						bestModel = model
						bestPos = aimPos
					end
				end
			end
		end
	end

	if bestModel and bestPos then
		bestPos = Targeting.ResolveAimPoint(bestModel, bestPos)
	end

	return bestModel, bestPos
end

function Targeting.GetNearest()
	local origin = workspace.CurrentCamera.CFrame.Position
	local bestModel, bestPos = nil, nil
	local bestDist = math.huge

	for _, model in Adapter.GetCharacters() do
		local ok, aimPos = Targeting.IsValid(model)
		if ok and aimPos then
			local dist = (aimPos - origin).Magnitude
			if dist < bestDist and (not S.WallCheck or Targeting.IsVisible(model, aimPos)) then
				bestDist = dist
				bestModel = model
				bestPos = aimPos
			end
		end
	end

	if bestModel and bestPos then
		bestPos = Targeting.ResolveAimPoint(bestModel, bestPos)
	end

	return bestModel, bestPos
end

return Targeting
