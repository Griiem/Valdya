local windUI_version = "1.6.66"
local windUI_url = "https://github.com/Footagesus/WindUI/releases/download/" .. windUI_version .. "/main.lua"

getgenv().Valdya = {
    windUI = {},
    Window = nil,

    Tabs = {},
    Config = {},
    Functions = {},
    Connections = {},
} 


local loaded, WindUI = pcall(function ()
    getgenv().Valdya.windUI = loadstring(game:HttpGet(windUI_url))()
    return getgenv().Valdya.windUI
end)

if not loaded or not WindUI then
    error(`wind ui coundt load: {tostring(WindUI)}`)
end

local Valdya = getgenv().Valdya
local UI = Valdya.windUI

Valdya.git_urls = {
    base = "https://github.com/Griiem/Valdya",
    loader = "https://raw.githubusercontent.com/Griiem/Valdya/refs/heads/main/loader.luau",
    games = "https://github.com/Griiem/Valdya/tree/main/Games",

    games_urls = {
        BloxStrike = "https://github.com/Griiem/Valdya/tree/main/Games/BloxStrike"
    }
    
}

Valdya.Window = UI:CreateWindow({
    Title = "Valdya",
    Icon = "rose",
    Author = nil,
    Folder = "Valdya",
    Size = UDim2.fromScale(.15, .267),
    Transparent = .5,
    Resizable = true,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    Radius = 7.67,
    ToggleKey = Enum.KeyCode.RightControl,
    Acrylic = true,
    HidePanelBackground = true,
    AutoScale = true,
    OpenButton = {
        Title = "Valdya",
        Icon = "",
        CornerRadius = UDim.new(0,16),
        StrokeThickness = 1.2,
        Color = ColorSequence.new(
        Color3.fromHex("#991b1b"), 
        Color3.fromHex("#450a0a")
        ),
        OnlyMobile = true,
        Enabled = true,
        Draggable = true,
    },
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
           UI:Popup({
            Title = "User Notify",
            Content = "This feature is being developed.",
            Buttons = {
                {
                    Title = "Ok",
                    Callback = function() end
                }
            }
            }) 
        end
    },

    Theme = "Crimson",
})

local VersionTag = Valdya.Window:Tag({
    Title = "v0.0.1",
    Icon = "code",
    Color = Color3.fromRGB(255, 200, 0),
    Radius = 7.67,
    Border = true,
})

--

Valdya.SupportedGames = {
    ["Beyond Volleyball League"] = {
        name = "Beyond Volleyball League",
        id = 104505597931201
    }
}
