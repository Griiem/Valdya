-- UI/Movement.luau
-- Abas: Movement e Visuals.

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local Utils = Game.Utils
local State = Game.State

local Window = Valdya.Window

-- ===== Movement =====

local Movement = Window:Tab({ Title = "Movement", Icon = "footprints" })
Valdya.Tabs.Movement = Movement

Movement:Section({ Title = "Bunny Hop" })
Utils.toggle(Movement, "Auto Bhop", "BhopEnabled", "Hold the bhop key to keep jumping automatically")
Utils.addKeybind(Movement, "Bhop Key (hold)", "Hold this key to keep jumping", "BhopKey")

Movement:Section({ Title = "Movement Canceller" })
Utils.toggle(Movement, "Snap Tap", "SnapTap", "With two opposite keys held, the last one pressed wins instantly")
Utils.toggle(Movement, "Auto Counter-Strafe", "CounterStrafe", "When you release the keys, briefly pushes the opposite direction to stop faster")
Utils.slider(Movement, "Counter-Strafe Duration (ms)", "CounterStrafeTime", 20, 200, 5)
Utils.slider(Movement, "Counter-Strafe Strength", "CounterStrafeStrength", 0.2, 1, 0.05, "Lower values avoid stepping backwards after the stop")

Movement:Section({ Title = "Movement Keys" })
Utils.addKeybind(Movement, "Forward Key", "Must match your in-game forward key", "MoveForwardKey")
Utils.addKeybind(Movement, "Back Key", "Must match your in-game back key", "MoveBackKey")
Utils.addKeybind(Movement, "Left Key", "Must match your in-game left key", "MoveLeftKey")
Utils.addKeybind(Movement, "Right Key", "Must match your in-game right key", "MoveRightKey")

-- ===== Visuals =====

local Visuals = Window:Tab({ Title = "Visuals", Icon = "eye" })
Valdya.Tabs.Visuals = Visuals

local function resync()
	State.LastScan = 0
end

Visuals:Section({ Title = "ESP" })
Utils.toggle(Visuals, "Enable ESP", "ESPEnabled", nil, resync)
Utils.toggle(Visuals, "Show Names", "ESPShowNames")
Utils.toggle(Visuals, "Show Health", "ESPShowHealth")
Utils.toggle(Visuals, "Show Distance", "ESPShowDistance")

Visuals:Section({ Title = "ESP Colors" })
Utils.color(Visuals, "Fill Color", "ESPFillColor")
Utils.color(Visuals, "Outline Color", "ESPOutlineColor")
Utils.color(Visuals, "Target Color", "ESPTargetColor", "Color of the player currently locked by the aimbot or flick")
Utils.slider(Visuals, "Fill Transparency", "ESPFillTransparency", 0, 1, 0.05)
Utils.slider(Visuals, "Outline Transparency", "ESPOutlineTransparency", 0, 1, 0.05)
