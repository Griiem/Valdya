-- Functions/Skins.luau
-- Skin unlocker (port do script original) com entrega ESCALONADA:
--   em vez de despejar todas as skins de uma vez no inventario (o que bugava a UI),
--   libera uma por vez, com um delay configuravel (Settings.SkinDelay, em ms).
--
-- Como funciona:
--   * "takeover" dos eventos do servidor (InventoryWasUpdated, LoadoutEquipmentUpdated, ...):
--     os callbacks originais do jogo sao desativados e chamados por nos, com os dados alterados;
--   * hooks em FireServer interceptam equipar/comprar uma skin falsa (UUID "UNLOCK-n");
--   * as skins equipadas sao salvas na config (Serialize) e restauradas no proximo uso.
--
-- Requer executor com: getconnections, firesignal, setthreadidentity, getthreadidentity,
-- hookfunction, hookmetamethod, newcclosure, getnamecallmethod.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils

local LocalPlayer = Players.LocalPlayer
local USER_KEY = tostring(LocalPlayer.UserId)
local env = getgenv()

local Skins = {}
Skins.Ready = false
Skins.Enabled = false
Skins.Revealed = 0

local PlayerData, SkinHolder, EquipmentModules
local InventoryWasUpdated, ChangeLoadoutEquipment, BuyMenuPurchase
local LoadoutEquipmentUpdated, AnyLoadoutEquipmentUpdated, EquipmentUpdate

local Items = {}
local ItemsByUuid = {}
local ItemsByKey = {}
local Overrides = {} -- [Team][Section][Slot] = Item

local RealInventory = {}
local RealLoadout = {}
local Refreshing = false
local DisabledConnections = {}
local Token = 0

-- ===== utilidades =====

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

local function notify(content, duration)
	Utils.notify("Skin Changer", content, duration or 3)
end

function Skins.Supported()
	return getconnections ~= nil and firesignal ~= nil and setthreadidentity ~= nil
		and getthreadidentity ~= nil and hookfunction ~= nil and hookmetamethod ~= nil
		and newcclosure ~= nil and getnamecallmethod ~= nil
end

-- ===== overrides =====

local function applyOverrides(loadout)
	if type(loadout) ~= "table" then
		return loadout
	end

	for team, sections in Overrides do
		local teamLoadout = loadout[team]
		if type(teamLoadout) ~= "table" then
			continue
		end

		for section, slots in sections do
			local container
			if section == "Other" or section == "Equipped" then
				container = teamLoadout.Equipped
			else
				container = teamLoadout.BuyMenu and teamLoadout.BuyMenu[section]
			end

			if type(container) ~= "table" then
				continue
			end

			for slot, item in slots do
				container[slot] = { item.UUID }
			end
		end
	end

	return loadout
end

local function findOverride(name)
	local team = (name == "CTKnife" and "CT") or (name == "TKnife" and "T")

	if team then
		return Overrides[team] and Overrides[team].Other and Overrides[team].Other.Knife
	end

	for _, sections in Overrides do
		for _, slots in sections do
			for _, item in slots do
				if item.WeaponName == name then
					return item
				end
			end
		end
	end
	return nil
end

-- ===== refresh: reenvia os dados para a UI do jogo =====

local function refresh(clearFirst)
	Refreshing = true
	local identity = getthreadidentity()
	setthreadidentity(2)

	if clearFirst then
		firesignal(InventoryWasUpdated.OnClientEvent, {})
	end
	firesignal(InventoryWasUpdated.OnClientEvent, RealInventory)
	firesignal(LoadoutEquipmentUpdated.OnClientEvent, RealLoadout)
	firesignal(AnyLoadoutEquipmentUpdated.OnClientEvent, LocalPlayer, RealLoadout)

	setthreadidentity(identity)
	Refreshing = false
end

-- ===== takeover dos eventos do servidor =====

local function takeover(signal, transform)
	local callbacks = {}

	for _, connection in getconnections(signal) do
		if connection.Function then
			table.insert(callbacks, connection.Function)
			connection:Disable()
			table.insert(DisabledConnections, connection)
		end
	end

	local ours = signal:Connect(function(...)
		local args = table.pack(transform(...))
		local identity = getthreadidentity()

		setthreadidentity(2)
		for _, callback in callbacks do
			task.spawn(callback, table.unpack(args, 1, args.n))
		end
		setthreadidentity(identity)
	end)

	table.insert(Valdya.Connections, ours)
end

local function installTakeovers()
	-- inventario: servidor + skins liberadas ate agora (Revealed)
	takeover(InventoryWasUpdated.OnClientEvent, function(serverInventory)
		if type(serverInventory) == "table" and not Refreshing and next(serverInventory) ~= nil then
			RealInventory = serverInventory
		end

		local inventory = {}
		local seen = {}

		local function add(list)
			for _, entry in list do
				if type(entry) == "table" and entry.WeaponName and entry.SkinName then
					local key = `{entry.WeaponName}|{entry.SkinName}`
					if not seen[key] then
						seen[key] = true
						table.insert(inventory, entry)
					end
				end
			end
		end

		add(serverInventory or {})
		if Skins.Enabled then
			for i = 1, math.min(Skins.Revealed, #Items) do
				add({ Items[i] })
			end
		end

		PlayerData.GetInventory = inventory
		if PlayerData.GetAllInventory then
			PlayerData.GetAllInventory[USER_KEY] = inventory
		end

		return inventory
	end)

	-- loadout proprio
	takeover(LoadoutEquipmentUpdated.OnClientEvent, function(loadout)
		if type(loadout) == "table" and not Refreshing then
			RealLoadout = loadout
		end

		local result = loadout
		if Skins.Enabled then
			result = applyOverrides(copy(loadout))
		end

		PlayerData.GetLoadout = result
		if PlayerData.GetAllLoadout then
			PlayerData.GetAllLoadout[USER_KEY] = result
		end

		return result
	end)

	-- loadout de qualquer jogador (so alteramos o nosso)
	takeover(AnyLoadoutEquipmentUpdated.OnClientEvent, function(player, loadout)
		if player == LocalPlayer and Skins.Enabled then
			return player, applyOverrides(copy(loadout))
		end
		return player, loadout
	end)

	-- equipamento na mao: troca nome/skin do que o jogador segura
	takeover(EquipmentUpdate.OnClientEvent, function(player, data, ...)
		if not Skins.Enabled or player ~= LocalPlayer or type(data) ~= "table" or type(data.Equipment) ~= "table" then
			return player, data, ...
		end

		for _, entry in data.Equipment do
			local item = type(entry) == "table" and entry.Name and findOverride(entry.Name)
			if item then
				entry.Name = item.WeaponName
				entry.Skin = item.SkinName
				entry.PatternNumber = item.PatternNumber
			end
		end

		return player, data, ...
	end)
end

-- ===== interceptacao de FireServer =====
-- retorna: block (true = nao envia ao servidor), arguments (tabela com os argumentos trocados)

function Skins.Intercept(remote, ...)
	if not Skins.Ready or not Skins.Enabled then
		return nil
	end

	local team, section, slot, item = ...

	if remote == ChangeLoadoutEquipment and type(item) == "table" and ItemsByUuid[item.UUID] then
		Overrides[team] = Overrides[team] or {}
		Overrides[team][section] = Overrides[team][section] or {}
		Overrides[team][section][slot] = ItemsByUuid[item.UUID]

		task.defer(refresh, false)
		return true
	end

	if remote == BuyMenuPurchase and type(team) == "table" and ItemsByUuid[team[1]] then
		local arguments = table.pack(...)
		arguments[1] = ItemsByUuid[team[1]].WeaponName
		return false, arguments
	end

	return nil
end

-- os hooks sao instalados uma unica vez por sessao do executor e chamam sempre o modulo atual
local function installHooks()
	if env.ValdyaSkinHooks then
		return
	end
	env.ValdyaSkinHooks = true

	local function dispatch(remote, ...)
		local V = getgenv().Valdya
		local skins = V and V.Functions and V.Functions.Skins
		if skins and skins.Intercept then
			return skins.Intercept(remote, ...)
		end
		return nil
	end

	local oldFire
	oldFire = hookfunction(ChangeLoadoutEquipment.FireServer, newcclosure(function(remote, ...)
		local block, arguments = dispatch(remote, ...)
		if block then
			return
		end
		if arguments then
			return oldFire(remote, table.unpack(arguments, 1, arguments.n))
		end
		return oldFire(remote, ...)
	end))

	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(remote, ...)
		if getnamecallmethod() == "FireServer" then
			local block, arguments = dispatch(remote, ...)
			if block then
				return
			end
			if arguments then
				return oldNamecall(remote, table.unpack(arguments, 1, arguments.n))
			end
		end
		return oldNamecall(remote, ...)
	end))
end

-- ===== inicializacao (so na primeira vez que o usuario liga o unlock) =====

local function buildItems()
	local list = {}
	local seen = {}
	local pools = { SkinHolder }

	local any = SkinHolder.RNG_Any
	if type(any) == "table" then
		if type(any.RNG_Knife) == "table" then
			table.insert(pools, any.RNG_Knife)
		end
		if type(any.RNG_Glove) == "table" then
			table.insert(pools, any.RNG_Glove)
		end
	end

	for _, pool in pools do
		for _, skin in pool do
			if type(skin) ~= "table" or not skin.WeaponName or not skin.SkinName or skin.SkinName == "Stock" then
				continue
			end

			local key = `{skin.WeaponName}|{skin.SkinName}`
			if seen[key] or not EquipmentModules:FindFirstChild(skin.WeaponName) then
				continue
			end
			seen[key] = true

			table.insert(list, {
				WeaponName = skin.WeaponName,
				SkinName = skin.SkinName,
				Rarity = skin.SkinRarity or "Common",
				BaseValue = skin.SkinBaseValue or 0,
				Tradeable = false,
				PatternNumber = "1",
				IsStatTrack = false,
			})
		end
	end

	-- ordem fixa: UUIDs estaveis entre execucoes e liberacao agrupada por arma
	table.sort(list, function(a, b)
		if a.WeaponName ~= b.WeaponName then
			return a.WeaponName < b.WeaponName
		end
		return a.SkinName < b.SkinName
	end)

	for index, item in list do
		item.UUID = `UNLOCK-{index}`
		Items[index] = item
		ItemsByUuid[item.UUID] = item
		ItemsByKey[`{item.WeaponName}|{item.SkinName}`] = item
	end
end

local function restoreSaved()
	if type(S.SkinData) ~= "string" or S.SkinData == "" then
		return
	end

	local ok, list = pcall(function()
		return HttpService:JSONDecode(S.SkinData)
	end)
	if not ok or type(list) ~= "table" then
		return
	end

	for _, entry in list do
		local item = ItemsByKey[`{entry.Weapon}|{entry.Skin}`]
		if item and entry.Team and entry.Section ~= nil and entry.Slot ~= nil then
			Overrides[entry.Team] = Overrides[entry.Team] or {}
			Overrides[entry.Team][entry.Section] = Overrides[entry.Team][entry.Section] or {}
			Overrides[entry.Team][entry.Section][entry.Slot] = item
		end
	end
end

function Skins.Init()
	if Skins.Ready then
		return true
	end
	if not Skins.Supported() then
		return false, "Your executor is missing functions this feature needs."
	end

	local ok, err = pcall(function()
		local initializer = ReplicatedFirst:WaitForChild("ClientInitializer", 10)
		PlayerData = require(initializer.ClientProcesses:WaitForChild("GetInitialPlayerData", 10))

		local storage = ReplicatedStorage:WaitForChild("Storage", 10)
		SkinHolder = require(storage.Skins:WaitForChild("SkinHolder", 10))
		EquipmentModules = storage:WaitForChild("EquipmentAssets", 10):WaitForChild("EquipmentModules", 10)

		local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
		local remoteEvents = remotes:WaitForChild("RemoteEvents", 10)
		local serverEvents = remotes:WaitForChild("ServerUpdateEvents", 10)

		InventoryWasUpdated = remoteEvents:WaitForChild("InventoryWasUpdated", 10)
		ChangeLoadoutEquipment = remoteEvents:WaitForChild("ChangeLoadoutEquipment", 10)
		BuyMenuPurchase = remoteEvents:WaitForChild("BuyMenuPurchase", 10)

		LoadoutEquipmentUpdated = serverEvents:WaitForChild("LoadoutEquipmentUpdated", 10)
		AnyLoadoutEquipmentUpdated = serverEvents:WaitForChild("AnyLoadoutEquipmentUpdated", 10)
		EquipmentUpdate = serverEvents:WaitForChild("EquipmentUpdate", 10)
	end)
	if not ok then
		return false, tostring(err)
	end

	-- dados reais atuais, antes de qualquer alteracao nossa
	RealInventory = copy(PlayerData.GetInventory or {})
	RealLoadout = copy(PlayerData.GetLoadout or {})

	buildItems()
	restoreSaved()
	installTakeovers()
	installHooks()

	-- ao descarregar: reativa os callbacks originais do jogo e para a liberacao
	Utils.cleanup(function()
		Token += 1
		Skins.Enabled = false
		Skins.Revealed = 0
		for _, connection in DisabledConnections do
			pcall(function()
				connection:Enable()
			end)
		end
		table.clear(DisabledConnections)
		Skins.Ready = false
	end)

	Skins.Ready = true
	return true
end

-- ===== liga / desliga =====

function Skins.SetEnabled(state)
	if state then
		local ok, err = Skins.Init()
		if not ok then
			S.SkinUnlock = false
			Utils.refreshElements()
			notify(`Could not start: {err}`, 5)
			return
		end

		Skins.Enabled = true
		Token += 1
		local mine = Token

		task.spawn(function()
			local total = #Items
			local delay = math.max(S.SkinDelay, 0) / 1000

			Skins.Revealed = 0
			refresh(true)
			notify(`Unlocking {total} skins (about {math.ceil(total * delay)}s)...`)

			for i = 1, total do
				if Token ~= mine or not Skins.Enabled then
					return
				end
				Skins.Revealed = i
				refresh(false)
				task.wait(delay)
			end

			notify(`{total} skins unlocked.`)
		end)
	else
		Token += 1
		Skins.Enabled = false
		Skins.Revealed = 0
		if Skins.Ready then
			refresh(true) -- volta ao inventario real
		end
	end
end

-- recomeca a liberacao (util se o inventario ficar estranho)
function Skins.Restart()
	if S.SkinUnlock then
		Skins.SetEnabled(false)
		task.wait(0.3)
		Skins.SetEnabled(true)
	end
end

-- ===== salvar skins equipadas =====

function Skins.Serialize()
	if not Skins.Ready then
		return S.SkinData or ""
	end

	local list = {}
	for team, sections in Overrides do
		for section, slots in sections do
			for slot, item in slots do
				table.insert(list, {
					Team = team,
					Section = section,
					Slot = slot,
					Weapon = item.WeaponName,
					Skin = item.SkinName,
				})
			end
		end
	end

	local ok, json = pcall(function()
		return HttpService:JSONEncode(list)
	end)
	return ok and json or (S.SkinData or "")
end

return Skins
