local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local FixlagConfig = {
	AggressiveGraphicsCut = true,
	HideTinyMapDecor = true,
	TinyDecorMaxSize = 2.4,
	LiveCombatEffectCut = true,
	ReduceBrightness = true,
	LockLightingAfterReset = true,
	DimBrightness = 0.72,
	DimAmbient = Color3.fromRGB(78, 78, 90),
	DimOutdoorAmbient = Color3.fromRGB(95, 95, 108),
	LowRender = true,
	FpsCap = 240
}

local isApplyingLighting = false

local function isCharacterOrToolDescendant(obj)
	if Camera and obj:IsDescendantOf(Camera) then return true end
	if obj:FindFirstAncestorOfClass("Tool") or obj:IsA("Tool") then return true end
	if obj:FindFirstAncestorWhichIsA("Humanoid") then return true end
	return false
end

local function isSafeMapPart(obj)
	if not obj or not obj.Parent then return false end
	if isCharacterOrToolDescendant(obj) then return false end

	if obj:IsA("BasePart") then
		return obj.Anchored == true
	end

	local parentPart = obj:FindFirstAncestorWhichIsA("BasePart")
	return parentPart ~= nil and parentPart.Anchored == true
end

local function applyStrongSafeFixlag(obj)
	if not isSafeMapPart(obj) then return end

	if obj:IsA("BasePart") then
		obj.Material = Enum.Material.SmoothPlastic
		obj.CastShadow = false
		obj.Reflectance = 0
		if FixlagConfig.AggressiveGraphicsCut then
			pcall(function() obj.MaterialVariant = "" end)
			if obj:IsA("MeshPart") then
				pcall(function() obj.TextureID = "" end)
				pcall(function() obj.RenderFidelity = Enum.RenderFidelity.Performance end)
			end
		end
		if FixlagConfig.HideTinyMapDecor and not obj.CanCollide and obj.Transparency < 1 then
			local s = obj.Size
			local maxCut = FixlagConfig.TinyDecorMaxSize or 2.4
			if s.X <= maxCut and s.Y <= maxCut and s.Z <= maxCut then
				obj.Transparency = 1
			end
		end
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		obj.Texture = ""
		if FixlagConfig.AggressiveGraphicsCut then
			pcall(function() obj:Destroy() end)
		end
	elseif FixlagConfig.AggressiveGraphicsCut and (obj:IsA("SurfaceAppearance") or obj:IsA("SpecialMesh") or obj:IsA("PostEffect")) then
		if obj:IsA("SpecialMesh") then
			pcall(function() obj.TextureId = "" end)
		elseif obj:IsA("PostEffect") then
			pcall(function() obj.Enabled = false end)
		else
			pcall(function() obj:Destroy() end)
		end
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire")
		or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam")
		or obj:IsA("Explosion") or obj:IsA("PointLight") or obj:IsA("SpotLight")
		or obj:IsA("SurfaceLight") then
		obj.Enabled = false
		if FixlagConfig.AggressiveGraphicsCut then
			pcall(function() obj:Destroy() end)
		end
	end
end

local function optimizeCharacterLightOnly(char)
	if not char then return end
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.CastShadow = false
		elseif desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Beam")
			or desc:IsA("PointLight") or desc:IsA("SpotLight") or desc:IsA("SurfaceLight") then
			pcall(function() desc.Enabled = false end)
		end
	end
end

local function optimizeLightingAndDim()
	if isApplyingLighting then return end
	isApplyingLighting = true

	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		Lighting.ShadowSoftness = 0

		if FixlagConfig.ReduceBrightness then
			Lighting.Brightness = FixlagConfig.DimBrightness
			Lighting.Ambient = FixlagConfig.DimAmbient
			Lighting.OutdoorAmbient = FixlagConfig.DimOutdoorAmbient
		end

		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("BloomEffect") or v:IsA("BlurEffect")
				or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect")
				or v:IsA("Atmosphere") or v:IsA("ColorCorrectionEffect") then
				v.Enabled = false
			elseif v:IsA("Sky") then
				v.CelestialBodiesShown = false
				v.StarCount = 0
			end
		end
	end)

	isApplyingLighting = false
end

-- Khởi chạy tối ưu ngay lập tức
optimizeLightingAndDim()

pcall(function()
	SoundService.AmbientReverb = Enum.ReverbType.NoReverb
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
		terrain.WaterTransparency = 0
		terrain.Decoration = false
	end
end)

if FixlagConfig.LockLightingAfterReset then
	Lighting.Changed:Connect(function(prop)
		if isApplyingLighting then return end
		if prop == "Brightness" or prop == "Ambient" or prop == "OutdoorAmbient"
			or prop == "GlobalShadows" or prop == "FogEnd"
			or prop == "EnvironmentDiffuseScale" or prop == "EnvironmentSpecularScale" then
			task.defer(optimizeLightingAndDim)
		end
	end)

	Lighting.DescendantAdded:Connect(function(desc)
		if desc:IsA("BloomEffect") or desc:IsA("BlurEffect")
			or desc:IsA("SunRaysEffect") or desc:IsA("DepthOfFieldEffect")
			or desc:IsA("Atmosphere") or desc:IsA("ColorCorrectionEffect") then
			pcall(function() desc.Enabled = false end)
			task.defer(optimizeLightingAndDim)
		end
	end)
end

-- Tối ưu nhẹ nhân vật (chỉ tắt bóng & hạt thừa, giữ nguyên skin)
for _, plr in ipairs(Players:GetPlayers()) do
	if plr.Character then
		optimizeCharacterLightOnly(plr.Character)
	end
	plr.CharacterAdded:Connect(optimizeCharacterLightOnly)
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(optimizeCharacterLightOnly)
end)

if FixlagConfig.LowRender then
	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
		settings().Rendering.EagerBulkExecution = false
		if settings().Rendering:FindFirstChild("AutoFRMLevel") then
			settings().Rendering.AutoFRMLevel = false
		end
	end)
	if type(setfpscap) == "function" and FixlagConfig.FpsCap and FixlagConfig.FpsCap > 0 then
		pcall(function()
			setfpscap(FixlagConfig.FpsCap)
		end)
	end
end

-- Dọn toàn bộ map hiện tại theo từng đợt để không khựng máy
task.spawn(function()
	local count = 0
	for _, v in ipairs(Workspace:GetDescendants()) do
		applyStrongSafeFixlag(v)
		count += 1
		if count % 3000 == 0 then
			task.wait()
		end
	end
end)

-- Dọn hiệu ứng nổ/khói/tia lửa phát sinh trong combat
if FixlagConfig.LiveCombatEffectCut then
	Workspace.DescendantAdded:Connect(function(desc)
		if desc:IsA("ParticleEmitter") or desc:IsA("Smoke") or desc:IsA("Fire")
			or desc:IsA("Sparkles") or desc:IsA("Trail") or desc:IsA("Beam")
			or desc:IsA("Explosion") then
			if not isCharacterOrToolDescendant(desc) then
				pcall(function()
					desc.Enabled = false
					desc:Destroy()
				end)
			end
		end
	end)
end

-- Tự động fixlag khi đổi map mới
Workspace.ChildAdded:Connect(function(child)
	task.delay(0.2, function()
		if not child or not child.Parent or child == Camera then return end
		if Players:GetPlayerFromCharacter(child) then return end
		local count = 0
		for _, v in ipairs(child:GetDescendants()) do
			applyStrongSafeFixlag(v)
			count += 1
			if count % 2000 == 0 then
				task.wait()
			end
		end
	end)
end)
