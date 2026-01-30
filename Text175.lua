-- ===============================
-- AIMBOT + FOV + TOGGLE
-- ===============================

if not game:IsLoaded() then game.Loaded:Wait() end

-- ===== TOGGLE GLOBAL =====
_G.AimbotToggle = not _G.AimbotToggle

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ===== APAGAR Y LIMPIAR =====
if not _G.AimbotToggle then
	if _G.AimbotConn then
		_G.AimbotConn:Disconnect()
		_G.AimbotConn = nil
	end

	if _G.FOVCircle then
		_G.FOVCircle:Remove()
		_G.FOVCircle = nil
	end

	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg and pg:FindFirstChild("AimbotGui") then
		pg.AimbotGui:Destroy()
	end

	return
end

--// CONFIG
local FOV = 150
local incluirNPCs = true
local aimbotActivo = true

--// TEXTBOX ÚNICO (FOV)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AimbotGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local box = Instance.new("TextBox")
box.Parent = ScreenGui
box.Size = UDim2.new(0,120,0,35)
box.Position = UDim2.new(0.02,0,0.15,0)
box.BackgroundColor3 = Color3.fromRGB(30,30,30)
box.BorderSizePixel = 0
box.TextColor3 = Color3.new(1,1,1)
box.Font = Enum.Font.SourceSansBold
box.TextSize = 18
box.Text = tostring(FOV)
box.ClearTextOnFocus = false
box.PlaceholderText = "FOV"

box.FocusLost:Connect(function()
	local val = tonumber(box.Text)
	if val then
		FOV = math.clamp(val,30,600)
		box.Text = tostring(FOV)
	end
end)

--// CÍRCULO FOV
local circle = Drawing.new("Circle")
circle.Thickness = 2
circle.NumSides = 64
circle.Color = Color3.new(1,1,1)
circle.Filled = false
circle.Visible = true
_G.FOVCircle = circle

RunService.RenderStepped:Connect(function()
	if not _G.AimbotToggle then return end
	circle.Radius = FOV
	circle.Position = Vector2.new(
		Camera.ViewportSize.X/2,
		Camera.ViewportSize.Y/2
	)
end)

--// ENEMIGOS (JUGADORES + NPCs)
local function getEnemigos()
	local lista = {}

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local head = plr.Character:FindFirstChild("Head")
			if hum and hum.Health > 0 and head then
				table.insert(lista, head)
			end
		end
	end

	if incluirNPCs then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Model")
			and obj:FindFirstChild("Humanoid")
			and obj:FindFirstChild("Head")
			and not Players:GetPlayerFromCharacter(obj) then
				if obj.Humanoid.Health > 0 then
					table.insert(lista, obj.Head)
				end
			end
		end
	end

	return lista
end

--// VISIBILIDAD (NO PAREDES)
local function visible(part)
	local origin = Camera.CFrame.Position
	local direction = part.Position - origin

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {LocalPlayer.Character}
	params.FilterType = Enum.RaycastFilterType.Blacklist

	local ray = workspace:Raycast(origin, direction, params)
	return ray and ray.Instance:IsDescendantOf(part.Parent)
end

--// DENTRO DEL FOV
local function dentroFOV(pos)
	local screen, onScreen = Camera:WorldToViewportPoint(pos)
	if not onScreen then return false end

	local center = Vector2.new(
		Camera.ViewportSize.X/2,
		Camera.ViewportSize.Y/2
	)

	return (Vector2.new(screen.X,screen.Y) - center).Magnitude <= FOV
end

--// OBJETIVO MÁS CERCANO
local function getObjetivo()
	local mejor
	local menor = math.huge

	for _, head in ipairs(getEnemigos()) do
		if visible(head) and dentroFOV(head.Position) then
			local dist = (head.Position - Camera.CFrame.Position).Magnitude
			if dist < menor then
				menor = dist
				mejor = head
			end
		end
	end

	return mejor
end

--// AIMBOT INSTANTÁNEO (SNAP)
_G.AimbotConn = RunService.RenderStepped:Connect(function()
	if not _G.AimbotToggle or not aimbotActivo then return end

	local objetivo = getObjetivo()
	if objetivo then
		Camera.CFrame = CFrame.lookAt(
			Camera.CFrame.Position,
			objetivo.Position
		)
	end
end)
