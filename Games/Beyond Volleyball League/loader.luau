local Valdya = getgenv().Valdya
if not Valdya or not Valdya.Window then
    error("[Valdya] run the main loader first")
end

local Window = Valdya.Window

Valdya.Tabs.Main = Window:Tab({ Title = "Main", Icon = "house" })

Valdya.Config.Example = false

function Valdya.Functions.setExample(value)
    Valdya.Config.Example = value
    print("Example:", value)
end


Valdya.Tabs.Main:Toggle({
    Title = "Example",
    Value = Valdya.Config.Example,
    Callback = Valdya.Functions.setExample,
})

Valdya.Tabs.Main:Select()
