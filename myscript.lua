local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local INTRO_IMAGE = "rbxthumb://type=Asset&id=16149300225&w=768&h=432"

local isFlying = false
local isInvisEnabled = false
local isEspEnabled = false
local isTracerEnabled = false
local selectedTarget = nil
local flySpeed = 100
local invisSpeed = 100
local flyConn = nil
local currentSkyType = "default"
local fullBrightEnabled = false
local isMinimized = false
local isMiniAnimating = false
local savedFullPos = UDim2.new(0.5, -122, 0.5, -138)

local flyVerticalInput = 0

local themes = {
	{
		name = "BLUE",
		accent = Color3.fromRGB(50, 120, 220),
		espColor = Color3.fromRGB(80, 185, 255),
		nameColor = Color3.fromRGB(175, 230, 255),
		distColor = Color3.fromRGB(95, 200, 255),
		titleStroke = Color3.fromRGB(115, 215, 255),
		hudText = Color3.fromRGB(110, 200, 255),
		hudStroke = Color3.fromRGB(80, 185, 255),
		menuBg = "rbxthumb://type=Asset&id=77542051388054&w=150&h=150",
		miniImg = INTRO_IMAGE,
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 150, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(115, 215, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 245, 255)),
		}),
		miniGradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 150, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(115, 215, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 245, 255)),
		})
	},
	{
		name = "RED",
		accent = Color3.fromRGB(215, 45, 65),
		espColor = Color3.fromRGB(255, 75, 95),
		nameColor = Color3.fromRGB(255, 165, 175),
		distColor = Color3.fromRGB(255, 105, 120),
		titleStroke = Color3.fromRGB(255, 95, 115),
		hudText = Color3.fromRGB(255, 105, 120),
		hudStroke = Color3.fromRGB(255, 75, 95),
		menuBg = "rbxthumb://type=Asset&id=13644828575&w=420&h=420",
		miniImg = "rbxthumb://type=Asset&id=16730305857&w=150&h=150",
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 30, 55)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 190)),
		}),
		miniGradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 110, 125)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 190)),
		})
	},
	{
		name = "GREEN",
		accent = Color3.fromRGB(35, 185, 95),
		espColor = Color3.fromRGB(65, 235, 125),
		nameColor = Color3.fromRGB(170, 255, 195),
		distColor = Color3.fromRGB(95, 245, 145),
		titleStroke = Color3.fromRGB(85, 235, 135),
		hudText = Color3.fromRGB(95, 245, 145),
		hudStroke = Color3.fromRGB(65, 235, 125),
		menuBg = "rbxthumb://type=Asset&id=17131343959&w=420&h=420",
		miniImg = "rbxthumb://type=Asset&id=15640933698&w=150&h=150",
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 195, 100)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 245, 145)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 255, 220)),
		}),
		miniGradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 195, 100)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 245, 145)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 255, 220)),
		})
	}
}
local currentThemeIdx = 1

local function getTheme()
	return themes[currentThemeIdx] or themes[1]
end

do
	local old = (CoreGui:FindFirstChild("OKAY-NNO_OBVN") or playerGui:FindFirstChild("OKAY-NNO_OBVN"))
	if old then old:Destroy() end
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OKAY-NNO_OBVN"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.Parent = (CoreGui:FindFirstChild("RobloxGui") and CoreGui) or playerGui

local espFolder = Instance.new("Folder", screenGui)
espFolder.Name = "GuiEspContainer"

-- ================= TOAST NOTIFICATION =================
local toastContainer = Instance.new("Frame", screenGui)
toastContainer.Name = "ToastContainer"
toastContainer.AnchorPoint = Vector2.new(1, 1)
toastContainer.Position = UDim2.new(1, -12, 1, -12)
toastContainer.Size = UDim2.new(0, 190, 0, 160)
toastContainer.BackgroundTransparency = 1
toastContainer.ZIndex = 9500

local toastLayout = Instance.new("UIListLayout", toastContainer)
toastLayout.FillDirection = Enum.FillDirection.Vertical
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
toastLayout.Padding = UDim.new(0, 5)

local function showToast(msg, accentColor)
	local color = accentColor or getTheme().espColor
	local card = Instance.new("Frame", toastContainer)
	card.Size = UDim2.new(0, 180, 0, 26)
	card.BackgroundColor3 = Color3.fromRGB(16, 17, 26)
	card.BackgroundTransparency = 1
	card.BorderSizePixel = 0
	card.ZIndex = 9501
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)

	local stroke = Instance.new("UIStroke", card)
	stroke.Color = color
	stroke.Thickness = 1.1
	stroke.Transparency = 1

	local bar = Instance.new("Frame", card)
	bar.Size = UDim2.new(0, 3, 1, -6)
	bar.Position = UDim2.new(0, 4, 0, 3)
	bar.BackgroundColor3 = color
	bar.BackgroundTransparency = 1
	bar.BorderSizePixel = 0
	bar.ZIndex = 9502
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel", card)
	lbl.Size = UDim2.new(1, -14, 1, 0)
	lbl.Position = UDim2.new(0, 11, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = msg
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.TextSize = 10
	lbl.Font = Enum.Font.GothamBold
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTransparency = 1
	lbl.ZIndex = 9502

	TweenService:Create(card, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.15}):Play()
	TweenService:Create(stroke, TweenInfo.new(0.16), {Transparency = 0.25}):Play()
	TweenService:Create(bar, TweenInfo.new(0.16), {BackgroundTransparency = 0}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.16), {TextTransparency = 0}):Play()

	task.delay(1.3, function()
		if not card or not card.Parent then return end
		local outInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local t = TweenService:Create(card, outInfo, {BackgroundTransparency = 1})
		TweenService:Create(stroke, outInfo, {Transparency = 1}):Play()
		TweenService:Create(bar, outInfo, {BackgroundTransparency = 1}):Play()
		TweenService:Create(lbl, outInfo, {TextTransparency = 1}):Play()
		t:Play()
		t.Completed:Connect(function()
			if card and card.Parent then card:Destroy() end
		end)
	end)
end

-- ================= THANH THU GỌN + HUD FPS & PLAYERS =================
local TOP_BAR_Y = 8
local TOP_BAR_H = 30

local miniBar = Instance.new("Frame", screenGui)
miniBar.Name = "MiniTopBar"
miniBar.AnchorPoint = Vector2.new(0.5, 0)
miniBar.Position = UDim2.new(0.5, 0, 0, TOP_BAR_Y)
miniBar.Size = UDim2.new(0, 134, 0, TOP_BAR_H)
miniBar.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
miniBar.BackgroundTransparency = 0.16
miniBar.BorderSizePixel = 0
miniBar.Visible = false
miniBar.ZIndex = 500
Instance.new("UICorner", miniBar).CornerRadius = UDim.new(1, 0)

local miniScale = Instance.new("UIScale", miniBar)
miniScale.Scale = 0.85

local miniStroke = Instance.new("UIStroke", miniBar)
miniStroke.Color = Color3.fromRGB(255, 255, 255)
miniStroke.Thickness = 1.4
miniStroke.Transparency = 0.1

local miniGradient = Instance.new("UIGradient", miniStroke)
miniGradient.Color = getTheme().miniGradient
miniGradient.Rotation = 0

local miniAvatar = Instance.new("ImageLabel", miniBar)
miniAvatar.AnchorPoint = Vector2.new(0, 0.5)
miniAvatar.Position = UDim2.new(0, 8, 0.5, 0)
miniAvatar.Size = UDim2.new(0, 20, 0, 20)
miniAvatar.BackgroundColor3 = Color3.fromRGB(25, 26, 36)
miniAvatar.Image = getTheme().miniImg
miniAvatar.ScaleType = Enum.ScaleType.Crop
miniAvatar.ZIndex = 502
Instance.new("UICorner", miniAvatar).CornerRadius = UDim.new(0, 5)

local expandMenuBtn = Instance.new("TextButton", miniBar)
expandMenuBtn.Size = UDim2.new(1, -34, 1, 0)
expandMenuBtn.Position = UDim2.new(0, 34, 0, 0)
expandMenuBtn.BackgroundTransparency = 1
expandMenuBtn.Text = "Open Menu"
expandMenuBtn.TextColor3 = Color3.fromRGB(245, 248, 255)
expandMenuBtn.TextSize = 10
expandMenuBtn.Font = Enum.Font.GothamBold
expandMenuBtn.TextXAlignment = Enum.TextXAlignment.Left
expandMenuBtn.ZIndex = 503

local perfFrame = Instance.new("Frame", screenGui)
perfFrame.Name = "PerfHud"
perfFrame.AnchorPoint = Vector2.new(1, 0.5)
perfFrame.Position = UDim2.new(0.5, -74, 0, TOP_BAR_Y + TOP_BAR_H * 0.5)
perfFrame.Size = UDim2.new(0, 74, 0, 24)
perfFrame.BackgroundColor3 = Color3.fromRGB(15, 16, 24)
perfFrame.BackgroundTransparency = 0.22
perfFrame.BorderSizePixel = 0
perfFrame.Visible = true
perfFrame.ZIndex = 500
Instance.new("UICorner", perfFrame).CornerRadius = UDim.new(0, 7)

local perfStroke = Instance.new("UIStroke", perfFrame)
perfStroke.Color = getTheme().hudStroke
perfStroke.Thickness = 1
perfStroke.Transparency = 0.3

local perfLabel = Instance.new("TextLabel", perfFrame)
perfLabel.Size = UDim2.new(1, -6, 1, 0)
perfLabel.Position = UDim2.new(0, 3, 0, 0)
perfLabel.BackgroundTransparency = 1
perfLabel.Text = "FPS: --"
perfLabel.TextColor3 = getTheme().hudText
perfLabel.TextSize = 10
perfLabel.Font = Enum.Font.GothamBold
perfLabel.ZIndex = 501

local countFrame = Instance.new("Frame", screenGui)
countFrame.Name = "PlayerCountHud"
countFrame.AnchorPoint = Vector2.new(0, 0.5)
countFrame.Position = UDim2.new(0.5, 74, 0, TOP_BAR_Y + TOP_BAR_H * 0.5)
countFrame.Size = UDim2.new(0, 84, 0, 24)
countFrame.BackgroundColor3 = Color3.fromRGB(15, 16, 24)
countFrame.BackgroundTransparency = 0.22
countFrame.BorderSizePixel = 0
countFrame.Visible = true
countFrame.ZIndex = 500
Instance.new("UICorner", countFrame).CornerRadius = UDim.new(0, 7)

local countFrameStroke = Instance.new("UIStroke", countFrame)
countFrameStroke.Color = getTheme().hudStroke
countFrameStroke.Thickness = 1
countFrameStroke.Transparency = 0.3

local countText = Instance.new("TextLabel", countFrame)
countText.Size = UDim2.new(1, -6, 1, 0)
countText.Position = UDim2.new(0, 3, 0, 0)
countText.BackgroundTransparency = 1
countText.Text = "PLAYERS: 0"
countText.TextColor3 = getTheme().hudText
countText.TextSize = 10
countText.Font = Enum.Font.GothamBold
countText.ZIndex = 501

local function isAnyVisualActive()
	return isEspEnabled or isTracerEnabled
end

local function refreshIdlePlayerCount()
	if not isAnyVisualActive() then
		local totalOther = math.max(0, #Players:GetPlayers() - 1)
		countText.Text = "PLAYERS: " .. totalOther
	end
end
refreshIdlePlayerCount()
Players.PlayerAdded:Connect(refreshIdlePlayerCount)
Players.PlayerRemoving:Connect(refreshIdlePlayerCount)

task.spawn(function()
	local frames = 0
	local accTime = 0
	local lastFps = 60

	RunService.RenderStepped:Connect(function(dt)
		frames = frames + 1
		accTime = accTime + dt
		if accTime >= 0.35 then
			lastFps = math.floor((frames / accTime) + 0.5)
			frames = 0
			accTime = 0
		end
	end)

	while screenGui.Parent do
		perfLabel.Text = "FPS: " .. lastFps
		task.wait(0.35)
	end
end)

local espObjects = {}

-- ================= HIỆU ỨNG NGÔI SAO VĂNG =================
local rng = Random.new()
local starPalette = {
	Color3.fromRGB(255, 240, 90),
	Color3.fromRGB(115, 225, 255),
	Color3.fromRGB(255, 160, 235),
	Color3.fromRGB(160, 255, 185),
	Color3.fromRGB(255, 255, 255),
}

local function spawnStarBurstAtCursor(sourceBtn, clickPos, count)
	if not sourceBtn or not sourceBtn.Parent then return end
	sourceBtn.ClipsDescendants = true

	local btnPos = sourceBtn.AbsolutePosition
	local btnSize = sourceBtn.AbsoluteSize
	local scaleObj = sourceBtn:FindFirstChildOfClass("UIScale")
	local currentScale = scaleObj and scaleObj.Scale or 1

	local originX = (clickPos.X - btnPos.X) / currentScale
	local originY = (clickPos.Y - btnPos.Y) / currentScale

	local maxW = (btnSize.X > 0) and (btnSize.X / currentScale) or 200
	local maxH = (btnSize.Y > 0) and (btnSize.Y / currentScale) or 32
	originX = math.clamp(originX, 2, maxW - 2)
	originY = math.clamp(originY, 2, maxH - 2)

	local starCount = count or 20
	local baseZ = (sourceBtn.ZIndex or 1) + 50

	for i = 1, starCount do
		local star = Instance.new("TextLabel")
		star.Name = "CursorStar"
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromOffset(originX, originY)
		local sizePx = rng:NextInteger(10, 15)
		star.Size = UDim2.fromOffset(sizePx, sizePx)
		star.BackgroundTransparency = 1
		star.Text = "★"
		star.TextColor3 = starPalette[rng:NextInteger(1, #starPalette)]
		star.TextSize = sizePx
		star.Font = Enum.Font.SourceSansBold
		star.TextTransparency = 0
		star.Rotation = rng:NextNumber(-25, 25)
		star.ZIndex = baseZ
		star.Parent = sourceBtn

		local stroke = Instance.new("UIStroke", star)
		stroke.Color = Color3.fromRGB(0, 0, 0)
		stroke.Thickness = 1
		stroke.Transparency = 0.25

		local angle = ((i - 1) / starCount) * (math.pi * 2) + rng:NextNumber(-0.3, 0.3)
		local distX = math.cos(angle) * rng:NextNumber(18, 56)
		local distY = math.sin(angle) * rng:NextNumber(12, 30) - rng:NextNumber(1, 5)
		local targetRot = star.Rotation + rng:NextNumber(-140, 140)
		local duration = rng:NextNumber(0.32, 0.5)

		local moveTween = TweenService:Create(
			star,
			TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromOffset(originX + distX, originY + distY),
				Rotation = targetRot,
				TextTransparency = 1,
				Size = UDim2.fromOffset(4, 4)
			}
		)
		local strokeTween = TweenService:Create(
			stroke,
			TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{Transparency = 1}
		)

		moveTween:Play()
		strokeTween:Play()
		moveTween.Completed:Connect(function()
			if star and star.Parent then
				star:Destroy()
			end
		end)
	end
end

local function addButtonAnimation(btn, withStarBurst)
	local scale = btn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", btn)
	scale.Scale = 1

	local pressTween = TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.93})
	local releaseTween = TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			releaseTween:Cancel()
			pressTween:Play()
			if withStarBurst then
				spawnStarBurstAtCursor(btn, Vector2.new(input.Position.X, input.Position.Y), 20)
			end
		end
	end)

	btn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressTween:Cancel()
			releaseTween:Play()
		end
	end)

	btn.MouseLeave:Connect(function()
		pressTween:Cancel()
		releaseTween:Play()
	end)
end

-- ================= NÚT NỔI MOBILE (NHẤN 1 LẦN LÀ HIỆN MÃI) =================
local floatingTray = Instance.new("Frame", screenGui)
floatingTray.Name = "MobileQuickTray"
floatingTray.Position = UDim2.new(1, -82, 0.32, 0)
floatingTray.Size = UDim2.new(0, 72, 0, 175)
floatingTray.BackgroundTransparency = 1
floatingTray.ZIndex = 700

local quickButtons = {}

local function createFloatingQuickBtn(key, labelText, orderIdx, onClick)
	local btn = Instance.new("TextButton", floatingTray)
	btn.Name = "Quick_" .. key
	btn.Size = UDim2.new(0, 68, 0, 32)
	btn.Position = UDim2.new(0, 0, 0, (orderIdx - 1) * 38)
	btn.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	btn.BackgroundTransparency = 0.14
	btn.BorderSizePixel = 0
	btn.Text = labelText
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 10
	btn.Font = Enum.Font.GothamBlack
	btn.Visible = false
	btn.ZIndex = 701
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke", btn)
	stroke.Color = getTheme().espColor
	stroke.Thickness = 1.3
	stroke.Transparency = 0.15

	local scale = Instance.new("UIScale", btn)
	scale.Scale = 1

	local pressTween = TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.91})
	local releaseTween = TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})

	local dragging = false
	local moved = false
	local dragStart = Vector2.zero
	local startPos = UDim2.new()

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			moved = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = btn.Position
			releaseTween:Cancel()
			pressTween:Play()
			spawnStarBurstAtCursor(btn, dragStart, 22)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - dragStart
			if delta.Magnitude > 8 then
				moved = true
			end
			if moved then
				btn.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if dragging then
				pressTween:Cancel()
				releaseTween:Play()
				if not moved and onClick then
					onClick()
				end
			end
			dragging = false
		end
	end)

	quickButtons[key] = {btn = btn, stroke = stroke}
	return btn
end

local function updateQuickBtnVisual(key, isFeatureOn, activeColor)
	local item = quickButtons[key]
	if not item then return end
	if isFeatureOn then
		item.btn.BackgroundColor3 = activeColor or Color3.fromRGB(30, 185, 105)
		item.stroke.Color = Color3.fromRGB(255, 255, 255)
	else
		item.btn.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
		item.stroke.Color = getTheme().espColor
	end
end

local function showQuickBtnForever(key)
	local item = quickButtons[key]
	if item then
		item.btn.Visible = true
	end
end

-- Nút bay lên / hạ xuống chỉ hiện khi đang bật FLY trên mobile
local flyUpBtn = Instance.new("TextButton", screenGui)
flyUpBtn.Name = "MobileFlyUp"
flyUpBtn.Size = UDim2.new(0, 44, 0, 44)
flyUpBtn.Position = UDim2.new(1, -60, 1, -135)
flyUpBtn.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
flyUpBtn.BackgroundTransparency = 0.2
flyUpBtn.Text = "▲"
flyUpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
flyUpBtn.TextSize = 16
flyUpBtn.Font = Enum.Font.GothamBlack
flyUpBtn.Visible = false
flyUpBtn.ZIndex = 702
Instance.new("UICorner", flyUpBtn).CornerRadius = UDim.new(1, 0)
local flyUpStroke = Instance.new("UIStroke", flyUpBtn)
flyUpStroke.Color = getTheme().espColor
flyUpStroke.Thickness = 1.2

local flyDownBtn = Instance.new("TextButton", screenGui)
flyDownBtn.Name = "MobileFlyDown"
flyDownBtn.Size = UDim2.new(0, 44, 0, 44)
flyDownBtn.Position = UDim2.new(1, -60, 1, -82)
flyDownBtn.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
flyDownBtn.BackgroundTransparency = 0.2
flyDownBtn.Text = "▼"
flyDownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
flyDownBtn.TextSize = 16
flyDownBtn.Font = Enum.Font.GothamBlack
flyDownBtn.Visible = false
flyDownBtn.ZIndex = 702
Instance.new("UICorner", flyDownBtn).CornerRadius = UDim.new(1, 0)
local flyDownStroke = Instance.new("UIStroke", flyDownBtn)
flyDownStroke.Color = getTheme().espColor
flyDownStroke.Thickness = 1.2

flyUpBtn.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		flyVerticalInput = 1
	end
end)
flyUpBtn.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		if flyVerticalInput == 1 then flyVerticalInput = 0 end
	end
end)

flyDownBtn.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		flyVerticalInput = -1
	end
end)
flyDownBtn.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		if flyVerticalInput == -1 then flyVerticalInput = 0 end
	end
end)

local setMenuVisible
local setMinimizedState
local toggleMenuShortcut

-- ================= INTRO (TỐI ƯU KHUNG HÌNH IPHONE X) =================
local introFrame = Instance.new("ImageLabel", screenGui)
introFrame.Size = UDim2.new(1, 0, 1, 0)
introFrame.Position = UDim2.new(0, 0, 0, 0)
introFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
introFrame.Image = INTRO_IMAGE
introFrame.ScaleType = Enum.ScaleType.Stretch
introFrame.ImageTransparency = 1
introFrame.ZIndex = 9999

local titleHolder = Instance.new("Frame", introFrame)
titleHolder.AnchorPoint = Vector2.new(0.5, 0.5)
titleHolder.Position = UDim2.new(0.5, 0, 0.36, 0)
titleHolder.Size = UDim2.new(0.92, 0, 0, 80)
titleHolder.BackgroundTransparency = 1
titleHolder.ZIndex = 10000

local titleLayout = Instance.new("UIListLayout", titleHolder)
titleLayout.FillDirection = Enum.FillDirection.Horizontal
titleLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
titleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
titleLayout.Padding = UDim.new(0, 1)

local titleStr = "OKAY-NNO_OBVN"
local letterLabels = {}
for idx = 1, #titleStr do
	local ch = string.sub(titleStr, idx, idx)
	local cell = Instance.new("Frame", titleHolder)
	cell.Size = UDim2.new(0, (ch == "-" or ch == "_") and 22 or 34, 0, 70)
	cell.BackgroundTransparency = 1
	cell.ZIndex = 10000

	local lbl = Instance.new("TextLabel", cell)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.new(0.5, 0, 0.5, 24)
	lbl.Size = UDim2.new(1, 6, 1, 6)
	lbl.BackgroundTransparency = 1
	lbl.Text = ch
	lbl.TextColor3 = Color3.fromRGB(15, 15, 25)
	lbl.TextSize = 50
	lbl.Font = Enum.Font.Fondamento
	lbl.TextTransparency = 1
	lbl.Rotation = -14
	lbl.ZIndex = 10001

	local lStroke = Instance.new("UIStroke", lbl)
	lStroke.Color = Color3.fromRGB(255, 255, 255)
	lStroke.Thickness = 1.6
	lStroke.Transparency = 1

	letterLabels[idx] = {label = lbl, stroke = lStroke}
end

local dividerLine = Instance.new("Frame", introFrame)
dividerLine.AnchorPoint = Vector2.new(0.5, 0.5)
dividerLine.Position = UDim2.new(0.5, 0, 0.46, 0)
dividerLine.Size = UDim2.new(0, 0, 0, 2)
dividerLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
dividerLine.BorderSizePixel = 0
dividerLine.BackgroundTransparency = 1
dividerLine.ZIndex = 10001
Instance.new("UICorner", dividerLine).CornerRadius = UDim.new(1, 0)

local subIntro = Instance.new("TextLabel", introFrame)
subIntro.AnchorPoint = Vector2.new(0.5, 0.5)
subIntro.Size = UDim2.new(0.9, 0, 0, 36)
subIntro.Position = UDim2.new(0.5, 0, 0.54, 14)
subIntro.BackgroundTransparency = 1
subIntro.Text = "★ OKAY-NNO_OBVN MOBILE ★"
subIntro.TextColor3 = Color3.fromRGB(255, 255, 255)
subIntro.TextSize = 18
subIntro.Font = Enum.Font.Fondamento
subIntro.TextTransparency = 1
subIntro.ZIndex = 10001
local subStroke = Instance.new("UIStroke", subIntro)
subStroke.Color = Color3.fromRGB(0, 0, 0)
subStroke.Thickness = 1.5
subStroke.Transparency = 1

local skipBtn = Instance.new("TextButton", introFrame)
skipBtn.Size = UDim2.new(0, 105, 0, 34)
skipBtn.Position = UDim2.new(1, -125, 0, 18)
skipBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
skipBtn.BackgroundTransparency = 0.25
skipBtn.Text = "SKIP >>"
skipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
skipBtn.TextSize = 14
skipBtn.Font = Enum.Font.GothamBold
skipBtn.TextTransparency = 1
skipBtn.ZIndex = 10002
Instance.new("UICorner", skipBtn).CornerRadius = UDim.new(0, 8)
local skipStroke = Instance.new("UIStroke", skipBtn)
skipStroke.Color = Color3.fromRGB(255, 255, 255)
skipStroke.Thickness = 1.2
skipStroke.Transparency = 1
addButtonAnimation(skipBtn, false)

local loadingLabel = Instance.new("TextLabel", introFrame)
loadingLabel.Size = UDim2.new(0, 220, 0, 22)
loadingLabel.Position = UDim2.new(1, -238, 1, -50)
loadingLabel.BackgroundTransparency = 1
loadingLabel.Text = "LOADING SCRIPT..."
loadingLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
loadingLabel.TextSize = 12
loadingLabel.Font = Enum.Font.GothamBold
loadingLabel.TextXAlignment = Enum.TextXAlignment.Right
loadingLabel.TextTransparency = 1
loadingLabel.ZIndex = 10002
local loadingStroke = Instance.new("UIStroke", loadingLabel)
loadingStroke.Color = Color3.fromRGB(0, 0, 0)
loadingStroke.Thickness = 1.3
loadingStroke.Transparency = 1

local loadBarBg = Instance.new("Frame", introFrame)
loadBarBg.Size = UDim2.new(0, 180, 0, 5)
loadBarBg.Position = UDim2.new(1, -198, 1, -24)
loadBarBg.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
loadBarBg.BackgroundTransparency = 1
loadBarBg.BorderSizePixel = 0
loadBarBg.ZIndex = 10002
Instance.new("UICorner", loadBarBg).CornerRadius = UDim.new(1, 0)

local loadBarFill = Instance.new("Frame", loadBarBg)
loadBarFill.Size = UDim2.new(0, 0, 1, 0)
loadBarFill.BackgroundColor3 = Color3.fromRGB(115, 215, 255)
loadBarFill.BackgroundTransparency = 1
loadBarFill.BorderSizePixel = 0
loadBarFill.ZIndex = 10003
Instance.new("UICorner", loadBarFill).CornerRadius = UDim.new(1, 0)

local ambientStars = {}
for s = 1, 14 do
	local sp = Instance.new("TextLabel", introFrame)
	sp.BackgroundTransparency = 1
	sp.Text = "★"
	sp.TextColor3 = starPalette[rng:NextInteger(1, #starPalette)]
	sp.TextSize = rng:NextInteger(12, 18)
	sp.Font = Enum.Font.SourceSansBold
	sp.Position = UDim2.new(rng:NextNumber(0.05, 0.95), 0, rng:NextNumber(0.08, 0.92), 0)
	sp.TextTransparency = 1
	sp.ZIndex = 10000
	ambientStars[s] = {
		gui = sp,
		baseY = sp.Position.Y.Scale,
		phase = rng:NextNumber(0, math.pi * 2),
		speed = rng:NextNumber(2.2, 4.5)
	}
end

local introSkipped = false
local animConn = nil

local function openMenuAfterIntro()
	if setMenuVisible then
		setMenuVisible(true)
	end
end

local function finishIntroImmediate()
	if introSkipped or not introFrame.Parent then return end
	introSkipped = true
	if animConn then
		animConn:Disconnect()
		animConn = nil
	end
	introFrame:Destroy()
	openMenuAfterIntro()
end

skipBtn.MouseButton1Click:Connect(finishIntroImmediate)

task.spawn(function()
	local totalIntroDuration = 4.2
	TweenService:Create(introFrame, TweenInfo.new(0.6), {ImageTransparency = 0}):Play()
	TweenService:Create(skipBtn, TweenInfo.new(0.4), {TextTransparency = 0, BackgroundTransparency = 0.25}):Play()
	TweenService:Create(skipStroke, TweenInfo.new(0.4), {Transparency = 0}):Play()
	TweenService:Create(loadingLabel, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
	TweenService:Create(loadingStroke, TweenInfo.new(0.4), {Transparency = 0}):Play()
	TweenService:Create(loadBarBg, TweenInfo.new(0.4), {BackgroundTransparency = 0.35}):Play()
	TweenService:Create(loadBarFill, TweenInfo.new(0.4), {BackgroundTransparency = 0}):Play()
	TweenService:Create(loadBarFill, TweenInfo.new(totalIntroDuration - 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 1, 0)}):Play()

	task.spawn(function()
		for idx, item in ipairs(letterLabels) do
			if introSkipped or not introFrame.Parent then return end
			TweenService:Create(item.label, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, 0, 0.5, 0),
				TextTransparency = 0,
				Rotation = 0
			}):Play()
			TweenService:Create(item.stroke, TweenInfo.new(0.3), {Transparency = 0.15}):Play()
			task.wait(0.045)
		end

		if introSkipped or not introFrame.Parent then return end
		TweenService:Create(dividerLine, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 320, 0, 2),
			BackgroundTransparency = 0.15
		}):Play()
		TweenService:Create(subIntro, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0.54, 0),
			TextTransparency = 0
		}):Play()
		TweenService:Create(subStroke, TweenInfo.new(0.4), {Transparency = 0.2}):Play()
	end)

	local startTime = tick()
	animConn = RunService.RenderStepped:Connect(function()
		if introSkipped or not introFrame.Parent then
			if animConn then animConn:Disconnect() animConn = nil end
			return
		end
		local elapsed = tick() - startTime

		for idx, item in ipairs(letterLabels) do
			if elapsed > (idx * 0.045 + 0.35) then
				local waveY = math.sin((elapsed * 4.5) - (idx * 0.45)) * 4
				item.label.Position = UDim2.new(0.5, 0, 0.5, waveY)
			end
		end

		for _, st in ipairs(ambientStars) do
			local twinkle = 0.35 + math.abs(math.sin(elapsed * st.speed + st.phase)) * 0.65
			st.gui.TextTransparency = 1 - (twinkle * math.clamp(elapsed * 1.5, 0, 1))
			st.gui.Position = UDim2.new(st.gui.Position.X.Scale, 0, st.baseY + math.sin(elapsed * 1.5 + st.phase) * 0.015, 0)
		end

		local pct = math.clamp(math.floor((elapsed / totalIntroDuration) * 100), 0, 100)
		local dots = string.rep(".", (math.floor(elapsed * 3) % 3) + 1)
		loadingLabel.Text = "LOADING SCRIPT " .. pct .. "%" .. dots
	end)

	local waitStart = tick()
	while tick() - waitStart < totalIntroDuration do
		if introSkipped or not introFrame.Parent then return end
		task.wait(0.05)
	end

	if introSkipped or not introFrame.Parent then return end
	if animConn then animConn:Disconnect() animConn = nil end

	local tweenOut = TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local t1 = TweenService:Create(introFrame, tweenOut, {ImageTransparency = 1})
	TweenService:Create(subIntro, tweenOut, {TextTransparency = 1}):Play()
	TweenService:Create(subStroke, tweenOut, {Transparency = 1}):Play()
	TweenService:Create(dividerLine, tweenOut, {BackgroundTransparency = 1}):Play()
	TweenService:Create(skipBtn, tweenOut, {TextTransparency = 1, BackgroundTransparency = 1}):Play()
	TweenService:Create(skipStroke, tweenOut, {Transparency = 1}):Play()
	TweenService:Create(loadingLabel, tweenOut, {TextTransparency = 1}):Play()
	TweenService:Create(loadingStroke, tweenOut, {Transparency = 1}):Play()
	TweenService:Create(loadBarBg, tweenOut, {BackgroundTransparency = 1}):Play()
	TweenService:Create(loadBarFill, tweenOut, {BackgroundTransparency = 1}):Play()

	for _, item in ipairs(letterLabels) do
		TweenService:Create(item.label, tweenOut, {TextTransparency = 1}):Play()
		TweenService:Create(item.stroke, tweenOut, {Transparency = 1}):Play()
	end
	for _, st in ipairs(ambientStars) do
		TweenService:Create(st.gui, tweenOut, {TextTransparency = 1}):Play()
	end

	t1:Play()
	t1.Completed:Connect(function()
		if introFrame and introFrame.Parent then
			introFrame:Destroy()
		end
		openMenuAfterIntro()
	end)
end)
-- ================= MENU CHÍNH (GỌN CHO IPHONE X) & 4 TAB =================
local FULL_MENU_SIZE = UDim2.new(0, 244, 0, 276)
savedFullPos = UDim2.new(0.5, -122, 0.5, -138)

local mainFrame = Instance.new("Frame", screenGui)
mainFrame.Name = "OKAY-NNO_OBVN"
mainFrame.Size = FULL_MENU_SIZE
mainFrame.Position = savedFullPos
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
mainFrame.BackgroundTransparency = 0.1
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = Color3.fromRGB(255, 255, 255)
mainStroke.Thickness = 1.4

local strokeGradient = Instance.new("UIGradient", mainStroke)
strokeGradient.Color = getTheme().gradient
strokeGradient.Rotation = 0

task.spawn(function()
	while screenGui.Parent do
		if mainFrame.Visible then
			strokeGradient.Rotation = (strokeGradient.Rotation + 2) % 360
		end
		if miniBar.Visible then
			miniGradient.Rotation = (miniGradient.Rotation + 4) % 360
		end
		task.wait(0.03)
	end
end)

local menuScale = Instance.new("UIScale", mainFrame)
menuScale.Scale = 0.85

local isMenuOpen = false
local isMenuAnimating = false

setMinimizedState = function(mini)
	if isMiniAnimating then return end
	if mini == isMinimized then return end
	isMiniAnimating = true
	isMinimized = mini

	if mini then
		if mainFrame.Visible then
			savedFullPos = mainFrame.Position
			local shrinkScale = TweenService:Create(menuScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Scale = 0.72})
			local fadeBg = TweenService:Create(mainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
			local fadeStroke = TweenService:Create(mainStroke, TweenInfo.new(0.16), {Transparency = 1})
			shrinkScale:Play()
			fadeBg:Play()
			fadeStroke:Play()
			shrinkScale.Completed:Connect(function()
				if isMinimized then
					mainFrame.Visible = false
				end
			end)
		end

		miniBar.Position = UDim2.new(0.5, 0, 0, TOP_BAR_Y - 10)
		miniBar.BackgroundTransparency = 0.85
		miniStroke.Transparency = 1
		miniScale.Scale = 0.72
		miniBar.Visible = true

		local popScale = TweenService:Create(miniScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
		local slidePos = TweenService:Create(miniBar, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, TOP_BAR_Y),
			BackgroundTransparency = 0.16
		})
		local showStroke = TweenService:Create(miniStroke, TweenInfo.new(0.2), {Transparency = 0.1})

		popScale:Play()
		slidePos:Play()
		showStroke:Play()
		popScale.Completed:Connect(function()
			isMiniAnimating = false
		end)
	else
		local hideScale = TweenService:Create(miniScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.78})
		local hidePos = TweenService:Create(miniBar, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, TOP_BAR_Y - 8),
			BackgroundTransparency = 0.9
		})
		local hideStroke = TweenService:Create(miniStroke, TweenInfo.new(0.14), {Transparency = 1})

		hideScale:Play()
		hidePos:Play()
		hideStroke:Play()
		hideScale.Completed:Connect(function()
			if not isMinimized then
				miniBar.Visible = false
			end
			if isMenuOpen then
				mainFrame.Position = savedFullPos
				mainFrame.Size = FULL_MENU_SIZE
				mainFrame.Visible = true
				menuScale.Scale = 0.8
				mainFrame.BackgroundTransparency = 1
				mainStroke.Transparency = 1

				local openScale = TweenService:Create(menuScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
				local openBg = TweenService:Create(mainFrame, TweenInfo.new(0.16), {BackgroundTransparency = 0.1})
				local openStroke = TweenService:Create(mainStroke, TweenInfo.new(0.16), {Transparency = 0})
				openScale:Play()
				openBg:Play()
				openStroke:Play()
				openScale.Completed:Connect(function()
					isMiniAnimating = false
				end)
			else
				isMiniAnimating = false
			end
		end)
	end
end

setMenuVisible = function(openState)
	if isMenuAnimating or isMiniAnimating then return end
	if openState and isMinimized then
		isMenuOpen = true
		setMinimizedState(false)
		return
	end
	if isMenuOpen == openState then return end
	isMenuAnimating = true
	isMenuOpen = openState

	if openState then
		mainFrame.Position = savedFullPos
		mainFrame.Visible = true
		menuScale.Scale = 0.85
		mainFrame.BackgroundTransparency = 1
		mainStroke.Transparency = 1

		local openScale = TweenService:Create(menuScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
		local openBg = TweenService:Create(mainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.1})
		local openStroke = TweenService:Create(mainStroke, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0})

		openScale:Play()
		openBg:Play()
		openStroke:Play()
		openScale.Completed:Connect(function()
			isMenuAnimating = false
		end)
	else
		local closeScale = TweenService:Create(menuScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.85})
		local closeBg = TweenService:Create(mainFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
		local closeStroke = TweenService:Create(mainStroke, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Transparency = 1})

		closeScale:Play()
		closeBg:Play()
		closeStroke:Play()
		closeScale.Completed:Connect(function()
			if not isMenuOpen then
				mainFrame.Visible = false
			end
			isMenuAnimating = false
		end)
	end
end

toggleMenuShortcut = function()
	if isMiniAnimating or isMenuAnimating then return end
	if isMinimized then
		isMenuOpen = true
		setMinimizedState(false)
	elseif isMenuOpen then
		isMenuOpen = false
		setMinimizedState(true)
	else
		setMenuVisible(true)
	end
end

expandMenuBtn.MouseButton1Click:Connect(function()
	isMenuOpen = true
	setMinimizedState(false)
end)

local bgImage = Instance.new("ImageLabel", mainFrame)
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = getTheme().menuBg
bgImage.ImageTransparency = 0.68
bgImage.ScaleType = Enum.ScaleType.Stretch

local titleBar = Instance.new("TextButton", mainFrame)
titleBar.Size = UDim2.new(1, 0, 0, 34)
titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
titleBar.BackgroundTransparency = 0.35
titleBar.Text = "  ✦ OKAY-NNO_OBVN"
titleBar.TextColor3 = Color3.fromRGB(240, 248, 255)
titleBar.TextSize = 11
titleBar.Font = Enum.Font.Fondamento
titleBar.TextXAlignment = Enum.TextXAlignment.Left
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

local titleStroke = Instance.new("UIStroke", titleBar)
titleStroke.Color = getTheme().titleStroke
titleStroke.Thickness = 0.8
titleStroke.Transparency = 0.35

-- Góc phải đổi từ — thành X để thu nhỏ menu
local minimizeBtn = Instance.new("TextButton", titleBar)
minimizeBtn.AnchorPoint = Vector2.new(1, 0.5)
minimizeBtn.Position = UDim2.new(1, -6, 0.5, 0)
minimizeBtn.Size = UDim2.new(0, 20, 0, 20)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(48, 24, 32)
minimizeBtn.Text = "X"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 85, 105)
minimizeBtn.TextSize = 11
minimizeBtn.Font = Enum.Font.GothamBlack
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(minimizeBtn, false)

local themeBtn = Instance.new("TextButton", titleBar)
themeBtn.AnchorPoint = Vector2.new(1, 0.5)
themeBtn.Position = UDim2.new(1, -30, 0.5, 0)
themeBtn.Size = UDim2.new(0, 20, 0, 20)
themeBtn.BackgroundColor3 = Color3.fromRGB(35, 38, 52)
themeBtn.Text = "🎨"
themeBtn.TextSize = 10
themeBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", themeBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(themeBtn, false)

minimizeBtn.MouseButton1Click:Connect(function()
	isMenuOpen = false
	setMinimizedState(true)
end)

local dragging, dragInput, dragStart, startPos
titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)

titleBar.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		savedFullPos = mainFrame.Position
	end
end)

-- 4 TAB GỌN TRONG CHIỀU NGANG 244PX
local tabW = 56
local tabGap = 2
local tabStartX = 4

local tabMainBtn = Instance.new("TextButton", mainFrame)
tabMainBtn.Size = UDim2.new(0, tabW, 0, 24)
tabMainBtn.Position = UDim2.new(0, tabStartX + (tabW + tabGap) * 0, 0, 38)
tabMainBtn.BackgroundColor3 = getTheme().accent
tabMainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabMainBtn.Text = "MAIN"
tabMainBtn.TextSize = 8
tabMainBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", tabMainBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(tabMainBtn, true)

local tabSkyBtn = Instance.new("TextButton", mainFrame)
tabSkyBtn.Size = UDim2.new(0, tabW, 0, 24)
tabSkyBtn.Position = UDim2.new(0, tabStartX + (tabW + tabGap) * 1, 0, 38)
tabSkyBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
tabSkyBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
tabSkyBtn.Text = "SKY"
tabSkyBtn.TextSize = 8
tabSkyBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", tabSkyBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(tabSkyBtn, true)

local tabFixLagBtn = Instance.new("TextButton", mainFrame)
tabFixLagBtn.Size = UDim2.new(0, tabW, 0, 24)
tabFixLagBtn.Position = UDim2.new(0, tabStartX + (tabW + tabGap) * 2, 0, 38)
tabFixLagBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
tabFixLagBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
tabFixLagBtn.Text = "FIXLAG"
tabFixLagBtn.TextSize = 8
tabFixLagBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", tabFixLagBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(tabFixLagBtn, true)

local tabZoomBtn = Instance.new("TextButton", mainFrame)
tabZoomBtn.Size = UDim2.new(0, tabW, 0, 24)
tabZoomBtn.Position = UDim2.new(0, tabStartX + (tabW + tabGap) * 3, 0, 38)
tabZoomBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
tabZoomBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
tabZoomBtn.Text = "TELE/ZOOM"
tabZoomBtn.TextSize = 8
tabZoomBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", tabZoomBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(tabZoomBtn, true)

local mainContainer = Instance.new("ScrollingFrame", mainFrame)
mainContainer.Size = UDim2.new(1, 0, 1, -66)
mainContainer.Position = UDim2.new(0, 0, 0, 66)
mainContainer.BackgroundTransparency = 1
mainContainer.BorderSizePixel = 0
mainContainer.ScrollBarThickness = 3
mainContainer.CanvasSize = UDim2.new(0, 0, 0, 232)

local skyContainer = Instance.new("Frame", mainFrame)
skyContainer.Size = UDim2.new(1, 0, 1, -66)
skyContainer.Position = UDim2.new(0, 0, 0, 66)
skyContainer.BackgroundTransparency = 1
skyContainer.Visible = false

local fixLagContainer = Instance.new("Frame", mainFrame)
fixLagContainer.Size = UDim2.new(1, 0, 1, -66)
fixLagContainer.Position = UDim2.new(0, 0, 0, 66)
fixLagContainer.BackgroundTransparency = 1
fixLagContainer.Visible = false

local zoomContainer = Instance.new("Frame", mainFrame)
zoomContainer.Size = UDim2.new(1, 0, 1, -66)
zoomContainer.Position = UDim2.new(0, 0, 0, 66)
zoomContainer.BackgroundTransparency = 1
zoomContainer.Visible = false

local currentActiveTabBtn = tabMainBtn

local function switchTab(activeBtn, activeContainer)
	currentActiveTabBtn = activeBtn
	local allBtns = {tabMainBtn, tabSkyBtn, tabFixLagBtn, tabZoomBtn}
	local allContainers = {mainContainer, skyContainer, fixLagContainer, zoomContainer}
	local accent = getTheme().accent

	for _, c in ipairs(allContainers) do
		c.Visible = (c == activeContainer)
	end

	for _, b in ipairs(allBtns) do
		if b == activeBtn then
			TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = accent, TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
		else
			TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(40, 40, 50), TextColor3 = Color3.fromRGB(200, 200, 200)}):Play()
		end
	end
end

tabMainBtn.MouseButton1Click:Connect(function() switchTab(tabMainBtn, mainContainer) end)
tabSkyBtn.MouseButton1Click:Connect(function() switchTab(tabSkyBtn, skyContainer) end)
tabFixLagBtn.MouseButton1Click:Connect(function() switchTab(tabFixLagBtn, fixLagContainer) end)
tabZoomBtn.MouseButton1Click:Connect(function() switchTab(tabZoomBtn, zoomContainer) end)

-- ================= TAB MAIN (KHÔNG KEYBIND + NÚT CỘNG/TRỪ SPEED) =================
local flyBtn = Instance.new("TextButton", mainContainer)
flyBtn.Size = UDim2.new(0, 224, 0, 28)
flyBtn.Position = UDim2.new(0.5, -112, 0, 4)
flyBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
flyBtn.BackgroundTransparency = 0.2
flyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
flyBtn.Text = "FLY: TẮT"
flyBtn.TextSize = 10
flyBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", flyBtn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(flyBtn, true)

local espButton = Instance.new("TextButton", mainContainer)
espButton.Size = UDim2.new(0, 109, 0, 28)
espButton.Position = UDim2.new(0.5, -112, 0, 36)
espButton.BackgroundColor3 = getTheme().accent
espButton.BackgroundTransparency = 0.2
espButton.TextColor3 = Color3.fromRGB(255, 255, 255)
espButton.Text = "ESP 2D: TẮT"
espButton.TextSize = 10
espButton.Font = Enum.Font.GothamBold
Instance.new("UICorner", espButton).CornerRadius = UDim.new(0, 7)
addButtonAnimation(espButton, true)

local tracerButton = Instance.new("TextButton", mainContainer)
tracerButton.Size = UDim2.new(0, 109, 0, 28)
tracerButton.Position = UDim2.new(0.5, 3, 0, 36)
tracerButton.BackgroundColor3 = getTheme().accent
tracerButton.BackgroundTransparency = 0.2
tracerButton.TextColor3 = Color3.fromRGB(255, 255, 255)
tracerButton.Text = "TRACER: TẮT"
tracerButton.TextSize = 10
tracerButton.Font = Enum.Font.GothamBold
Instance.new("UICorner", tracerButton).CornerRadius = UDim.new(0, 7)
addButtonAnimation(tracerButton, true)

-- Cụm chỉnh Speed Fly bằng dấu - / +
local statusLabel = Instance.new("TextLabel", mainContainer)
statusLabel.Size = UDim2.new(0, 224, 0, 16)
statusLabel.Position = UDim2.new(0.5, -112, 0, 68)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Tốc độ Fly: " .. flySpeed
statusLabel.TextColor3 = Color3.fromRGB(225, 235, 250)
statusLabel.TextSize = 10
statusLabel.Font = Enum.Font.GothamBold

local flyMinusBtn = Instance.new("TextButton", mainContainer)
flyMinusBtn.Size = UDim2.new(0, 56, 0, 24)
flyMinusBtn.Position = UDim2.new(0.5, -112, 0, 86)
flyMinusBtn.BackgroundColor3 = Color3.fromRGB(36, 38, 54)
flyMinusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
flyMinusBtn.Text = "-"
flyMinusBtn.TextSize = 15
flyMinusBtn.Font = Enum.Font.GothamBlack
Instance.new("UICorner", flyMinusBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(flyMinusBtn, true)

local flySpeedValLbl = Instance.new("TextLabel", mainContainer)
flySpeedValLbl.Size = UDim2.new(0, 104, 0, 24)
flySpeedValLbl.Position = UDim2.new(0.5, -52, 0, 86)
flySpeedValLbl.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
flySpeedValLbl.BackgroundTransparency = 0.25
flySpeedValLbl.TextColor3 = Color3.fromRGB(140, 225, 255)
flySpeedValLbl.Text = tostring(flySpeed)
flySpeedValLbl.TextSize = 11
flySpeedValLbl.Font = Enum.Font.GothamBold
Instance.new("UICorner", flySpeedValLbl).CornerRadius = UDim.new(0, 6)

local flyPlusBtn = Instance.new("TextButton", mainContainer)
flyPlusBtn.Size = UDim2.new(0, 56, 0, 24)
flyPlusBtn.Position = UDim2.new(0.5, 56, 0, 86)
flyPlusBtn.BackgroundColor3 = Color3.fromRGB(36, 38, 54)
flyPlusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
flyPlusBtn.Text = "+"
flyPlusBtn.TextSize = 15
flyPlusBtn.Font = Enum.Font.GothamBlack
Instance.new("UICorner", flyPlusBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(flyPlusBtn, true)

local MIN_SPEED = 20
local MAX_SPEED = 2000
local STEP_FLY_SPEED = 25

local function setFlySpeedValue(newVal)
	flySpeed = math.clamp(newVal, MIN_SPEED, MAX_SPEED)
	statusLabel.Text = "Tốc độ Fly: " .. flySpeed
	flySpeedValLbl.Text = tostring(flySpeed)
end

flyMinusBtn.MouseButton1Click:Connect(function()
	setFlySpeedValue(flySpeed - STEP_FLY_SPEED)
end)
flyPlusBtn.MouseButton1Click:Connect(function()
	setFlySpeedValue(flySpeed + STEP_FLY_SPEED)
end)

-- Khung INVISIBLE + SPEED INVISIBLE dùng nút - / +
local invisBox = Instance.new("Frame", mainContainer)
invisBox.Name = "InvisSectionBox"
invisBox.Size = UDim2.new(0, 224, 0, 82)
invisBox.Position = UDim2.new(0.5, -112, 0, 116)
invisBox.BackgroundColor3 = Color3.fromRGB(18, 19, 28)
invisBox.BackgroundTransparency = 0.25
invisBox.BorderSizePixel = 0
Instance.new("UICorner", invisBox).CornerRadius = UDim.new(0, 9)
local invisBoxStroke = Instance.new("UIStroke", invisBox)
invisBoxStroke.Color = Color3.fromRGB(115, 110, 175)
invisBoxStroke.Thickness = 1
invisBoxStroke.Transparency = 0.2

local invisBtn = Instance.new("TextButton", invisBox)
invisBtn.Size = UDim2.new(1, -12, 0, 26)
invisBtn.Position = UDim2.new(0, 6, 0, 6)
invisBtn.BackgroundColor3 = Color3.fromRGB(85, 70, 145)
invisBtn.BackgroundTransparency = 0.15
invisBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
invisBtn.Text = "INVISIBLE: TẮT"
invisBtn.TextSize = 10
invisBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", invisBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(invisBtn, true)

local invisSpeedLabel = Instance.new("TextLabel", invisBox)
invisSpeedLabel.Size = UDim2.new(0, 92, 0, 24)
invisSpeedLabel.Position = UDim2.new(0, 6, 0, 42)
invisSpeedLabel.BackgroundTransparency = 1
invisSpeedLabel.Text = "Speed Invis:"
invisSpeedLabel.TextColor3 = Color3.fromRGB(225, 235, 250)
invisSpeedLabel.TextSize = 10
invisSpeedLabel.Font = Enum.Font.GothamBold
invisSpeedLabel.TextXAlignment = Enum.TextXAlignment.Left

local invisMinusBtn = Instance.new("TextButton", invisBox)
invisMinusBtn.Size = UDim2.new(0, 32, 0, 24)
invisMinusBtn.Position = UDim2.new(0, 98, 0, 42)
invisMinusBtn.BackgroundColor3 = Color3.fromRGB(36, 38, 54)
invisMinusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
invisMinusBtn.Text = "-"
invisMinusBtn.TextSize = 14
invisMinusBtn.Font = Enum.Font.GothamBlack
Instance.new("UICorner", invisMinusBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(invisMinusBtn, true)

local invisSpeedValLbl = Instance.new("TextLabel", invisBox)
invisSpeedValLbl.Size = UDim2.new(0, 50, 0, 24)
invisSpeedValLbl.Position = UDim2.new(0, 133, 0, 42)
invisSpeedValLbl.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
invisSpeedValLbl.BackgroundTransparency = 0.25
invisSpeedValLbl.TextColor3 = Color3.fromRGB(175, 255, 205)
invisSpeedValLbl.Text = tostring(invisSpeed)
invisSpeedValLbl.TextSize = 10
invisSpeedValLbl.Font = Enum.Font.GothamBold
Instance.new("UICorner", invisSpeedValLbl).CornerRadius = UDim.new(0, 6)

local invisPlusBtn = Instance.new("TextButton", invisBox)
invisPlusBtn.Size = UDim2.new(0, 32, 0, 24)
invisPlusBtn.Position = UDim2.new(0, 186, 0, 42)
invisPlusBtn.BackgroundColor3 = Color3.fromRGB(36, 38, 54)
invisPlusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
invisPlusBtn.Text = "+"
invisPlusBtn.TextSize = 14
invisPlusBtn.Font = Enum.Font.GothamBlack
Instance.new("UICorner", invisPlusBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(invisPlusBtn, true)

local INVIS_MIN_SPEED = 16
local INVIS_MAX_SPEED = 500
local STEP_INVIS_SPEED = 15

local function setInvisSpeedValue(newVal)
	invisSpeed = math.clamp(newVal, INVIS_MIN_SPEED, INVIS_MAX_SPEED)
	invisSpeedValLbl.Text = tostring(invisSpeed)
	if isInvisEnabled then
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = invisSpeed end
	end
end

invisMinusBtn.MouseButton1Click:Connect(function()
	setInvisSpeedValue(invisSpeed - STEP_INVIS_SPEED)
end)
invisPlusBtn.MouseButton1Click:Connect(function()
	setInvisSpeedValue(invisSpeed + STEP_INVIS_SPEED)
end)

local minimizeActionBtn = Instance.new("TextButton", mainContainer)
minimizeActionBtn.Size = UDim2.new(0, 224, 0, 24)
minimizeActionBtn.Position = UDim2.new(0.5, -112, 0, 203)
minimizeActionBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
minimizeActionBtn.BackgroundTransparency = 0.3
minimizeActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeActionBtn.Text = "THU GỌN MENU"
minimizeActionBtn.TextSize = 10
minimizeActionBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", minimizeActionBtn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(minimizeActionBtn, true)

-- ================= TAB SKY =================
local sky1Btn = Instance.new("TextButton", skyContainer)
sky1Btn.Size = UDim2.new(0, 220, 0, 32)
sky1Btn.Position = UDim2.new(0.5, -110, 0, 12)
sky1Btn.BackgroundColor3 = Color3.fromRGB(30, 30, 80)
sky1Btn.BackgroundTransparency = 0.2
sky1Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
sky1Btn.Text = "🌙 STARRY NIGHT"
sky1Btn.TextSize = 10
sky1Btn.Font = Enum.Font.GothamBold
Instance.new("UICorner", sky1Btn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(sky1Btn, true)

local sky2Btn = Instance.new("TextButton", skyContainer)
sky2Btn.Size = UDim2.new(0, 220, 0, 32)
sky2Btn.Position = UDim2.new(0.5, -110, 0, 50)
sky2Btn.BackgroundColor3 = Color3.fromRGB(220, 110, 80)
sky2Btn.BackgroundTransparency = 0.2
sky2Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
sky2Btn.Text = "🌅 SUNSET"
sky2Btn.TextSize = 10
sky2Btn.Font = Enum.Font.GothamBold
Instance.new("UICorner", sky2Btn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(sky2Btn, true)

local sky3Btn = Instance.new("TextButton", skyContainer)
sky3Btn.Size = UDim2.new(0, 220, 0, 32)
sky3Btn.Position = UDim2.new(0.5, -110, 0, 88)
sky3Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
sky3Btn.BackgroundTransparency = 0.2
sky3Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
sky3Btn.Text = "☀️ DEFAULT"
sky3Btn.TextSize = 10
sky3Btn.Font = Enum.Font.GothamBold
Instance.new("UICorner", sky3Btn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(sky3Btn, true)

-- ================= TAB FIXLAG =================
local fixLagBtn = Instance.new("TextButton", fixLagContainer)
fixLagBtn.Size = UDim2.new(0, 220, 0, 34)
fixLagBtn.Position = UDim2.new(0.5, -110, 0, 14)
fixLagBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 100)
fixLagBtn.BackgroundTransparency = 0.2
fixLagBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fixLagBtn.Text = "⚡ FIXLAG (60FPS SAFE)"
fixLagBtn.TextSize = 10
fixLagBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", fixLagBtn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(fixLagBtn, true)

local fullBrightBtn = Instance.new("TextButton", fixLagContainer)
fullBrightBtn.Size = UDim2.new(0, 220, 0, 32)
fullBrightBtn.Position = UDim2.new(0.5, -110, 0, 56)
fullBrightBtn.BackgroundColor3 = Color3.fromRGB(75, 85, 115)
fullBrightBtn.BackgroundTransparency = 0.2
fullBrightBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fullBrightBtn.Text = "💡 FULLBRIGHT: TẮT"
fullBrightBtn.TextSize = 10
fullBrightBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", fullBrightBtn).CornerRadius = UDim.new(0, 7)
addButtonAnimation(fullBrightBtn, true)

-- ================= TAB TELE / ZOOM + SEARCH BAR =================
local zoomInput = Instance.new("TextBox", zoomContainer)
zoomInput.Size = UDim2.new(0, 140, 0, 24)
zoomInput.Position = UDim2.new(0.5, -112, 0, 4)
zoomInput.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
zoomInput.TextColor3 = Color3.fromRGB(255, 255, 255)
zoomInput.PlaceholderText = "Nhập zoom..."
zoomInput.Text = tostring(player.CameraMaxZoomDistance)
zoomInput.TextSize = 10
zoomInput.Font = Enum.Font.Gotham
Instance.new("UICorner", zoomInput).CornerRadius = UDim.new(0, 6)

local applyZoomBtn = Instance.new("TextButton", zoomContainer)
applyZoomBtn.Size = UDim2.new(0, 78, 0, 24)
applyZoomBtn.Position = UDim2.new(0.5, 34, 0, 4)
applyZoomBtn.BackgroundColor3 = getTheme().accent
applyZoomBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
applyZoomBtn.Text = "ZOOM"
applyZoomBtn.TextSize = 10
applyZoomBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", applyZoomBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(applyZoomBtn, true)

local searchBox = Instance.new("TextBox", zoomContainer)
searchBox.Size = UDim2.new(0, 164, 0, 24)
searchBox.Position = UDim2.new(0.5, -112, 0, 32)
searchBox.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.PlaceholderText = "🔍 Tìm tên player..."
searchBox.Text = ""
searchBox.TextSize = 10
searchBox.Font = Enum.Font.Gotham
searchBox.ClearTextOnFocus = false
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

local updatePlayerBtn = Instance.new("TextButton", zoomContainer)
updatePlayerBtn.Size = UDim2.new(0, 54, 0, 24)
updatePlayerBtn.Position = UDim2.new(0.5, 58, 0, 32)
updatePlayerBtn.BackgroundColor3 = Color3.fromRGB(0, 160, 100)
updatePlayerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
updatePlayerBtn.Text = "🔄 A-Z"
updatePlayerBtn.TextSize = 9
updatePlayerBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", updatePlayerBtn).CornerRadius = UDim.new(0, 6)
addButtonAnimation(updatePlayerBtn, true)

local playerScroll = Instance.new("ScrollingFrame", zoomContainer)
playerScroll.Size = UDim2.new(0, 224, 1, -64)
playerScroll.Position = UDim2.new(0.5, -112, 0, 60)
playerScroll.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
playerScroll.BackgroundTransparency = 0.5
playerScroll.BorderSizePixel = 0
playerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playerScroll.ScrollBarThickness = 3
playerScroll.ElasticBehavior = Enum.ElasticBehavior.Never
Instance.new("UICorner", playerScroll).CornerRadius = UDim.new(0, 6)

local playerListLayout = Instance.new("UIListLayout", playerScroll)
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerListLayout.Padding = UDim.new(0, 3)

local function refreshPlayerList()
	for _, child in ipairs(playerScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end

	local query = string.lower(searchBox.Text or "")
	local otherPlayers = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			if query == "" or string.find(string.lower(p.Name), query, 1, true) or string.find(string.lower(p.DisplayName), query, 1, true) then
				table.insert(otherPlayers, p)
			end
		end
	end

	table.sort(otherPlayers, function(a, b)
		return string.lower(a.Name) < string.lower(b.Name)
	end)

	for idx, p in ipairs(otherPlayers) do
		local pBtn = Instance.new("TextButton", playerScroll)
		pBtn.LayoutOrder = idx
		pBtn.Size = UDim2.new(1, -6, 0, 26)
		pBtn.BackgroundColor3 = (selectedTarget == p) and getTheme().accent or Color3.fromRGB(40, 40, 55)
		pBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		pBtn.Text = "  " .. p.Name .. " (@" .. p.DisplayName .. ")"
		pBtn.TextSize = 10
		pBtn.Font = Enum.Font.Gotham
		pBtn.TextXAlignment = Enum.TextXAlignment.Left
		Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 6)
		addButtonAnimation(pBtn, true)

		pBtn.MouseButton1Click:Connect(function()
			selectedTarget = p
			refreshPlayerList()
			local targetChar = p.Character
			local targetHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
			local myChar = player.Character
			local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			if targetHrp and myHrp then
				myHrp.CFrame = targetHrp.CFrame + Vector3.new(0, 3, 0)
				showToast("TELEPORT -> " .. p.Name, getTheme().accent)
			end
		end)
	end

	playerScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(0, #otherPlayers * 29 + 4))
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refreshPlayerList)
updatePlayerBtn.MouseButton1Click:Connect(refreshPlayerList)
refreshPlayerList()

applyZoomBtn.MouseButton1Click:Connect(function()
	local val = tonumber(zoomInput.Text)
	if val then
		player.CameraMaxZoomDistance = val
		showToast("MAX ZOOM: " .. val .. "m", getTheme().accent)
	end
end)

local applyThemeVisuals

themeBtn.MouseButton1Click:Connect(function()
	currentThemeIdx = (currentThemeIdx % #themes) + 1
	local th = getTheme()
	if applyThemeVisuals then
		applyThemeVisuals(th)
	end
	showToast("THEME: " .. th.name, th.titleStroke)
end)
-- ================= LOGIC FIXLAG & FULLBRIGHT (60FPS SAFE) =================
local function applyFullBright(enable)
	fullBrightEnabled = enable
	if enable then
		fullBrightBtn.Text = "💡 FULLBRIGHT: BẬT"
		fullBrightBtn.BackgroundColor3 = Color3.fromRGB(230, 185, 45)
		fullBrightBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
		showToast("FULLBRIGHT: BẬT", Color3.fromRGB(230, 185, 45))

		Lighting.FogColor = Color3.fromRGB(255, 255, 255)
		Lighting.FogEnd = math.huge
		Lighting.FogStart = math.huge
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.Brightness = 5
		Lighting.ColorShift_Bottom = Color3.fromRGB(255, 255, 255)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		Lighting.Outlines = true
	else
		fullBrightBtn.Text = "💡 FULLBRIGHT: TẮT"
		fullBrightBtn.BackgroundColor3 = Color3.fromRGB(75, 85, 115)
		fullBrightBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		showToast("FULLBRIGHT: TẮT", Color3.fromRGB(140, 150, 175))

		Lighting.FogStart = 0
		Lighting.FogEnd = 100000
		Lighting.ClockTime = 14
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.fromRGB(128, 128, 128)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
		Lighting.ColorShift_Top = Color3.fromRGB(0, 0, 0)
		Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
		Lighting.Outlines = false
	end
end

local isFixingLag = false
local function applyFixLag()
	if isFixingLag then return end
	isFixingLag = true
	fixLagBtn.Text = "ĐANG TỐI ƯU..."

	task.spawn(function()
		local playerChars = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				table.insert(playerChars, p.Character)
			end
		end

		local allDesc = workspace:GetDescendants()
		for i, v in ipairs(allDesc) do
			if v and v.Parent then
				local skip = (v.Name == "CustomSky")
				if not skip then
					for _, ch in ipairs(playerChars) do
						if v:IsDescendantOf(ch) then
							skip = true
							break
						end
					end
				end

				if not skip then
					if v:IsA("BasePart") then
						v.Material = Enum.Material.SmoothPlastic
						v.CastShadow = false
					elseif v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Explosion") or v:IsA("Sparkles") or v:IsA("Fire") then
						v.Enabled = false
					elseif v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("SunRaysEffect") then
						v.Enabled = false
					elseif v:IsA("Decal") or v:IsA("Texture") then
						v.Texture = ""
					elseif v:IsA("Sky") then
						v.Parent = nil
					end
				end
			end
			if i % 1000 == 0 then
				task.wait()
			end
		end

		isFixingLag = false
		fixLagBtn.Text = "⚡ FIXLAG (XONG)"
		fixLagBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
		showToast("FIXLAG: ĐÃ TỐI ƯU XONG!", Color3.fromRGB(0, 210, 110))
	end)
end

fixLagBtn.MouseButton1Click:Connect(applyFixLag)
fullBrightBtn.MouseButton1Click:Connect(function()
	applyFullBright(not fullBrightEnabled)
end)

-- ================= LOGIC SKY =================
local function applySky(skyType, isRespawn)
	currentSkyType = skyType
	if not isRespawn then
		for _, child in ipairs(Lighting:GetChildren()) do
			if child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("SunRaysEffect") or child.Name == "AnimeSunsetCC" then
				child:Destroy()
			end
		end
	end

	if skyType == "starrynight" then
		if not Lighting:FindFirstChild("CustomSky") then
			local newSky = Instance.new("Sky", Lighting)
			newSky.Name = "CustomSky"
			newSky.SkyboxBk, newSky.SkyboxDn, newSky.SkyboxFt, newSky.SkyboxLf, newSky.SkyboxRt, newSky.SkyboxUp =
				"rbxassetid://159454286", "rbxassetid://159454296", "rbxassetid://159454293",
				"rbxassetid://159454284", "rbxassetid://159454288", "rbxassetid://159454300"
		end
		Lighting.ClockTime = 0
		Lighting.Brightness = 1.8
		Lighting.Ambient = Color3.fromRGB(65, 65, 105)
		Lighting.OutdoorAmbient = Color3.fromRGB(80, 80, 120)
		Lighting.FogEnd = 100000
		if not isRespawn then showToast("SKY: STARRY NIGHT", Color3.fromRGB(130, 155, 255)) end
	elseif skyType == "animesunset" then
		if not Lighting:FindFirstChild("CustomSky") then
			local newSky = Instance.new("Sky", Lighting)
			newSky.Name = "CustomSky"
			newSky.SkyboxBk = "rbxassetid://600830600"
			newSky.SkyboxDn = "rbxassetid://600831331"
			newSky.SkyboxFt = "rbxassetid://600832039"
			newSky.SkyboxLf = "rbxassetid://600832775"
			newSky.SkyboxRt = "rbxassetid://600833662"
			newSky.SkyboxUp = "rbxassetid://600834379"
			newSky.SunAngularSize = 22
		end
		Lighting.ClockTime = 17.8
		Lighting.GeographicLatitude = 40
		Lighting.Brightness = 2.2
		Lighting.Ambient = Color3.fromRGB(135, 115, 110)
		Lighting.OutdoorAmbient = Color3.fromRGB(180, 140, 120)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 205, 150)
		Lighting.ColorShift_Bottom = Color3.fromRGB(140, 95, 110)
		Lighting.FogEnd = 100000

		local cc = Lighting:FindFirstChild("AnimeSunsetCC") or Instance.new("ColorCorrectionEffect", Lighting)
		cc.Name = "AnimeSunsetCC"
		cc.TintColor = Color3.fromRGB(255, 235, 215)
		cc.Saturation = 0.15
		cc.Contrast = 0.05
		if not isRespawn then showToast("SKY: ANIME SUNSET", Color3.fromRGB(255, 155, 110)) end
	else
		if Lighting:FindFirstChild("AnimeSunsetCC") then Lighting.AnimeSunsetCC:Destroy() end
		Lighting.FogEnd = 100000
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient =
			14, 2, Color3.fromRGB(128, 128, 128), Color3.fromRGB(128, 128, 128)
		Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0)
		if not isRespawn then showToast("SKY: DEFAULT", Color3.fromRGB(200, 200, 210)) end
	end
end

sky1Btn.MouseButton1Click:Connect(function() applySky("starrynight", false) end)
sky2Btn.MouseButton1Click:Connect(function() applySky("animesunset", false) end)
sky3Btn.MouseButton1Click:Connect(function() applySky("default", false) end)

-- ================= LOGIC THEME ĐỒNG BỘ + FE INVIS + FLY =================
applyThemeVisuals = function(th)
	if not th then th = getTheme() end

	strokeGradient.Color = th.gradient
	miniGradient.Color = th.miniGradient
	titleStroke.Color = th.titleStroke
	bgImage.Image = th.menuBg
	miniAvatar.Image = th.miniImg

	perfStroke.Color = th.hudStroke
	perfLabel.TextColor3 = th.hudText
	countFrameStroke.Color = th.hudStroke
	countText.TextColor3 = th.hudText

	invisBoxStroke.Color = th.titleStroke
	applyZoomBtn.BackgroundColor3 = th.accent
	flyUpStroke.Color = th.espColor
	flyDownStroke.Color = th.espColor

	if not isEspEnabled then
		espButton.BackgroundColor3 = th.accent
	end
	if not isTracerEnabled then
		tracerButton.BackgroundColor3 = th.accent
	end

	updateQuickBtnVisual("fly", isFlying, Color3.fromRGB(50, 200, 100))
	updateQuickBtnVisual("esp", isEspEnabled, Color3.fromRGB(0, 200, 100))
	updateQuickBtnVisual("tracer", isTracerEnabled, Color3.fromRGB(0, 185, 115))
	updateQuickBtnVisual("invis", isInvisEnabled, Color3.fromRGB(30, 165, 95))

	switchTab(
		currentActiveTabBtn,
		(currentActiveTabBtn == tabMainBtn and mainContainer)
			or (currentActiveTabBtn == tabSkyBtn and skyContainer)
			or (currentActiveTabBtn == tabFixLagBtn and fixLagContainer)
			or zoomContainer
	)
	refreshPlayerList()

	for _, obj in pairs(espObjects) do
		for i = 1, 4 do
			obj.edges[i].BackgroundColor3 = th.espColor
		end
		obj.nameLbl.TextColor3 = th.nameColor
		obj.distLbl.TextColor3 = th.distColor
		obj.tracer.BackgroundColor3 = th.espColor
	end
end

espButton.BackgroundColor3 = getTheme().accent
tracerButton.BackgroundColor3 = getTheme().accent
invisBoxStroke.Color = getTheme().titleStroke

local function updateFlyBtnText()
	flyBtn.Text = "FLY: " .. (isFlying and "BẬT" or "TẮT")
end

local function updateInvisBtnText()
	invisBtn.Text = "INVISIBLE: " .. (isInvisEnabled and "BẬT" or "TẮT")
end

-- ================= LOGIC FE INVIS + SPEED =================
local invisFocusPart = nil
local fakeInvisName = "Ghost_" .. tostring(math.random(10000, 99999))
local originalInvisProps = {}
local NORMAL_WALK_SPEED = 16

local invisSound = SoundService:FindFirstChild("InvisSound")
if not invisSound then
	invisSound = Instance.new("Sound")
	invisSound.Name = "InvisSound"
	invisSound.SoundId = "rbxassetid://942127495"
	invisSound.Volume = 0.4
	invisSound.Parent = SoundService
end

local function playInvisSound()
	pcall(function() invisSound:Play() end)
end

local function setInvisWalkSpeed(v)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = v end
end

local function applyInvisTransparency(char, enable)
	if not char then return end
	if enable then
		table.clear(originalInvisProps)
		for _, p in ipairs(char:GetDescendants()) do
			if (p:IsA("BasePart") or p:IsA("Decal") or p:IsA("Texture")) and p.Name ~= "HumanoidRootPart" then
				originalInvisProps[p] = p.Transparency
				p.Transparency = 0.75
			end
		end
	else
		for p, t in pairs(originalInvisProps) do
			if p and p.Parent then p.Transparency = t end
		end
		table.clear(originalInvisProps)
	end
end

local function cleanupInvisFocus()
	player.ReplicationFocus = nil
	if invisFocusPart then
		invisFocusPart:Destroy()
		invisFocusPart = nil
	end
end

local function setInvisState(state)
	isInvisEnabled = state
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if state then
		if char then char.Name = fakeInvisName end
		applyInvisTransparency(char, true)
		setInvisWalkSpeed(invisSpeed)

		if root then
			cleanupInvisFocus()
			local part = Instance.new("Part")
			part.Name = "InvisFocus"
			part.Anchored = true
			part.CanCollide = false
			part.Transparency = 1
			part.Size = Vector3.new(1, 1, 1)
			part.CFrame = root.CFrame
			part.Parent = workspace
			invisFocusPart = part
			player.ReplicationFocus = part
		end

		invisBtn.BackgroundColor3 = Color3.fromRGB(30, 165, 95)
		showQuickBtnForever("invis")
	else
		if char then char.Name = player.Name end
		applyInvisTransparency(char, false)
		setInvisWalkSpeed(NORMAL_WALK_SPEED)
		cleanupInvisFocus()
		invisBtn.BackgroundColor3 = Color3.fromRGB(85, 70, 145)
	end

	updateInvisBtnText()
	updateQuickBtnVisual("invis", isInvisEnabled, Color3.fromRGB(30, 165, 95))
end

local function toggleInvis()
	playInvisSound()
	setInvisState(not isInvisEnabled)
	if isInvisEnabled then
		showToast("INVIS: BẬT (" .. invisSpeed .. ")", Color3.fromRGB(60, 225, 130))
	else
		showToast("INVIS: TẮT", Color3.fromRGB(165, 145, 225))
	end
end

invisBtn.MouseButton1Click:Connect(toggleInvis)

RunService.Heartbeat:Connect(function()
	if not isInvisEnabled then return end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if hum and hum.WalkSpeed ~= invisSpeed then
		hum.WalkSpeed = invisSpeed
	end

	if not root or not hum or hum.Health <= 0 then return end

	local current = root.CFrame
	local camOff = hum.CameraOffset
	if invisFocusPart then invisFocusPart.CFrame = current end

	local far = CFrame.new(current.Position + Vector3.new(5000, -5000, 1000))
	local offset = far:ToObjectSpace(current).Position

	root.CFrame = far
	hum.CameraOffset = offset
	RunService.RenderStepped:Wait()
	if root and root.Parent then
		root.CFrame = current
		hum.CameraOffset = camOff
	end
end)

-- ================= LOGIC FLY (JOYSTICK MOBILE + NÚT LÊN/XUỐNG) =================
local function applyFlyPhysics()
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return end
	local hrp = character.HumanoidRootPart
	local hum = character:FindFirstChildOfClass("Humanoid")

	if flyConn then flyConn:Disconnect() end
	if hrp:FindFirstChild("CustomFlyAttachment") then hrp.CustomFlyAttachment:Destroy() end
	if hrp:FindFirstChild("CustomFlyAlign") then hrp.CustomFlyAlign:Destroy() end
	if hrp:FindFirstChild("CustomFlyVelocity") then hrp.CustomFlyVelocity:Destroy() end

	flyBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 100)
	updateFlyBtnText()
	showQuickBtnForever("fly")
	updateQuickBtnVisual("fly", true, Color3.fromRGB(50, 200, 100))
	flyUpBtn.Visible = true
	flyDownBtn.Visible = true

	local att = Instance.new("Attachment", hrp)
	att.Name = "CustomFlyAttachment"

	local align = Instance.new("AlignOrientation", hrp)
	align.Name = "CustomFlyAlign"
	align.Attachment0 = att
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.CFrame = camera.CFrame
	align.MaxTorque = 9e9
	align.Responsiveness = 200

	local lv = Instance.new("LinearVelocity", hrp)
	lv.Name = "CustomFlyVelocity"
	lv.Attachment0 = att
	lv.VectorVelocity = Vector3.zero
	lv.MaxForce = 9e9
	lv.RelativeTo = Enum.ActuatorRelativeTo.World

	if hum then hum.PlatformStand = true end

	flyConn = RunService.RenderStepped:Connect(function()
		if not isFlying or not hrp.Parent then return end
		local moveDir = Vector3.zero
		local currentSpeed = flySpeed

		if hum and hum.MoveDirection.Magnitude > 0.05 then
			local lookFlat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
			if lookFlat.Magnitude > 0.001 then
				lookFlat = lookFlat.Unit
				local rightFlat = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z).Unit
				local forwardAmt = hum.MoveDirection:Dot(lookFlat)
				local rightAmt = hum.MoveDirection:Dot(rightFlat)
				moveDir = moveDir + (camera.CFrame.LookVector * forwardAmt) + (camera.CFrame.RightVector * rightAmt)
			else
				moveDir = moveDir + hum.MoveDirection
			end
		end

		if flyVerticalInput ~= 0 then
			moveDir = moveDir + Vector3.new(0, flyVerticalInput, 0)
		end

		if moveDir.Magnitude > 1 then
			moveDir = moveDir.Unit
		end

		lv.VectorVelocity = moveDir * currentSpeed
		align.CFrame = camera.CFrame
	end)
end

local function removeFlyPhysics()
	flyVerticalInput = 0
	flyBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
	updateFlyBtnText()
	updateQuickBtnVisual("fly", false, Color3.fromRGB(50, 200, 100))
	flyUpBtn.Visible = false
	flyDownBtn.Visible = false

	if flyConn then
		flyConn:Disconnect()
		flyConn = nil
	end

	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		local hrp = character.HumanoidRootPart
		if hrp:FindFirstChild("CustomFlyAttachment") then hrp.CustomFlyAttachment:Destroy() end
		if hrp:FindFirstChild("CustomFlyAlign") then hrp.CustomFlyAlign:Destroy() end
		if hrp:FindFirstChild("CustomFlyVelocity") then hrp.CustomFlyVelocity:Destroy() end
	end
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
end

local function toggleFly()
	isFlying = not isFlying
	if isFlying then
		applyFlyPhysics()
		showToast("FLY: BẬT (" .. flySpeed .. ")", Color3.fromRGB(50, 210, 110))
	else
		removeFlyPhysics()
		showToast("FLY: TẮT", Color3.fromRGB(235, 80, 80))
	end
end

flyBtn.MouseButton1Click:Connect(toggleFly)

-- ================= LOGIC ESP 2D BOX KHÉP KÍN + TÊN + MÉT + HP + TRACER =================
local STUDS_PER_METER = 3.57

local function makeBoxEdge()
	local edge = Instance.new("Frame", espFolder)
	edge.BackgroundColor3 = getTheme().espColor
	edge.BackgroundTransparency = 0.05
	edge.BorderSizePixel = 0
	edge.ZIndex = 20
	edge.Visible = false
	return edge
end

local function createGuiEsp(plr)
	if espObjects[plr] then return espObjects[plr] end
	local th = getTheme()

	local edges = {
		makeBoxEdge(),
		makeBoxEdge(),
		makeBoxEdge(),
		makeBoxEdge(),
	}

	local hpBg = Instance.new("Frame", espFolder)
	hpBg.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
	hpBg.BackgroundTransparency = 0.3
	hpBg.BorderSizePixel = 0
	hpBg.ZIndex = 20
	hpBg.Visible = false

	local hpBar = Instance.new("Frame", hpBg)
	hpBar.BackgroundColor3 = Color3.fromRGB(60, 235, 140)
	hpBar.BorderSizePixel = 0
	hpBar.ZIndex = 21
	hpBar.Size = UDim2.new(1, 0, 1, 0)

	local nameLbl = Instance.new("TextLabel", espFolder)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Size = UDim2.new(0, 180, 0, 13)
	nameLbl.AnchorPoint = Vector2.new(0.5, 1)
	nameLbl.TextColor3 = th.nameColor
	nameLbl.TextSize = 10
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.ZIndex = 22
	nameLbl.Visible = false
	local nameStroke = Instance.new("UIStroke", nameLbl)
	nameStroke.Color = Color3.fromRGB(0, 0, 0)
	nameStroke.Thickness = 1.1

	local distLbl = Instance.new("TextLabel", espFolder)
	distLbl.BackgroundTransparency = 1
	distLbl.Size = UDim2.new(0, 140, 0, 12)
	distLbl.AnchorPoint = Vector2.new(0.5, 1)
	distLbl.TextColor3 = th.distColor
	distLbl.TextSize = 9
	distLbl.Font = Enum.Font.GothamBold
	distLbl.ZIndex = 22
	distLbl.Visible = false
	local distStroke = Instance.new("UIStroke", distLbl)
	distStroke.Color = Color3.fromRGB(0, 0, 0)
	distStroke.Thickness = 1.1

	local tracer = Instance.new("Frame", espFolder)
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.BackgroundColor3 = th.espColor
	tracer.BackgroundTransparency = 0.25
	tracer.BorderSizePixel = 0
	tracer.ZIndex = 19
	tracer.Visible = false

	espObjects[plr] = {
		edges = edges,
		hpBg = hpBg,
		hpBar = hpBar,
		nameLbl = nameLbl,
		distLbl = distLbl,
		tracer = tracer,
		smoothHp = 1
	}
	return espObjects[plr]
end

local function setEdgesVisible(edges, vis)
	for i = 1, 4 do
		edges[i].Visible = vis
	end
end

local function hideSingleEsp(obj)
	setEdgesVisible(obj.edges, false)
	obj.hpBg.Visible = false
	obj.nameLbl.Visible = false
	obj.distLbl.Visible = false
	obj.tracer.Visible = false
end

local function removeGuiEsp(plr)
	local obj = espObjects[plr]
	if obj then
		for i = 1, 4 do
			obj.edges[i]:Destroy()
		end
		obj.hpBg:Destroy()
		obj.nameLbl:Destroy()
		obj.distLbl:Destroy()
		obj.tracer:Destroy()
		espObjects[plr] = nil
	end
end

for _, p in ipairs(Players:GetPlayers()) do if p ~= player then createGuiEsp(p) end end
Players.PlayerAdded:Connect(function(p) if p ~= player then createGuiEsp(p) end end)
Players.PlayerRemoving:Connect(function(p) removeGuiEsp(p) end)

local visualConn = nil
local function syncVisualLoop()
	if isAnyVisualActive() then
		if visualConn then return end
		visualConn = RunService.RenderStepped:Connect(function(dt)
			local viewportSize = camera.ViewportSize
			local bottomCenterX = viewportSize.X * 0.5
			local bottomCenterY = viewportSize.Y - 4
			local camPos = camera.CFrame.Position
			local activeCount = 0
			local totalOtherPlayers = math.max(0, #Players:GetPlayers() - 1)
			local lerpAlpha = math.clamp(dt * 12, 0, 1)

			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					local obj = createGuiEsp(p)
					local char = p.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if char and hrp and hum and hum.Health > 0 then
						activeCount = activeCount + 1

						local meters = math.floor(((hrp.Position - camPos).Magnitude / STUDS_PER_METER) + 0.5)
						local boxCFrame, boxSize = char:GetBoundingBox()
						local halfX = boxSize.X * 0.5
						local halfY = boxSize.Y * 0.5
						local halfZ = boxSize.Z * 0.5

						local minX, minY = math.huge, math.huge
						local maxX, maxY = -math.huge, -math.huge
						local anyInFront = false

						local corners3D = {
							boxCFrame * Vector3.new(-halfX, -halfY, -halfZ),
							boxCFrame * Vector3.new( halfX, -halfY, -halfZ),
							boxCFrame * Vector3.new(-halfX,  halfY, -halfZ),
							boxCFrame * Vector3.new( halfX,  halfY, -halfZ),
							boxCFrame * Vector3.new(-halfX, -halfY,  halfZ),
							boxCFrame * Vector3.new( halfX, -halfY,  halfZ),
							boxCFrame * Vector3.new(-halfX,  halfY,  halfZ),
							boxCFrame * Vector3.new( halfX,  halfY,  halfZ),
						}

						for i = 1, 8 do
							local sp = camera:WorldToViewportPoint(corners3D[i])
							if sp.Z > 0 then
								anyInFront = true
							end
							if sp.X < minX then minX = sp.X end
							if sp.X > maxX then maxX = sp.X end
							if sp.Y < minY then minY = sp.Y end
							if sp.Y > maxY then maxY = sp.Y end
						end

						local onScreenBox = anyInFront
							and maxX > 0 and minX < viewportSize.X
							and maxY > 0 and minY < viewportSize.Y
							and (maxX - minX) >= 2 and (maxY - minY) >= 4

						if isEspEnabled and onScreenBox then
							local w = maxX - minX
							local h = maxY - minY
							local t = 1.2
							local e = obj.edges
							local midX = (minX + maxX) * 0.5

							e[1].Position = UDim2.fromOffset(minX, minY)
							e[1].Size = UDim2.fromOffset(w, t)
							e[2].Position = UDim2.fromOffset(minX, maxY - t)
							e[2].Size = UDim2.fromOffset(w, t)
							e[3].Position = UDim2.fromOffset(minX, minY)
							e[3].Size = UDim2.fromOffset(t, h)
							e[4].Position = UDim2.fromOffset(maxX - t, minY)
							e[4].Size = UDim2.fromOffset(t, h)

							setEdgesVisible(e, true)

							obj.distLbl.Position = UDim2.fromOffset(midX, minY - 2)
							obj.distLbl.Text = "[" .. meters .. "m]"
							obj.distLbl.Visible = true

							obj.nameLbl.Position = UDim2.fromOffset(midX, minY - 14)
							obj.nameLbl.Text = p.Name
							obj.nameLbl.Visible = true

							local targetHpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
							obj.smoothHp = obj.smoothHp + (targetHpPct - obj.smoothHp) * lerpAlpha

							obj.hpBg.Position = UDim2.fromOffset(minX - 4, minY)
							obj.hpBg.Size = UDim2.fromOffset(2, h)
							obj.hpBg.Visible = true

							obj.hpBar.Position = UDim2.fromScale(0, 1 - obj.smoothHp)
							obj.hpBar.Size = UDim2.fromScale(1, obj.smoothHp)
							obj.hpBar.BackgroundColor3 = Color3.fromRGB(255 * (1 - obj.smoothHp), 255 * obj.smoothHp, 0)
						else
							setEdgesVisible(obj.edges, false)
							obj.hpBg.Visible = false
							obj.nameLbl.Visible = false
							obj.distLbl.Visible = false
						end

						if isTracerEnabled then
							local footScreen = camera:WorldToViewportPoint(boxCFrame * Vector3.new(0, -halfY, 0))
							local tx = footScreen.X
							local ty = footScreen.Y
							if footScreen.Z < 0 then
								tx = viewportSize.X - tx
								ty = viewportSize.Y - ty
							end
							tx = math.clamp(tx, 10, viewportSize.X - 10)
							ty = math.clamp(ty, 10, viewportSize.Y - 10)

							local dx = tx - bottomCenterX
							local dy = ty - bottomCenterY
							local len = math.sqrt(dx * dx + dy * dy)
							obj.tracer.Position = UDim2.fromOffset((bottomCenterX + tx) * 0.5, (bottomCenterY + ty) * 0.5)
							obj.tracer.Size = UDim2.fromOffset(len, 1)
							obj.tracer.Rotation = math.deg(math.atan2(dy, dx))
							obj.tracer.Visible = true
						else
							obj.tracer.Visible = false
						end
					else
						hideSingleEsp(obj)
					end
				end
			end

			countText.Text = "PLAYERS: " .. activeCount .. "/" .. totalOtherPlayers
		end)
	else
		if visualConn then
			visualConn:Disconnect()
			visualConn = nil
		end
		refreshIdlePlayerCount()
		for _, obj in pairs(espObjects) do
			hideSingleEsp(obj)
		end
	end
end

local function toggleEsp()
	local th = getTheme()
	isEspEnabled = not isEspEnabled
	if isEspEnabled then
		espButton.Text = "ESP 2D: BẬT"
		espButton.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
		showQuickBtnForever("esp")
		showToast("ESP 2D: BẬT", th.espColor)
	else
		espButton.Text = "ESP 2D: TẮT"
		espButton.BackgroundColor3 = th.accent
		showToast("ESP 2D: TẮT", Color3.fromRGB(140, 160, 200))
	end
	updateQuickBtnVisual("esp", isEspEnabled, Color3.fromRGB(0, 200, 100))
	syncVisualLoop()
end

local function toggleTracer()
	local th = getTheme()
	isTracerEnabled = not isTracerEnabled
	if isTracerEnabled then
		tracerButton.Text = "TRACER: BẬT"
		tracerButton.BackgroundColor3 = Color3.fromRGB(0, 185, 115)
		showQuickBtnForever("tracer")
		showToast("TRACER: BẬT", th.espColor)
	else
		tracerButton.Text = "TRACER: TẮT"
		tracerButton.BackgroundColor3 = th.accent
		showToast("TRACER: TẮT", Color3.fromRGB(140, 160, 200))
	end
	updateQuickBtnVisual("tracer", isTracerEnabled, Color3.fromRGB(0, 185, 115))
	syncVisualLoop()
end

-- Khởi tạo các nút nổi
createFloatingQuickBtn("fly", "FLY", 1, toggleFly)
createFloatingQuickBtn("esp", "ESP 2D", 2, toggleEsp)
createFloatingQuickBtn("tracer", "TRACER", 3, toggleTracer)
createFloatingQuickBtn("invis", "INVIS", 4, toggleInvis)

espButton.MouseButton1Click:Connect(toggleEsp)
tracerButton.MouseButton1Click:Connect(toggleTracer)

player.CharacterAdded:Connect(function(newChar)
	isInvisEnabled = false
	table.clear(originalInvisProps)
	cleanupInvisFocus()
	invisBtn.BackgroundColor3 = Color3.fromRGB(85, 70, 145)
	updateQuickBtnVisual("invis", false, Color3.fromRGB(30, 165, 95))
	updateInvisBtnText()

	task.spawn(function()
		newChar:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.1)
		setInvisWalkSpeed(NORMAL_WALK_SPEED)
		if isFlying then applyFlyPhysics() end
		if currentSkyType ~= "default" then
			applySky(currentSkyType, true)
		end
		if fullBrightEnabled then
			applyFullBright(true)
		end
	end)
end)

minimizeActionBtn.MouseButton1Click:Connect(function()
	isMenuOpen = false
	setMinimizedState(true)
end)
