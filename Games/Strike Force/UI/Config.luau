-- UI/Config.luau
-- Aba Config: salvar/apagar configuração e descarregar o script.

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local Utils = Game.Utils
local Config = Game.Config

local Tab = Valdya.Window:Tab({ Title = "Config", Icon = "save" })
Valdya.Tabs.Config = Tab

Tab:Section({ Title = "Config" })

Tab:Button({
	Title = "Save Config",
	Desc = "Salva todas as settings (teclas, cores, rage, third person...). Carrega sozinho na próxima execução",
	Callback = function()
		local ok = Config.Save()
		Utils.notify(
			ok and "Config Saved" or "Save Failed",
			ok and "Your settings were saved." or "Your executor does not support writefile.",
			3
		)
	end,
})

Tab:Button({
	Title = "Delete Saved Config",
	Desc = "Apaga o arquivo salvo. As settings atuais continuam ativas até você descarregar",
	Callback = function()
		local ok = Config.Delete()
		Utils.notify(
			ok and "Config Deleted" or "Nothing Deleted",
			ok and "The saved config file was removed." or "No saved config was found or delfile is unsupported.",
			3
		)
	end,
})

Tab:Section({ Title = "Script" })

Tab:Button({
	Title = "Clean & Unload Game Modules",
	Desc = "Desliga todas as funções, remove ESP/FOV, restaura câmera, velocidade e colisão e fecha a interface",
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
