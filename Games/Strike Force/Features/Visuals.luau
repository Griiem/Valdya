-- Features/Visuals.luau
-- Círculo de FOV, marcador de previsão e ESP (highlight + nome/vida/distância).
-- Tudo fica numa ScreenGui própria (gethui/CoreGui), sem mexer nos personagens do jogo.

local CoreGui = game:GetService("CoreGui")

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local S = Valdya.Config
local Utils = Game.Utils
local Adapter = Game.Adapter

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

-- ===== FOV circle =====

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

function Visuals.SetFOVColor(color)
	FOVStroke.Color = color
end

function Visuals.SetFOVThickness(value)
	FOVStroke.Thickness = value
end

function Visuals.UpdateFOV(cam)
	FOVRing.Position = UDim2.fromOffset(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	FOVRing.Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2)
	FOVRing.Visible = S.FOVEnabled
end

-- ===== ESP =====

local entries = {}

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

	local highlight = Instance.new("Highlight")
	highlight.Adornee = model
	highlight.OutlineColor = S.ESPOutlineColor
	highlight.FillColor = S.ESPFillColor
	highlight.FillTransparency = S.ESPFillTransparency
	highlight.OutlineTransparency = S.ESPOutlineTransparency
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = Gui

	local billboard = Instance.new("BillboardGui")
	billboard.Adornee = anchor
	billboard.Size = UDim2.new(0, 140, 0, 42)
	billboard.StudsOffset = Vector3.new(0, 3.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = Gui

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Text = model.Name
	nameLabel.Parent = billboard

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Size = UDim2.new(1, 0, 0.5, 0)
	hpLabel.Position = UDim2.new(0, 0, 0.5, 0)
	hpLabel.BackgroundTransparency = 1
	hpLabel.TextScaled = true
	hpLabel.TextColor3 = S.HealthColor
	hpLabel.TextStrokeTransparency = 0.5
	hpLabel.Font = Enum.Font.Gotham
	hpLabel.Text = "ENEMY"
	hpLabel.Parent = billboard

	entries[model] = {
		Highlight = highlight,
		Billboard = billboard,
		NameLabel = nameLabel,
		HpLabel = hpLabel,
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

	e.Highlight.Enabled = S.ESPEnabled
	e.Billboard.Enabled = S.ESPEnabled and (S.ESPShowNames or S.ESPShowHealth)
	e.NameLabel.Visible = S.ESPShowNames
	e.HpLabel.Visible = S.ESPShowHealth

	local color = isTarget and S.ESPTargetColor
	e.Highlight.OutlineColor = color or S.ESPOutlineColor
	e.Highlight.FillColor = color or S.ESPFillColor
	e.Highlight.FillTransparency = S.ESPFillTransparency
	e.Highlight.OutlineTransparency = S.ESPOutlineTransparency

	if S.ESPShowDistance then
		local dist = math.floor((anchor.Position - cam.CFrame.Position).Magnitude)
		e.NameLabel.Text = string.format("%s [%dm]", model.Name, dist)
	else
		e.NameLabel.Text = model.Name
	end

	local hp, maxHp = Adapter.GetHealth(model)
	if hp then
		local pct = math.clamp(hp / maxHp, 0, 1)
		e.HpLabel.Text = string.format("HP: %d/%d", math.floor(hp), math.floor(maxHp))
		e.HpLabel.TextColor3 = S.HealthColor:Lerp(Color3.fromRGB(255, 50, 50), 1 - pct)
	else
		e.HpLabel.Text = "ENEMY"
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

function Visuals.ForceSync()
	Visuals.Sync()
end

return Visuals
