local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer
local API_URL = "https://inputs-recommends-pond-yamaha.trycloudflare.com"
local USER_KEY = (getgenv and getgenv().PK_KEY) or ""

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

