-- Tabs/Settings.luau
-- Não cria aba nova: usa a aba "Settings" que o loader principal cria DEPOIS de carregar o jogo
-- (por isso ela fica sempre por último). Esperamos ela aparecer em Valdya.Tabs.Settings e
-- adicionamos o conteúdo. Se ela não aparecer em 10s, criamos uma aba própria.

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils

local function build(Tab)
	-- ===== Rage =====
	Tab:Section({ Title = "Rage" })
	Utils.toggle(
		Tab,
		"RAGE MODE (ativa tudo)",
		"RageEnabled",
		"Aimbot nivel Rage, silent aim, flick, anti-recoil, spray, bhop, snap tap, counter-strafe, ping comp, ESP, triggerbot e pulo infinito. Ao desligar, tudo volta ao que estava",
		function(state)
			F.Rage.Set(state)
			Utils.refreshElements()
		end
	)
	Utils.toggle(Tab, "Spinbot", "RageSpin", "Faz o seu personagem girar (so com o Rage Mode ligado)")
	Utils.dropdown(Tab, "Spin Mode", "SpinMode", { "Spin", "Jitter" })
	Utils.slider(Tab, "Spin Speed (deg/s)", "SpinSpeed", 90, 5000, 30)
	Utils.toggle(Tab, "Triggerbot", "TriggerBot", "Atira sozinho quando a mira esta em cima de um inimigo (precisa de mouse1press ou mouse1click)")
	Utils.slider(Tab, "Trigger Delay (s)", "TriggerDelay", 0, 0.3, 0.01)

	-- ===== Ping =====
	Tab:Section({ Title = "Ping" })
	Utils.toggle(Tab, "Ping Compensation", "PingComp", "Mira a frente de alvos em movimento de acordo com o seu ping", function(state)
		if not state then
			table.clear(Valdya.State.Tracks)
		end
	end)
	Utils.slider(Tab, "Prediction Strength (%)", "PredictionStrength", 0, 300, 5, "100% = metade do seu ping. Reduza se os tiros passam na frente")
	Tab:Button({
		Title = "Show Current Ping",
		Callback = function()
			Utils.notify("Ping", string.format(
				"Ping: %d ms | Lead: %d ms",
				math.floor(Valdya.State.Ping + 0.5),
				math.floor(F.Targeting.GetLeadTime() * 1000 + 0.5)
			), 3)
		end,
	})

	-- ===== Teclas de movimento =====
	Tab:Section({ Title = "Movement Keys" })
	Utils.addKeybind(Tab, "Forward Key", "Igual a tecla do jogo", "MoveForwardKey")
	Utils.addKeybind(Tab, "Back Key", "Igual a tecla do jogo", "MoveBackKey")
	Utils.addKeybind(Tab, "Left Key", "Igual a tecla do jogo", "MoveLeftKey")
	Utils.addKeybind(Tab, "Right Key", "Igual a tecla do jogo", "MoveRightKey")

	-- ===== Config =====
	Tab:Section({ Title = "Config" })
	Tab:Button({
		Title = "Save Config",
		Desc = "Salva as settings (carrega sozinho na proxima execucao)",
		Callback = function()
			local ok = F.Config.Save()
			Utils.notify(
				ok and "Config Saved" or "Save Failed",
				ok and "Your settings were saved." or "Your executor does not support writefile.",
				3
			)
		end,
	})
	Tab:Button({
		Title = "Delete Saved Config",
		Desc = "Apaga o arquivo salvo. As settings atuais continuam ativas",
		Callback = function()
			local ok = F.Config.Delete()
			Utils.notify(
				ok and "Config Deleted" or "Nothing Deleted",
				ok and "The saved config file was removed." or "No saved config found or delfile is unsupported.",
				3
			)
		end,
	})

	-- ===== Script =====
	Tab:Section({ Title = "Script" })
	Tab:Button({
		Title = "Unload Game Modules",
		Desc = "Desliga tudo, remove ESP/FOV, restaura camera, velocidade e colisao e fecha a interface",
		Callback = function()
			for _, connection in Valdya.Connections do
				pcall(function()
					connection:Disconnect()
				end)
			end
			table.clear(Valdya.Connections)
			pcall(function()
				Valdya.Window:Destroy()
			end)
		end,
	})
end

task.spawn(function()
	local start = os.clock()
	while not Valdya.Tabs.Settings and os.clock() - start < 10 do
		task.wait()
	end

	local Tab = Valdya.Tabs.Settings
	if not Tab then
		Tab = Valdya.Window:Tab({ Title = "Settings", Icon = "cog", ShowTabTitle = true })
		Valdya.Tabs.Settings = Tab
	end

	local ok, err = pcall(build, Tab)
	if not ok then
		warn("[MeuJogo] Settings: " .. tostring(err))
	end
end)
