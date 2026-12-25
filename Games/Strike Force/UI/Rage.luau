-- UI/Rage.luau
-- Aba Rage: Rage Mode, Spin, Third Person, Câmera, Personagem e Triggerbot.

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local Utils = Game.Utils
local Rage = Game.Rage

local Tab = Valdya.Window:Tab({ Title = "Rage", Icon = "flame" })
Valdya.Tabs.Rage = Tab

Tab:Section({ Title = "Rage Mode" })

Utils.toggle(
	Tab,
	"RAGE MODE (ativa tudo)",
	"RageEnabled",
	"Liga aimbot, flick, anti-recoil, spray, bhop, snap tap, counter-strafe, ping comp, ESP, triggerbot e pulo infinito, com smooth 1. Ao desligar, tudo volta ao que estava antes",
	function(state)
		Rage.Set(state)
		Utils.refreshElements()
	end
)
Utils.toggle(Tab, "Auto Aim (sem segurar tecla)", "RageAutoAim", "No Rage, o aimbot fica sempre ativo")
Utils.toggle(Tab, "Ignorar FOV", "RageIgnoreFOV", "No Rage, trava no inimigo mais próximo, mesmo fora do círculo ou da tela")

Tab:Section({ Title = "Spin" })
Utils.toggle(Tab, "Spinbot", "RageSpin", "Faz o seu personagem girar (só com o Rage Mode ligado)")
Utils.dropdown(Tab, "Spin Mode", "SpinMode", { "Spin", "Jitter" })
Utils.slider(Tab, "Spin Speed (deg/s)", "SpinSpeed", 90, 5000, 30)
Utils.toggle(Tab, "Reverse Spin", "SpinReverse", "Gira no sentido contrário")
Utils.slider(Tab, "Jitter Angle (deg)", "JitterAngle", 10, 180, 5, "Só no modo Jitter: alterna entre +ângulo e -ângulo da câmera")

Tab:Section({ Title = "Triggerbot" })
Utils.toggle(Tab, "Triggerbot", "TriggerBot", "Atira sozinho quando a mira está em cima de um inimigo. Precisa de mouse1press ou mouse1click no executor")
Utils.slider(Tab, "Trigger Delay (s)", "TriggerDelay", 0, 0.3, 0.01, "Tempo com a mira no inimigo antes de atirar")

Tab:Section({ Title = "Third Person" })
Utils.toggle(Tab, "Third Person", "ThirdPerson", "Câmera em terceira pessoa e mostra o seu corpo")
Utils.addKeybind(Tab, "Third Person Key", "Liga e desliga a terceira pessoa", "ThirdPersonKey")
Utils.dropdown(Tab, "Third Person Mode", "ThirdPersonMode", { "Roblox", "Offset" }, "Roblox = zoom nativo. Offset = afasta a câmera para trás (jogos com câmera própria)")
Utils.slider(Tab, "Third Person Distance", "ThirdPersonDistance", 3, 40, 1)

Tab:Section({ Title = "Camera" })
Utils.toggle(Tab, "Custom Field of View", "CamFOVEnabled")
Utils.slider(Tab, "Camera FOV", "CamFOV", 30, 120, 1)

Tab:Section({ Title = "Personagem" })
Utils.toggle(Tab, "Speed", "SpeedEnabled", "Muda o WalkSpeed. O jogo pode resetar ou punir velocidade alterada")
Utils.slider(Tab, "Speed Value", "SpeedValue", 16, 200, 1)
Utils.toggle(Tab, "Jump Power", "JumpEnabled")
Utils.slider(Tab, "Jump Power Value", "JumpPower", 50, 300, 5)
Utils.toggle(Tab, "Infinite Jump", "InfJump", "Pula no ar quantas vezes quiser")
Utils.toggle(Tab, "Noclip", "Noclip", "Atravessa paredes e objetos")
Utils.toggle(Tab, "Fly", "Fly", "WASD na direção da câmera, Space sobe, LeftCtrl desce")
Utils.slider(Tab, "Fly Speed", "FlySpeed", 20, 300, 5)
