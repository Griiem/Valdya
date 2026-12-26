-- Tabs/Visuals.luau

local Valdya = getgenv().Valdya
local S = Valdya.Config
local F = Valdya.Functions
local Utils = F.Utils
local State = Valdya.State

local Tab = Valdya.Window:Tab({ Title = "Visuals", Icon = "eye", ShowTabTitle = true })
Valdya.Tabs.Visuals = Tab

local function resync()
	State.LastScan = 0
end

-- ===== ESP =====
Tab:Section({ Title = "ESP" })
local left, right = Utils.columns(Tab)

Utils.toggle(left, "Enable ESP", "ESPEnabled", "Only living enemies in a match are shown", resync)
Utils.toggle(left, "Glow Box", "ESPGlow", "Neon box with a soft glow around it")
Utils.toggle(left, "Chams", "ESPChams", "Fills the whole body with color")
Utils.color(left, "ESP Color", "ESPColor")

Utils.toggle(right, "Show Names", "ESPShowNames")
Utils.toggle(right, "Show Health Bar", "ESPShowHealth")
Utils.toggle(right, "Show Distance", "ESPShowDistance")
Utils.color(right, "Target Color", "ESPTargetColor", "Color of the enemy your aimbot is locked on")

-- ===== Camera =====
Tab:Section({ Title = "Camera" })
local cLeft, cRight = Utils.columns(Tab)

Utils.toggle(cLeft, "Custom Field of View", "CamFOVEnabled")
Utils.slider(cRight, "Camera FOV", "CamFOV", 30, 120, 1)
