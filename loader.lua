local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer
local API_URL = "https://inputs-recommends-pond-yamaha.trycloudflare.com"
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local SOUND_OPEN = "rbxassetid://0"
local SOUND_SUBMIT = "rbxassetid://0"
local SOUND_FAIL = "rbxassetid://0"

local function playPkSound(soundId, volume, pitch)
    if not soundId or soundId == "" or soundId == "rbxassetid://0" then return end
    local s = Instance.new("Sound")
    s.SoundId = soundId
    s.Volume = volume or 0.5
    s.PlaybackSpeed = pitch or 1
    s.Parent = SoundService
    pcall(function()
        s:Play()
    end)
    s.Ended:Once(function()
        s:Destroy()
    end)
    task.delay(5, function()
        if s and s.Parent then
            s:Destroy()
        end
    end)
end

if getgenv then
    getgenv().PK_KEY = nil
end

local function promptForKeyEveryTime()
    local parentGui = (gethui and gethui()) or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))
    if not parentGui then
        return ""
    end

    local existing = parentGui:FindFirstChild("PKKeyPrompt")
    if existing then
        existing:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "PKKeyPrompt"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parentGui

    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 1
    backdrop.BorderSizePixel = 0
    backdrop.Parent = gui

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(270, 126)
    card.Position = UDim2.fromScale(0.5, 0.56)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
    card.BackgroundTransparency = 1
    card.BorderSizePixel = 0
    card.Parent = gui

    local cardScale = Instance.new("UIScale")
    cardScale.Scale = 0.82
    cardScale.Parent = card

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(158, 72, 255)
    stroke.Thickness = 1.5
    stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 0, 24)
    title.Position = UDim2.fromOffset(10, 8)
    title.BackgroundTransparency = 1
    title.Text = "PK // KEY REQUIRED"
    title.TextColor3 = Color3.fromRGB(238, 218, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local inputBox = Instance.new("TextBox")
    inputBox.Size = UDim2.new(1, -20, 0, 32)
    inputBox.Position = UDim2.fromOffset(10, 38)
    inputBox.BackgroundColor3 = Color3.fromRGB(28, 24, 40)
    inputBox.BorderSizePixel = 0
    inputBox.PlaceholderText = "Enter PK key..."
    inputBox.Text = ""
    inputBox.ClearTextOnFocus = false
    inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    inputBox.Font = Enum.Font.Code
    inputBox.TextSize = 12
    inputBox.Parent = card

    local boxCorner = Instance.new("UICorner")
    boxCorner.CornerRadius = UDim.new(0, 6)
    boxCorner.Parent = inputBox

    local verifyBtn = Instance.new("TextButton")
    verifyBtn.Size = UDim2.new(0.5, -14, 0, 32)
    verifyBtn.Position = UDim2.fromOffset(10, 80)
    verifyBtn.BackgroundColor3 = Color3.fromRGB(132, 54, 248)
    verifyBtn.BorderSizePixel = 0
    verifyBtn.Text = "Submit"
    verifyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    verifyBtn.Font = Enum.Font.GothamBold
    verifyBtn.TextSize = 12
    verifyBtn.Parent = card

    local verifyCorner = Instance.new("UICorner")
    verifyCorner.CornerRadius = UDim.new(0, 6)
    verifyCorner.Parent = verifyBtn

    local kickBtn = Instance.new("TextButton")
    kickBtn.Size = UDim2.new(0.5, -14, 0, 32)
    kickBtn.Position = UDim2.new(0.5, 4, 0, 80)
    kickBtn.BackgroundColor3 = Color3.fromRGB(42, 36, 56)
    kickBtn.BorderSizePixel = 0
    kickBtn.Text = "Exit"
    kickBtn.TextColor3 = Color3.fromRGB(215, 206, 232)
    kickBtn.Font = Enum.Font.GothamMedium
    kickBtn.TextSize = 12
    kickBtn.Parent = card

    local kickCorner = Instance.new("UICorner")
    kickCorner.CornerRadius = UDim.new(0, 6)
    kickCorner.Parent = kickBtn

    TweenService:Create(backdrop, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 0.45
    }):Play()
    TweenService:Create(card, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 0
    }):Play()
    TweenService:Create(cardScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1
    }):Play()
    playPkSound(SOUND_OPEN, 0.45, 1.05)

    local resultKey = ""
    local finished = Instance.new("BindableEvent")
    local closing = false

    local function closeWithKey(val, isSubmit)
        if closing then return end
        closing = true
        resultKey = tostring(val or "")
        playPkSound(isSubmit and SOUND_SUBMIT or SOUND_FAIL, 0.5, isSubmit and 1.05 or 0.9)

        local outCard = TweenService:Create(card, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.fromScale(0.5, 0.45),
            BackgroundTransparency = 1
        })
        local outScale = TweenService:Create(cardScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Scale = 0.85
        })
        local outBg = TweenService:Create(backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            BackgroundTransparency = 1
        })

        outCard:Play()
        outScale:Play()
        outBg:Play()
        outCard.Completed:Wait()
        finished:Fire()
    end

    verifyBtn.MouseButton1Click:Connect(function()
        closeWithKey(inputBox.Text, true)
    end)

    inputBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            closeWithKey(inputBox.Text, true)
        end
    end)

    kickBtn.MouseButton1Click:Connect(function()
        closeWithKey("", false)
    end)

    finished.Event:Wait()
    gui:Destroy()
    finished:Destroy()
    return resultKey
end

local USER_KEY = promptForKeyEveryTime()
if USER_KEY == "" then
    playPkSound(SOUND_FAIL, 0.6, 0.9)
    failAndKick("Key required")
    return
end
if getgenv then
    getgenv().PK_KEY = USER_KEY
end

local USER_KEY = promptForKey()
if USER_KEY == "" then
    failAndKick("No key entered")
    return
end
if getgenv then
    getgenv().PK_KEY = USER_KEY
end

local function failAndKick(reason)
    local msg = "PK Loader Error: " .. tostring(reason or "Verification failed")
    if LocalPlayer then
        pcall(function()
            LocalPlayer:Kick(msg)
        end)
    end
    error(msg, 0)
end

local function getHwid()
    if typeof(gethwid) == "function" then
        local ok, val = pcall(gethwid)
        if ok and type(val) == "string" and #val > 0 then
            return val
        end
    end
    local ok, clientId = pcall(function()
        return RbxAnalyticsService:GetClientId()
    end)
    if ok and type(clientId) == "string" and #clientId > 0 then
        return clientId
    end
    return tostring(LocalPlayer and LocalPlayer.UserId or "unknown")
end

local function sendRequest(opts)
    local reqFunc = (syn and syn.request) or (http and http.request) or request or http_request
    if type(reqFunc) == "function" then
        local res = reqFunc(opts)
        return (res and (res.StatusCode or res.Status)) or 0, (res and res.Body) or ""
    end
    if opts.Method == "POST" then
        local ok, body = pcall(function()
            return HttpService:PostAsync(opts.Url, opts.Body or "", Enum.HttpContentType.ApplicationJson, false)
        end)
        return ok and 200 or 0, ok and body or ""
    end
    return 0, ""
end

if type(USER_KEY) ~= "string" or #string.gsub(USER_KEY, "%s+", "") == 0 then
    failAndKick("Missing key")
end

local status, rawAuth = sendRequest({
    Url = API_URL .. "/auth",
    Method = "POST",
    Headers = { ["Content-Type"] = "application/json" },
    Body = HttpService:JSONEncode({
        key = USER_KEY,
        hwid = getHwid(),
    }),
})

local authData = {}
pcall(function()
    authData = HttpService:JSONDecode(rawAuth)
end)

if status ~= 200 or not authData or authData.ok ~= true or type(authData.token) ~= "string" then
    failAndKick(authData and authData.error or "Unauthorized")
end

local pStatus, payloadCode = sendRequest({
    Url = API_URL .. "/payload",
    Method = "GET",
    Headers = { ["x-pk-session"] = authData.token },
})

if pStatus ~= 200 or type(payloadCode) ~= "string" or #payloadCode == 0 then
    failAndKick("Payload unavailable")
end

local fn, err = loadstring(payloadCode)
if not fn then
    failAndKick("Load error: " .. tostring(err))
end

fn()

