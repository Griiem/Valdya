-- Functions/Utils.luau
-- Funções genéricas: teclas, ângulos, conexões (com limpeza automática) e helpers de interface.

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Stats = game:GetService("Stats")

local Valdya = getgenv().Valdya
local LocalPlayer = Players.LocalPlayer

local Utils = {}

-- ===== teclas =====

function Utils.isMouseName(name)
	return name == "MouseButton1" or name == "MouseButton2" or name == "MouseButton3"
end

function Utils.getKeyCode(name)
	if type(name) ~= "string" then return nil end
	local ok, value = pcall(function()
		return Enum.KeyCode[name]
	end)
	if ok then return value end
	return nil
end

function Utils.isValidKey(name)
	return type(name) == "string" and (Utils.isMouseName(name) or Utils.getKeyCode(name) ~= nil)
end

function Utils.isKeyDown(name)
	if Utils.isMouseName(name) then
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType[name])
	end
	local kc = Utils.getKeyCode(name)
	return kc ~= nil and UserInputService:IsKeyDown(kc)
end

function Utils.inputMatches(input, name)
	if Utils.isMouseName(name) then
		return input.UserInputType.Name == name
	end
	return input.KeyCode.Name == name
end

function Utils.optionToString(opt)
	if type(opt) == "table" then
		return tostring(opt.Title or opt.Name or opt[1])
	end
	return tostring(opt)
end

-- ===== matemática =====

function Utils.getAngles(look)
	return math.asin(math.clamp(look.Y, -1, 1)), math.atan2(-look.X, -look.Z)
end

function Utils.wrapAngle(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

function Utils.readPingMs()
	local ok, value = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(value) == "number" and value > 0 then
		return value
	end
	local ok2, value2 = pcall(function()
		return LocalPlayer:GetNetworkPing() * 1000
	end)
	if ok2 and type(value2) == "number" and value2 > 0 then
		return value2
	end
	return 0
end

-- ===== conexões (o loader principal chama :Disconnect() em tudo ao reexecutar) =====

function Utils.cleanup(fn)
	table.insert(Valdya.Connections, { Disconnect = fn })
end

function Utils.connect(signal, fn)
	local connection = signal:Connect(fn)
	table.insert(Valdya.Connections, connection)
	return connection
end

function Utils.bindRender(name, priority, fn)
	pcall(function()
		RunService:UnbindFromRenderStep(name)
	end)
	RunService:BindToRenderStep(name, priority, fn)
	Utils.cleanup(function()
		pcall(function()
			RunService:UnbindFromRenderStep(name)
		end)
	end)
end

function Utils.notify(title, content, duration)
	Valdya.windUI:Notify({
		Title = title,
		Content = content,
		Duration = duration or 2,
	})
end

-- ===== helpers de interface =====

local KeybindRefs = {}
local ElementRefs = {}
local Refreshing = false

function Utils.addKeybind(tab, title, desc, key)
	local S = Valdya.Config
	local obj = tab:Keybind({
		Title = title,
		Desc = desc,
		Value = S[key],
		Callback = function(v)
			local name = Utils.optionToString(v)
			if Utils.isValidKey(name) and S[key] ~= name then
				S[key] = name
			end
		end,
	})
	table.insert(KeybindRefs, { Obj = obj, Key = key })
	return obj
end

function Utils.syncKeybinds()
	local S = Valdya.Config
	for _, ref in KeybindRefs do
		local v = ref.Obj and ref.Obj.Value
		if type(v) == "string" and v ~= S[ref.Key] and Utils.isValidKey(v) then
			S[ref.Key] = v
		end
	end
end

function Utils.toggle(tab, title, key, desc, onChange)
	local S = Valdya.Config
	local obj = tab:Toggle({
		Title = title,
		Desc = desc,
		Value = S[key],
		Callback = function(state)
			if Refreshing then return end
			S[key] = state
			if onChange then onChange(state) end
		end,
	})
	ElementRefs[key] = obj
	return obj
end

function Utils.slider(tab, title, key, min, max, step, desc, onChange)
	local S = Valdya.Config
	local obj = tab:Slider({
		Title = title,
		Desc = desc,
		Step = step,
		Value = { Min = min, Max = max, Default = S[key] },
		Callback = function(value)
			if Refreshing then return end
			S[key] = value
			if onChange then onChange(value) end
		end,
	})
	ElementRefs[key] = obj
	return obj
end

function Utils.dropdown(tab, title, key, values, desc)
	local S = Valdya.Config
	return tab:Dropdown({
		Title = title,
		Desc = desc,
		Values = values,
		Value = S[key],
		Callback = function(opt)
			local name = Utils.optionToString(opt)
			if table.find(values, name) then
				S[key] = name
			end
		end,
	})
end

function Utils.color(tab, title, key, desc, onChange)
	local S = Valdya.Config
	return tab:Colorpicker({
		Title = title,
		Desc = desc,
		Default = S[key],
		Callback = function(color)
			S[key] = color
			if onChange then onChange(color) end
		end,
	})
end

-- duas colunas lado a lado (HStack com dois VStacks). Se a versão do WindUI não suportar,
-- devolve o próprio pai nas duas posições (tudo empilhado, sem quebrar).
function Utils.columns(parent)
	local ok, left, right = pcall(function()
		local row = parent:HStack()
		return row:VStack(), row:VStack()
	end)
	if ok and left and right then
		return left, right
	end
	return parent, parent
end

-- atualiza os toggles/sliders na tela quando o código muda as settings (ex.: Rage Mode)
function Utils.refreshElements()
	local S = Valdya.Config
	Refreshing = true
	for key, obj in ElementRefs do
		pcall(function()
			obj:Set(S[key])
		end)
	end
	Refreshing = false
end

return Utils
