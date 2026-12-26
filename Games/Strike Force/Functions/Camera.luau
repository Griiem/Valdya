-- Functions/Camera.luau
-- FOV customizado da câmera. Restaura o valor original ao desligar e ao descarregar.

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local S = Valdya.Config
local Utils = F.Utils

local Camera = {}

local OriginalFOV = nil

-- roda logo depois do script de câmera do jogo
local function update()
	local cam = workspace.CurrentCamera
	if not cam then return end

	if S.CamFOVEnabled then
		if OriginalFOV == nil then
			OriginalFOV = cam.FieldOfView
		end
		cam.FieldOfView = S.CamFOV
	elseif OriginalFOV ~= nil then
		cam.FieldOfView = OriginalFOV
		OriginalFOV = nil
	end
end

function Camera.Start()
	Utils.bindRender("Valdya_Camera", Enum.RenderPriority.Camera.Value + 1, update)

	Utils.cleanup(function()
		local cam = workspace.CurrentCamera
		if cam and OriginalFOV ~= nil then
			cam.FieldOfView = OriginalFOV
			OriginalFOV = nil
		end
	end)
end

return Camera
