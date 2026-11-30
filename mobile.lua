local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local RENDER_STEP_NAME = "OKAY_NNO_OBVN_RivalsMobile60"

local Config = {
	-- Aim 100% Head + Vòng FOV trắng
	AimEnabled = false,
	ShowFOVCircle = true,
	FOVRadius = 210,
	FOVColor = Color3.fromRGB(255, 255, 255),
	HeadLift = 0.16,
	SmoothSpeed = 38,
	MaxStepPerFrame = 75,
	Prediction = 0.025,
	Deadzone = 1.5,
	VisibleCheck = true,
	TeamCheck = true,

	-- MOBILE 60FPS FIXLAG (giữ nguyên skin nhân vật)
	FastOptimize = true,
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

	-- Font Minecraft (Arcade)
	CustomFontEnabled = true,
	CustomFont = Enum.Font.Arcade,

	-- ESP 2D Box (tối ưu cho mobile)
	ESPEnabled = false,
	MaxESPStuds = 500,
	BoxWidthRatio = 0.66,
	BoxTopPad = 0.85,
	BoxBottomPad = 2.95,
	MinBoxHeight = 14,
	MinBoxWidth = 10,
	HpBarThickness = 1,
	Theme = {
		espColor = Color3.fromRGB(255, 255, 255),
		nameColor = Color3.fromRGB(255, 255, 255)
	}
}

local isUnloaded = false
local isApplyingLighting = false
local connections = {}
local targetCache = {}
local espObjects = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local lockedTargetPlr = nil
local cachedViewport = Camera.ViewportSize

local lastVisCheckTime = 0
local lastVisResult = true
local lastVisTarget = nil
local lastEspTick = 0

local function trackConn(conn)
	table.insert(connections, conn)
	return conn
end

local function getTheme()
	return Config.Theme
end

do
	local oldGui = CoreGui:FindFirstChild("OKAY_NNO_OBVN_MobileGui")
	if oldGui then oldGui:Destroy() end
	local oldEsp = CoreGui:FindFirstChild("NNO_ESP_2D_Folder")
	if oldEsp then oldEsp:Destroy() end
end

trackConn(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	cachedViewport = Camera.ViewportSize
end))

-- ================= MOBILE 60FPS FIXLAG (KHÔNG ĐỤNG SKIN NHÂN VẬT) =================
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
		if Config.AggressiveGraphicsCut then
			pcall(function() obj.MaterialVariant = "" end)
			if obj:IsA("MeshPart") then
				pcall(function() obj.TextureID = "" end)
				pcall(function() obj.RenderFidelity = Enum.RenderFidelity.Performance end)
			end
		end
		if Config.HideTinyMapDecor and not obj.CanCollide and obj.Transparency < 1 then
			local s = obj.Size
			local maxCut = Config.TinyDecorMaxSize or 2.4
			if s.X <= maxCut and s.Y <= maxCut and s.Z <= maxCut then
				obj.Transparency = 1
			end
		end
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		obj.Texture = ""
		if Config.AggressiveGraphicsCut then
			pcall(function() obj:Destroy() end)
		end
	elseif Config.AggressiveGraphicsCut and (obj:IsA("SurfaceAppearance") or obj:IsA("SpecialMesh") or obj:IsA("PostEffect")) then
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
		if Config.AggressiveGraphicsCut then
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

		if Config.ReduceBrightness then
			Lighting.Brightness = Config.DimBrightness
			Lighting.Ambient = Config.DimAmbient
			Lighting.OutdoorAmbient = Config.DimOutdoorAmbient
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

if Config.FastOptimize then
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

	if Config.LockLightingAfterReset then
		trackConn(Lighting.Changed:Connect(function(prop)
			if isUnloaded or isApplyingLighting then return end
			if prop == "Brightness" or prop == "Ambient" or prop == "OutdoorAmbient"
				or prop == "GlobalShadows" or prop == "FogEnd"
				or prop == "EnvironmentDiffuseScale" or prop == "EnvironmentSpecularScale" then
				task.defer(optimizeLightingAndDim)
			end
		end))

		trackConn(Lighting.DescendantAdded:Connect(function(desc)
			if isUnloaded then return end
			if desc:IsA("BloomEffect") or desc:IsA("BlurEffect")
				or desc:IsA("SunRaysEffect") or desc:IsA("DepthOfFieldEffect")
				or desc:IsA("Atmosphere") or desc:IsA("ColorCorrectionEffect") then
				pcall(function() desc.Enabled = false end)
				task.defer(optimizeLightingAndDim)
			end
		end))

		if LocalPlayer then
			trackConn(LocalPlayer.CharacterAdded:Connect(function(char)
				if isUnloaded then return end
				optimizeCharacterLightOnly(char)
				task.defer(optimizeLightingAndDim)
			end))
			if LocalPlayer.Character then
				optimizeCharacterLightOnly(LocalPlayer.Character)
			end
		end
	end

	if Config.LowRender then
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
			settings().Rendering.EagerBulkExecution = false
			if settings().Rendering:FindFirstChild("AutoFRMLevel") then
				settings().Rendering.AutoFRMLevel = false
			end
		end)
	end

	task.spawn(function()
		task.wait(0.35)
		local count = 0
		for _, v in ipairs(Workspace:GetDescendants()) do
			if isUnloaded then return end
			applyStrongSafeFixlag(v)
			count += 1
			if count % 1200 == 0 then
				task.wait()
			end
		end
	end)

	if Config.LiveCombatEffectCut then
		trackConn(Workspace.DescendantAdded:Connect(function(desc)
			if isUnloaded then return end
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
		end))
	end

	trackConn(Workspace.ChildAdded:Connect(function(child)
		task.delay(0.25, function()
			if isUnloaded or not child or not child.Parent or child == Camera then return end
			if Players:GetPlayerFromCharacter(child) then return end
			local count = 0
			for _, v in ipairs(child:GetDescendants()) do
				if isUnloaded then return end
				applyStrongSafeFixlag(v)
				count += 1
				if count % 1000 == 0 then
					task.wait()
				end
			end
		end)
	end))
end

-- ================= CUSTOM FONT (ARCADE) =================
local ACTIVE_FONT = Config.CustomFont

local function applyCustomFontToObj(obj)
	if not Config.CustomFontEnabled or not obj then return end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		pcall(function()
			obj.Font = ACTIVE_FONT
		end)
	end
end

local function applyFontToCharacterBillboards(char)
	if not Config.CustomFontEnabled or not char then return end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			pcall(function()
				d.Font = ACTIVE_FONT
			end)
		end
	end
end

if Config.CustomFontEnabled then
	task.spawn(function()
		local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			local n = 0
			for _, d in ipairs(pg:GetDescendants()) do
				if isUnloaded then return end
				applyCustomFontToObj(d)
				n += 1
				if n % 800 == 0 then task.wait() end
			end
			trackConn(pg.DescendantAdded:Connect(applyCustomFontToObj))
		end
	end)
end

-- ================= TEAM CHECK =================
local function scanTeamAttributes(obj)
	if not obj then return nil end
	local attrs = obj:GetAttributes()
	if not attrs then return nil end
	for k, v in pairs(attrs) do
		local lk = string.lower(tostring(k))
		if string.find(lk, "team", 1, true) or string.find(lk, "side", 1, true)
			or string.find(lk, "squad", 1, true) or string.find(lk, "faction", 1, true) then
			if v ~= nil and v ~= "" and v ~= "None" and v ~= "Neutral" and v ~= "FFA" then
				return lk .. ":" .. tostring(v)
			end
		end
	end
	return nil
end

local function getEntityTeamTag(plr)
	if not plr then return nil end
	return scanTeamAttributes(plr) or scanTeamAttributes(plr.Character)
end

local function isBlueColor(c)
	if not c then return false end
	return c.B > 0.58 and c.B > (c.R + 0.22)
end

local function hasBlueTeamVisual(char)
	if not char then return false end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Highlight") and child.Name ~= "NNO_ESP" and child.Enabled then
			if isBlueColor(child.OutlineColor) or isBlueColor(child.FillColor) then
				return true
			end
		elseif child:IsA("BillboardGui") then
			for _, desc in ipairs(child:GetDescendants()) do
				if desc:IsA("TextLabel") and desc.Visible and isBlueColor(desc.TextColor3) then
					return true
				end
			end
		end
	end
	return false
end

local function isTeammate(plr)
	if not plr or plr == LocalPlayer then return true end
	if not Config.TeamCheck then return false end

	if LocalPlayer.Team and plr.Team then
		return LocalPlayer.Team == plr.Team
	end

	if LocalPlayer.TeamColor and plr.TeamColor
		and LocalPlayer.TeamColor ~= BrickColor.White()
		and plr.TeamColor ~= BrickColor.White() then
		return LocalPlayer.TeamColor == plr.TeamColor
	end

	local myTag = getEntityTeamTag(LocalPlayer)
	local otherTag = getEntityTeamTag(plr)
	if myTag ~= nil and otherTag ~= nil then
		return myTag == otherTag
	end

	if hasBlueTeamVisual(plr.Character) then
		return true
	end

	return false
end

local function isTeammateCached(plr, cache)
	if not cache then return isTeammate(plr) end
	local now = os.clock()
	if now >= (cache.nextTeamCheck or 0) then
		cache.isTeammate = isTeammate(plr)
		cache.nextTeamCheck = now + 0.6
	end
	return cache.isTeammate
end

-- ================= ESP 2D BOX =================
local espFolder
do
	local sg = Instance.new("ScreenGui")
	sg.Name = "NNO_ESP_2D_Folder"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 9000
	pcall(function() sg.Parent = CoreGui end)
	if not sg.Parent then
		sg.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
	espFolder = sg
end

local function makeThinBar(color, zIdx)
	local f = Instance.new("Frame", espFolder)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0
	f.BorderSizePixel = 0
	f.ZIndex = zIdx
	f.Visible = false
	return f
end

local function createGuiEsp(plr)
	if espObjects[plr] then return espObjects[plr] end
	local th = getTheme()
	local fontUse = Config.CustomFontEnabled and ACTIVE_FONT or Enum.Font.GothamBold
	local hpThick = math.max(Config.HpBarThickness or 1, 1)

	local edges = {
		makeThinBar(th.espColor, 20),
		makeThinBar(th.espColor, 20),
		makeThinBar(th.espColor, 20),
		makeThinBar(th.espColor, 20),
	}

	local hpBar = makeThinBar(Color3.fromRGB(60, 235, 140), 21)

	local nameLbl = Instance.new("TextLabel", espFolder)
	nameLbl.BackgroundTransparency = 1
	nameLbl.BorderSizePixel = 0
	nameLbl.Size = UDim2.new(0, 170, 0, 14)
	nameLbl.AnchorPoint = Vector2.new(0.5, 1)
	nameLbl.TextColor3 = th.nameColor
	nameLbl.TextSize = 11
	nameLbl.Font = fontUse
	nameLbl.Text = plr.Name
	nameLbl.ZIndex = 22
	nameLbl.Visible = false

	espObjects[plr] = {
		edges = edges,
		hpBar = hpBar,
		nameLbl = nameLbl,
		hpThick = hpThick,
		visible = false
	}
	return espObjects[plr]
end

local function hideSingleEsp(obj)
	if not obj.visible then return end
	obj.visible = false
	local e = obj.edges
	e[1].Visible = false
	e[2].Visible = false
	e[3].Visible = false
	e[4].Visible = false
	obj.hpBar.Visible = false
	obj.nameLbl.Visible = false
end

local function removeGuiEsp(plr)
	local obj = espObjects[plr]
	if obj then
		for i = 1, 4 do
			obj.edges[i]:Destroy()
		end
		obj.hpBar:Destroy()
		obj.nameLbl:Destroy()
		espObjects[plr] = nil
	end
end

local function lockBodyFormOnce(data, char)
	if data.lockedForm then return end
	local hrp = data.hrp or char:FindFirstChild("HumanoidRootPart")
	local head = data.head or char:FindFirstChild("Head")
	if not hrp then return end

	local topOffset = Config.BoxTopPad or 0.85
	local bottomOffset = Config.BoxBottomPad or 2.95

	if head and head:IsA("BasePart") then
		local relHeadTop = (head.Position.Y - hrp.Position.Y) + (head.Size.Y * 0.5) + 0.35
		topOffset = math.max(relHeadTop, topOffset)
	end

	data.lockedForm = {
		topOffset = topOffset,
		bottomOffset = bottomOffset,
		widthRatio = Config.BoxWidthRatio or 0.66
	}
end

-- ================= CACHE NHÂN VẬT =================
local function bindTargetCache(plr, char)
	local data = targetCache[plr]
	if not data then return end
	data.char = char
	data.hum = char and char:FindFirstChildOfClass("Humanoid")
	data.head = char and char:FindFirstChild("Head")
	data.hrp = char and char:FindFirstChild("HumanoidRootPart")
	data.nextTeamCheck = 0

	if char then
		optimizeCharacterLightOnly(char)
		applyFontToCharacterBillboards(char)
		if data.hum and data.hrp then
			lockBodyFormOnce(data, char)
		else
			task.spawn(function()
				if not char.Parent then return end
				data.hum = data.hum or char:WaitForChild("Humanoid", 3)
				data.head = data.head or char:WaitForChild("Head", 3)
				data.hrp = data.hrp or char:WaitForChild("HumanoidRootPart", 3)
				if char.Parent and data.hrp then
					lockBodyFormOnce(data, char)
				end
			end)
		end
	end
end

local function registerPlayer(plr)
	if plr == LocalPlayer then return end
	createGuiEsp(plr)

	if not targetCache[plr] then
		local charConn = plr.CharacterAdded:Connect(function(newChar)
			bindTargetCache(plr, newChar)
		end)
		trackConn(charConn)

		targetCache[plr] = {
			charConn = charConn,
			char = nil,
			hum = nil,
			head = nil,
			hrp = nil,
			lockedForm = nil,
			isTeammate = false,
			nextTeamCheck = 0
		}
		if plr.Character then
			bindTargetCache(plr, plr.Character)
		end
	end
end

local function unregisterPlayer(plr)
	removeGuiEsp(plr)
	local data = targetCache[plr]
	if data then
		if data.charConn then pcall(function() data.charConn:Disconnect() end) end
		targetCache[plr] = nil
	end
end

for _, p in ipairs(Players:GetPlayers()) do
	registerPlayer(p)
end
trackConn(Players.PlayerAdded:Connect(registerPlayer))
trackConn(Players.PlayerRemoving:Connect(unregisterPlayer))

-- ================= CẬP NHẬT ESP =================
local function update2DEsp(camPos)
	if not Config.ESPEnabled then
		for _, obj in pairs(espObjects) do
			hideSingleEsp(obj)
		end
		return
	end

	local maxDistSq = (Config.MaxESPStuds or 500) ^ 2
	local minH = Config.MinBoxHeight or 14
	local minW = Config.MinBoxWidth or 10
	local t = 1.25
	local fovScale = math.tan(math.rad(Camera.FieldOfView * 0.5)) * 2

	for plr, obj in pairs(espObjects) do
		local cache = targetCache[plr]
		if not plr or not plr.Parent or not cache or isTeammateCached(plr, cache) then
			hideSingleEsp(obj)
			continue
		end

		local char = cache.char
		local hrp = cache.hrp
		local hum = cache.hum
		if not char or not hrp or not hum or hum.Health <= 0 then
			hideSingleEsp(obj)
			continue
		end

		local form = cache.lockedForm
		if not form then
			lockBodyFormOnce(cache, char)
			form = cache.lockedForm
			if not form then
				hideSingleEsp(obj)
				continue
			end
		end

		local hrpPos = hrp.Position
		local dxw = hrpPos.X - camPos.X
		local dyw = hrpPos.Y - camPos.Y
		local dzw = hrpPos.Z - camPos.Z
		if (dxw * dxw + dyw * dyw + dzw * dzw) > maxDistSq then
			hideSingleEsp(obj)
			continue
		end

		local scr, onScreen = Camera:WorldToViewportPoint(hrpPos)
		if onScreen and scr.Z > 0 then
			obj.visible = true
			local worldH = form.topOffset + form.bottomOffset
			local screenHPerStud = cachedViewport.Y / math.max(scr.Z * fovScale, 0.001)
			local h = math.max(worldH * screenHPerStud, minH)
			local w = math.max(h * form.widthRatio, minW)

			local minX = scr.X - w * 0.5
			local maxX = scr.X + w * 0.5
			local minY = scr.Y - (form.topOffset * screenHPerStud)
			local e = obj.edges

			e[1].Position = UDim2.fromOffset(minX, minY)
			e[1].Size = UDim2.fromOffset(w, t)
			e[1].Visible = true

			e[2].Position = UDim2.fromOffset(minX, minY + h - t)
			e[2].Size = UDim2.fromOffset(w, t)
			e[2].Visible = true

			e[3].Position = UDim2.fromOffset(minX, minY)
			e[3].Size = UDim2.fromOffset(t, h)
			e[3].Visible = true

			e[4].Position = UDim2.fromOffset(maxX - t, minY)
			e[4].Size = UDim2.fromOffset(t, h)
			e[4].Visible = true

			obj.nameLbl.Position = UDim2.fromOffset(scr.X, minY - 2)
			obj.nameLbl.Visible = true

			local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			local barH = math.max(h * hpPct, 1)
			local hpThick = obj.hpThick
			obj.hpBar.Position = UDim2.fromOffset(minX - (hpThick + 2), minY + (h - barH))
			obj.hpBar.Size = UDim2.fromOffset(hpThick, barH)
			obj.hpBar.BackgroundColor3 = Color3.fromRGB(255 * (1 - hpPct), 255 * hpPct, 0)
			obj.hpBar.Visible = true
		else
			hideSingleEsp(obj)
		end
	end
end

-- ================= LOGIC AIM =================
local function isVisible(char, aimPos)
	if not Config.VisibleCheck then return true end
	local now = os.clock()
	if char == lastVisTarget and (now - lastVisCheckTime) < 0.12 then
		return lastVisResult
	end
	lastVisTarget = char
	lastVisCheckTime = now

	local origin = Camera.CFrame.Position
	rayParams.FilterDescendantsInstances = { LocalPlayer.Character, char, Camera }
	local result = Workspace:Raycast(origin, aimPos - origin, rayParams)
	lastVisResult = (not result or result.Instance:IsDescendantOf(char))
	return lastVisResult
end

local function getAimWorldPos(head)
	local pos = head.Position + (head.CFrame.UpVector * Config.HeadLift)
	local vel = head.AssemblyLinearVelocity
	return pos + (vel * Config.Prediction)
end

local function getLockedTargetPoint(plr, center)
	local cache = targetCache[plr]
	if isTeammateCached(plr, cache) then
		return nil, true
	end

	if not cache or not cache.char or not cache.hum or cache.hum.Health <= 0 then
		return nil, true
	end

	local head = cache.head or cache.char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return nil, true
	end
	cache.head = head

	local aimPos = getAimWorldPos(head)
	local scr, onScreen = Camera:WorldToViewportPoint(aimPos)
	if not onScreen or scr.Z <= 0 then
		return nil, true
	end

	local pt = Vector2.new(scr.X, scr.Y)
	if (pt - center).Magnitude > Config.FOVRadius * 1.15 then
		return nil, true
	end

	if Config.VisibleCheck and not isVisible(cache.char, aimPos) then
		return nil, true
	end

	return pt, false
end

local function findNewTarget(center)
	local bestPlr = nil
	local bestPt = nil
	local bestDist = Config.FOVRadius

	for plr, data in pairs(targetCache) do
		if isTeammateCached(plr, data) then continue end

		local hum = data.hum
		if not data.char or not hum or hum.Health <= 0 then
			continue
		end

		local head = data.head or data.char:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") then
			continue
		end
		data.head = head

		local aimPos = getAimWorldPos(head)
		local scr, onScreen = Camera:WorldToViewportPoint(aimPos)
		if not onScreen or scr.Z <= 0 then continue end

		local pt = Vector2.new(scr.X, scr.Y)
		local dist = (pt - center).Magnitude
		if dist <= bestDist then
			if not Config.VisibleCheck or isVisible(data.char, aimPos) then
				bestDist = dist
				bestPlr = plr
				bestPt = pt
			end
		end
	end

	return bestPlr, bestPt
end

local function applySmoothAim(targetPt, center, dt)
	local delta = targetPt - center
	local dist = delta.Magnitude
	if dist <= Config.Deadzone then return end

	local clampedDt = math.clamp(dt, 1 / 60, 0.04)
	local alpha = 1 - math.exp(-Config.SmoothSpeed * clampedDt)
	local step = delta * alpha

	if step.Magnitude > Config.MaxStepPerFrame then
		step = step.Unit * Config.MaxStepPerFrame
	end

	if typeof(mousemoverel) == "function" then
		pcall(mousemoverel, step.X, step.Y)
		return
	end

	local ray = Camera:ViewportPointToRay(center.X + step.X, center.Y + step.Y)
	local camPos = Camera.CFrame.Position
	local desiredCF = CFrame.lookAt(camPos, camPos + ray.Direction)
	Camera.CFrame = Camera.CFrame:Lerp(desiredCF, alpha)
end

-- ================= MOBILE UI (2 NÚT TO HƠN, KÉO THẢ ĐƯỢC + VÒNG FOV TRẮNG) =================
local mobileGui = Instance.new("ScreenGui")
mobileGui.Name = "OKAY_NNO_OBVN_MobileGui"
mobileGui.ResetOnSpawn = false
mobileGui.IgnoreGuiInset = true
mobileGui.DisplayOrder = 9500
pcall(function() mobileGui.Parent = CoreGui end)
if not mobileGui.Parent then
	mobileGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.BorderSizePixel = 0
fovCircle.Visible = Config.ShowFOVCircle
fovCircle.ZIndex = 10
fovCircle.Parent = mobileGui

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Config.FOVColor
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.15
fovStroke.Parent = fovCircle

local function updateFOVCircleSize()
	local diam = (Config.FOVRadius or 210) * 2
	fovCircle.Size = UDim2.fromOffset(diam, diam)
	fovCircle.Position = UDim2.fromOffset(cachedViewport.X * 0.5, cachedViewport.Y * 0.5)
	fovCircle.Visible = Config.ShowFOVCircle
end
updateFOVCircleSize()
trackConn(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateFOVCircleSize))

local btnContainer = Instance.new("Frame")
btnContainer.Name = "MobileButtons"
btnContainer.Size = UDim2.fromOffset(146, 48)
btnContainer.Position = UDim2.new(1, -162, 0.5, -24)
btnContainer.BackgroundTransparency = 1
btnContainer.ZIndex = 30
btnContainer.Parent = mobileGui

local function makeDraggableToggleBtn(text, posX, onToggle)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(68, 44)
	btn.Position = UDim2.fromOffset(posX, 2)
	btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	btn.BackgroundTransparency = 0.2
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 14
	btn.Font = Config.CustomFontEnabled and ACTIVE_FONT or Enum.Font.GothamBold
	btn.ZIndex = 31
	btn.Parent = btnContainer

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 1.3
	stroke.Transparency = 0.45
	stroke.Parent = btn

	local isActive = false
	local dragging = false
	local movedEnough = false
	local dragStartPos = Vector2.zero
	local containerStartPos = UDim2.new()

	local function refreshVisual()
		if isActive then
			btn.BackgroundColor3 = Color3.fromRGB(220, 220, 225)
			btn.TextColor3 = Color3.fromRGB(15, 15, 18)
			stroke.Transparency = 0
		else
			btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			stroke.Transparency = 0.45
		end
	end

	trackConn(btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			movedEnough = false
			dragStartPos = input.Position
			containerStartPos = btnContainer.Position
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - dragStartPos
			if delta.Magnitude > 8 then
				movedEnough = true
			end
			if movedEnough then
				local maxX = math.max(cachedViewport.X - btnContainer.AbsoluteSize.X, 0)
				local maxY = math.max(cachedViewport.Y - btnContainer.AbsoluteSize.Y, 0)
				local nextX = math.clamp(containerStartPos.X.Offset + (containerStartPos.X.Scale * cachedViewport.X) + delta.X, 0, maxX)
				local nextY = math.clamp(containerStartPos.Y.Offset + (containerStartPos.Y.Scale * cachedViewport.Y) + delta.Y, 0, maxY)
				btnContainer.Position = UDim2.fromOffset(nextX, nextY)
			end
		end
	end))

	trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if dragging and not movedEnough then
				isActive = onToggle()
				refreshVisual()
			end
			dragging = false
		end
	end))

	return btn
end

makeDraggableToggleBtn("AIM", 0, function()
	Config.AimEnabled = not Config.AimEnabled
	if not Config.AimEnabled then
		lockedTargetPlr = nil
	end
	return Config.AimEnabled
end)

makeDraggableToggleBtn("ESP", 78, function()
	Config.ESPEnabled = not Config.ESPEnabled
	update2DEsp(Camera.CFrame.Position)
	return Config.ESPEnabled
end)

-- ================= VÒNG LẶP AIM & ESP (60FPS) =================
pcall(function() RunService:UnbindFromRenderStep(RENDER_STEP_NAME) end)
RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
	if isUnloaded then
		pcall(function() RunService:UnbindFromRenderStep(RENDER_STEP_NAME) end)
		return
	end

	if Config.AimEnabled then
		local frameDt = dt or (1 / 60)
		local center = Vector2.new(cachedViewport.X * 0.5, cachedViewport.Y * 0.5)
		local targetPt = nil

		if lockedTargetPlr then
			local drop = false
			targetPt, drop = getLockedTargetPoint(lockedTargetPlr, center)
			if drop then
				lockedTargetPlr = nil
			end
		end

		if not lockedTargetPlr then
			local newPlr, newPt = findNewTarget(center)
			if newPlr then
				lockedTargetPlr = newPlr
				targetPt = newPt
			end
		end

		if targetPt then
			applySmoothAim(targetPt, center, frameDt)
		end
	else
		lockedTargetPlr = nil
	end
end)

trackConn(RunService.Heartbeat:Connect(function()
	if isUnloaded then return end
	if Config.ESPEnabled then
		local now = os.clock()
		if (now - lastEspTick) >= (1 / 60) then
			lastEspTick = now
			update2DEsp(Camera.CFrame.Position)
		end
	end
end))
