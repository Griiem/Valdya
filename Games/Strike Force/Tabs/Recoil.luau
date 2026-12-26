-- Tabs/Recoil.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Recoil", Icon = "move-down", ShowTabTitle = true })
Valdya.Tabs.Recoil = Tab

Tab:Section({ Title = "Recoil Control" })
local left, right = Utils.columns(Tab)

Utils.toggle(left, "Anti-Recoil", "AntiRecoil", "While firing, cancels camera movement that did not come from your mouse", function()
	F.Recoil.ResetOffsets()
end)
Utils.toggle(left, "Spray Control", "SprayControl", "With the aimbot locked, recovers faster and counters the recoil climb", function()
	F.Recoil.ResetSpray()
end)
Utils.addKeybind(left, "Fire Key (hold)", "The key or mouse button that fires your weapon", "FireKey")

Utils.slider(right, "Anti-Recoil Strength (%)", "RecoilStrength", 10, 100, 5)
right:Button({
	Title = "Reset Sensitivity Calibration",
	Desc = "Use this if you changed your mouse sensitivity",
	Callback = function()
		F.Recoil.ResetCalibration()
		Utils.notify("Anti-Recoil", "Calibration reset.", 2)
	end,
})
