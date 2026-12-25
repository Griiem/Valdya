-- Features/Player.luau
-- Third Person, FOV da câmera, Speed, Jump Power, Infinite Jump, Noclip e Fly.
-- Tudo que é alterado é restaurado ao desligar e ao descarregar o script.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Valdya = getgenv().Valdya
local Game = Valdya.Game
local S = Valdya.Config
local Utils = Game.Utils
local Adapter = Game.Adapter

local LocalPlayer = Players.LocalPlayer

local Player = {}

local Orig = {
	WalkSpeed = nil,
	Jump = nil,
	FOV = nil,
	MinZoom = 0.5,
	MaxZoom = 128,
	CamMode = Enum.CameraMode.Classic,
	ZoomSaved = false,
}
local NoclipParts = {}

local TPParams = RaycastParams.new()
TPParams.FilterType = Enum.RaycastFilterType.Exclude
TPParams.IgnoreWater = true

-- ===== câmera =====

local function restoreZoom()
	if Orig.ZoomSaved then
		pcall(function()
			LocalPlayer.CameraMaxZoomDistance = Orig.MaxZoom
			LocalPlayer.CameraMinZoomDistance = Orig.MinZoom
			LocalPlayer.CameraMode = Orig.CamMode
		end)
		Orig.ZoomSaved = false
	end
end

local function setZoom(d)
	pcall(function()
		if d >= LocalPlayer.CameraMaxZoomDistance then
			LocalPlayer.CameraMaxZoomDistance = d
			LocalPlayer.CameraMinZoomDistance = d
		else
			LocalPlayer.CameraMinZoomDistance = d
			LocalPlayer.CameraMaxZoomDistance = d
		end
	end)
end

-- roda logo depois do script de câmera do jogo e antes do aimbot
local function updateCamera()
	local cam = workspace.CurrentCamera
	if not cam then return end

	if S.CamFOVEnabled then
		if Orig.FOV == nil then
			Orig.FOV = cam.FieldOfView
		end
		cam.FieldOfView = S.CamFOV
	elseif Orig.FOV ~= nil then
		cam.FieldOfView = Orig.FOV
		Orig.FOV = nil
	end

	if not S.ThirdPerson then
		restoreZoom()
		return
	end

	local char = Adapter.GetLocalCharacter()

	-- mostra o corpo (jogos em primeira pessoa costumam esconder)
	if char then
		for _, part in char:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0
			end
		end
	end

	if S.ThirdPersonMode == "Roblox" then
		if not Orig.ZoomSaved then
			Orig.MinZoom = LocalPlayer.CameraMinZoomDistance
			Orig.MaxZoom = LocalPlayer.CameraMaxZoomDistance
			Orig.CamMode = LocalPlayer.CameraMode
			Orig.ZoomSaved = true
		end
		pcall(function()
			LocalPlayer.CameraMode = Enum.CameraMode.Classic
		end)
		setZoom(S.ThirdPersonDistance)
	else
		-- Offset: afasta a câmera para trás (para jogos com câmera própria)
		restoreZoom()
		local look = cam.CFrame.LookVector
		local origin = cam.CFrame.Position
		local d = S.ThirdPersonDistance

		local ignore = { cam }
		if char then
			table.insert(ignore, char)
		end
		TPParams.FilterDescendantsInstances = ignore

		local hit = workspace:Raycast(origin, -look * d, TPParams)
		if hit then
			d = math.max(hit.Distance - 0.5, 0.5)
		end
		cam.CFrame = cam.CFrame * CFrame.new(0, 0, d)
	end
end

-- ===== personagem =====

local function updateCharacter()
	local hum = Adapter.GetLocalHumanoid()
	if not hum or hum.Health <= 0 then return end

	if S.SpeedEnabled then
		if Orig.WalkSpeed == nil then
			Orig.WalkSpeed = hum.WalkSpeed
		end
		hum.WalkSpeed = S.SpeedValue
	elseif Orig.WalkSpeed ~= nil then
		hum.WalkSpeed = Orig.WalkSpeed
		Orig.WalkSpeed = nil
	end

	if S.JumpEnabled then
		if Orig.Jump == nil then
			Orig.Jump = { hum.UseJumpPower, hum.JumpPower, hum.JumpHeight }
		end
		hum.UseJumpPower = true
		hum.JumpPower = S.JumpPower
	elseif Orig.Jump ~= nil then
		hum.UseJumpPower = Orig.Jump[1]
		hum.JumpPower = Orig.Jump[2]
		hum.JumpHeight = Orig.Jump[3]
		Orig.Jump = nil
	end
end

local function updateFly()
	if not S.Fly then return end
	if UserInputService:GetFocusedTextBox() then return end

	local hum = Adapter.GetLocalHumanoid()
	local root = Adapter.GetLocalRoot()
	local cam = workspace.CurrentCamera
	if not root or not cam or (hum and hum.Health <= 0) then return end

	local cf = cam.CFrame
	local dir = Vector3.zero
	if Utils.isKeyDown(S.MoveForwardKey) then dir += cf.LookVector end
	if Utils.isKeyDown(S.MoveBackKey) then dir -= cf.LookVector end
	if Utils.isKeyDown(S.MoveRightKey) then dir += cf.RightVector end
	if Utils.isKeyDown(S.MoveLeftKey) then dir -= cf.RightVector end
	if Utils.isKeyDown("Space") then dir += Vector3.new(0, 1, 0) end
	if Utils.isKeyDown("LeftControl") then dir -= Vector3.new(0, 1, 0) end

	if dir.Magnitude > 0 then
		dir = dir.Unit * S.FlySpeed
	end
	root.AssemblyLinearVelocity = dir
end

local function updateNoclip()
	local char = Adapter.GetLocalCharacter()
	if S.Noclip and char then
		for _, part in char:GetDescendants() do
			if part:IsA("BasePart") then
				if NoclipParts[part] == nil then
					NoclipParts[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	elseif next(NoclipParts) ~= nil then
		for part, was in NoclipParts do
			if part.Parent then
				part.CanCollide = was
			end
		end
		table.clear(NoclipParts)
	end
end

local function restoreAll()
	restoreZoom()

	local cam = workspace.CurrentCamera
	if cam and Orig.FOV ~= nil then
		cam.FieldOfView = Orig.FOV
		Orig.FOV = nil
	end

	local hum = Adapter.GetLocalHumanoid()
	if hum then
		if Orig.WalkSpeed ~= nil then
			hum.WalkSpeed = Orig.WalkSpeed
		end
		if Orig.Jump ~= nil then
			hum.UseJumpPower = Orig.Jump[1]
			hum.JumpPower = Orig.Jump[2]
			hum.JumpHeight = Orig.Jump[3]
		end
	end
	Orig.WalkSpeed = nil
	Orig.Jump = nil

	for part, was in NoclipParts do
		if part.Parent then
			part.CanCollide = was
		end
	end
	table.clear(NoclipParts)
end

function Player.Start()
	Utils.connect(RunService.Heartbeat, updateCharacter)
	Utils.connect(RunService.Heartbeat, updateFly)
	Utils.connect(RunService.Stepped, updateNoclip)

	Utils.connect(UserInputService.JumpRequest, function()
		if not S.InfJump then return end
		local hum = Adapter.GetLocalHumanoid()
		if hum and hum.Health > 0 then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)

	Utils.bindRender("Valdya_Camera", Enum.RenderPriority.Camera.Value + 1, updateCamera)

	-- atalho do third person
	Utils.connect(UserInputService.InputBegan, function(input, gameProcessed)
		if gameProcessed or UserInputService:GetFocusedTextBox() then return end
		if Utils.inputMatches(input, S.ThirdPersonKey) then
			S.ThirdPerson = not S.ThirdPerson
			Utils.refreshElements()
			Utils.notify("Third Person", S.ThirdPerson and "Enabled" or "Disabled", 1.5)
		end
	end)

	Utils.cleanup(restoreAll)
end

return Player
