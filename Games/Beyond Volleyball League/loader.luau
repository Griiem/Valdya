local Valdya = getgenv().Valdya
if not Valdya or not Valdya.Window then
    error("[Valdya] run the main loader first")
end

local Window = Valdya.Window

-- abas
Valdya.Tabs.Main = Window:Tab({ Title = "Main", Icon = "house" })
Valdya.Tabs.Settings = Window:Tab({ Title = "Settings", Icon = "settings" })

-- configurações
Valdya.Config.Example = false

-- funções
function Valdya.Functions.setExample(value)
    Valdya.Config.Example = value
    print("Example:", value)
end

-- interface
Valdya.Tabs.Main:Toggle({
    Title = "Example",
    Value = Valdya.Config.Example,
    Callback = Valdya.Functions.setExample,
})

Valdya.Tabs.Settings:Button({
    Title = "Unload",
    Callback = function()
        for _, connection in Valdya.Connections do
            connection:Disconnect()
        end
        table.clear(Valdya.Connections)
        Window:Destroy()
        getgenv().Valdya = nil
    end,
})

Valdya.Tabs.Main:Select()
