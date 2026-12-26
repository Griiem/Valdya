-- Functions/Loop.luau
-- Loop principal (render step): orquestra os módulos na ordem certa a cada frame.

local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local State = Valdya.State
local Utils = F.Utils
local Adapter = F.Adapter
local Targeting = F.Targeting
local Recoil = F.Recoil
local Aim = F.Aim
local Visuals = F.Visuals

local Loop = {}

function Loop.Start()
	Adapter.Scan()

	-- movimento do mouse (usado pelo anti-recoil para separar o que é seu do que é recoil)
	Utils.connect(UserInputService.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			State.MouseDX += input.Delta.X
			State.MouseDY += input.Delta.Y
		end
	end)

	-- atalho do Insta Flick
	Utils.connect(UserInputService.InputBegan, function(input, gameProcessed)
		if gameProcessed or UserInputService:GetFocusedTextBox() then return end
		if Utils.inputMatches(input, S.FlickKey) then
			S.InstaFlick = not S.InstaFlick
			Utils.refreshElements()
			Utils.notify("Insta Flick", S.InstaFlick and "Enabled" or "Disabled", 1.5)
		end
	end)

	Utils.bindRender("Valdya_Main", Enum.RenderPriority.Last.Value, function(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end

		local now = os.clock()

		Visuals.UpdateFOV(cam)

		-- tarefas leves, a cada 0.25s
		if now - State.LastScan >= 0.25 then
			State.LastScan = now
			Utils.syncKeybinds()
			Adapter.Scan()

			local measured = Utils.readPingMs()
			if measured > 0 then
				if State.Ping == 0 then
					State.Ping = measured
				else
					State.Ping = State.Ping * 0.7 + measured * 0.3
				end
			end

			Targeting.Prune()
			Visuals.Sync()
		end

		if S.PingComp then
			Targeting.UpdateTracks(now)
		end

		local typing = UserInputService:GetFocusedTextBox() ~= nil

		local firing = Utils.isKeyDown(S.FireKey) and not typing
		if firing and not State.WasFiring then
			State.SprayStart = now
		end
		State.WasFiring = firing
		if firing then
			State.LastFireTime = now
		end

		Recoil.Step(cam, now, dt, firing)

		local userSpeed = 0
		if State.LastLook then
			local d = math.clamp(State.LastLook:Dot(cam.CFrame.LookVector), -1, 1)
			userSpeed = math.deg(math.acos(d)) / math.max(dt, 1 / 240)
		end

		local targetModel, markerPos = Aim.Step(cam, dt, now, userSpeed, firing, typing)

		F.Silent.Update()
		targetModel = targetModel or State.SilentModel

		Visuals.Update(cam, targetModel, markerPos)

		State.MouseDX = 0
		State.MouseDY = 0

		local look = cam.CFrame.LookVector
		State.LastPitch, State.LastYaw = Utils.getAngles(look)
		State.LastLook = look
	end)
end

return Loop
