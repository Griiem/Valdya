-- Tabs/Movement.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Movement", Icon = "footprints", ShowTabTitle = true })
Valdya.Tabs.Movement = Tab

Tab:Section({ Title = "Movement" })
local left, right = Utils.columns(Tab)

Utils.toggle(left, "Auto Bhop", "BhopEnabled", "Hold the bhop key to keep jumping")
Utils.addKeybind(left, "Bhop Key (hold)", "Hold to bunny hop", "BhopKey")

Utils.toggle(right, "Snap Tap", "SnapTap", "With two opposite keys held, the last one pressed wins instantly")
Utils.toggle(right, "Auto Counter-Strafe", "CounterStrafe", "Briefly pushes the opposite way when you let go, to stop faster")

pcall(function()
	Tab:Paragraph({
		Title = "Movement keys",
		Desc = "Detected automatically from your game controls. Nothing to configure.",
	})
end)
