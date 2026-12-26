-- Tabs/Aimbot.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Aimbot", Icon = "crosshair", ShowTabTitle = true })
Valdya.Tabs.Aimbot = Tab

-- ===== Aimbot =====
Tab:Section({ Title = "Aimbot" })
local left, right = Utils.columns(Tab)

Utils.toggle(left, "Enable Aimbot", "AimbotEnabled")
Utils.addKeybind(left, "Aim Key (hold)", "Hold to aim. Level 3 (Rage) aims on its own", "AimKey")
Utils.dropdown(left, "Aim Part", "AimPart", { "Head", "Torso" })
Utils.toggle(left, "Team Check", "TeamCheck")
Utils.toggle(left, "Wall Check", "WallCheck", "Ignore enemies behind walls")

Utils.slider(right, "Aim Level", "AimLevel", 1, 3, 1, "1 = Legit | 2 = Normal | 3 = Rage (locks the nearest enemy, no key, ignores FOV)")
Utils.slider(right, "Smoothness", "AimSmooth", 1, 30, 1, "1 = instant, higher = smoother and slower")

-- ===== Triggerbot =====
Tab:Section({ Title = "Triggerbot" })
local tLeft, tRight = Utils.columns(Tab)

Utils.toggle(tLeft, "Triggerbot", "TriggerBot", "Shoots by itself while your crosshair is on a living enemy")
Utils.slider(tRight, "Trigger Delay (s)", "TriggerDelay", 0, 0.3, 0.01, "Time on target before shooting")

-- ===== FOV =====
Tab:Section({ Title = "FOV" })
local fLeft, fRight = Utils.columns(Tab)

Utils.toggle(fLeft, "Show FOV Circle", "FOVEnabled")
Utils.slider(fRight, "FOV Size", "FOV", 20, 600, 5)

-- ===== Insta Flick =====
Tab:Section({ Title = "Insta Flick" })
local iLeft, iRight = Utils.columns(Tab)

Utils.toggle(iLeft, "Insta Flick", "InstaFlick", "A fast mouse flick snaps your aim to the closest enemy")
Utils.addKeybind(iRight, "Insta Flick Key", "Turns Insta Flick on or off", "FlickKey")
