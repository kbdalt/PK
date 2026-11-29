local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer
local API_URL = "https://inputs-recommends-pond-yamaha.trycloudflare.com"
local function promptForKey()
    local prefill = tostring((getgenv and getgenv().PK_KEY) or "")
    if prefill ~= "" then
        return prefill
    end

    local parentGui = (gethui and gethui()) or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))
    if not parentGui then
        return ""
    end

    local old = parentGui:FindFirstChild("PKKeyPrompt")
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "PKKeyPrompt"
    gui.ResetOnSpawn = false
    gui.Parent = parentGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(320, 145)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    frame.BorderSizePixel = 0
    frame.Parent = gui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 28)
    title.Position = UDim2.fromOffset(12, 10)
    title.BackgroundTransparency = 1
    title.Text = "PK LOADER // ENTER KEY"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = frame

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -24, 0, 34)
    box.Position = UDim2.fromOffset(12, 46)
    box.BackgroundColor3 = Color3.fromRGB(34, 38, 44)
    box.BorderSizePixel = 0
    box.PlaceholderText = "PK-XXXX-XXXX"
    box.Text = ""
    box.ClearTextOnFocus = false
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.Code
    box.TextSize = 13
    box.Parent = frame

    local submit = Instance.new("TextButton")
    submit.Size = UDim2.new(0.5, -18, 0, 34)
    submit.Position = UDim2.fromOffset(12, 92)
    submit.BackgroundColor3 = Color3.fromRGB(46, 125, 255)
    submit.BorderSizePixel = 0
    submit.Text = "Verify Key"
    submit.TextColor3 = Color3.fromRGB(255, 255, 255)
    submit.Font = Enum.Font.GothamBold
    submit.TextSize = 13
    submit.Parent = frame

    local cancel = Instance.new("TextButton")
    cancel.Size = UDim2.new(0.5, -18, 0, 34)
    cancel.Position = UDim2.new(0.5, 6, 0, 92)
    cancel.BackgroundColor3 = Color3.fromRGB(55, 59, 66)
    cancel.BorderSizePixel = 0
    cancel.Text = "Cancel"
    cancel.TextColor3 = Color3.fromRGB(220, 224, 228)
    cancel.Font = Enum.Font.Gotham
    cancel.TextSize = 13
    cancel.Parent = frame

    local submittedKey = nil
    local done = Instance.new("BindableEvent")

    submit.MouseButton1Click:Connect(function()
        submittedKey = box.Text
        done:Fire()
    end)

    box.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            submittedKey = box.Text
            done:Fire()
        end
    end)

    cancel.MouseButton1Click:Connect(function()
        submittedKey = ""
        done:Fire()
    end)

    done.Event:Wait()
    gui:Destroy()
    done:Destroy()
    return tostring(submittedKey or "")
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

