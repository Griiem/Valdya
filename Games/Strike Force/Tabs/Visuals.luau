-- Tabs/Visuals.luau

local Valdya = getgenv().Valdya
local S = Valdya.Config
local F = Valdya.Functions
local Utils = F.Utils
local State = Valdya.State

local Tab = Valdya.Window:Tab({ Title = "Visuals", Icon = "eye", ShowTabTitle = true })
Valdya.Tabs.Visuals = Tab

Tab:Section({ Title = "ESP" })
Utils.toggle(Tab, "Enable ESP", "ESPEnabled", "So mostra inimigos vivos em partida", function()
	State.LastScan = 0
end)
Utils.toggle(Tab, "Show Names", "ESPShowNames")
Utils.toggle(Tab, "Show Health", "ESPShowHealth")
Utils.toggle(Tab, "Show Distance", "ESPShowDistance")
Tab:Colorpicker({
	Title = "ESP Color",
	Default = S.ESPFillColor,
	Callback = function(color)
		S.ESPFillColor = color
		S.ESPOutlineColor = color
	end,
})
Utils.color(Tab, "Target Color", "ESPTargetColor", "Cor do inimigo que o aimbot/silent esta mirando")

Tab:Section({ Title = "Third Person" })
Utils.toggle(Tab, "Third Person", "ThirdPerson", "Camera em terceira pessoa e mostra o seu corpo")
Utils.addKeybind(Tab, "Third Person Key", "Liga e desliga a terceira pessoa", "ThirdPersonKey")
Utils.dropdown(Tab, "Third Person Mode", "ThirdPersonMode", { "Roblox", "Offset" }, "Roblox = zoom nativo. Offset = afasta a camera (jogos com camera propria)")
Utils.slider(Tab, "Third Person Distance", "ThirdPersonDistance", 3, 40, 1)

Tab:Section({ Title = "Camera" })
Utils.toggle(Tab, "Custom Field of View", "CamFOVEnabled")
Utils.slider(Tab, "Camera FOV", "CamFOV", 30, 120, 1)
