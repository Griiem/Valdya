-- Tabs/Aimbot.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Aimbot", Icon = "crosshair", ShowTabTitle = true })
Valdya.Tabs.Aimbot = Tab

Tab:Section({ Title = "Aimbot" })
Utils.toggle(Tab, "Enable Aimbot", "AimbotEnabled")
Utils.addKeybind(Tab, "Aim Key (hold)", "Segure para mirar. No nivel Rage nao precisa de tecla", "AimKey")
Utils.slider(Tab, "Aim Level", "AimLevel", 1, 3, 1, "1 = Legit | 2 = Normal | 3 = Rage (trava sozinho no mais proximo)")
Utils.dropdown(Tab, "Aim Part", "AimPart", { "Head", "Torso" })
Utils.toggle(Tab, "Team Check", "TeamCheck")
Utils.toggle(Tab, "Wall Check", "WallCheck", "Ignora inimigos atras de parede")

Tab:Section({ Title = "Silent Aim" })
Utils.toggle(Tab, "Silent Aim", "SilentAim", "A camera nao mexe: os tiros do jogo vao direto no alvo. Usa o FOV (nivel Rage ignora)", function(state)
	if state and not F.Silent.Supported() then
		Utils.notify("Silent Aim", "Seu executor nao suporta hookmetamethod.", 4)
	end
end)

Tab:Section({ Title = "FOV" })
Utils.toggle(Tab, "Show FOV Circle", "FOVEnabled")
Utils.slider(Tab, "FOV Size", "FOV", 20, 600, 5)

Tab:Section({ Title = "Insta Flick" })
Utils.toggle(Tab, "Insta Flick", "InstaFlick", "Um movimento rapido do mouse gruda a mira no inimigo mais proximo")
Utils.addKeybind(Tab, "Insta Flick Key", "Liga e desliga o Insta Flick", "FlickKey")
