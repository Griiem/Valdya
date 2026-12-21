local Valdya = getgenv().Valdya
if not Valdya or not Valdya.Window then
    error("[Valdya] run the main loader first")
end

local BASE = "https://raw.githubusercontent.com/Griiem/Valdya/refs/heads/main/Games/Sniper%20Arena/tabs/"

local TabFiles = {
    "player.luau",
}

local Loaded, Failed = {}, {}

for _, fileName in ipairs(TabFiles) do
    local ok, err = pcall(function()
        local source = game:HttpGet(BASE .. fileName)
        assert(source:match("%S"), "empty file")
        local chunk = assert(loadstring(source, "=" .. fileName))
        chunk()
    end)

    if ok then
        table.insert(Loaded, fileName)
    else
        table.insert(Failed, fileName)
        warn(`[Valdya] failed to load tab {fileName}: {err}`)
    end
end

Valdya.windUI:Notify({
    Title = "Valdya - Sniper Arena",
    Content = `Tabs loaded: {#Loaded}/{#TabFiles}` .. (#Failed > 0 and `\nFailed: {table.concat(Failed, ", ")}` or ""),
    Icon = #Failed > 0 and "circle-x" or "check",
    Duration = 4,
})
