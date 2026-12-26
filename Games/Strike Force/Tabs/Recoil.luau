-- Tabs/Recoil.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Recoil", Icon = "move-down", ShowTabTitle = true })
Valdya.Tabs.Recoil = Tab

Tab:Section({ Title = "Recoil" })
Utils.toggle(Tab, "Anti-Recoil", "AntiRecoil", "Ao atirar, cancela o movimento de camera que nao veio do seu mouse", function()
	F.Recoil.ResetOffsets()
end)
Utils.slider(Tab, "Anti-Recoil Strength (%)", "RecoilStrength", 10, 100, 5)
Utils.toggle(Tab, "Spray Control", "SprayControl", "Com o aimbot travado, a mira se recupera mais rapido e compensa a subida do recoil", function()
	F.Recoil.ResetSpray()
end)
Utils.addKeybind(Tab, "Fire Key (hold)", "A tecla ou botao do mouse que dispara a arma", "FireKey")

Tab:Button({
	Title = "Reset Sensitivity Calibration",
	Desc = "Use se voce mudou a sensibilidade do mouse",
	Callback = function()
		F.Recoil.ResetCalibration()
		Utils.notify("Anti-Recoil", "Calibration reset.", 2)
	end,
})
