local env = getgenv()

local old = env.Valdya
if old then
    for _, connection in old.Connections or {} do
        connection:Disconnect()
    end
    if old.Window then
        pcall(function() old.Window:Destroy() end)
    end
end

local WINDUI_VERSION = "1.6.66"
local WINDUI_URL = `https://github.com/Footagesus/WindUI/releases/download/{WINDUI_VERSION}/main.lua`

local loaded, UI = pcall(function()
    return loadstring(game:HttpGet(WINDUI_URL))()
end)

if not loaded or not UI then
    error(`WindUI couldn't load: {UI}`)
end

local BASE_RAW = "https://raw.githubusercontent.com/Griiem/Valdya/refs/heads/main/"

local SupportedGames = {
    [10763804431] = {
        name = "Beyond Volleyball League",
        url = BASE_RAW .. "Games/Beyond%20Volleyball%20League/loader.luau",
    },
    [9534705677] = {
        name = "Sniper Arena",
        url = BASE_RAW .. "Games/Sniper%20Arena/loader.luau",
    },
    [4603394465] = {
        name = "Strike Force",
        url = BASE_RAW .. "Games/Strike%20Force/loader.luau"
    }
}

local currentGame = SupportedGames[game.GameId]

if not currentGame then
    print(`Game is not supported: {game.GameId}`)
    UI:Notify({
        Title = "Game is not supported",
        Content = `Game Id: {game.GameId}`,
        Icon = "circle-x",
        Duration = 3,
    })
    return
end

env.Valdya = {
    windUI = UI,
    Window = nil,
    Tabs = {},
    Config = {},
    Functions = {},
    Connections = {},
}
local Valdya = env.Valdya

Valdya.Window = UI:CreateWindow({
    Title = "Valdya",
    Icon = "rose",
    Author = nil,
    Folder = "Valdya",
    Size = UDim2.fromScale(.15, .267),
    Transparent = true,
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
    Theme = "Mellowsi",
})

do
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")

	local gui = Instance.new("ScreenGui")
	gui.Name = "ValdyaMouse"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")

	local modalButton = Instance.new("TextButton") -- Modal = true libera o mouse
	modalButton.Size = UDim2.fromOffset(0, 0)
	modalButton.BackgroundTransparency = 1
	modalButton.Text = ""
	modalButton.Modal = true
	modalButton.Visible = false
	modalButton.Parent = gui

	local saved, isOpen, BIND = nil, false, "Valdya_MouseUnlock"

	local function setMouse(open)
		if open == isOpen then return end
		isOpen = open
		if open then
			saved = { Behavior = UserInputService.MouseBehavior, Icon = UserInputService.MouseIconEnabled }
			modalButton.Visible = true
			RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value + 1, function()
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				UserInputService.MouseIconEnabled = true
			end)
		else
			pcall(function() RunService:UnbindFromRenderStep(BIND) end)
			modalButton.Visible = false
			if saved then
				UserInputService.MouseIconEnabled = saved.Icon
				UserInputService.MouseBehavior = saved.Behavior
				saved = nil
			end
		end
	end

	Valdya.Functions.SetMenuMouse = setMouse
	pcall(function() Valdya.Window:OnOpen(function() setMouse(true) end) end)
	pcall(function() Valdya.Window:OnClose(function() setMouse(false) end) end)

	table.insert(Valdya.Connections, RunService.Heartbeat:Connect(function()
		local closed = Valdya.Window.Closed
		if type(closed) == "boolean" and (not closed) ~= isOpen then setMouse(not closed) end
	end))

	setMouse(true)
	table.insert(Valdya.Connections, { Disconnect = function() setMouse(false); gui:Destroy() end })
end

local VersionTag = Valdya.Window:Tag({
    Title = "v0.0.1",
    Icon = "code",
    Color = Color3.fromRGB(255, 200, 0),
    Radius = 7.67,
    Border = true,
})

--\\

Valdya.currentGame = currentGame

local ok, err = pcall(function()
    local chunk = assert(loadstring(game:HttpGet(currentGame.url)))
    chunk()
end)

if not ok then
    warn(`[Valdya] failed to load {currentGame.name}: {err}`)
    UI:Notify({
        Title = "Failed to load",
        Content = currentGame.name,
        Icon = "circle-x",
        Duration = 5,
    })
end

Valdya.Tabs.Settings = Valdya.Window:Tab({
    Title = "Settings",
    Icon = "cog",
    ShowTabTitle = true,
})
