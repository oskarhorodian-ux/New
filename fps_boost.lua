-- FPS Boost (меняет графику только у тебя)

local CONFIG = {
	NoShadows = true,       -- убрать тени
	NoPostEffects = true,   -- убрать блум, лучи, размытие
	ParticleScale = 0.4,    -- оставить 40% частиц (1 = все)
	SimpleMaterials = true, -- гладкий пластик вместо материалов
	HideTextures = false,   -- true = скрыть Texture на поверхностях
	FpsCap = 60,            -- лимит FPS (0 = не менять)
}

local env = (getgenv and getgenv()) or _G
if env.FpsBoostLoaded then return end
env.FpsBoostLoaded = true

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

if not game:IsLoaded() then game.Loaded:Wait() end

local function isCharacter(obj)
	local model = obj:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then return true end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function optimize(obj)
	pcall(function()
		if obj:IsA("BasePart") then
			if CONFIG.NoShadows then obj.CastShadow = false end
			if not obj:IsA("Terrain") and not isCharacter(obj) then
				obj.Reflectance = 0
				-- Neon, стекло и ForceField не трогаем: часто важны для игры
				local m = obj.Material
				if CONFIG.SimpleMaterials
					and m ~= Enum.Material.Neon
					and m ~= Enum.Material.Glass
					and m ~= Enum.Material.ForceField then
					obj.Material = Enum.Material.SmoothPlastic
				end
			end
		elseif obj:IsA("ParticleEmitter") then
			obj.Rate = obj.Rate * CONFIG.ParticleScale
		elseif obj:IsA("Texture") then
			if CONFIG.HideTextures then obj.Transparency = 1 end
		elseif obj:IsA("PostEffect") then
			-- ColorCorrection оставляем: игры используют его для эффектов
			if CONFIG.NoPostEffects and not obj:IsA("ColorCorrectionEffect") then
				obj.Enabled = false
			end
		end
	end)
end

if CONFIG.NoShadows then
	pcall(function() Lighting.GlobalShadows = false end)
end

local terrain = workspace:FindFirstChildOfClass("Terrain")
if terrain then
	pcall(function()
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
	end)
end

pcall(function()
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
end)

if CONFIG.FpsCap > 0 and setfpscap then
	pcall(setfpscap, CONFIG.FpsCap)
end

local function watch(root)
	root.DescendantAdded:Connect(function(obj)
		task.defer(optimize, obj)
	end)
	-- обработка порциями, чтобы игра не зависла
	for i, obj in ipairs(root:GetDescendants()) do
		optimize(obj)
		if i % 500 == 0 then task.wait() end
	end
end

task.spawn(watch, Lighting)
if workspace.CurrentCamera then
	for _, obj in ipairs(workspace.CurrentCamera:GetChildren()) do
		optimize(obj)
	end
end
watch(workspace)

pcall(function()
	game:GetService("StarterGui"):SetCore("SendNotification", {
		Title = "FPS Boost",
		Text = "Оптимизация включена",
		Duration = 4,
	})
end)
