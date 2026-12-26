-- Tabs/Movement.luau

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Movement", Icon = "footprints", ShowTabTitle = true })
Valdya.Tabs.Movement = Tab

Tab:Section({ Title = "Movement" })
Utils.toggle(Tab, "Auto Bhop", "BhopEnabled", "Segure a tecla de bhop para pular sozinho")
Utils.addKeybind(Tab, "Bhop Key (hold)", "Segure para pular continuamente", "BhopKey")
Utils.toggle(Tab, "Snap Tap", "SnapTap", "Com duas teclas opostas, a ultima apertada vence na hora")
Utils.toggle(Tab, "Auto Counter-Strafe", "CounterStrafe", "Ao soltar as teclas, freia mais rapido")

Tab:Section({ Title = "Character" })
Utils.toggle(Tab, "Speed", "SpeedEnabled", "O jogo pode resetar ou punir velocidade alterada")
Utils.slider(Tab, "Speed Value", "SpeedValue", 16, 200, 1)
Utils.toggle(Tab, "Jump Power", "JumpEnabled")
Utils.slider(Tab, "Jump Power Value", "JumpPower", 50, 300, 5)
Utils.toggle(Tab, "Infinite Jump", "InfJump", "Pula no ar quantas vezes quiser")
Utils.toggle(Tab, "Noclip", "Noclip", "Atravessa paredes e objetos")
Utils.toggle(Tab, "Fly", "Fly", "WASD na direcao da camera, Space sobe, LeftCtrl desce")
Utils.slider(Tab, "Fly Speed", "FlySpeed", 20, 300, 5)
