-- UI/Combat.luau
-- Abas: Aimbot, Ping, Insta Flick, Recoil.

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local S = Valdya.Config
local Utils = Game.Utils
local Visuals = Game.Visuals
local Recoil = Game.Recoil
local State = Game.State

local Window = Valdya.Window

-- ===== Aimbot =====

local Aimbot = Window:Tab({ Title = "Aimbot", Icon = "crosshair" })
Valdya.Tabs.Aimbot = Aimbot

Aimbot:Section({ Title = "General" })
Utils.toggle(Aimbot, "Enable Aimbot", "AimbotEnabled")
Utils.addKeybind(Aimbot, "Aim Key (hold)", "Hold this key to activate the aimbot", "AimKey")
Utils.dropdown(Aimbot, "Aim Part", "AimPart", { "Head", "Torso" })
Utils.toggle(Aimbot, "Snap On Reveal", "SnapOnReveal", "Stays armed while the aim key is held and snaps instantly the moment someone appears")
Utils.toggle(Aimbot, "Sticky Lock", "StickyLock", "Stays on the current target until it dies or hides")
Utils.toggle(Aimbot, "Team Check", "TeamCheck", nil, function()
	State.LastScan = 0
end)
Utils.slider(Aimbot, "Max Distance", "MaxDistance", 100, 5000, 50)

Aimbot:Section({ Title = "Smoothing" })
Utils.slider(Aimbot, "Horizontal Smooth", "SmoothX", 1, 60, 1, "1 = instant, higher = slower and smoother")
Utils.slider(Aimbot, "Vertical Smooth", "SmoothY", 1, 60, 1, "1 = instant, higher = slower and smoother")
Utils.slider(Aimbot, "Aim Strength (%)", "AimStrength", 5, 100, 5, "How much of the correction is applied each step")
Utils.slider(Aimbot, "Max Turn Speed (deg/s)", "MaxTurnSpeed", 0, 2000, 20, "Caps how fast the camera can turn. 0 = no limit")
Utils.slider(Aimbot, "Deadzone (deg)", "AimDeadzone", 0, 5, 0.1, "No pull when the crosshair is already this close")
Utils.slider(Aimbot, "Mouse Resist (%)", "MouseResist", 0, 100, 5, "Weakens the pull while you move the mouse")
Utils.slider(Aimbot, "Tracking Feedforward (%)", "TrackFeedforward", 0, 100, 5, "Camera follows the target's own movement. 0 = off")

Aimbot:Section({ Title = "Wall Check" })
Utils.toggle(Aimbot, "Wall Check", "WallCheck", "Ignores targets behind walls")
Utils.toggle(Aimbot, "Ignore Non-Collidable Parts", "WallIgnoreNonCollide", "Parts with CanCollide off do not block the check")
Utils.toggle(Aimbot, "Ignore Transparent Parts", "WallIgnoreTransparent", "On = parts at or above the threshold are seen through")
Utils.slider(Aimbot, "Transparency Threshold", "WallTransparency", 0.1, 1, 0.05)
Utils.slider(Aimbot, "Visibility Points", "WallPoints", 1, 5, 1, "How many of 5 sample points must be visible")
Utils.slider(Aimbot, "Visibility Spread (studs)", "WallSpread", 0.1, 1.5, 0.1)

Aimbot:Section({ Title = "FOV" })
Utils.toggle(Aimbot, "Show FOV Circle", "FOVEnabled")
Utils.slider(Aimbot, "FOV Size", "FOV", 20, 600, 5)
Utils.slider(Aimbot, "FOV Thickness", "FOVThickness", 1, 6, 1, nil, Visuals.SetFOVThickness)
Utils.color(Aimbot, "FOV Color", "FOVColor", nil, Visuals.SetFOVColor)

-- ===== Ping =====

local Ping = Window:Tab({ Title = "Ping", Icon = "wifi" })
Valdya.Tabs.Ping = Ping

Ping:Section({ Title = "Ping Compensation" })
Utils.toggle(Ping, "Enable Ping Compensation", "PingComp", "Aims ahead of moving targets based on your ping", function(state)
	if not state then
		table.clear(State.Tracks)
	end
end)
Utils.toggle(Ping, "Auto Ping", "AutoPing", "Measures your ping in real time. Off = use the manual value")
Utils.slider(Ping, "Manual Ping (ms)", "ManualPing", 10, 600, 5, "Only used when Auto Ping is off")
Utils.slider(Ping, "Prediction Strength (%)", "PredictionStrength", 0, 300, 5, "100% leads by half of your ping")
Utils.slider(Ping, "Extra Lead (ms)", "ExtraLead", 0, 300, 5, "Added on top of the ping lead")
Utils.slider(Ping, "Max Lead (ms)", "MaxLead", 50, 800, 10, "Upper limit for the total lead")
Utils.slider(Ping, "Velocity Window (s)", "PredWindow", 0.06, 0.4, 0.01, "Lower = reacts faster, higher = more stable")
Utils.toggle(Ping, "Turn Damping", "PredTurnDamping", "Reduces the lead when the target changes direction")
Utils.toggle(Ping, "Vertical Prediction", "VerticalPrediction", "Also predicts jumps and falls")
Utils.toggle(Ping, "Show Prediction Marker", "ShowPrediction", "Draws a dot where the aimbot is predicting the target")

Ping:Button({
	Title = "Show Current Ping",
	Callback = function()
		Utils.notify("Ping", string.format(
			"Measured ping: %d ms | Current lead: %d ms",
			math.floor(State.Ping + 0.5),
			math.floor(Game.Targeting.GetLeadTime() * 1000 + 0.5)
		), 3)
	end,
})

-- ===== Insta Flick =====

local Flick = Window:Tab({ Title = "Insta Flick", Icon = "zap" })
Valdya.Tabs.Flick = Flick

Flick:Section({ Title = "Insta Flick" })
Utils.toggle(Flick, "Enable Insta Flick", "InstaFlick", "A fast mouse flick snaps the camera onto the closest player")
Utils.addKeybind(Flick, "Insta Flick Toggle Key", "Press this key to turn Insta Flick on or off", "FlickKey")
Utils.slider(Flick, "Flick Sensitivity", "FlickThreshold", 200, 3000, 50, "Camera speed (deg/s) needed to count as a flick")
Utils.slider(Flick, "Flick Hold Time", "FlickHold", 0, 0.5, 0.01, "How long the camera stays locked after the snap")

-- ===== Recoil =====

local RecoilTab = Window:Tab({ Title = "Recoil", Icon = "move-down" })
Valdya.Tabs.Recoil = RecoilTab

RecoilTab:Section({ Title = "Auto Anti-Recoil" })
Utils.toggle(RecoilTab, "Enable Anti-Recoil", "AntiRecoil", "While firing, cancels camera movement that did not come from your mouse", function()
	Recoil.ResetOffsets()
end)
Utils.addKeybind(RecoilTab, "Fire Key (hold)", "The key or mouse button that fires your weapon", "FireKey")
Utils.slider(RecoilTab, "Compensation Strength (%)", "RecoilStrength", 10, 100, 5)
Utils.toggle(RecoilTab, "Compensate Horizontal Recoil", "RecoilHorizontal", nil, function()
	Recoil.ResetOffsets()
end)
Utils.toggle(RecoilTab, "Give Back On Recovery", "RecoilGiveBack", "Returns what was cancelled when the game pulls the camera back down")

RecoilTab:Button({
	Title = "Reset Sensitivity Calibration",
	Desc = "The script learns your mouse sensitivity while you move without firing",
	Callback = function()
		Recoil.ResetCalibration()
		Utils.notify("Anti-Recoil", "Calibration reset.", 2)
	end,
})

RecoilTab:Section({ Title = "Spray Control (Aimbot)" })
Utils.toggle(RecoilTab, "Enable Spray Control", "SprayControl", "Aim recovers faster and pulls down to counter the recoil climb", function()
	Recoil.ResetSpray()
end)
Utils.slider(RecoilTab, "Spray Recovery Boost", "SprayBoost", 1, 6, 0.1, "Divides the smoothing while firing")
Utils.slider(RecoilTab, "Spray Pull Down (%)", "SprayPull", 0, 150, 5, "Aims below the head by this share of the measured kick")
Utils.slider(RecoilTab, "Spray Descent (deg/s)", "SprayDescent", 0, 20, 0.5, "Extra slow downward drift during a long spray")
Utils.slider(RecoilTab, "Spray Max Offset (deg)", "SprayMaxOffset", 0, 15, 0.5, "Upper limit for the total downward offset")
