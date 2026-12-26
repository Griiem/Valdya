-- Tabs/Skins.luau

local Valdya = getgenv().Valdya
local S = Valdya.Config
local F = Valdya.Functions
local Utils = F.Utils

local Tab = Valdya.Window:Tab({ Title = "Skins", Icon = "palette", ShowTabTitle = true })
Valdya.Tabs.Skins = Tab

Tab:Section({ Title = "Skin Changer" })
local left, right = Utils.columns(Tab)

Utils.toggle(left, "Unlock All Skins", "SkinUnlock", "Adds every skin to your inventory, one at a time, so the menu does not break", function(state)
	F.Skins.SetEnabled(state)
end)
left:Button({
	Title = "Restart Unlock",
	Desc = "Clears and re-adds every skin. Use it if the inventory looks wrong",
	Callback = function()
		F.Skins.Restart()
	end,
})

Utils.slider(right, "Delay per Skin (ms)", "SkinDelay", 10, 500, 10, "Higher = slower but safer for the inventory menu")

pcall(function()
	Tab:Paragraph({
		Title = "How it works",
		Desc = "Equip any unlocked skin from your normal loadout menu. What you equip is saved with your config and restored next time.",
	})
end)
