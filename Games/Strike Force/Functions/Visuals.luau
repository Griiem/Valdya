-- Functions/Visuals.luau
-- Círculo de FOV, marcador de previsão e ESP com glow:
--   * caixa neon (contorno + brilho em camadas + degradê), barra de vida, nome e distância;
--   * chams (Highlight) opcional.
-- Tudo fica numa ScreenGui própria (gethui/CoreGui), sem mexer nos personagens do jogo.

local CoreGui = game:GetService("CoreGui")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils
local Adapter = F.Adapter

local Visuals = {}

local GuiParent = (typeof(gethui) == "function" and gethui()) or CoreGui

local Gui = Instance.new("ScreenGui")
Gui.Name = "Valdya_Visuals"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.Parent = GuiParent

Utils.cleanup(function()
	Gui:Destroy()
end)

-- ===== FOV circle e marcador de previsão =====

local FOVRing = Instance.new("Frame")
FOVRing.AnchorPoint = Vector2.new(0.5, 0.5)
FOVRing.BackgroundTransparency = 1
FOVRing.Visible = S.FOVEnabled
FOVRing.Parent = Gui

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Color = S.FOVColor
FOVStroke.Thickness = S.FOVThickness
FOVStroke.Transparency = 0.15
FOVStroke.Parent = FOVRing

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVRing

local PredMarker = Instance.new("Frame")
PredMarker.AnchorPoint = Vector2.new(0.5, 0.5)
PredMarker.Size = UDim2.fromOffset(8, 8)
PredMarker.BackgroundColor3 = Color3.fromRGB(80, 220, 255)
PredMarker.BorderSizePixel = 0
PredMarker.Visible = false
PredMarker.Parent = Gui

local PredCorner = Instance.new("UICorner")
PredCorner.CornerRadius = UDim.new(1, 0)
PredCorner.Parent = PredMarker

function Visuals.UpdateFOV(cam)
	FOVRing.Position = UDim2.fromOffset(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	FOVRing.Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2)
	FOVRing.Visible = S.FOVEnabled
end

-- ===== ESP =====

local entries = {}

local function stroke(parent, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = thickness
	s.Transparency = transparency
	s.Color = S.ESPColor
	s.Parent = parent
	return s
end

local function round(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function layer(parent, padding, thickness, transparency, radius)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.new(1, padding, 1, padding)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	round(f, radius)
	return f, stroke(f, thickness, transparency)
end

local function label(parent, size, font, anchor, position)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = anchor
	l.Position = position
	l.Size = UDim2.fromOffset(180, size + 2)
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.6
	l.Parent = parent
	return l
end

local function removeESP(model)
	local e = entries[model]
	if e then
		e.Highlight:Destroy()
		e.Billboard:Destroy()
		entries[model] = nil
	end
end

local function makeESP(model)
	local anchor = Adapter.GetRoot(model)
	if not anchor then return end

	-- chams (opcional)
	local highlight = Instance.new("Highlight")
	highlight.Adornee = model
	highlight.FillColor = S.ESPColor
	highlight.OutlineColor = S.ESPColor
	highlight.FillTransparency = S.ESPFillTransparency
	highlight.OutlineTransparency = 0.2
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Enabled = S.ESPChams
	highlight.Parent = Gui

	-- caixa em estúdios (escala com a distância); textos têm tamanho fixo em pixels
	local billboard = Instance.new("BillboardGui")
	billboard.Adornee = anchor
	billboard.Size = UDim2.fromScale(4.4, 6.4)
	billboard.StudsOffset = Vector3.new(0, 0.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = Gui

	local container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = billboard

	-- brilho: camadas de contorno cada vez maiores e mais transparentes
	local glowOuter, glowOuterStroke = layer(container, 16, 6, 0.9, 8)
	local glowMid, glowMidStroke = layer(container, 9, 4, 0.75, 6)

	-- caixa principal com degradê
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = S.ESPColor
	box.BackgroundTransparency = 0
	box.BorderSizePixel = 0
	box.Parent = container
	round(box, 4)
	local boxStroke = stroke(box, 1.5, 0)

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.95),
		NumberSequenceKeypoint.new(1, 0.7),
	})
	gradient.Parent = box

	-- barra de vida (esquerda)
	local hpBack = Instance.new("Frame")
	hpBack.AnchorPoint = Vector2.new(1, 0.5)
	hpBack.Position = UDim2.new(0, -9, 0.5, 0)
	hpBack.Size = UDim2.new(0, 3, 1, 0)
	hpBack.BackgroundColor3 = Color3.new(0, 0, 0)
	hpBack.BackgroundTransparency = 0.35
	hpBack.BorderSizePixel = 0
	hpBack.Parent = container
	round(hpBack, 2)

	local hpFill = Instance.new("Frame")
	hpFill.AnchorPoint = Vector2.new(0, 1)
	hpFill.Position = UDim2.fromScale(0, 1)
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = S.HealthColor
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack
	round(hpFill, 2)

	-- nome (em cima) e distância (embaixo)
	local nameLabel = label(container, 14, Enum.Font.GothamBold, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0, -6))
	nameLabel.Text = model.Name

	local distLabel = label(container, 12, Enum.Font.Gotham, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 6))
	distLabel.TextColor3 = Color3.fromRGB(200, 200, 210)

	entries[model] = {
		Highlight = highlight,
		Billboard = billboard,
		GlowOuter = glowOuter,
		GlowOuterStroke = glowOuterStroke,
		GlowMid = glowMid,
		GlowMidStroke = glowMidStroke,
		Box = box,
		BoxStroke = boxStroke,
		HpBack = hpBack,
		HpFill = hpFill,
		NameLabel = nameLabel,
		DistLabel = distLabel,
	}
end

-- cria/remove ESP conforme a lista de personagens (chamado a cada 0.25s)
function Visuals.Sync()
	local active = {}
	if S.ESPEnabled then
		for _, model in Adapter.GetCharacters() do
			if Adapter.IsEnemy(model) and Adapter.IsAlive(model) then
				active[model] = true
				if not entries[model] then
					makeESP(model)
				end
			end
		end
	end
	for model in entries do
		if not active[model] or not model.Parent then
			removeESP(model)
		end
	end
end

local function updateESP(cam, model, e, isTarget)
	local anchor = Adapter.GetRoot(model)
	if not anchor or not model.Parent or not Adapter.IsAlive(model) then
		removeESP(model)
		return
	end

	local color = isTarget and S.ESPTargetColor or S.ESPColor

	e.Billboard.Enabled = S.ESPEnabled
	e.Highlight.Enabled = S.ESPEnabled and S.ESPChams
	e.Highlight.FillColor = color
	e.Highlight.OutlineColor = color
	e.Highlight.FillTransparency = S.ESPFillTransparency

	e.Box.BackgroundColor3 = color
	e.BoxStroke.Color = color

	e.GlowOuter.Visible = S.ESPGlow
	e.GlowMid.Visible = S.ESPGlow
	e.GlowOuterStroke.Color = color
	e.GlowMidStroke.Color = color

	e.NameLabel.Visible = S.ESPShowNames
	e.DistLabel.Visible = S.ESPShowDistance
	e.HpBack.Visible = S.ESPShowHealth

	if S.ESPShowDistance then
		local dist = math.floor((anchor.Position - cam.CFrame.Position).Magnitude)
		e.DistLabel.Text = string.format("%dm", dist)
	end

	local hp, maxHp = Adapter.GetHealth(model)
	if hp then
		local pct = math.clamp(hp / maxHp, 0, 1)
		e.HpFill.Size = UDim2.fromScale(1, pct)
		e.HpFill.BackgroundColor3 = S.HealthColor:Lerp(Color3.fromRGB(255, 50, 50), 1 - pct)
	else
		e.HpFill.Size = UDim2.fromScale(1, 1)
	end
end

function Visuals.Update(cam, targetModel, markerPos)
	for model, e in entries do
		updateESP(cam, model, e, targetModel ~= nil and model == targetModel)
	end

	if S.ShowPrediction and markerPos then
		local sp, onScreen = cam:WorldToViewportPoint(markerPos)
		PredMarker.Visible = onScreen
		PredMarker.Position = UDim2.fromOffset(sp.X, sp.Y)
	else
		PredMarker.Visible = false
	end
end

return Visuals
