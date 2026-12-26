-- Functions/Movement.luau
-- Auto Bhop, Snap Tap (última tecla vence) e Auto Counter-Strafe.
-- As teclas de andar são descobertas sozinhas (sem UI): primeiro pelo ControlScript do Roblox
-- (ContextActionService) e depois aprendidas observando qual tecla move o personagem para onde.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils
local Adapter = F.Adapter

local LocalPlayer = Players.LocalPlayer

local Movement = {}

-- teclas de andar (padrão WASD; são atualizadas automaticamente)
local Keys = { Forward = "W", Back = "S", Left = "A", Right = "D" }
Movement.Keys = Keys

local ARROWS = { Up = true, Down = true, Left = true, Right = true }

-- 1) lê as teclas ligadas pelo ControlScript padrão do Roblox
local function readControlBindings()
	pcall(function()
		local cas = game:GetService("ContextActionService")
		local map = {
			moveForwardAction = "Forward",
			moveBackwardAction = "Back",
			moveLeftAction = "Left",
			moveRightAction = "Right",
		}
		for name, info in cas:GetAllBoundActionInfo() do
			local dir = map[name]
			if dir and info.inputTypes then
				for _, inputType in info.inputTypes do
					if typeof(inputType) == "EnumItem" and inputType.EnumType == Enum.KeyCode then
						Keys[dir] = inputType.Name
						break
					end
				end
			end
		end
	end)
end

-- 2) aprende observando: tecla sozinha apertada -> para onde o Humanoid andou em relação à câmera
local pending = nil

local function learnKeys()
	if not pending then return end

	local now = os.clock()
	if now - pending.T > 0.3 then
		pending = nil
		return
	end
	if now - pending.T < 0.06 then return end

	local hum = Adapter.GetLocalHumanoid()
	local cam = workspace.CurrentCamera
	if not hum or not cam then return end

	if #UserInputService:GetKeysPressed() ~= 1 then
		pending = nil
		return
	end

	local moveDir = hum.MoveDirection
	if moveDir.Magnitude < 0.5 then return end

	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then
		pending = nil
		return
	end

	local rel = CFrame.new(Vector3.zero, flat.Unit):VectorToObjectSpace(moveDir.Unit)
	local dir = nil
	if math.abs(rel.Z) > 0.8 then
		dir = rel.Z < 0 and "Forward" or "Back"
	elseif math.abs(rel.X) > 0.8 then
		dir = rel.X > 0 and "Right" or "Left"
	end

	if dir then
		Keys[dir] = pending.Key
	end
	pending = nil
end

local Move = {
	Left = false, Right = false, Fwd = false, Back = false,
	LeftT = 0, RightT = 0, FwdT = 0, BackT = 0,
	PrevX = 0, PrevZ = 0,
	PulseX = nil, PulseZ = nil,
}

local function updateBhop()
	if not S.BhopEnabled then return end
	if UserInputService:GetFocusedTextBox() then return end
	if not Utils.isKeyDown(S.BhopKey) then return end

	local hum = Adapter.GetLocalHumanoid()
	if not hum or hum.Health <= 0 then return end

	if hum.FloorMaterial ~= Enum.Material.Air then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function resolveAxis(neg, pos, negT, posT, snap)
	if neg and pos then
		if not snap then
			return 0
		end
		return posT >= negT and 1 or -1
	end
	if pos then return 1 end
	if neg then return -1 end
	return 0
end

local function getGroundedSpeed()
	local hum = Adapter.GetLocalHumanoid()
	local root = Adapter.GetLocalRoot()
	if not hum or not root or hum.Health <= 0 then
		return 0, false
	end
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude, hum.FloorMaterial ~= Enum.Material.Air
end

local function resetState()
	Move.Left, Move.Right, Move.Fwd, Move.Back = false, false, false, false
	Move.PrevX, Move.PrevZ = 0, 0
	Move.PulseX, Move.PulseZ = nil, nil
end

local function updateMovement()
	if not (S.SnapTap or S.CounterStrafe) then
		if Move.PrevX ~= 0 or Move.PrevZ ~= 0 or Move.PulseX or Move.PulseZ then
			resetState()
		end
		return
	end

	if UserInputService:GetFocusedTextBox() then
		resetState()
		return
	end

	local now = os.clock()
	local left = Utils.isKeyDown(Keys.Left)
	local right = Utils.isKeyDown(Keys.Right)
	local fwd = Utils.isKeyDown(Keys.Forward)
	local back = Utils.isKeyDown(Keys.Back)

	if left and not Move.Left then Move.LeftT = now end
	if right and not Move.Right then Move.RightT = now end
	if fwd and not Move.Fwd then Move.FwdT = now end
	if back and not Move.Back then Move.BackT = now end

	Move.Left, Move.Right, Move.Fwd, Move.Back = left, right, fwd, back

	local axisX = resolveAxis(left, right, Move.LeftT, Move.RightT, S.SnapTap)
	local axisZ = resolveAxis(back, fwd, Move.BackT, Move.FwdT, S.SnapTap)
	local conflict = S.SnapTap and ((left and right) or (fwd and back))
	local speed, grounded = getGroundedSpeed()

	if S.CounterStrafe then
		local untilTime = now + S.CounterStrafeTime / 1000
		if Move.PrevX ~= 0 and axisX == 0 and grounded and speed > 5 then
			Move.PulseX = { Dir = -Move.PrevX, Until = untilTime }
		end
		if Move.PrevZ ~= 0 and axisZ == 0 and grounded and speed > 5 then
			Move.PulseZ = { Dir = -Move.PrevZ, Until = untilTime }
		end
	else
		Move.PulseX, Move.PulseZ = nil, nil
	end

	Move.PrevX, Move.PrevZ = axisX, axisZ

	if Move.PulseX and (axisX ~= 0 or now > Move.PulseX.Until or speed < 2 or not grounded) then
		Move.PulseX = nil
	end
	if Move.PulseZ and (axisZ ~= 0 or now > Move.PulseZ.Until or speed < 2 or not grounded) then
		Move.PulseZ = nil
	end

	local x, z = axisX, axisZ
	if Move.PulseX then x = Move.PulseX.Dir * S.CounterStrafeStrength end
	if Move.PulseZ then z = Move.PulseZ.Dir * S.CounterStrafeStrength end

	if conflict or Move.PulseX or Move.PulseZ then
		local vec = Vector3.new(x, 0, -z)
		if vec.Magnitude > 1 then
			vec = vec.Unit
		end
		pcall(function()
			LocalPlayer:Move(vec, true)
		end)
	end
end

function Movement.Start()
	readControlBindings()

	Utils.connect(UserInputService.InputBegan, function(input, gameProcessed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local name = input.KeyCode.Name
		if #name == 1 or ARROWS[name] then
			pending = { Key = name, T = os.clock() }
		end
	end)
	Utils.connect(RunService.Heartbeat, learnKeys)
	Utils.connect(RunService.Heartbeat, updateBhop)
	Utils.bindRender("Valdya_Move", Enum.RenderPriority.Input.Value + 1, updateMovement)
end

return Movement
