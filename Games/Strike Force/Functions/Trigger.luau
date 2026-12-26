-- Functions/Trigger.luau
-- Triggerbot: atira sozinho quando a mira está em cima de um inimigo vivo.
-- Precisa de mouse1press (segura) ou mouse1click (cliques repetidos) no executor.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils
local Adapter = F.Adapter

local Trigger = {}

local Params = RaycastParams.new()
Params.FilterType = Enum.RaycastFilterType.Exclude
Params.IgnoreWater = true

local Held = false
local Since = 0
local LastClick = 0

function Trigger.Supported()
	return mouse1press ~= nil or mouse1click ~= nil
end

local function release()
	if Held then
		Held = false
		pcall(function()
			if mouse1release then
				mouse1release()
			end
		end)
	end
end

local function update()
	if not S.TriggerBot or UserInputService:GetFocusedTextBox() or not Adapter.IsLocalAlive() then
		release()
		Since = 0
		return
	end

	local cam = workspace.CurrentCamera
	if not cam then return end

	local ignore = { cam }
	local me = Adapter.GetLocalCharacter()
	if me then
		table.insert(ignore, me)
	end
	Params.FilterDescendantsInstances = ignore

	local distance = F.Aim.GetPreset().MaxDistance
	local result = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * distance, Params)

	local onEnemy = false
	if result then
		local model = Adapter.GetModelFromPart(result.Instance)
		onEnemy = model ~= nil and Adapter.IsEnemy(model) and Adapter.IsAlive(model)
	end

	local now = os.clock()
	if onEnemy then
		if Since == 0 then
			Since = now
		end
		if now - Since >= S.TriggerDelay then
			pcall(function()
				if mouse1press then
					if not Held then
						Held = true
						mouse1press()
					end
				elseif mouse1click and now - LastClick >= 0.08 then
					LastClick = now
					mouse1click()
				end
			end)
		end
	else
		Since = 0
		release()
	end
end

function Trigger.Start()
	Utils.connect(RunService.Heartbeat, update)
	Utils.cleanup(release)
end

return Trigger
