--========================================
local Success = pcall(function()
	Instance.new("Part"):InvalidMethod("a")
end)

while Success do
	task.spawn()
end

game:GetChildren(function()
	while true do
		({})[nil] = true
	end
end)

while #game:GetChildren() <= 4 do
	buffer.writei8(buffer.fromstring("a"), 1, 2)
end

local Success, Result = pcall(function()
	return game:GetService("HttpService"):JSONDecode('[68, "getgold.cc", true, 123, false, [321, null, "goldtm"], null, ["a"]]')
end)

while not Success do
	task()
end

while Result[6][2] ~= nil do
	(true)()
end

local Success = pcall(function()
	return game.HttpService
end)

while not Success do
	local _ = (nil).Parent
end

_G.getgoldcc = "goldtm"

while getfenv().getgoldcc ~= nil do
	game()
end

_G.getgoldcc = nil

local _, Message = pcall(function()
	game()
end)

while not Message:find("attempt to call a Instance value") do
	table.create(9e9)
end

--========================================
-- ADONIS BYPASS
--========================================
if not getgenv().__DDSC_BYPASSED then
    getgenv().__DDSC_BYPASSED = true

    local getinfo = getinfo or debug.getinfo
    local DEBUG = false

    setthreadidentity(2)
    for _, v in getgc(true) do
        if typeof(v) == "table" then
            local DetectFunc = rawget(v, "Detected")
            local KillFunc = rawget(v, "Kill")
        
            if typeof(DetectFunc) == "function" then
                hookfunction(DetectFunc, function(Action, Info, NoCrash)
                    if Action ~= "_" and DEBUG then
                        warn("Adonis flag bypassed: " .. tostring(Action))
                    end
                    return true
                end)
            end
        
            if typeof(KillFunc) == "function" then
                hookfunction(KillFunc, function(Info)
                    if DEBUG then warn("Adonis kick bypassed: " .. tostring(Info)) end
                end)
            end
        end
    end

    hookfunction(getrenv().debug.info or debug.getinfo, newcclosure(function(...)
        if (...) == "Detected" then
            return coroutine.yield(coroutine.running())
        end
        return debug.info(...)
    end))

    setthreadidentity(7)
end

--========================================
-- SERVICES & VARIABLES
--========================================
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")
local AssetService = game:GetService("AssetService")

local Player = Players.LocalPlayer
local plr = Player
local playerGui = Player:WaitForChild("PlayerGui")

--========================================
-- MENU UTAMA: auto courier tidak boleh mulai selama menu masih terlihat
--========================================
local function isMainMenuVisible()
    local mainMenu = playerGui:FindFirstChild("mainMenuSystem")
    if not mainMenu then return false end
    if mainMenu:IsA("LayerCollector") and not mainMenu.Enabled then return false end

    local function chainVisible(object)
        local node = object
        while node and node ~= mainMenu do
            if node:IsA("GuiObject") and not node.Visible then return false end
            node = node.Parent
        end
        return true
    end

    local baseFrame = mainMenu:FindFirstChild("baseFrame")
    if baseFrame then
        return chainVisible(baseFrame)
    end
    for _, descendant in ipairs(mainMenu:GetDescendants()) do
        if descendant:IsA("GuiObject") and descendant.Visible and chainVisible(descendant) then
            return true
        end
    end
    return false
end

--========================================
-- AUTO-EXEC SETELAH REJOIN (GITHUB)
-- Upload file ini ke GitHub, lalu tempel raw URL di bawah.
-- Setelah teleport, script mengambil ulang file ini dari URL tersebut.
-- Kalau URL berubah, cukup ganti string di bawah.
--========================================
local REJOIN_SCRIPT_URL = "https://raw.githubusercontent.com/Zero-HubScript/ga-tau-dah/refs/heads/main/Courier%20-%20DDS.lua"
if type(getgenv().DDSC_ScriptUrl) == "string" and getgenv().DDSC_ScriptUrl ~= "" then
    REJOIN_SCRIPT_URL = getgenv().DDSC_ScriptUrl
end
if REJOIN_SCRIPT_URL == "" then
    warn("[DDS Courier] REJOIN_SCRIPT_URL kosong - auto-exec setelah rejoin tidak akan jalan.")
end

-- Jeda setelah game loaded sebelum auto-exec. Anti-cheat Adonis butuh waktu
-- untuk inisialisasi; eksekusi terlalu cepat bisa memicu "detector detected".
-- Bisa diubah kapan saja sebelum rejoin: getgenv().DDSC_RejoinExecDelay = 15
local DEFAULT_REJOIN_EXEC_DELAY = 10
local function getRejoinExecDelay()
    local configured = tonumber(getgenv().DDSC_RejoinExecDelay)
    if configured then
        return math.clamp(configured, 0, 60)
    end
    return DEFAULT_REJOIN_EXEC_DELAY
end

if getgenv().DDSC_Connections then
    for _, conn in ipairs(getgenv().DDSC_Connections) do pcall(function() conn:Disconnect() end) end
    table.clear(getgenv().DDSC_Connections)
else
    getgenv().DDSC_Connections = {}
end

local isRunningCourier = false
local isStartPending = false
local startPendingToken = 0
local RequestStartCourier
local menuDeployRunning = false
local isRejoining = false
local lastDeliveryAt = 0
local connections = {}
local courierStartTime = nil
local NeedJobRefresh = false

getgenv().AutoCourierEnabled = false
getgenv().AutoCourierConfig = {
    TeleportSpeed = 500,
    WalkTimeout = 10,
    TargetOffset = 15,
    LoopDelay = 1,
    PostDeliveryDelay = 3,
    RejoinEnabled = true,
    RejoinTimeout = 3
}

local CONFIG_LIMITS = {
    TeleportSpeed = { 50, 1000, 500 },
    WalkTimeout = { 3, 60, 10 },
    TargetOffset = { 5, 60, 15 },
    LoopDelay = { 0.2, 10, 1 },
    PostDeliveryDelay = { 0, 30, 3 },
    RejoinTimeout = { 2, 30, 3 },
}

local function getConfigValue(key)
    local value = getgenv().AutoCourierConfig[key]
    if type(value) == "table" then value = value.min or value.max or 0 end
    return value
end

local function setConfigValue(key, value)
    local limit = CONFIG_LIMITS[key]
    local number = tonumber(value)
    if not limit or not number then return getConfigValue(key) end
    number = math.clamp(number, limit[1], limit[2])
    getgenv().AutoCourierConfig[key] = number
    return number
end

local REJOIN_STATE_FILE = "DDSCourier_state.json"
local REJOIN_COOLDOWN = 120
local REJOIN_MAX_PER_HOUR = 3
local REJOIN_RESUME_TTL = 900

local function rejoinJsonEncode(value)
    local ok, encoded = pcall(function() return HttpService:JSONEncode(value) end)
    return ok and type(encoded) == "string" and encoded or nil
end

local function rejoinJsonDecode(raw)
    local ok, value = pcall(function() return HttpService:JSONDecode(raw) end)
    return ok and type(value) == "table" and value or nil
end

local function readStateFile()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end
    local existsOk, exists = pcall(isfile, REJOIN_STATE_FILE)
    if not existsOk or not exists then return nil end
    local ok, raw = pcall(readfile, REJOIN_STATE_FILE)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    return rejoinJsonDecode(raw)
end

local function writeStateFile(state)
    if type(writefile) ~= "function" then return false end
    local encoded = rejoinJsonEncode(state)
    if not encoded then return false end
    return pcall(writefile, REJOIN_STATE_FILE, encoded) == true
end

local function getRejoinTimeoutSeconds(cfg)
    local minutes = tonumber(cfg and cfg.RejoinTimeout) or 3
    return math.clamp(minutes, 2, 30) * 60
end

local function shouldRejoinNow(now, lastDeliveryAt, cfg)
    if type(cfg) ~= "table" or cfg.RejoinEnabled == false then return false end
    if type(lastDeliveryAt) ~= "number" or lastDeliveryAt <= 0 then return false end
    return (now - lastDeliveryAt) >= getRejoinTimeoutSeconds(cfg)
end

local function canRejoinNow(now, lastAt, history)
    local recent = {}
    for _, t in ipairs(history or {}) do
        if type(t) == "number" and (now - t) < 3600 then
            table.insert(recent, t)
        end
    end
    if type(lastAt) == "number" and lastAt > 0 and (now - lastAt) < REJOIN_COOLDOWN then
        return false, "cooldown", recent
    end
    if #recent >= REJOIN_MAX_PER_HOUR then
        return false, "limit", recent
    end
    return true, "ok", recent
end

local function resumeStateValid(state, now)
    if type(state) ~= "table" or state.resume ~= true then return false end
    local savedAt = tonumber(state.savedAt) or 0
    return savedAt > 0 and (now - savedAt) <= REJOIN_RESUME_TTL
end

local LoadedState = readStateFile()
local ResumeRequested = resumeStateValid(LoadedState, os.time())

if type(LoadedState) == "table" and type(LoadedState.config) == "table" then
    for key, value in pairs(LoadedState.config) do
        if key == "RejoinEnabled" then
            getgenv().AutoCourierConfig.RejoinEnabled = value == true
        else
            setConfigValue(key, value)
        end
    end
end

local jobEvent = ReplicatedStorage:WaitForChild("JobEvents", 10) and ReplicatedStorage.JobEvents:WaitForChild("TeamChangeRequest", 10)
local Livrason = Workspace:WaitForChild("Livrason", 10)
local Locations = Livrason and Livrason:WaitForChild("Location", 10)
local TakePart = Livrason and Livrason:WaitForChild("Take1", 10) and Livrason.Take1:WaitForChild("Take", 10)

local HEIGHT_OFFSET = 2
local MIN_DELAY = 3.5
local MAX_DELAY = 8.5

local RouteDistances = {}
local LastRouteKey = "TAKE"
local MinComputedRouteDistance = math.huge
local MaxComputedRouteDistance = 0

local CourierStatus = "Idle"
local LastWalletMoney = 0
local CourierGained = 0
local SessionTotalEarned = 0
local CourierRatePerHour = 0
local CourierDelivered = 0

local AntiAFK = false
local AntiAFKConnection = nil

-- Stats hanya dipakai kalau script dieksekusi ulang dalam 3 menit setelah rejoin.
-- Rejoin mencatat RejoinTime lewat saveState(true); execute setelah itu membaca stats.
local STATS_REJOIN_TTL = 180
local SavedRejoinAt = 0
if type(LoadedState) == "table" and type(LoadedState.stats) == "table" then
    SavedRejoinAt = tonumber(LoadedState.stats.RejoinTime) or 0
end
local StatsFreshFromRejoin = SavedRejoinAt > 0 and (os.time() - SavedRejoinAt) <= STATS_REJOIN_TTL

getgenv().DDS_Stats = getgenv().DDS_Stats or {
    StartTime = nil,
    TotalEarned = 0,
    FarmType = "Courier"
}

if not StatsFreshFromRejoin then
    getgenv().DDS_Stats.StartTime = nil
    getgenv().DDS_Stats.TotalEarned = 0
    getgenv().DDS_Stats.RejoinTime = nil
    SessionTotalEarned = 0
    CourierDelivered = 0
    CourierRatePerHour = 0
end

local RejoinHistory = {}
local LastRejoinAt = 0
local LastRejoinReason = ""

if type(LoadedState) == "table" then
    if StatsFreshFromRejoin and type(LoadedState.stats) == "table" then
        local st = LoadedState.stats
        getgenv().DDS_Stats.StartTime = tonumber(st.StartTime) or getgenv().DDS_Stats.StartTime
        getgenv().DDS_Stats.TotalEarned = tonumber(st.TotalEarned) or getgenv().DDS_Stats.TotalEarned
        getgenv().DDS_Stats.FarmType = type(st.FarmType) == "string" and st.FarmType or getgenv().DDS_Stats.FarmType
        getgenv().DDS_Stats.RejoinTime = tonumber(st.RejoinTime) or getgenv().DDS_Stats.RejoinTime
    end
    if StatsFreshFromRejoin and type(LoadedState.session) == "table" then
        SessionTotalEarned = tonumber(LoadedState.session.earned) or 0
        CourierDelivered = tonumber(LoadedState.session.delivered) or 0
        CourierRatePerHour = tonumber(LoadedState.session.rate) or 0
    end
    if type(LoadedState.rejoin) == "table" then
        if type(LoadedState.rejoin.history) == "table" then
            RejoinHistory = LoadedState.rejoin.history
        end
        LastRejoinAt = tonumber(LoadedState.rejoin.lastAt) or 0
    end
end

local function saveState(resume)
    local cfg = getgenv().AutoCourierConfig or {}
    local webhook = getgenv().DDSC_Webhook or {}
    local stats = getgenv().DDS_Stats or {}
    return writeStateFile({
        version = 1,
        resume = resume == true,
        savedAt = os.time(),
        config = {
            TeleportSpeed = cfg.TeleportSpeed,
            WalkTimeout = cfg.WalkTimeout,
            TargetOffset = cfg.TargetOffset,
            LoopDelay = cfg.LoopDelay,
            PostDeliveryDelay = cfg.PostDeliveryDelay,
            RejoinEnabled = cfg.RejoinEnabled ~= false,
            RejoinTimeout = cfg.RejoinTimeout or 3,
        },
        webhook = {
            url = type(webhook.url) == "string" and webhook.url or "",
            enabled = webhook.enabled == true,
            kickEnabled = webhook.kickEnabled ~= false,
        },
        rejoin = {
            history = RejoinHistory,
            lastAt = LastRejoinAt,
            reason = LastRejoinReason or "",
        },
        stats = {
            StartTime = stats.StartTime,
            TotalEarned = stats.TotalEarned,
            FarmType = stats.FarmType,
            RejoinTime = resume == true and os.time() or stats.RejoinTime,
        },
        session = {
            earned = SessionTotalEarned,
            delivered = CourierDelivered,
            rate = CourierRatePerHour,
        },
    })
end

--========================================
-- HELPER FUNCTIONS
--========================================
local function log(...)
end

local function ParseNumber(Input)
    local Clean = tostring(Input):gsub("[^%d]", "")
    return tonumber(Clean) or 0
end

local function GetWalletMoney()
    local Gui = Player.PlayerGui:FindFirstChild("MainUI")
    local Label = Gui and Gui:FindFirstChild("Frame4") and Gui.Frame4:FindFirstChild("TextLabel")
    return Label and ParseNumber(Label.Text) or 0
end

local function SetStatus(Text)
    CourierStatus = Text or "Idle"
end

local function roundToTenth(value)
    return math.floor(value * 10 + 0.5) / 10
end

local function clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function getLocationBlockPosition(loc)
    local block = loc and loc:FindFirstChild("Block")
    return block and block.Position
end

local function UnanchorAll()
    local Character = Player.Character
    if Character then
        for _, part in ipairs(Character:GetDescendants()) do
            if part:IsA("BasePart") then pcall(function() part.Anchored = false end) end
        end
    end
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if Humanoid then
        pcall(function()
            local seat = Humanoid.SeatPart
            if seat then
                local weld = seat:FindFirstChild("SeatWeld")
                if weld then weld:Destroy() end
            end
            Humanoid.Sit = false
            Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
            task.wait(0.15)
            Humanoid.Jump = true
            local HRP = Character:FindFirstChild("HumanoidRootPart")
            if HRP then HRP.CFrame = HRP.CFrame + Vector3.new(0, 0.5, 0) end
        end)
    end
end

local function SafeTeleport(targetCFrame, bypassChecks, preventUnsit)
    if not bypassChecks and not isRunningCourier then return end
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local HRP = Character and Character:FindFirstChild("HumanoidRootPart")
    if not Humanoid or not HRP then return end
    getgenv().TeleportActive = true
    local success, err = pcall(function()
        local isDriving = (Humanoid.SeatPart ~= nil and Humanoid.SeatPart:IsA("VehicleSeat"))
        local destCFrame = targetCFrame + (isDriving and Vector3.new(0, 10, 0) or Vector3.new(0, 1.5, 0))
        local mainPart, vehicle = HRP, nil
        if isDriving then
            local seat = Humanoid.SeatPart
            vehicle = seat:FindFirstAncestorOfClass("Model")
            mainPart = (vehicle and vehicle.PrimaryPart) or seat
        else
            if Humanoid.SeatPart then
                pcall(function()
                    local seat = Humanoid.SeatPart
                    local weld = seat:FindFirstChild("SeatWeld")
                    if weld then weld:Destroy() end
                    Humanoid.Sit = false
                    task.wait(0.1)
                end)
            end
            Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
            if not Humanoid.Sit then
                local attempts = 0
                while not Humanoid.Sit and isRunningCourier and attempts < 3 do
                    Humanoid.Sit = true
                    task.wait(0.2)
                    attempts = attempts + 1
                end
                task.wait(0.2)
            end
        end
        
        if Character then
            for _, part in ipairs(Character:GetDescendants()) do
                if part:IsA("BasePart") then pcall(function() part.Anchored = false end) end
            end
        end
        
        local currentPos = mainPart.Position
        local targetPos = destCFrame.Position
        local distance = (targetPos - currentPos).Magnitude
        local speedConf = getgenv().AutoCourierConfig.TeleportSpeed
        local speed = type(speedConf) == "table" and math.random(speedConf.min, speedConf.max) or speedConf or 500
        local duration = distance / speed

        if duration > 0 then
            if isDriving then
                if vehicle then
                    for _, p in ipairs(vehicle:GetDescendants()) do
                        if p:IsA("BasePart") then p.Anchored = false end
                    end
                end
                mainPart.Velocity, mainPart.RotVelocity = Vector3.new(0,0,0), Vector3.new(0,0,0)
                local tween = TweenService:Create(mainPart, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = destCFrame})
                local connection; connection = RunService.Stepped:Connect(function()
                    if tween.PlaybackState == Enum.PlaybackState.Playing then
                        pcall(function()
                            mainPart.Velocity, mainPart.RotVelocity = Vector3.new(0,0,0), Vector3.new(0,0,0)
                            if vehicle and vehicle.PrimaryPart then
                                vehicle.PrimaryPart.Velocity, vehicle.PrimaryPart.RotVelocity = Vector3.new(0,0,0), Vector3.new(0,0,0)
                            end
                        end)
                    else
                        if connection then connection:Disconnect() end
                    end
                end)
                tween:Play()
                tween.Completed:Wait()
                if connection then connection:Disconnect() end
            else
                HRP.Anchored = false
                local startTime = os.clock()
                while os.clock() - startTime < duration do
                    if not isRunningCourier then break end
                    local alpha = math.clamp((os.clock() - startTime) / duration, 0, 1)
                    pcall(function()
                        HRP.Velocity, HRP.RotVelocity = Vector3.new(0,0,0), Vector3.new(0,0,0)
                        HRP.CFrame = CFrame.new(currentPos:Lerp(targetPos, alpha)) * destCFrame.Rotation
                    end)
                    RunService.Heartbeat:Wait()
                end
                pcall(function() HRP.CFrame = destCFrame end)
            end
            mainPart.Velocity, mainPart.RotVelocity = Vector3.new(0,0,0), Vector3.new(0,0,0)
        else
            if isDriving then
                if vehicle then vehicle:PivotTo(destCFrame) else mainPart.CFrame = destCFrame end
            else
                Character:PivotTo(destCFrame)
            end
        end

        if not preventUnsit then
            if not isDriving and Humanoid then
                Humanoid.Sit = false
                Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
            end
            UnanchorAll()
        end
    end)
    getgenv().TeleportActive = false
    if not success then log("error tp:", err) end
end

local function WalkTo(target, doJump)
    local targetPosition = typeof(target) == "CFrame" and target.Position or target
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local HRP = Character and Character:FindFirstChild("HumanoidRootPart")
    if not Humanoid or not HRP or Humanoid.Health <= 0 then return false end
    
    if Humanoid.SeatPart then
        Humanoid.Sit = false
        task.wait(0.5)
    end
    Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
    Humanoid.Sit, HRP.Anchored = false, false
    
    local oldSpeed = Humanoid.WalkSpeed
    Humanoid.WalkSpeed = 32
    
    Humanoid:MoveTo(targetPosition)
    local timeout = getgenv().AutoCourierConfig.WalkTimeout or 10
    local reached, startTime = false, os.clock()
    local lastPos, lastCheck = HRP.Position, os.clock()
    local connection; connection = Humanoid.MoveToFinished:Connect(function() reached = true end)
    
    local hasJumped = false
    while not reached and (os.clock() - startTime < timeout) do
        if not isRunningCourier then break end
        local hrpPos = HRP.Position
        local targetPosXZ = Vector3.new(targetPosition.X, hrpPos.Y, targetPosition.Z)
        if (hrpPos - targetPosXZ).Magnitude <= 3.5 then reached = true break end
        
        if doJump and not hasJumped then
            Humanoid.Jump = true
            pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end)
            hasJumped = true
        end
        if Humanoid.MoveDirection.Magnitude < 0.1 then
            Humanoid.Jump = true
        end
        
        if os.clock() - lastCheck > 1.5 then
            if (HRP.Position - lastPos).Magnitude < 0.5 then
                log("stuck, tp langsung")
                SafeTeleport(CFrame.new(targetPosition))
                reached = true
                break
            end
            lastPos, lastCheck = HRP.Position, os.clock()
        end
        task.wait(0.1)
    end
    if connection then connection:Disconnect() end
    Humanoid.WalkSpeed = oldSpeed
    Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
    return (HRP.Position - targetPosition).Magnitude < 4
end

local function firePrompt(prompt, targetPart)
    if not prompt or not prompt.Enabled then return false end
    
    pcall(function()
        prompt.RequiresLineOfSight = false
        if prompt.MaxActivationDistance < 100 then
            prompt.MaxActivationDistance = 100
        end
    end)
    
    local Character = Player.Character
    local HRP = Character and Character:FindFirstChild("HumanoidRootPart")
    local target = targetPart or prompt.Parent
    
    for attempt = 1, 3 do
        if not isRunningCourier then break end
        if not prompt or not prompt.Parent or not prompt.Enabled then return true end
        
        log("klik prompt (Percobaan " .. attempt .. "/3):", prompt:GetFullName())
        
        if HRP and target and target:IsA("BasePart") then
            pcall(function()
                HRP.CFrame = CFrame.new(HRP.Position, Vector3.new(target.Position.X, HRP.Position.Y, target.Position.Z))
                local cam = Workspace.CurrentCamera
                if cam then cam.CFrame = CFrame.new(cam.CFrame.Position, target.Position) end
            end)
            task.wait(0.2)
        end
        
        local triggered = false
        if fireproximityprompt then
            local success = pcall(function() fireproximityprompt(prompt) end)
            if success then
                task.wait(0.5)
                if not prompt or not prompt.Parent or not prompt.Enabled then
                    triggered = true
                    break
                end
            end
        end
        
        if not triggered and prompt and prompt.Parent and prompt.Enabled then
            pcall(function()
                prompt:InputHoldBegin()
                task.wait(prompt.HoldDuration + 0.3)
                prompt:InputHoldEnd()
            end)
            task.wait(0.5)
            if not prompt or not prompt.Parent or not prompt.Enabled then
                triggered = true
                break
            end
        end
    end
    
    return not (prompt and prompt.Parent and prompt.Enabled)
end

--========================================
-- COURIER FUNCTIONS
--========================================
local function buildRouteDistances()
    if not TakePart or not Locations then return end
    local points = {
        TAKE = TakePart.Position,
    }

    for i = 1, 8 do
        local loc = Locations:FindFirstChild(tostring(i))
        local pos = getLocationBlockPosition(loc)
        if pos then
            points[tostring(i)] = pos
        end
    end

    RouteDistances = {}
    MinComputedRouteDistance = math.huge
    MaxComputedRouteDistance = 0

    for fromKey, fromPos in pairs(points) do
        RouteDistances[fromKey] = {}
        for toKey, toPos in pairs(points) do
            if fromKey ~= toKey then
                local distance = roundToTenth((fromPos - toPos).Magnitude)
                RouteDistances[fromKey][toKey] = distance
                MinComputedRouteDistance = math.min(MinComputedRouteDistance, distance)
                MaxComputedRouteDistance = math.max(MaxComputedRouteDistance, distance)
            end
        end
    end

    if MinComputedRouteDistance == math.huge then
        MinComputedRouteDistance = 0
    end

    log("Jarak minimum route:", MinComputedRouteDistance)
    log("Jarak maksimum route:", MaxComputedRouteDistance)
end

local function getDistanceDelay(fromKey, toKey)
    local distance = RouteDistances[fromKey] and RouteDistances[fromKey][toKey]
    if not distance then
        distance = MinComputedRouteDistance
    end

    local normalized = 0
    if MaxComputedRouteDistance > MinComputedRouteDistance then
        normalized = clamp(
            (distance - MinComputedRouteDistance) / (MaxComputedRouteDistance - MinComputedRouteDistance),
            0,
            1
        )
    end

    local delayValue = MIN_DELAY + ((MAX_DELAY - MIN_DELAY) * normalized)
    delayValue = roundToTenth(delayValue)

    log("Delay route " .. tostring(fromKey) .. " -> " .. tostring(toKey) .. ":", delayValue, "| jarak:", distance)
    return delayValue
end

local function equipBox()
    local char = Player.Character or Player.CharacterAdded:Wait()
    local backpack = Player:WaitForChild("Backpack")
    local tool = backpack:FindFirstChild("Box") or char:FindFirstChild("Box")
    if tool then
        tool.Parent = char
        log("Equip Box")
        return true
    end
    warn("Box tidak ada!")
    return false
end

local function waitForDestination(timeout)
    if not Locations then return nil end
    local start = tick()
    repeat
        for i = 1, 8 do
            local loc = Locations:FindFirstChild(tostring(i))
            if loc then
                local billboard = loc:FindFirstChild("POINT") and loc.POINT:FindFirstChild("billboardgui")
                if billboard and billboard.Enabled then
                    log("Destinasi ditemukan:", i)
                    return loc
                end
            end
        end
        task.wait(0.5)
    until tick() - start >= timeout
    log("Tidak ada destinasi dalam", timeout, "detik")
    return nil
end

local function takeJob()
    if not TakePart then return end
    local prompt = TakePart:FindFirstChildOfClass("ProximityPrompt")
    
    local char = Player.Character
    local backpack = Player:WaitForChild("Backpack")
    local hasBox = backpack:FindFirstChild("Box") or (char and char:FindFirstChild("Box"))
    if hasBox then
        return
    end

    local targetPos = TakePart.Position
    SetStatus("Starting Job...")
    SafeTeleport(CFrame.new(-5111.23779, 4.42274141, -3758.70117, 0.0122722471, 8.76717543e-09, -0.999924719, -2.95152319e-10, 1, 8.76421336e-09, 0.999924719, 1.87573498e-10, 0.0122722471), nil, true)
    
    task.wait(1.5)
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.Sit = false
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
        task.wait(0.15)
        humanoid.Jump = true
    end
    UnanchorAll()
    task.wait(0.5)

    SetStatus("Starting Job...")
    WalkTo(targetPos)
    task.wait(0.2)
    
    SetStatus("Starting Job...")
    firePrompt(prompt, TakePart)
    LastRouteKey = "TAKE"
end

local DestCFrames = {
    ["1"] = CFrame.new(-6794.90234, 2.47820926, -446.229065, -0.999912977, -1.76690676e-10, 0.0131943561, -4.99195407e-10, 1, -2.44393377e-08, -0.0131943561, -2.44437963e-08, -0.999912977),
    ["2"] = CFrame.new(-8384.16211, 1.34527993, -3820.62598, -0.00690314127, -6.36811706e-08, -0.999976158, 1.57684354e-08, 1, -6.37915463e-08, 0.999976158, -1.62084213e-08, -0.00690314127),
    ["3"] = CFrame.new(-8777.14746, 2.39307189, 645.794678, 0.499976307, 5.16713179e-08, -0.866039097, -8.18966512e-08, 1, 1.2383893e-08, 0.866039097, 6.47340457e-08, 0.499976307),
    ["4"] = CFrame.new(715.224304, 2.47839189, -3962.77661, -0.999997854, -1.82991577e-08, 0.0020781504, -1.81175768e-08, 1, 8.73956694e-08, -0.0020781504, 8.7357833e-08, -0.999997854),
    ["5"] = CFrame.new(-6739.80322, 3.01752329, 2974.16455, -0.867450774, -2.10965752e-08, -0.49752304, -4.49503617e-08, 1, 3.59694923e-08, 0.49752304, 5.35656035e-08, -0.867450774),
    ["6"] = CFrame.new(-3351.46143, 28.4142323, -8157.61816, -0.935443282, -0.0420140326, 0.350971013, -0.157828227, 0.938084364, -0.308363557, -0.316284806, -0.343849778, -0.884155691),
    ["7"] = CFrame.new(-9966.44727, 2.57921171, -4053.14697, -0.131333038, -0.00644837925, -0.991317332, -0.0490411669, 0.998796761, 1.06845199e-07, 0.990124524, 0.0486153737, -0.131491259),
    ["8"] = CFrame.new(-17051.4746, 104.278976, 6565.97949, -0.502159178, 6.2243406e-09, 0.864775181, 4.46862236e-09, 1, -4.60279237e-09, -0.864775181, 1.55301927e-09, -0.502159178)
}

local function doDelivery(loc)
    local routeKey = loc.Name
    local delayTime = getDistanceDelay(LastRouteKey, routeKey)
    SetStatus("Waiting for Destination...")
    task.wait(delayTime)

    local block = loc:WaitForChild("Block")
    local targetPos = block.Position
    
    local targetCF = DestCFrames[routeKey]
    if not targetCF then
        local dir = Vector3.new(0, 0, 1)
        local Character = Player.Character
        local HRP = Character and Character:FindFirstChild("HumanoidRootPart")
        if HRP then
            dir = (HRP.Position - targetPos).Unit
            if dir.X ~= dir.X or dir.Magnitude == 0 then dir = Vector3.new(0, 0, 1) end
        end
        targetCF = CFrame.new(targetPos + (dir * getgenv().AutoCourierConfig.TargetOffset), targetPos)
    end

    SetStatus("Teleporting to Destination...")
    SafeTeleport(targetCF, nil, true)
    
    task.wait(1.5)
    local char = Player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.Sit = false
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
        task.wait(0.15)
        humanoid.Jump = true
    end
    UnanchorAll()
    task.wait(0.5)

    SetStatus("Delivering Package...")
    if not equipBox() then
        if typeof(RejoinPrivateServer) == "function" then
            RejoinPrivateServer("Stuck Detected, Rejoining...")
        else
            SetStatus("Stuck Detected, Resetting...")
            if humanoid then humanoid.Health = 0 end
        end
        task.wait(5)
        return
    end
    task.wait(0.5)

    SetStatus("Delivering Package...")
    WalkTo(targetPos)
    task.wait(0.2)

    local prompt = block:FindFirstChildOfClass("ProximityPrompt")
    SetStatus("Delivering Package...")
    local successDelivery = firePrompt(prompt, block)
    if not successDelivery then
        WalkTo(targetPos + Vector3.new(4, 0, 4))
        task.wait(0.5)
        WalkTo(targetPos)
        task.wait(0.5)
        successDelivery = firePrompt(prompt, block)
        if not successDelivery then
            if typeof(RejoinPrivateServer) == "function" then
                RejoinPrivateServer("Stuck Detected, Rejoining...")
            else
                SetStatus("Stuck Detected, Resetting...")
                if humanoid then humanoid.Health = 0 end
            end
            task.wait(5)
            return
        end
    end

    LastRouteKey = routeKey

    local restDelay = getgenv().AutoCourierConfig.PostDeliveryDelay or 2
    if restDelay > 0 then
        SetStatus("Waiting for Destination...")
        task.wait(restDelay)
    end
end

local function disableObstacles()
    if not Locations then return end
    local targetParts = {
        ["1"] = "Meshes/Rac1ks_Cylinder.023",
        ["2"] = "Meshes/Rac1ks_Cylinder.023",
        ["3"] = "Dust Food Crates 56",
        ["4"] = "Dust Food Crates 56",
        ["5"] = "Meshes/Rac1ks_Cylinder.023",
        ["6"] = "Dust Food Crates 56",
        ["7"] = "Dust Food Crates 56",
        ["8"] = "Dust Food Crates 56"
    }
    
    for locName, partName in pairs(targetParts) do
        local loc = Locations:FindFirstChild(locName)
        if loc then
            local block = loc:FindFirstChild("Block")
            if block then
                local part = block:FindFirstChild(partName)
                if part and part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end
end

local function setupCharacterDied(char)
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
    if humanoid then
        local diedConn; diedConn = humanoid.Died:Connect(function()
            NeedJobRefresh = true
            if diedConn then diedConn:Disconnect() end
        end)
        table.insert(connections, diedConn)
    end
end

local function StartCourier()
    if isRunningCourier then return end
    if isMainMenuVisible() then
        SetStatus("Main menu still open - courier not started")
        warn("[DDS Courier] StartCourier dibatalkan: menu utama masih terlihat.")
        return
    end
    isRunningCourier = true
    lastDeliveryAt = os.time()
    getgenv().AutoCourierEnabled = true
    CourierGained = 0
    NeedJobRefresh = false
    local FarmType = "Courier"
    getgenv().DDS_Stats.FarmType = FarmType

    -- Stats dari rejoin hanya dipakai kalau execute masih dalam window 3 menit.
    if not getgenv().DDS_Stats.StartTime then
        getgenv().DDS_Stats.StartTime = os.time()
    end

    courierStartTime = getgenv().DDS_Stats.StartTime
    local currentWallet = GetWalletMoney()
    LastWalletMoney = currentWallet

    if type(LockKeyboard) == "function" then LockKeyboard(true) end

    local PlayerGui = Player:FindFirstChild("PlayerGui")
    if PlayerGui then
        local LoadingScreen = PlayerGui:FindFirstChild("LoadingScreen")
        if LoadingScreen and LoadingScreen.Enabled then
            SetStatus("Starting Job...")
            local loadStart = tick()
            repeat task.wait(1) until not isRunningCourier or not LoadingScreen.Parent or not LoadingScreen.Enabled or (tick() - loadStart > 60)
        end
    end

    local tWait = tick()
    while not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") do
        task.wait(0.5)
        if tick() - tWait > 15 then break end
    end
    task.wait(2)

    disableObstacles()
    buildRouteDistances()

    -- Spawn death monitor connection
    if Player.Character then setupCharacterDied(Player.Character) end
    local charAddedConn = Player.CharacterAdded:Connect(function(char)
        setupCharacterDied(char)
        if isRunningCourier and NeedJobRefresh then
            NeedJobRefresh = false
            task.wait(3)
            local isAlreadyCourier = (Player.Team and Player.Team.Name == "Courier")
            if not isAlreadyCourier and jobEvent then
                SetStatus("Starting Job...")
                jobEvent:FireServer("Courier", 11378976, 0, 0, "Detector")
                task.wait(2)
            end
        end
    end)
    table.insert(connections, charAddedConn)

    -- Join team initially
    local isAlreadyCourier = (Player.Team and Player.Team.Name == "Courier")
    if not isAlreadyCourier and jobEvent then
        SetStatus("Selecting Job")
        jobEvent:FireServer("Courier", 11378976, 0, 0, "Detector")
        task.wait(2)
    end

    task.spawn(function()
        local takeJobAttempts = 0
        while isRunningCourier do
            local char = Player.Character
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not char or not humanoid or humanoid.Health <= 0 or not hrp then
                task.wait(1)
                continue
            end

            local success, err = pcall(function()
                local backpack = Player:WaitForChild("Backpack")
                local hasBox = backpack:FindFirstChild("Box") or (char and char:FindFirstChild("Box"))
                local loc = nil
                if hasBox then
                    SetStatus("Waiting for Destination...")
                    loc = waitForDestination(5)
                end
                local delivered = false
                if loc then
                    takeJobAttempts = 0
                    doDelivery(loc)
                    delivered = true
                else
                    takeJobAttempts = takeJobAttempts + 1
                    if takeJobAttempts >= 5 then
                        takeJobAttempts = 0
                        if typeof(RejoinPrivateServer) == "function" then
                            RejoinPrivateServer("Stuck Detected, Rejoining...")
                        else
                            SetStatus("Stuck Detected, Resetting...")
                            local char = Player.Character
                            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                            if humanoid then humanoid.Health = 0 end
                        end
                        task.wait(5)
                        return
                    end
                    takeJob()
                    local waitStart = tick()
                    repeat
                        loc = waitForDestination(2)
                        task.wait(0.5)
                    until loc or not isRunningCourier or (tick() - waitStart > 10)
                    if loc then
                        takeJobAttempts = 0
                        doDelivery(loc)
                        delivered = true
                    end
                end

                if delivered and isRunningCourier then
                    local startMoneyWait = os.clock()
                    local gained = 0
                    local newWallet = GetWalletMoney()
                    while isRunningCourier and newWallet <= LastWalletMoney and os.clock() - startMoneyWait < 5 do
                        task.wait(0.1)
                        newWallet = GetWalletMoney()
                    end

                    if newWallet > LastWalletMoney then
                        gained = newWallet - LastWalletMoney
                        LastWalletMoney = newWallet
                        CourierGained = gained
                        SessionTotalEarned = SessionTotalEarned + gained
                        CourierDelivered = CourierDelivered + 1
                        getgenv().DDS_Stats.TotalEarned = getgenv().DDS_Stats.TotalEarned + gained

                        local elapsed = courierStartTime and math.max(0, os.time() - courierStartTime) or 0
                        CourierRatePerHour = elapsed > 0 and math.floor(SessionTotalEarned / (elapsed / 3600)) or 0
                        lastDeliveryAt = os.time()
                    end
                end

                local CurrentEarnings = GetWalletMoney()
                if CurrentEarnings < LastWalletMoney then
                    LastWalletMoney = CurrentEarnings
                end
            end)

            if not success then
                warn("ERROR IN COURIER LOOP: " .. tostring(err))
            end
            task.wait(isRunningCourier and getgenv().AutoCourierConfig.LoopDelay or 1)
        end
        SetStatus("Idle")
    end)
end

local function StopCourier()
    local wasPending = isStartPending and not isRunningCourier
    isStartPending = false
    startPendingToken = startPendingToken + 1
    isRunningCourier = false
    getgenv().AutoCourierEnabled = false
    if wasPending then
        SetStatus("Idle")
        return
    end
    pcall(function() saveState(false) end)
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    connections = {}

    if type(LockKeyboard) == "function" then LockKeyboard(false) end

    SetStatus("Idle")
    UnanchorAll()

    local character = Player.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.Health = 0
        end
    end
end

--========================================
-- SETTINGS FUNCTIONS
--========================================
local function disableAFKConnections()
    pcall(function()
        local getconnections = getconnections or get_signal_cons
        if getconnections then
            for _, conn in ipairs(getconnections(Player.Idled)) do
                if conn.Disable then
                    conn:Disable()
                elseif conn.Disconnect then
                    conn:Disconnect()
                end
            end
        end
    end)
end

local function AntiAFKHandler(State)
    if AntiAFK == State then return end
    AntiAFK = State

    if State then
        if getgenv().DDSC_AntiAFKConnection then
            pcall(function() getgenv().DDSC_AntiAFKConnection:Disconnect() end)
            getgenv().DDSC_AntiAFKConnection = nil
        end

        disableAFKConnections()

        getgenv().DDSC_AntiAFKConnection = Player.Idled:Connect(function()
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
                task.wait(0.2)
                vu:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
            end)
        end)
    else
        if getgenv().DDSC_AntiAFKConnection then
            pcall(function() getgenv().DDSC_AntiAFKConnection:Disconnect() end)
            getgenv().DDSC_AntiAFKConnection = nil
        end
    end
end

AntiAFKHandler(true)

--========================================
-- PUBLIC API
--========================================
getgenv().DDSC_StartCourier = StartCourier
getgenv().DDSC_StopCourier = StopCourier

--========================================
-- DISCORD WEBHOOK
--========================================
local function formatNumber(n)
    local out = tostring(math.floor(tonumber(n) or 0)):reverse():gsub("(%d%d%d)", "%1."):reverse()
    return (out:gsub("^%.", ""))
end

local function formatMoney(n)
    return "Rp " .. formatNumber(n)
end

local function formatClock(seconds)
    local s = math.max(0, math.floor(tonumber(seconds) or 0))
    return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60)
end

local function webhookUrlValid(url)
    if type(url) ~= "string" then return false end
    return url:sub(1, 8) == "https://" and url:find("/api/webhooks/", 1, true) ~= nil
end

local function webhookRequestFunction()
    local fn = request or http_request
    if type(fn) ~= "function" and type(syn) == "table" then fn = syn.request end
    if type(fn) ~= "function" and type(http) == "table" then fn = http.request end
    if type(fn) ~= "function" and type(fluxus) == "table" then fn = fluxus.request end
    if type(fn) ~= "function" then return nil end
    return fn
end

local WebhookState = getgenv().DDSC_Webhook
if type(WebhookState) ~= "table" then
    WebhookState = {}
    getgenv().DDSC_Webhook = WebhookState
end
if type(WebhookState.url) ~= "string" then WebhookState.url = "" end
WebhookState.enabled = WebhookState.enabled == true
WebhookState.kickEnabled = WebhookState.kickEnabled ~= false

if type(LoadedState) == "table" and type(LoadedState.webhook) == "table" then
    local savedWebhook = LoadedState.webhook
    if type(savedWebhook.url) == "string" then
        WebhookState.url = savedWebhook.url
    end
    WebhookState.enabled = savedWebhook.enabled == true
    WebhookState.kickEnabled = savedWebhook.kickEnabled ~= false
end

if ResumeRequested then
    LoadedState.resume = false
    saveState(false)
end

local WEBHOOK_RUN_ID = tostring(os.clock()) .. ":" .. tostring(math.random(1, 1000000))
getgenv().DDSC_WebhookRunId = WEBHOOK_RUN_ID

local function webhookReadStats()
    local elapsed = courierStartTime and math.max(0, os.time() - courierStartTime) or 0
    local total = tonumber(SessionTotalEarned) or 0
    return {
        running = isRunningCourier == true,
        phase = tostring(CourierStatus or "Idle"),
        orders = tonumber(CourierDelivered) or 0,
        total = total,
        rate = CourierRatePerHour or 0,
        last = tonumber(CourierGained) or 0,
        wallet = GetWalletMoney(),
        elapsed = elapsed,
    }
end

local function webhookRequest(embed, kind)
    local url = WebhookState.url
    if not webhookUrlValid(url) then
        return false, "URL webhook belum diisi"
    end
    local requestFunc = webhookRequestFunction()
    if not requestFunc then
        return false, "Executor tidak mendukung request"
    end

    local payload = {
        username = "DDS Courier",
        embeds = { embed },
    }
    local ok, response = pcall(function()
        return requestFunc({
            Url = url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode(payload),
        })
    end)

    local code = nil
    if ok and type(response) == "table" then
        code = tonumber(response.StatusCode or response.status or response.statusCode)
    end
    local success = ok
    if code then
        success = code >= 200 and code < 300
    end
    local info = "Gagal"
    if ok then
        info = code and ("HTTP " .. tostring(code)) or "OK"
    end

    WebhookState.lastAttempt = os.time()
    WebhookState.lastOk = success
    WebhookState.lastInfo = info
    WebhookState.lastAt = os.date("%H:%M:%S")
    WebhookState.lastKind = kind or "status"
    return success, info
end

local function webhookStatusEmbed()
    local st = webhookReadStats()
    return {
        title = "DDS Courier - Status Auto Farm",
        description = "Laporan otomatis tiap 60 detik",
        color = st.running and 16496676 or 16282737,
        fields = {
            { name = "Status", value = st.running and "Running" or "Paused", inline = true },
            { name = "Aktivitas", value = st.phase, inline = true },
            { name = "Pesanan", value = tostring(st.orders), inline = true },
            { name = "Pendapatan sesi", value = formatMoney(st.total), inline = true },
            { name = "Pendapatan per jam", value = formatMoney(st.rate), inline = true },
            { name = "Pendapatan terakhir", value = formatMoney(st.last), inline = true },
            { name = "Saldo", value = formatMoney(st.wallet), inline = true },
            { name = "Durasi", value = formatClock(st.elapsed), inline = true },
        },
        footer = { text = "DDS Courier" },
        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }
end

local function sendStatusWebhook(kind)
    return webhookRequest(webhookStatusEmbed(), kind or "status")
end

local function sendKickWebhook(message)
    local st = webhookReadStats()
    local text = tostring(message or ""):gsub("%s+$", "")
    if text == "" then text = "Player terputus dari game." end
    if #text > 3500 then text = text:sub(1, 3497) .. "..." end
    local isKick = string.lower(text):find("kick", 1, true) ~= nil
    return webhookRequest({
        title = isKick and "DDS Courier - Player Kena Kick" or "DDS Courier - Player Terputus",
        description = text,
        color = 16282737,
        fields = {
            { name = "Player", value = Player.DisplayName, inline = true },
            { name = "Status terakhir", value = st.running and "Running" or "Paused", inline = true },
            { name = "Pesanan", value = tostring(st.orders), inline = true },
            { name = "Pendapatan sesi", value = formatMoney(st.total), inline = true },
            { name = "Durasi", value = formatClock(st.elapsed), inline = true },
        },
        footer = { text = "DDS Courier" },
        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }, "kick")
end

task.spawn(function()
    while true do
        task.wait(5)
        if getgenv().DDSC_WebhookRunId ~= WEBHOOK_RUN_ID then return end
        if WebhookState.enabled and webhookUrlValid(WebhookState.url) and isRunningCourier == true then
            if os.time() - (WebhookState.lastAttempt or 0) >= 60 then
                sendStatusWebhook("status")
            end
        end
    end
end)

task.spawn(function()
    local sentAt = 0
    local lastText = nil

    local function report(message)
        if WebhookState.kickEnabled ~= true then return end
        if not webhookUrlValid(WebhookState.url) then return end
        if os.time() < (WebhookState.suppressKickAlertUntil or 0) then return end
        if message ~= "" and message == lastText then return end
        local now = os.time()
        if now - sentAt < 15 then return end
        sentAt = now
        lastText = message
        sendKickWebhook(message)
    end

    pcall(function()
        local guiService = game:GetService("GuiService")
        local conn = guiService.ErrorMessageChanged:Connect(function(newMessage)
            local message = newMessage
            if type(message) ~= "string" or message == "" then
                local ok, value = pcall(function() return guiService.ErrorMessage end)
                if ok and type(value) == "string" then message = value end
            end
            report(message or "")
        end)
        table.insert(getgenv().DDSC_Connections, conn)
    end)

    pcall(function()
        local conn = Player.AncestryChanged:Connect(function(_, parent)
            if parent ~= nil then return end
            report("Player keluar dari game (koneksi berakhir).")
        end)
        table.insert(getgenv().DDSC_Connections, conn)
    end)
end)

--========================================
-- ONE PLAYER ONLY
-- Server harus solo. Kalau ada pemain lain, kirim webhook lalu kick player lokal.
-- Matikan sebelum eksekusi dengan: getgenv().DDSC_OnePlayerOnly = false
--========================================
if getgenv().DDSC_OnePlayerOnly == nil then
    getgenv().DDSC_OnePlayerOnly = true
end

local onePlayerKickBusy = false
local lastOnePlayerKickAt = 0

local function onePlayerOnlyEnabled()
    return getgenv().DDSC_OnePlayerOnly ~= false
end

local function getOtherPlayers()
    local others = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= Player then
            table.insert(others, other)
        end
    end
    return others
end

local function sendOnePlayerWebhook(otherPlayers, reason)
    if WebhookState.kickEnabled == false then return false, "Alert kick nonaktif" end
    if not webhookUrlValid(WebhookState.url) then return false, "URL webhook belum diisi" end

    local names = {}
    local ids = {}
    for _, other in ipairs(otherPlayers) do
        table.insert(names, tostring(other.Name))
        table.insert(ids, tostring(other.UserId))
    end

    local nameText = #names > 0 and table.concat(names, ", ") or "-"
    if #nameText > 900 then nameText = nameText:sub(1, 897) .. "..." end
    local idText = #ids > 0 and table.concat(ids, ", ") or "-"
    if #idText > 900 then idText = idText:sub(1, 897) .. "..." end

    local st = webhookReadStats()
    return webhookRequest({
        title = "DDS Courier - One Player Only",
        description = "Server ini tidak solo. Script mengeluarkan player lokal agar server kembali 1 pemain.",
        color = 16282737,
        fields = {
            { name = "Player lokal", value = Player.Name .. " (" .. tostring(Player.UserId) .. ")", inline = true },
            { name = "Jumlah player", value = tostring(#Players:GetPlayers()), inline = true },
            { name = "Alasan", value = tostring(reason or "Pemain lain terdeteksi"), inline = false },
            { name = "Pemain lain", value = nameText, inline = false },
            { name = "User ID lain", value = idText, inline = false },
            { name = "Status terakhir", value = st.running and "Running" or "Paused", inline = true },
            { name = "Pesanan", value = tostring(st.orders), inline = true },
            { name = "Place ID", value = tostring(game.PlaceId), inline = true },
        },
        footer = { text = "DDS Courier" },
        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }, "oneplayer")
end

local function kickForNotSolo(reason)
    if not onePlayerOnlyEnabled() then return end
    if onePlayerKickBusy then return end

    local others = getOtherPlayers()
    if #others == 0 then return end

    onePlayerKickBusy = true
    task.wait(1.5)

    others = getOtherPlayers()
    if #others == 0 then
        onePlayerKickBusy = false
        return
    end

    local now = os.time()
    if now - lastOnePlayerKickAt < 10 then
        onePlayerKickBusy = false
        return
    end
    lastOnePlayerKickAt = now

    local names = {}
    for _, other in ipairs(others) do
        table.insert(names, tostring(other.Name))
    end

    local reasonText = tostring(reason or "Server tidak solo")
    local message = string.format(
        "One Player Only: server ini harus 1 pemain. %s. Pemain lain: %s",
        reasonText,
        table.concat(names, ", ")
    )
    if #message > 200 then message = message:sub(1, 197) .. "..." end

    local sent = sendOnePlayerWebhook(others, reasonText)
    if sent then
        WebhookState.suppressKickAlertUntil = os.time() + 12
    end

    task.wait(0.5)
    pcall(function()
        Player:Kick(message)
    end)

    task.delay(5, function()
        onePlayerKickBusy = false
    end)
end

-- Dicek langsung saat script dieksekusi, bukan saat Auto Courier dinyalakan.
-- kickForNotSolo menunggu 1.5 detik hanya untuk konfirmasi sebelum kick.
task.spawn(function()
    kickForNotSolo("Pemain lain sudah ada saat script dieksekusi")
end)

local onePlayerAddedConn = Players.PlayerAdded:Connect(function(other)
    if other == Player then return end
    task.spawn(function()
        kickForNotSolo("Pemain lain bergabung: " .. tostring(other.Name))
    end)
end)
table.insert(getgenv().DDSC_Connections, onePlayerAddedConn)

task.spawn(function()
    local runId = WEBHOOK_RUN_ID
    while true do
        task.wait(5)
        if getgenv().DDSC_WebhookRunId ~= runId then return end
        if onePlayerOnlyEnabled() and #Players:GetPlayers() > 1 then
            kickForNotSolo("Server tidak solo")
        end
    end
end)

local function getRejoinQueueFunction()
    local fn = queue_on_teleport
        or (syn and syn.queue_on_teleport)
        or (fluxus and fluxus.queue_on_teleport)
        or (getgenv() and getgenv().queue_on_teleport)
        or (getgenv() and getgenv().queueonteleport)
    if type(fn) == "function" then return fn end
    return nil
end

local function buildRejoinQueuePayload(url)
    local execDelay = tostring(getRejoinExecDelay())
    return string.format([[
task.spawn(function()
    if not game:IsLoaded() then game.Loaded:Wait() end
    task.wait(%s)
    if getgenv().__DDSC_QueuedExec == game.JobId then return end
    getgenv().__DDSC_QueuedExec = game.JobId
    local ok, err = pcall(function()
        local url = %q
        local sep = string.find(url, "?", 1, true) and "&" or "?"
        local fullUrl = url .. sep .. "t=" .. tostring(os.time())
        local source
        local okHttp, fetched = pcall(function() return game:HttpGet(fullUrl, true) end)
        if okHttp and type(fetched) == "string" then
            source = fetched
        else
            source = game:HttpGet(fullUrl)
        end
        if type(source) ~= "string" or source == "" then error("HTTP kosong") end
        if not string.find(source, "getRejoinExecDelay", 1, true)
            or not string.find(source, "STATS_REJOIN_TTL", 1, true) then
            warn("[DDS Courier] File GitHub masih versi lama (tanpa delay/stats baru). Upload ulang Courier - DDS.lua yang baru.")
        end
        local chunk = loadstring(source)
        if type(chunk) ~= "function" then error("loadstring gagal") end
        chunk()
    end)
    if not ok then
        getgenv().__DDSC_QueuedExec = nil
        warn("[DDS Courier] auto-exec setelah rejoin gagal: " .. tostring(err))
    end
end)
]], execDelay, url)
end

local function queueRejoinAutoExec()
    local queueFn = getRejoinQueueFunction()
    if not queueFn then
        warn("[DDS Courier] queue_on_teleport tidak tersedia - auto-exec setelah rejoin tidak bisa.")
        return false
    end

    local ok, err
    if type(REJOIN_SCRIPT_URL) == "string" and REJOIN_SCRIPT_URL ~= "" then
        ok, err = pcall(queueFn, buildRejoinQueuePayload(REJOIN_SCRIPT_URL))
    else
        local source = type(getgenv().DDSC_Source) == "string" and getgenv().DDSC_Source or nil
        if not source and type(readfile) == "function" and type(isfile) == "function" then
            for _, path in ipairs({ "Courier - DDS.lua", "Courier-DDS.lua", "workspace/Courier - DDS.lua" }) do
                local existsOk, exists = pcall(isfile, path)
                if existsOk and exists then
                    local readOk, raw = pcall(readfile, path)
                    if readOk and type(raw) == "string" and raw ~= "" then
                        source = raw
                        break
                    end
                end
            end
        end
        if not source then
            warn("[DDS Courier] REJOIN_SCRIPT_URL kosong dan source lokal tidak ditemukan.")
            return false
        end
        local wrapped = string.format(
            "task.spawn(function() if not game:IsLoaded() then game.Loaded:Wait() end; task.wait(%s); local f=loadstring(%q); if f then f() end end)",
            tostring(getRejoinExecDelay()), source
        )
        ok, err = pcall(queueFn, wrapped)
    end

    if not ok then
        warn("[DDS Courier] queue_on_teleport gagal: " .. tostring(err))
        return false
    end
    return true
end

local rejoinQueueHookArmed = false

local function armRejoinQueueOnTeleport()
    if rejoinQueueHookArmed then return end
    rejoinQueueHookArmed = true
    local conn
    local ok = pcall(function()
        conn = Player.OnTeleport:Connect(function()
            pcall(queueRejoinAutoExec)
            rejoinQueueHookArmed = false
            if conn then
                pcall(function() conn:Disconnect() end)
                conn = nil
            end
        end)
    end)
    if not ok then rejoinQueueHookArmed = false end
end

local function sendRejoinWebhook(message)
    if WebhookState.enabled ~= true then return false, "Webhook nonaktif" end
    local st = webhookReadStats()
    return webhookRequest({
        title = "DDS Courier - Rejoin Otomatis",
        color = 16496676,
        fields = {
            { name = "Alasan", value = tostring(message or "Macet"), inline = false },
            { name = "Fase", value = tostring(st.phase or "Idle"), inline = true },
            { name = "Pesanan", value = tostring(st.orders or 0), inline = true },
            { name = "Pendapatan sesi", value = formatMoney(st.total or 0), inline = true },
            { name = "Saldo", value = formatMoney(st.wallet or 0), inline = true },
        },
        footer = { text = "DDS Courier" },
        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }, "rejoin")
end

function RejoinPrivateServer(statusMessage, force)
    if isRejoining then return false end
    local cfg = getgenv().AutoCourierConfig
    if force ~= true and type(cfg) == "table" and cfg.RejoinEnabled == false then
        SetStatus("Stuck Detected, Resetting...")
        local char = Player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
        return false
    end
    local now = os.time()
    local allowed, reason, recent = canRejoinNow(now, LastRejoinAt, RejoinHistory)
    if not allowed and force ~= true then
        SetStatus(reason == "cooldown" and "Rejoin ditunda (cooldown)" or "Rejoin ditunda (batas per jam)")
        return false
    end

    isRejoining = true
    LastRejoinReason = tostring(statusMessage or "Macet, rejoin...")
    RejoinHistory = recent
    table.insert(RejoinHistory, now)
    LastRejoinAt = now
    SetStatus(LastRejoinReason)
    if queueRejoinAutoExec() then
        armRejoinQueueOnTeleport()
    else
        LastRejoinReason = LastRejoinReason .. " | auto-exec OFF"
        SetStatus(LastRejoinReason)
    end
    saveState(true)
    pcall(function() sendRejoinWebhook(LastRejoinReason) end)

    task.spawn(function()
        local startJob = game.JobId
        local joined = false
        pcall(function()
            local pse = ReplicatedStorage:FindFirstChild("PrivateServerEvents")
            if not pse then return end
            local createRemote = pse:FindFirstChild("CreatePrivateServer")
            local joinRemote = pse:FindFirstChild("JoinPrivateServer")
            if not createRemote or not joinRemote then return end

            createRemote:FireServer(tostring(game.PlaceId))
            task.wait(3)

            local code = ""
            local getCode = pse:FindFirstChild("GetCurrentCode")
            if getCode then
                local conn = getCode.OnClientEvent:Connect(function(c) code = tostring(c) end)
                getCode:FireServer()
                local waited = 0
                while code == "" and waited < 5 do
                    task.wait(1)
                    waited = waited + 1
                end
                conn:Disconnect()
            end
            if code ~= "" and code ~= "nil" then
                joinRemote:FireServer(code)
                joined = true
            end
        end)

        local waited = 0
        while joined and game.JobId == startJob and waited < 20 do
            task.wait(1)
            waited = waited + 1
        end
        if joined and game.JobId ~= startJob then return end

        local fallback = false
        pcall(function()
            if game.PrivateServerId ~= "" then
                game:GetService("TeleportService"):TeleportToPrivateServer(
                    game.PlaceId,
                    game.PrivateServerId,
                    { Player }
                )
                fallback = true
            end
        end)
        if fallback then
            waited = 0
            while game.JobId == startJob and waited < 20 do
                task.wait(1)
                waited = waited + 1
            end
            if game.JobId ~= startJob then return end
        end

        isRejoining = false
        lastDeliveryAt = os.time()
        SetStatus("Rejoin gagal")
    end)

    return true
end

local REJOIN_RUN_ID = tostring(os.clock()) .. ":" .. tostring(math.random(1, 1000000))
getgenv().DDSC_RejoinRunId = REJOIN_RUN_ID

task.spawn(function()
    while getgenv().DDSC_RejoinRunId == REJOIN_RUN_ID do
        task.wait(5)
        if getgenv().DDSC_RejoinRunId ~= REJOIN_RUN_ID then break end
        if isRunningCourier and not isRejoining then
            if shouldRejoinNow(os.time(), lastDeliveryAt, getgenv().AutoCourierConfig) then
                local minutes = math.floor(getRejoinTimeoutSeconds(getgenv().AutoCourierConfig) / 60)
                RejoinPrivateServer(string.format("Macet %d menit, rejoin...", minutes))
            end
        end
    end
end)

getgenv().DDSC_RejoinNow = function(reason)
    return RejoinPrivateServer(reason or "Tes rejoin manual", true)
end

local function mountDashboard(bridge)
	local FONT = Enum.Font.Gotham
	local FONT_MED = Enum.Font.GothamMedium
	local FONT_BOLD = Enum.Font.GothamBold

	local EASE = Enum.EasingStyle.Quint
	local EASE_SOFT = Enum.EasingStyle.Quad

	local MOTION = {
		fast = 0.14,
		base = 0.22,
		slow = 0.34,
	}

	local C = {
		bg = Color3.fromHex("#0B0B0D"),
		rail = Color3.fromHex("#0E0E11"),
		panel = Color3.fromHex("#131317"),
		panel2 = Color3.fromHex("#17171C"),
		panel3 = Color3.fromHex("#1C1C22"),
		panel4 = Color3.fromHex("#26262D"),
		text = Color3.fromHex("#F2F2F5"),
		muted = Color3.fromHex("#8E8E99"),
		faint = Color3.fromHex("#5E5E68"),
		accent = Color3.fromHex("#6D6DF6"),
		green = Color3.fromHex("#4ADE80"),
		red = Color3.fromHex("#F87171"),
		amber = Color3.fromHex("#FBBF24"),
		white = Color3.fromRGB(255, 255, 255),
	}

	local ACCENTS = {
		{ "Indigo", Color3.fromHex("#6D6DF6") },
		{ "Violet", Color3.fromHex("#A78BFA") },
		{ "Cyan", Color3.fromHex("#22D3EE") },
		{ "Emerald", Color3.fromHex("#34D399") },
		{ "Amber", Color3.fromHex("#FBBF24") },
		{ "Rose", Color3.fromHex("#FB7185") },
	}

	local function new(class, props, parent)
		local inst = Instance.new(class)
		for k, v in pairs(props or {}) do
			if k ~= "Parent" then inst[k] = v end
		end
		inst.Parent = parent
		return inst
	end

	local function corner(parent, radius)
		return new("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, parent)
	end

	local function stroke(parent, color, transparency, thickness)
		return new("UIStroke", {
			Color = color or C.white,
			Transparency = transparency or 0.92,
			Thickness = thickness or 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, parent)
	end

	local function pad(parent, t, r, b, l)
		t = t or 0
		return new("UIPadding", {
			PaddingTop = UDim.new(0, t),
			PaddingRight = UDim.new(0, r or t),
			PaddingBottom = UDim.new(0, b or t),
			PaddingLeft = UDim.new(0, l or t),
		}, parent)
	end

	local function label(parent, props)
		local d = {
			BackgroundTransparency = 1,
			Font = FONT,
			TextSize = 13,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}
		for k, v in pairs(props) do
			d[k] = v
		end
		return new("TextLabel", d, parent)
	end

	local function tween(inst, time, goal, style, dir, delay)
		return TweenService:Create(
			inst,
			TweenInfo.new(time, style or EASE, dir or Enum.EasingDirection.Out, 0, false, delay or 0),
			goal
		)
	end

	local function play(inst, time, goal, style, dir, delay)
		local t = tween(inst, time, goal, style, dir, delay)
		t:Play()
		return t
	end

	local ACCENT = C.accent
	local accentListeners = {}

	local function onAccent(fn)
		accentListeners[#accentListeners + 1] = fn
		fn(ACCENT)
	end

	local ICON_DATA = {
		lucide = {
			["activity"] = "M22 12h-2.48a2 2 0 0 0-1.93 1.46l-2.35 8.36a.25.25 0 0 1-.48 0L9.24 2.18a.25.25 0 0 0-.48 0l-2.35 8.36A2 2 0 0 1 4.49 12H2",
			["arrow-right"] = "M5 12h14m-7-7l7 7l-7 7",
			["bell"] = "M10.268 21a2 2 0 0 0 3.464 0m-10.47-5.674A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326",
			["calendar"] = "M8 2v3m8-3v3 M5 3H19A2 2 0 0 1 21 5V19A2 2 0 0 1 19 21H5A2 2 0 0 1 3 19V5A2 2 0 0 1 5 3Z M3 9h18",
			["chart-column"] = "M3 3v16a2 2 0 0 0 2 2h16m-3-4V9m-5 8V5M8 17v-3",
			["check"] = "M20 6L9 17l-5-5",
			["copy"] = "M10 8H20A2 2 0 0 1 22 10V20A2 2 0 0 1 20 22H10A2 2 0 0 1 8 20V10A2 2 0 0 1 10 8Z M4 16C2.9 16 2 15.1 2 14V4C2 2.9 2.9 2 4 2H14C15.1 2 16 2.9 16 4",
			["chevron-down"] = "m6 9l6 6l6-6",
			["chevron-right"] = "m9 18l6-6l-6-6",
			["clock"] = "M2 12A10 10 0 1 0 22 12A10 10 0 1 0 2 12Z M12 6v6l4 2",
			["database"] = "M3 5A9 3 0 1 0 21 5A9 3 0 1 0 3 5Z M3 5v14a9 3 0 0 0 18 0V5 M3 12a9 3 0 0 0 18 0",
			["download"] = "M12 15V3m9 12v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4 m7 10l5 5l5-5",
			["external-link"] = "M15 3h6v6m-11 5L21 3m-3 10v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6",
			["file"] = "M6 22a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h8a2.4 2.4 0 0 1 1.704.706l3.588 3.588A2.4 2.4 0 0 1 20 8v12a2 2 0 0 1-2 2z M14 2v5a1 1 0 0 0 1 1h5",
			["folder"] = "M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 7.93 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z",
			["house"] = "M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8 M3 10a2 2 0 0 1 .709-1.528l7-6a2 2 0 0 1 2.582 0l7 6A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z",
			["layout-grid"] = "M4 3H9A1 1 0 0 1 10 4V9A1 1 0 0 1 9 10H4A1 1 0 0 1 3 9V4A1 1 0 0 1 4 3Z M15 3H20A1 1 0 0 1 21 4V9A1 1 0 0 1 20 10H15A1 1 0 0 1 14 9V4A1 1 0 0 1 15 3Z M15 14H20A1 1 0 0 1 21 15V20A1 1 0 0 1 20 21H15A1 1 0 0 1 14 20V15A1 1 0 0 1 15 14Z M4 14H9A1 1 0 0 1 10 15V20A1 1 0 0 1 9 21H4A1 1 0 0 1 3 20V15A1 1 0 0 1 4 14Z",
			["lock"] = "M5 11H19A2 2 0 0 1 21 13V20A2 2 0 0 1 19 22H5A2 2 0 0 1 3 20V13A2 2 0 0 1 5 11Z M7 11V7a5 5 0 0 1 10 0v4",
			["mail"] = "m22 7l-8.991 5.727a2 2 0 0 1-2.009 0L2 7 M4 4H20A2 2 0 0 1 22 6V18A2 2 0 0 1 20 20H4A2 2 0 0 1 2 18V6A2 2 0 0 1 4 4Z",
			["maximize"] = "M8 3H5a2 2 0 0 0-2 2v3m18 0V5a2 2 0 0 0-2-2h-3M3 16v3a2 2 0 0 0 2 2h3m8 0h3a2 2 0 0 0 2-2v-3",
			["minus"] = "M5 12h14",
			["moon"] = "M20.985 12.486a9 9 0 1 1-9.473-9.472c.405-.022.617.46.402.803a6 6 0 0 0 8.268 8.268c.344-.215.825-.004.803.401",
			["package"] = "M11 21.73a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73zm1 .27V12 M3.29 7L12 12l8.71-5M7.5 4.27l9 5.15",
			["palette"] = "M12 22a1 1 0 0 1 0-20a10 9 0 0 1 10 9a5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z M13 6.5A0.5 0.5 0 1 0 14 6.5A0.5 0.5 0 1 0 13 6.5Z M17 10.5A0.5 0.5 0 1 0 18 10.5A0.5 0.5 0 1 0 17 10.5Z M6 12.5A0.5 0.5 0 1 0 7 12.5A0.5 0.5 0 1 0 6 12.5Z M8 7.5A0.5 0.5 0 1 0 9 7.5A0.5 0.5 0 1 0 8 7.5Z",
			["plus"] = "M5 12h14m-7-7v14",
			["search"] = "m21 21l-4.34-4.34 M3 11A8 8 0 1 0 19 11A8 8 0 1 0 3 11Z",
			["settings"] = "M9.671 4.136a2.34 2.34 0 0 1 4.659 0a2.34 2.34 0 0 0 3.319 1.915a2.34 2.34 0 0 1 2.33 4.033a2.34 2.34 0 0 0 0 3.831a2.34 2.34 0 0 1-2.33 4.033a2.34 2.34 0 0 0-3.319 1.915a2.34 2.34 0 0 1-4.659 0a2.34 2.34 0 0 0-3.32-1.915a2.34 2.34 0 0 1-2.33-4.033a2.34 2.34 0 0 0 0-3.831A2.34 2.34 0 0 1 6.35 6.051a2.34 2.34 0 0 0 3.319-1.915 M9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12Z",
			["shield"] = "M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z",
			["sliders-horizontal"] = "M10 5H3m9 14H3M14 3v4m2 10v4m5-9h-9m9 7h-5m5-14h-7m-6 5v4m0-2H3",
			["square"] = "M5 3H19A2 2 0 0 1 21 5V19A2 2 0 0 1 19 21H5A2 2 0 0 1 3 19V5A2 2 0 0 1 5 3Z",
			["star"] = "M11.525 2.295a.53.53 0 0 1 .95 0l2.31 4.679a2.12 2.12 0 0 0 1.595 1.16l5.166.756a.53.53 0 0 1 .294.904l-3.736 3.638a2.12 2.12 0 0 0-.611 1.878l.882 5.14a.53.53 0 0 1-.771.56l-4.618-2.428a2.12 2.12 0 0 0-1.973 0L6.396 21.01a.53.53 0 0 1-.77-.56l.881-5.139a2.12 2.12 0 0 0-.611-1.879L2.16 9.795a.53.53 0 0 1 .294-.906l5.165-.755a2.12 2.12 0 0 0 1.597-1.16z",
			["sun"] = "M8 12A4 4 0 1 0 16 12A4 4 0 1 0 8 12Z M12 2v2m0 16v2M4.93 4.93l1.41 1.41m11.32 11.32l1.41 1.41M2 12h2m16 0h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41",
			["terminal"] = "M12 19h8M4 17l6-6l-6-6",
			["trash"] = "M10 11v6m4-6v6m5-11v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6M3 6h18M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2",
			["trending-up"] = "M16 7h6v6 M22 7l-8.5 8.5l-5-5L2 17",
			["user"] = "M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2 M8 7A4 4 0 1 0 16 7A4 4 0 1 0 8 7Z",
			["users"] = "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M16 3.128a4 4 0 0 1 0 7.744M22 21v-2a4 4 0 0 0-3-3.87 M5 7A4 4 0 1 0 13 7A4 4 0 1 0 5 7Z",
			["x"] = "M18 6L6 18M6 6l12 12",
			["zap"] = "M15.914 4a1.5 1.5 0 0 0-2.474-1.561l-9 9A1.5 1.5 0 0 0 5.5 14h4.002a.5.5 0 0 1 .471.666L8.086 20a1.5 1.5 0 0 0 2.475 1.56l9-9A1.5 1.5 0 0 0 18.5 10h-3.997a.5.5 0 0 1-.472-.667z",
		},
		solar = {
			["bell"] = "M18.7491 9.70957V9.00496C18.7491 5.13623 15.7274 2 12 2C8.27256 2 5.25087 5.13623 5.25087 9.00496V9.70957C5.25087 10.5552 5.00972 11.3818 4.5578 12.0854L3.45036 13.8095C2.43882 15.3843 3.21105 17.5249 4.97036 18.0229C9.57274 19.3257 14.4273 19.3257 19.0296 18.0229C20.789 17.5249 21.5612 15.3843 20.5496 13.8095L19.4422 12.0854C18.9903 11.3818 18.7491 10.5552 18.7491 9.70957Z M7.5 19C8.15503 20.7478 9.92246 22 12 22C14.0775 22 15.845 20.7478 16.5 19",
			["bolt"] = "M8.73167 5.77133L5.66953 9.91436C4.3848 11.6526 3.74244 12.5217 4.09639 13.205C4.10225 13.2164 4.10829 13.2276 4.1145 13.2387C4.48945 13.9117 5.59888 13.9117 7.81775 13.9117C9.05079 13.9117 9.6673 13.9117 10.054 14.2754L10.074 14.2946C10.4526 14.6662 10.4526 15.2585 10.4526 16.4433L10.4525 16.7528C10.4525 20.0375 10.4525 21.6798 11.3758 21.9628C12.2992 22.2458 13.2889 20.9067 15.2683 18.2287L18.3304 14.0857C19.6152 12.3475 20.2576 11.4784 19.9036 10.795C19.8977 10.7837 19.8917 10.7724 19.8855 10.7613C19.5106 10.0884 18.4011 10.0884 16.1822 10.0884C14.9492 10.0884 14.3327 10.0884 13.946 9.72466L13.926 9.70541C13.5474 9.33386 13.5474 8.74151 13.5474 7.55682V7.24712C13.5474 3.96249 13.5474 2.32018 12.6241 2.03721C11.7007 1.75425 10.711 3.09327 8.73167 5.77133Z",
			["calendar"] = "M10 21.75H14C17.7712 21.75 19.6569 21.75 20.8284 20.5784C22 19.4069 22 17.5212 22 13.75V11.75C22 7.97876 22 6.09315 20.8284 4.92157C19.6569 3.75 17.7712 3.75 14 3.75H10C6.22876 3.75 4.34315 3.75 3.17157 4.92157C2 6.09315 2 7.97876 2 11.75V13.75C2 17.5212 2 19.4069 3.17157 20.5784C4.34315 21.75 6.22876 21.75 10 21.75Z M2.03516 8.75H21.965 M17 12.75H17.0001 M12 12.75H12.0001 M7 12.75H7.0001 M17 16.7734H17.0001 M12 16.7734H12.0001 M7 16.7734H7.0001 M7 3.78496V2.25 M17 3.78496V2.25",
			["chart-2"] = "M3 22H21 M5 19C4.05719 19 3.58579 19 3.29289 18.7071C3 18.4142 3 17.9428 3 17V11C3 10.0572 3 9.58579 3.29289 9.29289C3.58579 9 4.05719 9 5 9C5.94281 9 6.41421 9 6.70711 9.29289C7 9.58579 7 10.0572 7 11V17C7 17.9428 7 18.4142 6.70711 18.7071C6.41421 19 5.94281 19 5 19Z M12 19C11.0572 19 10.5858 19 10.2929 18.7071C10 18.4142 10 17.9428 10 17V7C10 6.05719 10 5.58579 10.2929 5.29289C10.5858 5 11.0572 5 12 5C12.9428 5 13.4142 5 13.7071 5.29289C14 5.58579 14 6.05719 14 7V17C14 17.9428 14 18.4142 13.7071 18.7071C13.4142 19 12.9428 19 12 19Z M19 19C18.0572 19 17.5858 19 17.2929 18.7071C17 18.4142 17 17.9428 17 17V4C17 3.05719 17 2.58579 17.2929 2.29289C17.5858 2 18.0572 2 19 2C19.9428 2 20.4142 2 20.7071 2.29289C21 2.58579 21 3.05719 21 4V17C21 17.9428 21 18.4142 20.7071 18.7071C20.4142 19 19.9428 19 19 19Z",
			["check-circle"] = "M2 12A10 10 0 1 0 22 12A10 10 0 1 0 2 12Z M8.5 12.5L10.5 14.5L15.5 9.5",
			["clock-circle"] = "M2 12A10 10 0 1 0 22 12A10 10 0 1 0 2 12Z M12 8V12L14.5 14.5",
			["danger-triangle"] = "M11.6363 21H12.3637C17.7864 21 20.4978 21 21.5937 19.428C22.6897 17.856 21.4771 15.7061 19.0519 11.4063L18.6883 10.7615C15.7699 5.58716 14.3107 3 12 3C9.68925 3 8.23007 5.58716 5.31171 10.7615L4.94805 11.4063C2.52291 15.7061 1.31034 17.856 2.40626 19.428C3.50217 21 6.21356 21 11.6363 21Z M12 8V13 M12 16H12.0001",
			["download"] = "M17 9.00195C19.175 9.01406 20.3529 9.11051 21.1213 9.8789C22 10.7576 22 12.1718 22 15.0002V16.0002C22 18.8286 22 20.2429 21.1213 21.1215C20.2426 22.0002 18.8284 22.0002 16 22.0002H16H8C5.17157 22.0002 3.75736 22.0002 2.87868 21.1215C2 20.2429 2 18.8286 2 16.0002V15.0002C2 12.1718 2 10.7576 2.87868 9.87889C3.64706 9.11051 4.82497 9.01406 7 9.00195 M12 2L12 15M15 11.5L12 15L9 11.5",
			["folder"] = "M18 10L13 10 M11 4L10.4497 3.44975C10.1763 3.17633 10.0396 3.03961 9.89594 2.92051C9.27652 2.40704 8.51665 2.09229 7.71557 2.01738C7.52976 2 7.33642 2 6.94975 2C6.06722 2 5.62595 2 5.25839 2.06935C3.64031 2.37464 2.37464 3.64031 2.06935 5.25839C2 5.62595 2 6.06722 2 6.94975V14C2 17.7712 2 19.6569 3.17157 20.8284C4.34315 22 6.22876 22 10 22H14C17.7712 22 19.6569 22 20.8284 20.8284C22 19.6569 22 17.7712 22 14V11.7979C22 9.16554 22 7.84935 21.2305 6.99383C21.1598 6.91514 21.0849 6.84024 21.0062 6.76946C20.1506 6 18.8345 6 16.2021 6H15.8284C14.6747 6 14.0979 6 13.5604 5.84678C13.2651 5.7626 12.9804 5.64471 12.7121 5.49543C12.2237 5.22367 11.8158 4.81578 11 4Z",
			["home-2"] = "M7.88403 3.86687L5.88403 5.10813C3.98695 6.28551 3.0384 6.87421 2.5192 7.82274C2 8.77128 2 9.91549 2 12.2039V13.725C2 17.6258 2 19.5763 3.17157 20.7881C4.34315 22 6.22876 22 10 22H14C17.7712 22 19.6569 22 20.8284 20.7881C22 19.5763 22 17.6258 22 13.725V12.2039C22 9.91549 22 8.77128 21.4808 7.82274C20.9616 6.87421 20.0131 6.28551 18.116 5.10812L16.116 3.86687C14.1106 2.62229 13.1079 2 12 2C10.8921 2 9.88939 2.62229 7.88403 3.86687Z M12 15L12 18",
			["letter"] = "M10 20H14C17.7712 20 19.6569 20 20.8284 18.8284C22 17.6569 22 15.7712 22 12C22 8.22876 22 6.34315 20.8284 5.17157C19.6569 4 17.7712 4 14 4H10C6.22876 4 4.34315 4 3.17157 5.17157C2 6.34315 2 8.22876 2 12C2 15.7712 2 17.6569 3.17157 18.8284C4.34315 20 6.22876 20 10 20Z M6 8L8.1589 9.79908C9.99553 11.3296 10.9139 12.0949 12 12.0949C13.0861 12.0949 14.0045 11.3296 15.8411 9.79908L18 8",
			["logout-2"] = "M9.00195 7C9.01406 4.82497 9.11051 3.64706 9.87889 2.87868C10.7576 2 12.1718 2 15.0002 2L16.0002 2C18.8286 2 20.2429 2 21.1215 2.87868C22.0002 3.75736 22.0002 5.17157 22.0002 8L22.0002 16C22.0002 18.8284 22.0002 20.2426 21.1215 21.1213C20.2429 22 18.8286 22 16.0002 22H15.0002C12.1718 22 10.7576 22 9.87889 21.1213C9.11051 20.3529 9.01406 19.175 9.00195 17 M15 12L2 12M5.5 15L2 12L5.5 9",
			["magnifier"] = "M2 11.5A9.5 9.5 0 1 0 21 11.5A9.5 9.5 0 1 0 2 11.5Z M18.2168 18.2178L21.9994 22.0004",
			["moon"] = "M12 22C17.5228 22 22 17.5228 22 12C22 11.5373 21.3065 11.4608 21.0672 11.8568C19.9289 13.7406 17.8615 15 15.5 15C11.9101 15 9 12.0899 9 8.5C9 6.13845 10.2594 4.07105 12.1432 2.93276C12.5392 2.69347 12.4627 2 12 2C6.47715 2 2 6.47715 2 12C2 17.5228 6.47715 22 12 22Z",
			["settings"] = "M9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12Z M12.0005 2C12.9324 2 13.3983 2 13.7658 2.15224C14.2559 2.35523 14.6452 2.74458 14.8482 3.23463C14.9409 3.45833 14.9772 3.71848 14.9914 4.09794C15.0122 4.65566 15.2982 5.17191 15.7816 5.45096C16.2649 5.73002 16.855 5.71959 17.3484 5.4588C17.6841 5.28136 17.9276 5.18269 18.1676 5.15109C18.6935 5.08185 19.2254 5.22436 19.6462 5.54727C19.9618 5.78945 20.1948 6.19297 20.6607 7C21.1267 7.80703 21.3596 8.21055 21.4116 8.60497C21.4808 9.13087 21.3383 9.66273 21.0154 10.0835C20.868 10.2757 20.6608 10.4371 20.3392 10.6392C19.8667 10.9361 19.5626 11.4418 19.5626 11.9999C19.5626 12.558 19.8666 13.0639 20.3392 13.3608C20.6607 13.5628 20.8679 13.7243 21.0153 13.9164C21.3382 14.3372 21.4807 14.8691 21.4115 15.395C21.3595 15.7894 21.1266 16.1929 20.6606 16.9999C20.1947 17.807 19.9617 18.2105 19.6461 18.4527C19.2253 18.7756 18.6934 18.9181 18.1675 18.8488C17.9275 18.8172 17.6841 18.7186 17.3484 18.5412C16.8549 18.2804 16.2648 18.2699 15.7815 18.549C15.2982 18.8281 15.0122 19.3443 14.9914 19.902C14.9772 20.2815 14.9409 20.5417 14.8482 20.7654C14.6452 21.2554 14.2559 21.6448 13.7658 21.8478C13.3983 22 12.9324 22 12.0005 22C11.0686 22 10.6027 22 10.2351 21.8478C9.74505 21.6448 9.35571 21.2554 9.15272 20.7654C9.06006 20.5417 9.0238 20.2815 9.0096 19.9021C8.98874 19.3443 8.70273 18.8281 8.21939 18.549C7.73605 18.27 7.14596 18.2804 6.65253 18.5412C6.31681 18.7186 6.07338 18.8173 5.83333 18.8489C5.30743 18.9181 4.77557 18.7756 4.35475 18.4527C4.03913 18.2106 3.80616 17.807 3.34022 17C2.87428 16.193 2.64131 15.7894 2.58938 15.395C2.52015 14.8691 2.66266 14.3373 2.98557 13.9165C3.13297 13.7244 3.34013 13.5629 3.66167 13.3608C4.13424 13.0639 4.43832 12.5581 4.43835 12C4.43838 11.4419 4.13429 10.936 3.66167 10.639C3.34019 10.437 3.13305 10.2756 2.98566 10.0835C2.66276 9.66266 2.52025 9.1308 2.58948 8.60491C2.64141 8.21048 2.87438 7.80697 3.34032 6.99993C3.80626 6.1929 4.03923 5.78938 4.35485 5.5472C4.77567 5.22429 5.30753 5.08178 5.83342 5.15102C6.07349 5.18262 6.31693 5.2813 6.65268 5.45876C7.14608 5.71954 7.73612 5.72996 8.21943 5.45093C8.70274 5.17189 8.98875 4.65568 9.0096 4.09799C9.02379 3.7185 9.06005 3.45834 9.15272 3.23463C9.35571 2.74458 9.74505 2.35523 10.2351 2.15224C10.6027 2 11.0686 2 12.0005 2Z",
			["star"] = "M6.67589 7.62805L6.03954 7.77203C3.57986 8.32856 2.35002 8.60682 2.05742 9.54773C1.76482 10.4886 2.60325 11.4691 4.2801 13.4299L4.71392 13.9372C5.19043 14.4944 5.42868 14.773 5.53586 15.1177C5.64305 15.4624 5.60703 15.8341 5.53498 16.5776L5.4694 17.2544C5.21588 19.8706 5.08912 21.1787 5.85515 21.7602C6.62118 22.3417 7.77268 21.8115 10.0757 20.7512L10.6715 20.4768C11.3259 20.1755 11.6531 20.0248 12 20.0248C12.3469 20.0248 12.6741 20.1755 13.3285 20.4768L13.9243 20.7512C16.2273 21.8115 17.3788 22.3417 18.1449 21.7602C18.9109 21.1787 18.7841 19.8706 18.5306 17.2544L18.465 16.5776C18.393 15.8341 18.357 15.4624 18.4641 15.1177C18.5713 14.773 18.8096 14.4944 19.2861 13.9372L19.7199 13.4299C21.3968 11.4691 22.2352 10.4886 21.9426 9.54773C21.65 8.60682 20.4201 8.32856 17.9605 7.77203L17.3241 7.62805C16.6251 7.4699 16.2757 7.39083 15.9951 7.17781C15.7144 6.96479 15.5345 6.64193 15.1745 5.99623L14.8468 5.40837C13.5802 3.13612 12.9469 2 12 2C11.0531 2 10.4198 3.13613 9.15316 5.40838L8.82547 5.99623C8.46553 6.64194 8.28555 6.96479 8.00494 7.17781C7.72433 7.39083 7.37485 7.4699 6.67589 7.62805Z",
			["sun"] = "M6 12A6 6 0 1 0 18 12A6 6 0 1 0 6 12Z M12 2V3 M12 21V22 M22 12L21 12 M3 12L2 12 M19.0703 4.9292L18.6775 5.32204 M5.32227 18.6782L4.92943 19.0711 M19.0703 19.0708L18.6775 18.678 M5.32227 5.32178L4.92943 4.92894",
			["user-rounded"] = "M8 6A4 4 0 1 0 16 6A4 4 0 1 0 8 6Z M5 17A7 4 0 1 0 19 17A7 4 0 1 0 5 17Z",
			["users-group-rounded"] = "M5 6A4 4 0 1 0 13 6A4 4 0 1 0 5 6Z M15 9C16.6569 9 18 7.65685 18 6C18 4.34315 16.6569 3 15 3 M2 17A7 4 0 1 0 16 17A7 4 0 1 0 2 17Z M18 14C19.7542 14.3847 21 15.3589 21 16.5C21 17.5293 19.9863 18.4229 18.5 18.8704",
			["widget-4"] = "M6.5 21.5C4.61438 21.5 3.67157 21.5 3.08579 20.9142C2.5 20.3284 2.5 19.3856 2.5 17.5V6.5C2.5 4.61438 2.5 3.67157 3.08579 3.08579C3.67157 2.5 4.61438 2.5 6.5 2.5C8.38562 2.5 9.32843 2.5 9.91421 3.08579C10.5 3.67157 10.5 4.61438 10.5 6.5V17.5C10.5 19.3856 10.5 20.3284 9.91421 20.9142C9.32843 21.5 8.38562 21.5 6.5 21.5Z M17.5 21.5C15.6144 21.5 14.6716 21.5 14.0858 20.9142C13.5 20.3284 13.5 19.3856 13.5 17.5V15.5C13.5 13.6144 13.5 12.6716 14.0858 12.0858C14.6716 11.5 15.6144 11.5 17.5 11.5C19.3856 11.5 20.3284 11.5 20.9142 12.0858C21.5 12.6716 21.5 13.6144 21.5 15.5V17.5C21.5 19.3856 21.5 20.3284 20.9142 20.9142C20.3284 21.5 19.3856 21.5 17.5 21.5Z M16.5 8.5H18.5C19.4319 8.5 19.8978 8.5 20.2654 8.34776C20.7554 8.14477 21.1448 7.75542 21.3478 7.26537C21.5 6.89782 21.5 6.43188 21.5 5.5C21.5 4.56812 21.5 4.10218 21.3478 3.73463C21.1448 3.24458 20.7554 2.85523 20.2654 2.65224C19.8978 2.5 19.4319 2.5 18.5 2.5H16.5C15.5681 2.5 15.1022 2.5 14.7346 2.65224C14.2446 2.85523 13.8552 3.24458 13.6522 3.73463C13.5 4.10218 13.5 4.56812 13.5 5.5C13.5 6.43188 13.5 6.89782 13.6522 7.26537C13.8552 7.75542 14.2446 8.14477 14.7346 8.34776C15.1022 8.5 15.5681 8.5 16.5 8.5Z",
		},
	}

	local ICON_GRID = 24
	local ICON_CHORD = 2.4
	local ICON_MIN_SEG = 0.28
	local ICON_COLLINEAR = 0.045

	local ICON_FILL = 1.14

	local ICON_STROKE = { lucide = 2, solar = 1.5 }

	local ICON_WEIGHT = { lucide = 1.05, solar = 1.3 }

	local ICON_ALIAS = {
		grid = "lucide:layout-grid",
		chart = "lucide:chart-column",
		users = "lucide:users",
		settings = "lucide:settings",
		search = "lucide:search",
		close = "lucide:x",
		minus = "lucide:minus",
		expand = "lucide:maximize",
	}

	local PATH_CMD = {}
	for ch in string.gmatch("MmLlHhVvCcSsQqTtAaZz", ".") do
		PATH_CMD[ch] = true
	end

	local function pathReader(d)
		local i = 1
		local n = #d

		local function skipSep()
			while i <= n do
				local ch = string.sub(d, i, i)
				if ch == " " or ch == "," or ch == "\n" or ch == "\t" or ch == "\r" then
					i = i + 1
				else
					return
				end
			end
		end

		local function peek()
			skipSep()
			local ch = string.sub(d, i, i)
			if PATH_CMD[ch] then return ch end
			return nil
		end

		local function take()
			local ch = peek()
			if ch then i = i + 1 end
			return ch
		end

		local function num()
			skipSep()
			local start = i
			local ch = string.sub(d, i, i)
			if ch == "+" or ch == "-" then i = i + 1 end
			local digit = false
			while i <= n do
				ch = string.sub(d, i, i)
				if ch >= "0" and ch <= "9" then
					digit = true
					i = i + 1
				else
					break
				end
			end
			if string.sub(d, i, i) == "." then
				i = i + 1
				while i <= n do
					ch = string.sub(d, i, i)
					if ch >= "0" and ch <= "9" then
						digit = true
						i = i + 1
					else
						break
					end
				end
			end
			if not digit then
				i = start
				return nil
			end
			ch = string.sub(d, i, i)
			if ch == "e" or ch == "E" then
				local save = i
				i = i + 1
				ch = string.sub(d, i, i)
				if ch == "+" or ch == "-" then i = i + 1 end
				local expDigit = false
				while i <= n do
					ch = string.sub(d, i, i)
					if ch >= "0" and ch <= "9" then
						expDigit = true
						i = i + 1
					else
						break
					end
				end
				if not expDigit then i = save end
			end
			return tonumber(string.sub(d, start, i - 1))
		end

		return { num = num, take = take, peek = peek }
	end

	local function flattenPath(d)
		local r = pathReader(d)
		local polys = {}
		local cur = nil
		local x, y = 0, 0
		local sx, sy = 0, 0
		local pcx, pcy = 0, 0
		local lastCubic, lastQuad = false, false
		local cmd = nil

		local function push(px, py)
			if cur then cur[#cur + 1] = { px, py } end
		end

		local function begin(px, py)
			cur = { { px, py } }
			polys[#polys + 1] = cur
		end

		local function stepsFor(len)
			local s = math.ceil(len / ICON_CHORD)
			if s < 1 then s = 1 end
			if s > 24 then s = 24 end
			return s
		end

		local function cubic(x1, y1, x2, y2, x3, y3)
			local len = math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2)
				+ math.sqrt((x3 - x2) ^ 2 + (y3 - y2) ^ 2)
				+ math.sqrt((x1 - x) ^ 2 + (y1 - y) ^ 2)
			local n = stepsFor(len)
			for k = 1, n do
				local t = k / n
				local u = 1 - t
				push(
					u * u * u * x + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3,
					u * u * u * y + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3
				)
			end
		end

		local function quad(x1, y1, x2, y2)
			local len = math.sqrt((x1 - x) ^ 2 + (y1 - y) ^ 2) + math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			local n = stepsFor(len)
			for k = 1, n do
				local t = k / n
				local u = 1 - t
				push(u * u * x + 2 * u * t * x1 + t * t * x2, u * u * y + 2 * u * t * y1 + t * t * y2)
			end
		end

		local function arc(rx, ry, rot, large, sweep, x2, y2)
			local arx, ary = math.abs(rx), math.abs(ry)
			if arx == 0 or ary == 0 then
				push(x2, y2)
				return
			end
			local phi = math.rad(rot)
			local cosP, sinP = math.cos(phi), math.sin(phi)
			local dx, dy = (x - x2) / 2, (y - y2) / 2
			local x1p = cosP * dx + sinP * dy
			local y1p = -sinP * dx + cosP * dy

			local lambda = (x1p * x1p) / (arx * arx) + (y1p * y1p) / (ary * ary)
			if lambda > 1 then
				local k = math.sqrt(lambda)
				arx = arx * k
				ary = ary * k
			end

			local sign = 1
			if large == sweep then sign = -1 end
			local denom = arx * arx * y1p * y1p + ary * ary * x1p * x1p
			local numer = arx * arx * ary * ary - arx * arx * y1p * y1p - ary * ary * x1p * x1p
			local coef = 0
			if denom > 0 then coef = sign * math.sqrt(math.max(0, numer / denom)) end

			local cxp = (coef * arx * y1p) / ary
			local cyp = (-coef * ary * x1p) / arx
			local cx = cosP * cxp - sinP * cyp + (x + x2) / 2
			local cy = sinP * cxp + cosP * cyp + (y + y2) / 2

			local function angle(ux, uy, vx, vy)
				local dot = ux * vx + uy * vy
				local len = math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy)
				local a = 0
				if len > 0 then a = math.acos(math.clamp(dot / len, -1, 1)) end
				if ux * vy - uy * vx < 0 then a = -a end
				return a
			end

			local ux, uy = (x1p - cxp) / arx, (y1p - cyp) / ary
			local vx, vy = (-x1p - cxp) / arx, (-y1p - cyp) / ary
			local theta1 = angle(1, 0, ux, uy)
			local dTheta = angle(ux, uy, vx, vy)
			if not sweep and dTheta > 0 then dTheta = dTheta - 2 * math.pi end
			if sweep and dTheta < 0 then dTheta = dTheta + 2 * math.pi end

			local steps = math.ceil(math.abs(dTheta) * math.max(arx, ary) / ICON_CHORD)
			if steps < 2 then steps = 2 end
			if steps > 32 then steps = 32 end
			for k = 1, steps do
				local t = theta1 + dTheta * k / steps
				local ct, st = math.cos(t), math.sin(t)
				push(cx + arx * ct * cosP - ary * st * sinP, cy + arx * ct * sinP + ary * st * cosP)
			end
		end

		local guard = 0
		while guard < 20000 do
			guard = guard + 1
			local nextCmd = r.peek()
			if nextCmd then
				cmd = r.take()
			elseif not cmd then
				break
			end

			local C = string.upper(cmd)
			local rel = cmd ~= C

			if C == "M" then
				local a, b = r.num(), r.num()
				if a == nil or b == nil then break end
				if rel then
					x, y = x + a, y + b
				else
					x, y = a, b
				end
				sx, sy = x, y
				begin(x, y)

				cmd = rel and "l" or "L"
				lastCubic, lastQuad = false, false
			elseif C == "Z" then
				if cur then push(sx, sy) end
				cur = nil
				x, y = sx, sy
				cmd = nil
				lastCubic, lastQuad = false, false
			elseif C == "L" then
				local a, b = r.num(), r.num()
				if a == nil or b == nil then break end
				local nx = rel and (x + a) or a
				local ny = rel and (y + b) or b
				if not cur then begin(x, y) end
				push(nx, ny)
				x, y = nx, ny
				lastCubic, lastQuad = false, false
			elseif C == "H" then
				local a = r.num()
				if a == nil then break end
				local nx = rel and (x + a) or a
				if not cur then begin(x, y) end
				push(nx, y)
				x = nx
				lastCubic, lastQuad = false, false
			elseif C == "V" then
				local a = r.num()
				if a == nil then break end
				local ny = rel and (y + a) or a
				if not cur then begin(x, y) end
				push(x, ny)
				y = ny
				lastCubic, lastQuad = false, false
			elseif C == "C" then
				local a, b, c, e, f, g = r.num(), r.num(), r.num(), r.num(), r.num(), r.num()
				if g == nil then break end
				local x1 = rel and (x + a) or a
				local y1 = rel and (y + b) or b
				local x2 = rel and (x + c) or c
				local y2 = rel and (y + e) or e
				local x3 = rel and (x + f) or f
				local y3 = rel and (y + g) or g
				if not cur then begin(x, y) end
				cubic(x1, y1, x2, y2, x3, y3)
				pcx, pcy = x2, y2
				x, y = x3, y3
				lastCubic, lastQuad = true, false
			elseif C == "S" then
				local a, b, c, e = r.num(), r.num(), r.num(), r.num()
				if e == nil then break end
				local x1 = lastCubic and (2 * x - pcx) or x
				local y1 = lastCubic and (2 * y - pcy) or y
				local x2 = rel and (x + a) or a
				local y2 = rel and (y + b) or b
				local x3 = rel and (x + c) or c
				local y3 = rel and (y + e) or e
				if not cur then begin(x, y) end
				cubic(x1, y1, x2, y2, x3, y3)
				pcx, pcy = x2, y2
				x, y = x3, y3
				lastCubic, lastQuad = true, false
			elseif C == "Q" then
				local a, b, c, e = r.num(), r.num(), r.num(), r.num()
				if e == nil then break end
				local x1 = rel and (x + a) or a
				local y1 = rel and (y + b) or b
				local x2 = rel and (x + c) or c
				local y2 = rel and (y + e) or e
				if not cur then begin(x, y) end
				quad(x1, y1, x2, y2)
				pcx, pcy = x1, y1
				x, y = x2, y2
				lastCubic, lastQuad = false, true
			elseif C == "T" then
				local a, b = r.num(), r.num()
				if b == nil then break end
				local x1 = lastQuad and (2 * x - pcx) or x
				local y1 = lastQuad and (2 * y - pcy) or y
				local x2 = rel and (x + a) or a
				local y2 = rel and (y + b) or b
				if not cur then begin(x, y) end
				quad(x1, y1, x2, y2)
				pcx, pcy = x1, y1
				x, y = x2, y2
				lastCubic, lastQuad = false, true
			elseif C == "A" then
				local rx, ry, rot = r.num(), r.num(), r.num()
				local large, sweep = r.num(), r.num()
				local ex, ey = r.num(), r.num()
				if ey == nil then break end
				local nx = rel and (x + ex) or ex
				local ny = rel and (y + ey) or ey
				if not cur then begin(x, y) end
				arc(rx, ry, rot, large ~= 0, sweep ~= 0, nx, ny)
				x, y = nx, ny
				lastCubic, lastQuad = false, false
			else
				break
			end
		end

		local out = {}
		local minSq = ICON_MIN_SEG * ICON_MIN_SEG
		for _, poly in ipairs(polys) do
			local pts = {}
			for _, p in ipairs(poly) do
				local last = pts[#pts]
				if not last then
					pts[1] = p
				else
					local dx, dy = p[1] - last[1], p[2] - last[2]
					if dx * dx + dy * dy >= minSq then pts[#pts + 1] = p end
				end
			end

			local keep = {}
			local m = #pts
			for i = 1, m do
				if i == 1 or i == m then
					keep[#keep + 1] = pts[i]
				else
					local a = keep[#keep]
					local b = pts[i]
					local c = pts[i + 1]
					local vx1, vy1 = b[1] - a[1], b[2] - a[2]
					local vx2, vy2 = c[1] - b[1], c[2] - b[2]
					local l1 = math.sqrt(vx1 * vx1 + vy1 * vy1)
					local l2 = math.sqrt(vx2 * vx2 + vy2 * vy2)
					local cross = 1
					if l1 * l2 > 0 then cross = math.abs(vx1 * vy2 - vy1 * vx2) / (l1 * l2) end
					if cross >= ICON_COLLINEAR then keep[#keep + 1] = b end
				end
			end

			if #keep >= 2 then out[#out + 1] = keep end
		end

		return out
	end

	local iconCache = {}

	local function iconKeyParts(key)
		local sep = string.find(key, ":", 1, true)
		if not sep then return "lucide", key end
		return string.sub(key, 1, sep - 1), string.sub(key, sep + 1)
	end

	local function iconPolys(key)
		local cached = iconCache[key]
		if cached then return cached end
		local set, name = iconKeyParts(key)
		local pack = ICON_DATA[set]
		local d = pack and pack[name]
		if not d or d == "" then return nil end
		local polys = flattenPath(d)
		iconCache[key] = polys
		return polys
	end

	local iconMeta = setmetatable({}, { __mode = "k" })
	local iconTex = {}

	local ICON_TEX_SCALE = 4
	local ICON_TEX_MIN = 32
	local ICON_TEX_MAX = 192
	local ICON_MIN_BAR = 3.5

	local rasterSupport
	local function rasterAvailable()
		if rasterSupport == nil then
			rasterSupport = false
			local ok, probe = pcall(
				function() return AssetService:CreateEditableImage({ Size = Vector2.new(8, 8) }) end
			)
			if ok and probe then
				probe:Destroy()
				rasterSupport = true
			end
		end
		return rasterSupport
	end

	local function rasterIcon(key, texPx)
		local set = iconKeyParts(key)
		local polys = iconPolys(key)
		if not polys then return nil end

		local s = (texPx / ICON_GRID) * ICON_FILL
		local origin = texPx / 2 - (ICON_GRID / 2) * s
		local strokePx = (ICON_STROKE[set] or 2) * s * (ICON_WEIGHT[set] or 1)
		if strokePx < 2 then strokePx = 2 end
		local half = strokePx * 0.5

		local cover = buffer.create(texPx * texPx)

		for _, poly in ipairs(polys) do
			for i = 1, #poly - 1 do
				local a, b = poly[i], poly[i + 1]
				local ax, ay = origin + a[1] * s, origin + a[2] * s
				local bx, by = origin + b[1] * s, origin + b[2] * s
				local ex, ey = bx - ax, by - ay
				local lenSq = ex * ex + ey * ey
				if lenSq > 1e-6 then
					local minX = math.max(0, math.floor(math.min(ax, bx) - half - 1))
					local maxX = math.min(texPx - 1, math.ceil(math.max(ax, bx) + half + 1))
					local minY = math.max(0, math.floor(math.min(ay, by) - half - 1))
					local maxY = math.min(texPx - 1, math.ceil(math.max(ay, by) + half + 1))
					for y = minY, maxY do
						local py = y + 0.5
						local rowBase = y * texPx
						for x = minX, maxX do
							local px = x + 0.5
							local t = ((px - ax) * ex + (py - ay) * ey) / lenSq
							if t < 0 then
								t = 0
							elseif t > 1 then
								t = 1
							end
							local dx = px - (ax + ex * t)
							local dy = py - (ay + ey * t)
							local d = math.sqrt(dx * dx + dy * dy)

							local c = half + 0.5 - d
							if c > 0 then
								if c > 1 then c = 1 end
								local idx = rowBase + x
								local v = math.floor(c * 255 + 0.5)
								if v > buffer.readu8(cover, idx) then buffer.writeu8(cover, idx, v) end
							end
						end
					end
				end
			end
		end

		local px = texPx * texPx
		local rgba = buffer.create(px * 4)
		for i = 0, px - 1 do
			local o = i * 4
			buffer.writeu8(rgba, o, 255)
			buffer.writeu8(rgba, o + 1, 255)
			buffer.writeu8(rgba, o + 2, 255)
			buffer.writeu8(rgba, o + 3, buffer.readu8(cover, i))
		end

		local image = AssetService:CreateEditableImage({ Size = Vector2.new(texPx, texPx) })
		if not image then return nil end
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(texPx, texPx), rgba)
		return image
	end

	local function iconTexture(key, texPx)
		local bySize = iconTex[texPx]
		if not bySize then
			bySize = {}
			iconTex[texPx] = bySize
		end
		local hit = bySize[key]
		if hit ~= nil then
			if hit == false then return nil end
			return hit
		end
		local ok, image = pcall(rasterIcon, key, texPx)
		if not ok or not image then
			bySize[key] = false
			return nil
		end
		bySize[key] = image
		return image
	end

	local function drawFrames(root, key, size, color)
		local set = iconKeyParts(key)
		local polys = iconPolys(key)
		local s = (size / ICON_GRID) * ICON_FILL
		local origin = size / 2 - (ICON_GRID / 2) * s
		local thickness = (ICON_STROKE[set] or 2) * s * (ICON_WEIGHT[set] or 1)
		if thickness < 1 then thickness = 1 end

		for _, poly in ipairs(polys) do
			local i = 1
			while i < #poly do
				local a = poly[i]
				local j = i + 1

				while j < #poly do
					local nx, ny = poly[j + 1][1] - a[1], poly[j + 1][2] - a[2]
					if math.sqrt(nx * nx + ny * ny) * s >= ICON_MIN_BAR then break end
					j = j + 1
				end
				local b = poly[j]
				local dx, dy = b[1] - a[1], b[2] - a[2]
				local len = math.sqrt(dx * dx + dy * dy) * s
				if len > 0.02 then
					local seg = new("Frame", {
						Size = UDim2.fromOffset(len, thickness),
						Position = UDim2.fromOffset(origin + (a[1] + b[1]) * 0.5 * s, origin + (a[2] + b[2]) * 0.5 * s),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundColor3 = color,
						BorderSizePixel = 0,
						Rotation = math.deg(math.atan2(dy, dx)),
					}, root)
					corner(seg, thickness / 2)
				end
				i = j
			end
		end
	end

	local function drawIcon(root, key, size, color)
		for _, child in ipairs(root:GetChildren()) do
			child:Destroy()
		end
		iconMeta[root] = { key = key, size = size, color = color }

		if not iconPolys(key) then
			local missing = new("Frame", {
				Size = UDim2.fromOffset(size * 0.35, size * 0.35),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = color,
				BackgroundTransparency = 0.4,
				BorderSizePixel = 0,
			}, root)
			corner(missing, 99)
			return root
		end

		if rasterAvailable() then
			local texPx = math.clamp(math.ceil(size * ICON_TEX_SCALE), ICON_TEX_MIN, ICON_TEX_MAX)
			local image = iconTexture(key, texPx)
			if image then
				local ok = pcall(function()
					local glyph = new("ImageLabel", {
						Name = "Glyph",
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						ScaleType = Enum.ScaleType.Fit,
						ImageColor3 = color,
					}, root)
					glyph.ImageContent = Content.fromObject(image)
				end)
				if ok then return root end
				for _, child in ipairs(root:GetChildren()) do
					child:Destroy()
				end
			end
		end

		drawFrames(root, key, size, color)
		return root
	end

	local iconRegistry = {}
	local iconEntry = setmetatable({}, { __mode = "k" })

	local function makeIcon(kind, parent, size, color)
		local key = ICON_ALIAS[kind] or kind

		if #iconRegistry > 96 then
			local kept = {}
			for _, e in ipairs(iconRegistry) do
				if e.root.Parent then kept[#kept + 1] = e end
			end
			iconRegistry = kept
		end
		local root = new("Frame", {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
		}, parent)
		local entry = { root = root, key = key }
		iconRegistry[#iconRegistry + 1] = entry
		iconEntry[root] = entry
		return drawIcon(root, key, size, color)
	end

	local function tintIcon(iconRoot, color)
		local meta = iconMeta[iconRoot]
		if meta then meta.color = color end
		local glyph = iconRoot:FindFirstChild("Glyph")
		if glyph and glyph:IsA("ImageLabel") then
			glyph.ImageColor3 = color
			return
		end
		for _, d in ipairs(iconRoot:GetDescendants()) do
			if d:IsA("Frame") then
				d.BackgroundColor3 = color
			elseif d:IsA("UIStroke") then
				d.Color = color
			end
		end
	end

	local ICON_TWIN = {
		house = "home-2",
		["layout-grid"] = "widget-4",
		["chart-column"] = "chart-2",
		users = "users-group-rounded",
		search = "magnifier",
		mail = "letter",
		user = "user-rounded",
		zap = "bolt",
		check = "check-circle",
	}

	local ICON_TWIN_REVERSE = {}
	for lucideName, solarName in pairs(ICON_TWIN) do
		ICON_TWIN_REVERSE[solarName] = lucideName
	end

	local ICON_PACK = "lucide"

	for _, old in ipairs(playerGui:GetChildren()) do
		if old.Name == "NexusDashboard" or old.Name == "RideGO_OptionC" then old:Destroy() end
	end

	local screenGui = new("ScreenGui", {
		Name = "NexusDashboard",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
	}, playerGui)

	local shadowGroup = new("Frame", {
		Name = "ShadowGroup",
		Size = UDim2.fromOffset(0, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	}, screenGui)

	local shadowLayer = function(expand, transparency)
		return new("Frame", {
			Size = UDim2.fromOffset(1180 + expand, 720 + expand),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = transparency,
			BorderSizePixel = 0,
		}, shadowGroup)
	end

	local SHADOW_STEPS = {
		{ 96, 0.90, 48 },
		{ 68, 0.84, 40 },
		{ 46, 0.74, 32 },
		{ 28, 0.62, 26 },
		{ 14, 0.44, 22 },
	}

	local shadowLayerList = {}
	for i, step in ipairs(SHADOW_STEPS) do
		local layer = shadowLayer(step[1], step[2])
		corner(layer, step[3])
		shadowLayerList[i] = layer
	end

	local app = new("Frame", {
		Name = "Window",
		Size = UDim2.fromOffset(1180, 720),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
	}, screenGui)
	corner(app, 20)
	stroke(app, C.white, 0.94, 1)

	local uiScale = new("UIScale", { Scale = 1 }, app)

	local TITLEBAR_H = 60
	local RAIL_W = 236
	local RAIL_W_COMPACT = 76

	local RESP = {
		navItems = {},
		groupLabels = {},
		groups = {},
		statCards = {},
		settings = {},
		ready = false,
		mode = "wide",
	}
	local STAT_H = 104
	local STAT_GAP = 16

	local winSize = Vector2.new(1180, 720)
	local sizeInitialised = false

	local MIN_W = 560
	local MIN_H = 400

	local windowState = "normal"

	local windowOffset = Vector2.new(0, 0)

	local KEEP_VISIBLE_X = 180
	local KEEP_VISIBLE_Y = 80

	local function applyWindowOffset()
		local pos = UDim2.new(0.5, windowOffset.X, 0.5, windowOffset.Y)
		app.Position = pos
		shadowGroup.Position = pos
	end

	local function dragLimits()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local scale = uiScale.Scale
		local w = app.Size.X.Offset * scale
		local h = app.Size.Y.Offset * scale
		return math.max(0, (vp.X + w) / 2 - KEEP_VISIBLE_X), math.max(0, (vp.Y + h) / 2 - KEEP_VISIBLE_Y)
	end

	local function clampWindowOffset()
		local maxX, maxY = dragLimits()
		windowOffset =
			Vector2.new(math.clamp(windowOffset.X, -maxX, maxX), math.clamp(windowOffset.Y, -maxY, maxY))
		applyWindowOffset()
	end

	local dragging = false

	local resizing = false
	local dragConn = nil
	local lastMouse = Vector2.new(0, 0)

	local function stepDrag(dx, dy)
		local maxX, maxY = dragLimits()
		local scale = uiScale.Scale
		windowOffset = Vector2.new(
			math.clamp(windowOffset.X + dx / scale, -maxX, maxX),
			math.clamp(windowOffset.Y + dy / scale, -maxY, maxY)
		)
		applyWindowOffset()
	end

	local function beginDrag()
		if windowState == "full" then return end
		if dragging or resizing then return end
		dragging = true
		lastMouse = UIS:GetMouseLocation()
		play(uiScale, MOTION.fast, { Scale = 0.992 })

		dragConn = RunService.RenderStepped:Connect(function()
			if not dragging then return end
			local now = UIS:GetMouseLocation()
			local d = now - lastMouse
			lastMouse = now
			if d.X ~= 0 or d.Y ~= 0 then stepDrag(d.X, d.Y) end
		end)
	end

	local function endDrag()
		if not dragging then return end
		dragging = false
		if dragConn then
			dragConn:Disconnect()
			dragConn = nil
		end
		play(uiScale, MOTION.fast, { Scale = 1 })
		clampWindowOffset()
	end

	local function bindDrag(guiObject)
		guiObject.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then beginDrag() end
		end)
	end

	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.Touch then return end
		stepDrag(input.Delta.X, input.Delta.Y)
	end)

	local function syncShadow()
		local w = app.Size.X.Offset
		local h = app.Size.Y.Offset
		for i, step in ipairs(SHADOW_STEPS) do
			shadowLayerList[i].Size = UDim2.fromOffset(w + step[1], h + step[1])
		end
	end

	local function maxWindowSize()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		return math.max(MIN_W, vp.X - 40), math.max(MIN_H, vp.Y - 40)
	end

	local function applyWindowSize()
		local maxW, maxH = maxWindowSize()
		winSize = Vector2.new(math.clamp(winSize.X, MIN_W, maxW), math.clamp(winSize.Y, MIN_H, maxH))
		app.Size = UDim2.fromOffset(winSize.X, winSize.Y)
		syncShadow()
		if RESP.applyLayout then RESP.applyLayout() end
	end

	local function fitToViewport()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize

		if not sizeInitialised then
			winSize =
				Vector2.new(math.min(1180, math.max(MIN_W, vp.X - 80)), math.min(720, math.max(MIN_H, vp.Y - 80)))
			sizeInitialised = true
		else
			winSize = Vector2.new(
				math.min(winSize.X, math.max(MIN_W, vp.X - 80)),
				math.min(winSize.Y, math.max(MIN_H, vp.Y - 80))
			)
		end

		if windowState == "normal" then applyWindowSize() end
		clampWindowOffset()
	end
	fitToViewport()
	do
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fitToViewport) end
	end
	app:GetPropertyChangedSignal("Size"):Connect(syncShadow)

	local resizeConn = nil
	local resizeGrabCursor = Vector2.new(0, 0)
	local resizeGrabSize = Vector2.new(0, 0)
	local resizeTouchTotal = Vector2.new(0, 0)

	local function resizeTo(pointer)
		local maxW, maxH = maxWindowSize()
		local target = Vector2.new(
			math.clamp(resizeGrabSize.X + pointer.X, MIN_W, maxW),
			math.clamp(resizeGrabSize.Y + pointer.Y, MIN_H, maxH)
		)

		local dW = target.X - winSize.X
		local dH = target.Y - winSize.Y
		if dW == 0 and dH == 0 then return end

		winSize = target
		applyWindowSize()

		windowOffset = Vector2.new(windowOffset.X + dW / 2, windowOffset.Y + dH / 2)
		applyWindowOffset()
	end

	local function beginResize()
		if windowState ~= "normal" then return end
		if resizing or dragging then return end
		resizing = true
		resizeGrabCursor = UIS:GetMouseLocation()
		resizeGrabSize = winSize
		resizeTouchTotal = Vector2.new(0, 0)

		resizeConn = RunService.RenderStepped:Connect(function()
			if not resizing then return end
			local now = UIS:GetMouseLocation()
			resizeTo((now - resizeGrabCursor) / uiScale.Scale)
		end)
	end

	local function endResize()
		if not resizing then return end
		resizing = false
		if resizeConn then
			resizeConn:Disconnect()
			resizeConn = nil
		end
		clampWindowOffset()
	end

	local function bindResize(guiObject)
		guiObject.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then beginResize() end
		end)
	end

	UIS.InputChanged:Connect(function(input)
		if not resizing then return end
		if input.UserInputType ~= Enum.UserInputType.Touch then return end
		resizeTouchTotal = resizeTouchTotal + input.Delta / uiScale.Scale
		resizeTo(resizeTouchTotal)
	end)

	UIS.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			endDrag()
			endResize()
		end
	end)

	local function setShadowsVisible(state) shadowGroup.Visible = state end

	local function fadeShadows(opening)
		for i, layer in ipairs(shadowLayerList) do
			if opening then
				layer.BackgroundTransparency = 1
				play(layer, MOTION.base, { BackgroundTransparency = SHADOW_STEPS[i][2] })
			else
				play(layer, MOTION.fast, { BackgroundTransparency = 1 })
			end
		end
	end

	local titlebar = new("Frame", {
		Name = "Titlebar",
		Size = UDim2.new(1, 0, 0, TITLEBAR_H),
		BackgroundTransparency = 1,
		Active = true,
	}, app)

	local dragHandle = new("TextButton", {
		Name = "DragHandle",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
	}, titlebar)

	local mark = new("Frame", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.fromOffset(22, 16),
		BackgroundColor3 = C.panel2,
		BorderSizePixel = 0,
	}, titlebar)
	corner(mark, 8)
	stroke(mark, C.white, 0.9)
	local markInner = new("Frame", {
		Size = UDim2.fromOffset(10, 10),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BorderSizePixel = 0,
	}, mark)
	corner(markInner, 2)
	onAccent(function(c) markInner.BackgroundColor3 = c end)

	local titleRow = new("Frame", {
		Size = UDim2.new(0, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(60, 13),
		BackgroundTransparency = 1,
	}, titlebar)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, titleRow)

	label(titleRow, {
		Text = "DDS Courier",
		Font = FONT_BOLD,
		TextSize = 14,
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
	})
	label(titlebar, {
		Text = "Courier automation",
		Font = FONT,
		TextSize = 11,
		TextColor3 = C.faint,
		Size = UDim2.new(0, 200, 0, 14),
		Position = UDim2.fromOffset(60, 30),
	})

	local versionChip = new("TextLabel", {
		Size = UDim2.new(0, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.panel2,
		Text = "BETA",
		TextColor3 = C.amber,
		Font = FONT_MED,
		TextSize = 10,
		BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 2,
	}, titleRow)
	corner(versionChip, 5)
	stroke(versionChip, C.amber, 0.75)
	pad(versionChip, 0, 7, 0, 7)

	local controls = new("Frame", {
		Size = UDim2.fromOffset(108, 30),
		Position = UDim2.new(1, -22, 0, 15),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
	}, titlebar)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, controls)

	local windowButtons = {}

	local function windowButton(iconKind, order, danger)
		local btn = new("TextButton", {
			Size = UDim2.fromOffset(30, 30),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = order,
		}, controls)
		corner(btn, 8)

		local ic = makeIcon(iconKind, btn, 14, C.muted)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)

		btn.MouseEnter:Connect(function()
			btn.BackgroundTransparency = 0
			btn.BackgroundColor3 = danger and C.red or C.panel3
			tintIcon(ic, danger and C.bg or C.text)
		end)
		btn.MouseLeave:Connect(function()
			btn.BackgroundTransparency = 1
			tintIcon(ic, C.muted)
		end)

		windowButtons[order] = btn
		return btn
	end

	windowButton("lucide:minus", 1, false)

	windowButton("lucide:square", 2, false)
	windowButton("lucide:x", 3, true)

	bindDrag(dragHandle)

	local EDGE = 6
	do
		local strips = {
			{ "DragLeft", UDim2.new(0, EDGE, 1, 0), UDim2.fromOffset(0, 0) },
			{ "DragRight", UDim2.new(0, EDGE, 1, 0), UDim2.new(1, -EDGE, 0, 0) },
			{ "DragBottom", UDim2.new(1, 0, 0, EDGE), UDim2.new(0, 0, 1, -EDGE) },
		}
		for _, s in ipairs(strips) do
			local strip = new("TextButton", {
				Name = s[1],
				Size = s[2],
				Position = s[3],
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Selectable = false,
			}, app)
			bindDrag(strip)
		end
	end

	local body = new("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 1, -TITLEBAR_H),
		Position = UDim2.fromOffset(0, TITLEBAR_H),
		BackgroundTransparency = 1,
	}, app)

	local rail = new("Frame", {
		Size = UDim2.new(0, RAIL_W, 1, 0),
		BackgroundColor3 = C.rail,
		BorderSizePixel = 0,
	}, body)
	new("Frame", {
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(1, -1, 0, 0),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
	}, rail)

	local navButtons = {}
	local navOrder = 0

	local function navGroup(text, topPad)
		local g = new("Frame", {
			Size = UDim2.new(1, -24, 0, 0),
			Position = UDim2.fromOffset(12, topPad),
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
		}, rail)

		local groupLabel = label(g, {
			Text = text,
			Font = FONT_BOLD,
			TextSize = 10,
			TextColor3 = C.faint,
			Size = UDim2.new(1, -14, 0, 14),
			Position = UDim2.fromOffset(10, 0),
		})
		RESP.groupLabels[#RESP.groupLabels + 1] = groupLabel

		local list = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			Position = UDim2.fromOffset(0, 22),
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
		}, g)
		new("UIListLayout", {
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, list)

		g.AutomaticSize = Enum.AutomaticSize.Y
		g.Size = UDim2.new(1, -24, 0, 0)

		RESP.groups[#RESP.groups + 1] = { container = g, list = list, label = groupLabel }

		return list, g
	end

	local function navItem(parent, iconKind, text, index)
		navOrder = navOrder + 1

		local item = new("Frame", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = C.panel3,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = navOrder,
		}, parent)
		corner(item, 10)

		local badge = new("Frame", {
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.new(0, 8, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = C.panel4,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, item)
		corner(badge, 7)

		local icon = makeIcon(iconKind, badge, 16, C.muted)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)

		local textLabel = label(item, {
			Text = text,
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = C.muted,
			Size = UDim2.new(1, -54, 1, 0),
			Position = UDim2.fromOffset(42, 0),
		})

		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
		}, item)

		local entry = {
			index = index,
			frame = item,
			badge = badge,
			icon = icon,
			text = textLabel,
			hit = hit,
			active = false,
		}

		local railMark = new("Frame", {
			Size = UDim2.new(0, 2, 0, 18),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = ACCENT,
			BorderSizePixel = 0,
			Visible = false,
		}, item)
		corner(railMark, 99)
		entry.rail = railMark

		local function render()
			if entry.active then
				entry.text.TextColor3 = C.text
				entry.text.Font = FONT_BOLD
				item.BackgroundTransparency = 0
				badge.BackgroundTransparency = 0
				railMark.BackgroundColor3 = ACCENT
				railMark.Visible = true
				tintIcon(entry.icon, ACCENT)
			else
				entry.text.TextColor3 = C.muted
				entry.text.Font = FONT_MED
				item.BackgroundTransparency = 1
				badge.BackgroundTransparency = 1
				railMark.Visible = false
				tintIcon(entry.icon, C.muted)
			end
		end

		entry.setActive = function(isActive)
			entry.active = isActive
			render()
		end

		hit.MouseEnter:Connect(function()
			if entry.active then return end
			play(item, MOTION.fast, { BackgroundTransparency = 0.95 })
			entry.text.TextColor3 = C.text
			tintIcon(entry.icon, C.text)
		end)
		hit.MouseLeave:Connect(function()
			if entry.active then return end
			play(item, MOTION.fast, { BackgroundTransparency = 1 })
			entry.text.TextColor3 = C.muted
			tintIcon(entry.icon, C.muted)
		end)

		onAccent(function()
			if entry.active then render() end
		end)

		navButtons[index] = entry
		RESP.navItems[#RESP.navItems + 1] = entry
		return entry
	end

	local nav, navFrame = navGroup("CONTROL", 18)
	RESP.mainGroup = navFrame

	navItem(nav, "lucide:package", "Courier", 1)
	navItem(nav, "lucide:activity", "Status", 2)
	navItem(nav, "lucide:settings", "Pengaturan", 3)

	local userCard = new("Frame", {
		Size = UDim2.new(1, -20, 0, 56),
		Position = UDim2.new(0, 10, 1, -68),
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, rail)
	corner(userCard, 12)
	stroke(userCard, C.white, 0.93)

	local userAvatar = new("Frame", {
		Size = UDim2.fromOffset(32, 32),
		Position = UDim2.new(0, 12, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromHSV(((plr.UserId % 9973) * 137) % 360 / 360, 0.42, 0.66),
		BorderSizePixel = 0,
	}, userCard)
	corner(userAvatar, 99)
	label(userAvatar, {
		Text = string.upper(string.sub(plr.DisplayName, 1, 1)),
		Font = FONT_BOLD,
		TextSize = 13,
		TextColor3 = C.bg,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local userName = label(userCard, {
		Text = plr.DisplayName,
		Font = FONT_MED,
		TextSize = 12,
		Size = UDim2.new(1, -110, 0, 15),
		Position = UDim2.fromOffset(54, 12),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local statusDot = new("Frame", {
		Size = UDim2.fromOffset(5, 5),
		Position = UDim2.fromOffset(54, 33),
		BackgroundColor3 = C.green,
		BorderSizePixel = 0,
	}, userCard)
	corner(statusDot, 99)
	local userStatus = label(userCard, {
		Text = "Online",
		TextSize = 10,
		TextColor3 = C.faint,
		Size = UDim2.new(1, -110, 0, 12),
		Position = UDim2.fromOffset(64, 29),
	})

	local userChevron = makeIcon("lucide:chevron-right", userCard, 14, C.faint)
	userChevron.Position = UDim2.new(1, -14, 0.5, 0)
	userChevron.AnchorPoint = Vector2.new(1, 0.5)
	RESP.userChevron = userChevron

	RESP.rail = rail
	RESP.userCard = userCard
	RESP.userAvatar = userAvatar
	RESP.userName = userName
	RESP.userStatus = userStatus
	RESP.statusDot = statusDot

	local content = new("Frame", {
		Size = UDim2.new(1, -RAIL_W, 1, 0),
		Position = UDim2.fromOffset(RAIL_W, 0),
		BackgroundTransparency = 1,
	}, body)
	local contentPad = pad(content, 28)
	RESP.content = content
	RESP.contentPad = contentPad

	local pageHeader = new("Frame", {
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
	}, content)

	local pageTitle = label(pageHeader, {
		Text = "Overview",
		Font = FONT_BOLD,
		TextSize = 26,
		Size = UDim2.new(1, -360, 0, 32),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local pageSubtitle = label(pageHeader, {
		Text = "",
		TextSize = 12,
		TextColor3 = C.muted,
		Size = UDim2.new(1, -360, 0, 15),
		Position = UDim2.fromOffset(0, 34),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local primary = new("TextButton", {
		Size = UDim2.fromOffset(96, 36),
		Position = UDim2.new(1, 0, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.text,
		Text = "Start",
		TextColor3 = C.bg,
		Font = FONT_BOLD,
		TextSize = 12,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, pageHeader)
	corner(primary, 10)
	primary.MouseEnter:Connect(function() play(primary, MOTION.fast, { BackgroundColor3 = C.white }) end)
	primary.MouseLeave:Connect(function() play(primary, MOTION.fast, { BackgroundColor3 = C.text }) end)

	RESP.pageHeader = pageHeader
	RESP.title = pageTitle
	RESP.subtitle = pageSubtitle
	RESP.primary = primary

	local pageHost = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -76),
		Position = UDim2.fromOffset(0, 76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = C.panel4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
	}, content)
	RESP.pageHost = pageHost

	local showToast

	local function card(parent, order)
		local c = new("Frame", {
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			LayoutOrder = order or 1,
		}, parent)
		corner(c, 14)
		return c
	end

	local function settingRow(parent, order, title, desc, control)
		local row = new("Frame", {
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundTransparency = 1,
			LayoutOrder = order,
		}, parent)

		label(row, {
			Text = title,
			Font = FONT_MED,
			TextSize = 12,
			Size = UDim2.new(1, -110, 0, 16),
			Position = UDim2.fromOffset(0, 11),
		})
		if desc then
			label(row, {
				Text = desc,
				TextSize = 11,
				TextColor3 = C.faint,
				Size = UDim2.new(1, -110, 0, 14),
				Position = UDim2.fromOffset(0, 28),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end

		new("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = C.white,
			BackgroundTransparency = 0.945,
			BorderSizePixel = 0,
		}, row)

		return row
	end

	local function makeToggle(parent, defaultOn, onChange)
		local on = defaultOn

		local track = new("Frame", {
			Size = UDim2.fromOffset(38, 22),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = on and ACCENT or C.panel3,
			BorderSizePixel = 0,
		}, parent)
		corner(track, 99)
		stroke(track, C.white, on and 1 or 0.92)

		local knob = new("Frame", {
			Size = UDim2.fromOffset(16, 16),
			Position = on and UDim2.fromOffset(19, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = on and C.bg or C.muted,
			BorderSizePixel = 0,
		}, track)
		corner(knob, 99)

		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
		}, track)

		local function apply()
			play(track, MOTION.fast, { BackgroundColor3 = on and ACCENT or C.panel3 })
			play(knob, MOTION.fast, {
				Position = on and UDim2.fromOffset(19, 3) or UDim2.fromOffset(3, 3),
				BackgroundColor3 = on and C.bg or C.muted,
			})
		end

		onAccent(function(c)
			if on then track.BackgroundColor3 = c end
		end)

		hit.MouseButton1Click:Connect(function()
			on = not on
			apply()
			if onChange then onChange(on) end
		end)

		return {
			set = function(v)
				on = v
				apply()
			end,
			get = function() return on end,
		}
	end

	local function toggleRow(parent, order, title, desc, defaultOn, onChange)
		local row = settingRow(parent, order, title, desc)
		local t = makeToggle(row, defaultOn, onChange)
		t.hit = row
		return t
	end

	local function sectionCard(parent, cfg)
		local c = card(parent, cfg.order or 1)
		c.Size = cfg.size
		if cfg.position then c.Position = cfg.position end
		pad(c, 18, 18, 8, 18)

		label(c, {
			Text = cfg.title,
			Font = FONT_BOLD,
			TextSize = 13,
			Size = UDim2.new(1, 0, 0, 18),
		})
		if cfg.desc then
			label(c, {
				Text = cfg.desc,
				TextSize = 11,
				TextColor3 = C.faint,
				Size = UDim2.new(1, 0, 0, 14),
				Position = UDim2.fromOffset(0, 18),
			})
		end

		local list = new("Frame", {
			Size = UDim2.new(1, 0, 1, -(cfg.desc and 48 or 30)),
			Position = UDim2.fromOffset(0, cfg.desc and 48 or 30),
			BackgroundTransparency = 1,
		}, c)
		new("UIListLayout", {
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, list)

		return c, list
	end

	local pages = {}
	local pageMeta = {}
	local pageRequired = {}

	local function newPage(required)
		local p = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
		}, pageHost)
		pages[#pages + 1] = p
		pageRequired[#pages] = required or 0
		return p
	end

	local function buildCourierPage()
		local page = newPage(968)
		pageMeta[#pageMeta + 1] = {
			title = "Courier",
			subtitle = "Kontrol auto courier",
		}

		local col = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}, page)
		new("UIListLayout", {
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, col)

		local function numberField(parent, order, title, desc, key, step, decimals)
			local row = settingRow(parent, order, title, desc)
			local box = new("Frame", {
				Size = UDim2.fromOffset(158, 28),
				Position = UDim2.new(1, 0, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = C.panel2,
				BorderSizePixel = 0,
			}, row)
			corner(box, 8)
			local boxStroke = stroke(box, C.white, 0.92)

			local input = new("TextBox", {
				Size = UDim2.fromOffset(92, 26),
				Position = UDim2.fromOffset(32, 1),
				BackgroundTransparency = 1,
				Text = "",
				Font = FONT_MED,
				TextSize = 12,
				TextColor3 = C.text,
				TextXAlignment = Enum.TextXAlignment.Center,
				ClearTextOnFocus = false,
			}, box)

			local value = tonumber(bridge.getAtur(key)) or 0
			local function render()
				if decimals and decimals > 0 then
					input.Text = string.format("%." .. decimals .. "f", value)
				else
					input.Text = string.format("%.0f", value)
				end
			end
			local function commit(v, quiet)
				local n = tonumber((tostring(v):gsub(",", ".")))
				if not n then
					render()
					return
				end
				n = math.floor(n * 1000 + 0.5) / 1000
				local applied = tonumber(bridge.setAtur(key, n)) or n
				value = applied
				render()
				if not quiet and math.abs(applied - n) > 0.0001 and showToast then
					showToast({
						title = "Value limited",
						content = string.format("%s: %s", title, input.Text),
						kind = "info",
					})
				end
			end

			local function arrow(sym, x, dir)
				local b = new("TextButton", {
					Size = UDim2.fromOffset(26, 26),
					Position = UDim2.fromOffset(x, 1),
					BackgroundTransparency = 1,
					Text = sym,
					Font = FONT_BOLD,
					TextSize = 14,
					TextColor3 = C.muted,
					BorderSizePixel = 0,
					AutoButtonColor = false,
				}, box)
				b.MouseEnter:Connect(function() b.TextColor3 = C.text end)
				b.MouseLeave:Connect(function() b.TextColor3 = C.muted end)
				b.MouseButton1Click:Connect(function() commit(value + dir * step, true) end)
				return b
			end

			arrow("-", 1, -1)
			arrow("+", 131, 1)

			input.Focused:Connect(function()
				boxStroke.Transparency = 0
				boxStroke.Color = ACCENT
				task.defer(function()
					if input:IsFocused() then
						input.SelectionStart = 1
						input.CursorPosition = #input.Text + 1
					end
				end)
			end)
			input.FocusLost:Connect(function()
				boxStroke.Transparency = 0.92
				boxStroke.Color = C.white
				commit(input.Text)
			end)

			render()
		end

		local autoCard = card(col, 1)
		autoCard.Size = UDim2.new(1, 0, 0, 72)
		pad(autoCard, 8, 18, 8, 18)
		local autoList = new("Frame", {
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundTransparency = 1,
		}, autoCard)
		new("UIListLayout", {
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, autoList)
		local switch = toggleRow(
			autoList,
			1,
			"Auto Courier",
			"Mulai atau hentikan loop kurir",
			bridge.isRunning(),
			function(on)
				bridge.setRunning(on)
				local pending = on and bridge.isPending and bridge.isPending() == true
				primary.Text = on and "Stop" or "Start"
				showToast({
					title = pending and "Menunggu menu utama" or (on and "Auto Courier dimulai" or "Auto Courier dijeda"),
					content = pending and "Courier mulai otomatis setelah menu utama ditutup"
						or (on and "Loop kurir sedang berjalan" or "Tekan K atau switch ini untuk berhenti"),
					kind = pending and "info" or (on and "success" or "info"),
				})
			end
		)

		local tuneCard, tuneList = sectionCard(col, {
			order = 2,
			size = UDim2.new(1, 0, 0, 336),
			title = "Kecepatan & jeda",
			desc = "Nilai yang dipakai pengiriman berikutnya",
		})
		numberField(tuneList, 1, "Kecepatan teleport", "Stud per detik saat berpindah (50-1000)", "TeleportSpeed", 25, 0)
		numberField(tuneList, 2, "Batas jalan", "Detik sebelum dianggap macet (3-60)", "WalkTimeout", 1, 0)
		numberField(tuneList, 3, "Jarak target", "Stud offset dari titik tujuan (5-60)", "TargetOffset", 1, 0)
		numberField(tuneList, 4, "Jeda loop", "Detik jeda antar siklus (0.2-10)", "LoopDelay", 0.2, 1)
		numberField(tuneList, 5, "Jeda kirim", "Detik jeda setelah pengiriman (0-30)", "PostDeliveryDelay", 1, 0)

		local _, rejoinList = sectionCard(col, {
			order = 3,
			size = UDim2.new(1, 0, 0, 176),
			title = "Pemulihan otomatis",
			desc = "Rejoin private server saat courier macet",
		})

		toggleRow(
			rejoinList,
			1,
			"Rejoin saat macet",
			"Aktifkan watchdog pengiriman",
			getgenv().AutoCourierConfig.RejoinEnabled ~= false,
			function(on)
				getgenv().AutoCourierConfig.RejoinEnabled = on
			end
		)

		numberField(
			rejoinList,
			2,
			"Batas macet",
			"Menit tanpa pendapatan sebelum rejoin (2-30)",
			"RejoinTimeout",
			1,
			0
		)

		local _, webhookList = sectionCard(col, {
			order = 4,
			size = UDim2.new(1, 0, 0, 336),
			title = "Discord Webhook",
			desc = "Status otomatis & alert saat terputus",
		})

		local urlRow = new("Frame", {
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
		}, webhookList)
		label(urlRow, {
			Text = "Webhook URL",
			Font = FONT_MED,
			TextSize = 12,
			Size = UDim2.new(1, 0, 0, 14),
			Position = UDim2.fromOffset(0, 2),
		})
		local urlBox = new("Frame", {
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.fromOffset(0, 20),
			BackgroundColor3 = C.panel2,
			BorderSizePixel = 0,
		}, urlRow)
		corner(urlBox, 8)
		local urlStroke = stroke(urlBox, C.white, 0.92)
		local urlInput = new("TextBox", {
			Size = UDim2.new(1, -16, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1,
			Text = WebhookState.url or "",
			PlaceholderText = "https://discord.com/api/webhooks/...",
			PlaceholderColor3 = C.faint,
			Font = FONT_MED,
			TextSize = 11,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
		}, urlBox)

		urlInput.Focused:Connect(function()
			urlStroke.Transparency = 0
			urlStroke.Color = ACCENT
		end)

		local function commitWebhookUrl()
			urlStroke.Transparency = 0.92
			urlStroke.Color = C.white
			local text = urlInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if text ~= "" and not webhookUrlValid(text) then
				urlInput.Text = WebhookState.url or ""
				showToast({
					title = "URL webhook tidak valid",
					content = "Harus diawali https:// dan mengandung /api/webhooks/",
					kind = "error",
				})
				return
			end
			if text == (WebhookState.url or "") then return end
			WebhookState.url = text
			urlInput.Text = text
			showToast({
				title = text == "" and "Webhook URL dihapus" or "Webhook URL disimpan",
				content = text == "" and "Pengiriman webhook dimatikan" or "URL tersimpan untuk sesi ini",
				kind = "info",
			})
		end

		urlInput.FocusLost:Connect(commitWebhookUrl)

		local intervalToggle
		intervalToggle = toggleRow(
			webhookList,
			2,
			"Kirim tiap 1 menit",
			"Status dikirim selama Auto Courier berjalan",
			WebhookState.enabled == true,
			function(on)
				if on then
					if not webhookUrlValid(WebhookState.url) then
						intervalToggle.set(false)
						showToast({
							title = "Isi Webhook URL dulu",
							content = "Tempel URL webhook Discord yang valid",
							kind = "error",
						})
						return
					end
					if not webhookRequestFunction() then
						intervalToggle.set(false)
						showToast({
							title = "Executor tidak mendukung",
							content = "request / http_request / syn.request tidak ditemukan",
							kind = "error",
						})
						return
					end
				end
				WebhookState.enabled = on
				showToast({
					title = on and "Laporan webhook aktif" or "Laporan webhook nonaktif",
					content = on and "Status dikirim tiap 60 detik" or "Tidak ada laporan berkala",
					kind = on and "success" or "info",
				})
			end
		)

		toggleRow(
			webhookList,
			3,
			"Alert kick & disconnect",
			"Kirim segera saat keluar dari game",
			WebhookState.kickEnabled ~= false,
			function(on)
				WebhookState.kickEnabled = on
				showToast({
					title = on and "Alert terputus aktif" or "Alert terputus nonaktif",
					content = on and "Webhook dikirim saat kena kick / disconnect" or "Tidak ada alert saat terputus",
					kind = on and "success" or "info",
				})
			end
		)

		local testRow = settingRow(webhookList, 4, "Tes webhook", "Kirim status sekali sekarang")
		local testBtn = new("TextButton", {
			Size = UDim2.fromOffset(74, 28),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = C.panel3,
			Text = "Test",
			Font = FONT_MED,
			TextSize = 11,
			TextColor3 = C.text,
			BorderSizePixel = 0,
			AutoButtonColor = false,
		}, testRow)
		corner(testBtn, 8)
		local testStroke = stroke(testBtn, C.white, 0.9)
		testBtn.MouseEnter:Connect(function()
			testBtn.BackgroundColor3 = C.panel4
			testStroke.Color = C.amber
			testStroke.Transparency = 0.5
		end)
		testBtn.MouseLeave:Connect(function()
			testBtn.BackgroundColor3 = C.panel3
			testStroke.Color = C.white
			testStroke.Transparency = 0.9
		end)

		local testBusy = false
		testBtn.MouseButton1Click:Connect(function()
			if testBusy then return end
			if not webhookUrlValid(WebhookState.url) then
				showToast({
					title = "Webhook URL belum diisi",
					content = "Tempel URL webhook Discord dulu",
					kind = "error",
				})
				return
			end
			if not webhookRequestFunction() then
				showToast({
					title = "Executor tidak mendukung",
					content = "request / http_request / syn.request tidak ditemukan",
					kind = "error",
				})
				return
			end
			testBusy = true
			testBtn.Text = "..."
			task.spawn(function()
				local ok, info = sendStatusWebhook("test")
				testBusy = false
				testBtn.Text = "Test"
				showToast({
					title = ok and "Webhook terkirim" or "Webhook gagal",
					content = tostring(info),
					kind = ok and "success" or "error",
				})
			end)
		end)

		local lastRow = settingRow(webhookList, 5, "Terakhir dikirim")
		local lastValue = label(lastRow, {
			Text = "Belum ada",
			TextSize = 11,
			TextColor3 = C.faint,
			Size = UDim2.new(0, 280, 0, 16),
			Position = UDim2.new(1, 0, 0, 11),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		task.spawn(function()
			while page.Parent do
				if WebhookState.lastAt then
					local kindLabel = WebhookState.lastKind == "kick" and "Alert"
						or (WebhookState.lastKind == "test" and "Tes" or "Status")
					lastValue.Text = string.format(
						"%s · %s · %s",
						kindLabel,
						tostring(WebhookState.lastAt),
						tostring(WebhookState.lastInfo or "")
					)
					lastValue.TextColor3 = WebhookState.lastOk and C.green or C.red
				else
					lastValue.Text = "Belum ada"
					lastValue.TextColor3 = C.faint
				end
				task.wait(0.5)
			end
		end)

		primary.Text = bridge.isRunning() and "Stop" or "Start"

		return {
			switch = switch,
			toggle = function()
				local nextOn = not bridge.isRunning()
				bridge.setRunning(nextOn)
				switch.set(nextOn)
				primary.Text = nextOn and "Stop" or "Start"
				local pending = nextOn and bridge.isPending and bridge.isPending() == true
				if pending then
					showToast({
						title = "Menunggu menu utama",
						content = "Courier mulai otomatis setelah menu utama ditutup",
						kind = "info",
					})
				end
			end,
		}
	end

	local function buildStatusPage(ui)
		local page = newPage(524)
		pageMeta[#pageMeta + 1] = {
			title = "Status",
			subtitle = "Statistik sesi courier",
		}

		local col = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}, page)
		new("UIListLayout", {
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, col)

		local panel = card(col, 1)
		panel.Size = UDim2.new(1, 0, 0, 524)
		pad(panel, 18, 18, 18, 18)

		local head = new("Frame", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
		}, panel)
		label(head, {
			Text = "Statistik Courier",
			Font = FONT_BOLD,
			TextSize = 14,
			Size = UDim2.new(1, -110, 1, 0),
		})

		local pill = new("Frame", {
			Size = UDim2.fromOffset(92, 22),
			Position = UDim2.new(1, 0, 0, 2),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = C.panel3,
			BorderSizePixel = 0,
		}, head)
		corner(pill, 11)
		local pillDot = new("Frame", {
			Size = UDim2.fromOffset(6, 6),
			Position = UDim2.fromOffset(11, 8),
			BackgroundColor3 = C.muted,
			BorderSizePixel = 0,
		}, pill)
		corner(pillDot, 99)
		local pillValue = label(pill, {
			Text = "Paused",
			Font = FONT_MED,
			TextSize = 11,
			TextColor3 = C.muted,
			Size = UDim2.new(1, -26, 1, 0),
			Position = UDim2.fromOffset(23, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
		})

		local rows = new("Frame", {
			Size = UDim2.new(1, 0, 1, -48),
			Position = UDim2.fromOffset(0, 48),
			BackgroundTransparency = 1,
		}, panel)
		new("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, rows)

		local function statRow(order, title, iconKind, tint)
			local r = new("Frame", {
				Size = UDim2.new(1, 0, 0, 48),
				BackgroundColor3 = C.panel2,
				BorderSizePixel = 0,
				LayoutOrder = order,
			}, rows)
			corner(r, 10)
			stroke(r, C.white, 0.95)

			local box = new("Frame", {
				Size = UDim2.fromOffset(30, 30),
				Position = UDim2.fromOffset(9, 9),
				BackgroundColor3 = C.panel3,
				BorderSizePixel = 0,
			}, r)
			corner(box, 8)
			local icon = makeIcon(iconKind, box, 15, tint or C.accent)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)

			label(r, {
				Text = title,
				Font = FONT_MED,
				TextSize = 12,
				Size = UDim2.new(1, -58, 0, 14),
				Position = UDim2.fromOffset(50, 8),
			})

			local value = label(r, {
				Text = "-",
				TextSize = 11,
				TextColor3 = C.muted,
				Size = UDim2.new(1, -58, 0, 16),
				Position = UDim2.fromOffset(50, 23),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			return value, icon
		end

		local stateVal, stateIcon = statRow(1, "Status", "lucide:activity", C.muted)
		local activityVal = statRow(2, "Aktivitas", "lucide:sliders-horizontal")
		local ordersVal = statRow(3, "Pesanan", "lucide:package")
		local totalVal = statRow(4, "Pendapatan sesi", "lucide:chart-column")
		local rateVal = statRow(5, "Pendapatan per jam", "lucide:trending-up")
		local lastVal = statRow(6, "Pendapatan terakhir", "lucide:star")
		local walletVal = statRow(7, "Saldo", "lucide:database")
		local timeVal = statRow(8, "Durasi", "lucide:clock")

		task.spawn(function()
			while page.Parent do
				local st = bridge.status()
				local running = st.running == true
				local pending = st.pending == true
				local active = running or pending
				local stateText = pending and "Menunggu" or (running and "Running" or "Paused")
				local stateColor = pending and C.amber or (running and C.green or C.muted)
				stateVal.Text = stateText
				stateVal.TextColor3 = stateColor
				tintIcon(stateIcon, stateColor)
				pillValue.Text = stateText
				pillValue.TextColor3 = stateColor
				pillDot.BackgroundColor3 = stateColor
				activityVal.Text = (st.phase and st.phase ~= "") and st.phase or "-"
				ordersVal.Text = tostring(st.orders or 0)
				totalVal.Text = formatMoney(st.total)
				rateVal.Text = formatMoney(st.rate or 0)
				lastVal.Text = formatMoney(st.last)
				walletVal.Text = formatMoney(st.wallet)
				timeVal.Text = formatClock(st.elapsed)
				local antiSwitch = RESP.antiSwitch
				if antiSwitch then
					local antiNow = bridge.getAntiAFK() == true
					if antiSwitch.get() ~= antiNow then antiSwitch.set(antiNow) end
				end
				if ui.switch.get() ~= active then ui.switch.set(active) end
				local btn = active and "Stop" or "Start"
				if primary.Text ~= btn then primary.Text = btn end
				task.wait(0.5)
			end
		end)
	end

	local function buildSettingsPage()
		local page = newPage(274)
		pageMeta[#pageMeta + 1] = { title = "Pengaturan", subtitle = "Anti-AFK dan info script" }

		local col = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}, page)
		new("UIListLayout", { Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }, col)

		local antiCard = card(col, 1)
		antiCard.Size = UDim2.new(1, 0, 0, 72)
		pad(antiCard, 8, 18, 8, 18)
		local antiList = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1 }, antiCard)
		new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, antiList)

		local antiSwitch = toggleRow(
			antiList,
			1,
			"Anti-AFK",
			"Cegah kick idle saat AFK (20 menit)",
			bridge.getAntiAFK() == true,
			function(on)
				bridge.setAntiAFK(on)
				showToast({
					title = on and "Anti-AFK aktif" or "Anti-AFK nonaktif",
					content = on and "Pergerakan kecil dicegah otomatis" or "Rentan kick idle 20 menit",
					kind = on and "success" or "info",
				})
			end
		)

		local infoCard, infoList = sectionCard(col, {
			order = 2,
			size = UDim2.new(1, 0, 0, 186),
			title = "Informasi",
			desc = "Detail script dan kontrol window",
		})

		local function infoRow(order, title, value)
			local row = settingRow(infoList, order, title)
			label(row, {
				Text = value,
				TextSize = 11,
				TextColor3 = C.muted,
				Size = UDim2.new(0, 300, 0, 16),
				Position = UDim2.new(1, 0, 0, 11),
				AnchorPoint = Vector2.new(1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end

		infoRow(1, "Script", "DDS Courier - auto delivery")
		infoRow(2, "Keybind", "K buka/tutup - Esc tutup")

		RESP.antiSwitch = antiSwitch
	end

	local courierUI = buildCourierPage()
	buildStatusPage(courierUI)
	buildSettingsPage()

	local toastHost = new("Frame", {
		Name = "Toasts",
		Size = UDim2.fromOffset(320, 400),
		Position = UDim2.new(1, -24, 0, 24),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
	}, screenGui)
	new("UIListLayout", {
		Padding = UDim.new(0, 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, toastHost)

	local toastOrder = 0

	showToast = function(cfg)
		toastOrder = toastOrder + 1
		local kindColors = {
			info = C.accent,
			success = C.green,
			error = C.red,
		}
		local accentColor = kindColors[cfg.kind or "info"] or C.accent
		local duration = cfg.duration or 3

		local t = new("CanvasGroup", {
			Size = UDim2.fromOffset(300, 66),
			BackgroundColor3 = C.panel2,
			BorderSizePixel = 0,
			GroupTransparency = 1,
			LayoutOrder = toastOrder,
		}, toastHost)
		corner(t, 12)
		stroke(t, C.white, 0.9, 1)

		local pop = new("UIScale", { Scale = 0.98 }, t)

		local dot = new("Frame", {
			Size = UDim2.fromOffset(6, 6),
			Position = UDim2.fromOffset(16, 20),
			BackgroundColor3 = accentColor,
			BorderSizePixel = 0,
		}, t)
		corner(dot, 99)

		label(t, {
			Text = cfg.title or "Notification",
			Font = FONT_BOLD,
			TextSize = 12,
			Size = UDim2.new(1, -60, 0, 16),
			Position = UDim2.fromOffset(30, 14),
		})
		label(t, {
			Text = cfg.content or "",
			TextSize = 11,
			TextColor3 = C.muted,
			Size = UDim2.new(1, -44, 0, 16),
			Position = UDim2.fromOffset(30, 32),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		local bar = new("Frame", {
			Size = UDim2.new(1, -24, 0, 2),
			Position = UDim2.fromOffset(12, 56),
			BackgroundColor3 = accentColor,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
		}, t)
		corner(bar, 99)

		play(t, MOTION.base, { GroupTransparency = 0 })
		play(pop, MOTION.base, { Scale = 1 })

		play(bar, duration, { Size = UDim2.new(0, 0, 1, 1) }, Enum.EasingStyle.Linear).Completed:Connect(
			function()
				local fade = play(t, MOTION.fast, { GroupTransparency = 1 })
				fade.Completed:Connect(function() t:Destroy() end)
			end
		)
	end

	local activePage = 0

	local function setPage(index)
		if index == activePage then return end
		activePage = index

		for i, p in ipairs(pages) do
			p.Visible = (i == index)
		end

		for _, entry in ipairs(navButtons) do
			entry.setActive(entry.index == index)
		end

		pageTitle.Text = pageMeta[index].title
		pageSubtitle.Text = pageMeta[index].subtitle

		local p = pages[index]
		p.Position = UDim2.fromOffset(0, 10)
		play(p, MOTION.base, { Position = UDim2.fromOffset(0, 0) })

		if RESP.applyLayout then RESP.applyLayout() end
	end

	for _, entry in ipairs(navButtons) do
		entry.hit.MouseButton1Click:Connect(function() setPage(entry.index) end)
	end

	setPage(1)

	local RESIZE_GRAB = 18
	local resizeCorner = new("TextButton", {
		Name = "ResizeCorner",
		Size = UDim2.fromOffset(RESIZE_GRAB, RESIZE_GRAB),
		Position = UDim2.new(1, -RESIZE_GRAB, 1, -RESIZE_GRAB),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		ZIndex = 5,
	}, app)
	bindResize(resizeCorner)

	local resizeGrip = new("Frame", {
		Size = UDim2.fromOffset(10, 10),
		Position = UDim2.new(1, -12, 1, -12),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, resizeCorner)

	local gripDots = {}
	for i = 1, 3 do
		gripDots[i] = new("Frame", {
			Size = UDim2.fromOffset(2, 2),
			Position = UDim2.fromOffset((i - 1) * 3, 6 - (i - 1) * 3),
			BackgroundColor3 = C.faint,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, resizeGrip)
		corner(gripDots[i], 99)
	end

	resizeCorner.MouseEnter:Connect(function()
		for _, d in ipairs(gripDots) do
			d.BackgroundColor3 = C.text
		end
	end)
	resizeCorner.MouseLeave:Connect(function()
		for _, d in ipairs(gripDots) do
			d.BackgroundColor3 = C.faint
		end
	end)

	local BP_WIDE = 1080
	local BP_MID = 840

	local function requiredPageHeight()
		return pageRequired[activePage] or 0
	end

	local resizeCanvas

	local function applyLayout()
		if not RESP.pageHost or not RESP.rail then return end
		local w = winSize.X
		local mode = w >= BP_WIDE and "wide" or (w >= BP_MID and "mid" or "narrow")
		local compact = mode ~= "wide"
		local narrow = mode == "narrow"
		RESP.mode = mode

		local railW = compact and RAIL_W_COMPACT or RAIL_W
		RESP.rail.Size = UDim2.new(0, railW, 1, 0)
		RESP.content.Size = UDim2.new(1, -railW, 1, 0)
		RESP.content.Position = UDim2.fromOffset(railW, 0)

		local cp = compact and 16 or 28
		RESP.contentPad.PaddingTop = UDim.new(0, cp)
		RESP.contentPad.PaddingBottom = UDim.new(0, cp)
		RESP.contentPad.PaddingLeft = UDim.new(0, cp)
		RESP.contentPad.PaddingRight = UDim.new(0, cp)

		local rowH = compact and 44 or 40
		for _, item in ipairs(RESP.navItems) do
			item.frame.Size = UDim2.new(1, 0, 0, rowH)
			item.text.Visible = not compact
			item.badge.Position = compact and UDim2.new(0.5, -12, 0.5, 0) or UDim2.new(0, 8, 0.5, 0)
		end
		for _, g in ipairs(RESP.groups) do
			g.label.Visible = not compact
			g.list.Position = UDim2.fromOffset(0, compact and 0 or 22)
			g.container.Size = UDim2.new(1, compact and -12 or -24, 0, 0)
		end
		RESP.mainGroup.Position = UDim2.fromOffset(compact and 6 or 12, 18)

		RESP.userCard.Size = UDim2.new(1, compact and -12 or -20, 0, 56)
		RESP.userCard.Position = UDim2.new(0, compact and 6 or 10, 1, -68)
		RESP.userAvatar.Position = compact and UDim2.new(0.5, -16, 0.5, 0) or UDim2.new(0, 12, 0.5, 0)
		RESP.userName.Visible = not compact
		RESP.userStatus.Visible = not compact
		RESP.statusDot.Visible = not compact
		if RESP.userChevron then RESP.userChevron.Visible = not compact end

		local titleInset = narrow and 104 or 128
		RESP.title.Size = UDim2.new(1, -titleInset, 0, 32)
		RESP.subtitle.Size = UDim2.new(1, -titleInset, 0, 15)
		RESP.primary.Size = UDim2.fromOffset(narrow and 84 or 96, 36)

		RESP.resizeCanvas()
	end

	function resizeCanvas()
		if not RESP.pageHost then return end
		local mode = RESP.mode or "wide"
		local cp = mode ~= "wide" and 16 or 28
		local pageH = winSize.Y - TITLEBAR_H - cp * 2 - 76
		local canvasH = math.max(requiredPageHeight(), pageH)
		for i, p in ipairs(pages) do
			p.Size = UDim2.new(1, 0, 0, math.max(pageRequired[i] or 0, pageH))
		end
		RESP.pageHost.CanvasSize = UDim2.new(0, 0, 0, canvasH)
		RESP.pageHost.ScrollingEnabled = canvasH > pageH + 1
	end

	RESP.resizeCanvas = resizeCanvas

	RESP.applyLayout = applyLayout
	RESP.ready = true
	applyLayout()

	local open = false
	local offsetBeforeFull = nil
	local miniBadge

	local function setWindowState(nextState)
		if nextState == windowState then return end
		local previous = windowState
		windowState = nextState

		if previous == "min" then
			body.Visible = true
			titlebar.Visible = true
			resizeCorner.Visible = true
			if miniBadge then miniBadge.Visible = false end
			app.BackgroundColor3 = C.bg
			if open then setShadowsVisible(true) end
		end

		if nextState == "min" then
			play(app, MOTION.base, {
				Size = UDim2.fromOffset(56, 56),
			}).Completed:Connect(function()
				if windowState == "min" then
					body.Visible = false
					titlebar.Visible = false
					resizeCorner.Visible = false
					if miniBadge then miniBadge.Visible = true end
					setShadowsVisible(false)
				end
			end)
			return
		end

		local target
		if nextState == "full" then
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			target = UDim2.fromOffset(math.max(MIN_W, vp.X - 40), math.max(MIN_H, vp.Y - 40))

			if offsetBeforeFull == nil then
				offsetBeforeFull = windowOffset
				windowOffset = Vector2.new(0, 0)
				applyWindowOffset()
			end
		else
			target = UDim2.fromOffset(winSize.X, winSize.Y)
			if offsetBeforeFull then
				windowOffset = offsetBeforeFull
				offsetBeforeFull = nil
				applyWindowOffset()
			end
		end

		play(app, MOTION.slow, { Size = target }).Completed:Connect(clampWindowOffset)

		if nextState == "full" then
			showToast({ title = "Fullscreen", content = "Press the control again to exit", kind = "info" })
		end
	end

	miniBadge = new("TextButton", {
		Name = "MiniIcon",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 10,
	}, app)
	local miniIcon = makeIcon("lucide:package", miniBadge, 24, C.text)
	miniIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	miniIcon.Position = UDim2.fromScale(0.5, 0.5)
	miniBadge.MouseEnter:Connect(function() play(app, MOTION.fast, { BackgroundColor3 = C.panel2 }) end)
	miniBadge.MouseLeave:Connect(function() play(app, MOTION.fast, { BackgroundColor3 = C.bg }) end)

	local miniDragging = false
	local miniDragMoved = 0
	local miniDragConn = nil

	local function finishMiniDrag()
		if not miniDragging then return end
		miniDragging = false
		if miniDragConn then
			miniDragConn:Disconnect()
			miniDragConn = nil
		end
		if miniDragMoved < 6 then setWindowState("normal") end
	end

	miniBadge.InputBegan:Connect(function(input)
		if windowState ~= "min" or miniDragging then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		miniDragging = true
		miniDragMoved = 0
		local last = UIS:GetMouseLocation()
		miniDragConn = RunService.RenderStepped:Connect(function()
			if not miniDragging then return end
			local now = UIS:GetMouseLocation()
			local d = now - last
			last = now
			local travel = math.abs(d.X) + math.abs(d.Y)
			if travel > 0 then
				miniDragMoved = miniDragMoved + travel
				stepDrag(d.X, d.Y)
			end
		end)
	end)

	UIS.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then finishMiniDrag() end
	end)

	local launcher = new("TextButton", {
		Name = "Launcher",
		Size = UDim2.fromOffset(52, 52),
		Position = UDim2.new(1, -24, 1, -24),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = C.panel2,
		Text = "",
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, screenGui)
	corner(launcher, 14)
	stroke(launcher, C.white, 0.9)

	local launcherIcon = makeIcon("lucide:package", launcher, 20, C.text)
	launcherIcon.Position = UDim2.fromScale(0.5, 0.5)
	launcherIcon.AnchorPoint = Vector2.new(0.5, 0.5)

	launcher.MouseEnter:Connect(function() play(launcher, MOTION.fast, { BackgroundColor3 = C.panel3 }) end)
	launcher.MouseLeave:Connect(function() play(launcher, MOTION.fast, { BackgroundColor3 = C.panel2 }) end)

	local function setOpen(state)
		open = state
		launcher.Visible = not state

		if state then
			if windowState == "min" then
				windowState = "normal"
				body.Visible = true
				titlebar.Visible = true
				if miniBadge then miniBadge.Visible = false end
				app.BackgroundColor3 = C.bg
				applyWindowSize()
				applyWindowOffset()
			end

			app.Visible = true
			setShadowsVisible(true)
			fadeShadows(true)

			app.Position = UDim2.new(0.5, windowOffset.X, 0.5, windowOffset.Y + 14)
			shadowGroup.Position = app.Position
			uiScale.Scale = 0.97

			local settled = UDim2.new(0.5, windowOffset.X, 0.5, windowOffset.Y)
			play(app, MOTION.base, { Position = settled })
			play(shadowGroup, MOTION.base, { Position = settled })
			play(uiScale, MOTION.base, { Scale = 1 })
		else
			play(uiScale, MOTION.fast, { Scale = 0.97 }, EASE_SOFT, Enum.EasingDirection.In)
			fadeShadows(false)

			local lifted = UDim2.new(0.5, windowOffset.X, 0.5, windowOffset.Y + 10)
			play(shadowGroup, MOTION.fast, { Position = lifted }, EASE_SOFT, Enum.EasingDirection.In)
			local closing = play(app, MOTION.fast, {
				Position = lifted,
			}, EASE_SOFT, Enum.EasingDirection.In)
			closing.Completed:Connect(function()
				if not open then
					app.Visible = false
					setShadowsVisible(false)
				end
			end)
		end
	end

	windowButtons[1].MouseButton1Click:Connect(
		function() setWindowState(windowState == "min" and "normal" or "min") end
	)
	windowButtons[2].MouseButton1Click:Connect(
		function() setWindowState(windowState == "full" and "normal" or "full") end
	)
	windowButtons[3].MouseButton1Click:Connect(function() setOpen(false) end)

	launcher.MouseButton1Click:Connect(function() setOpen(true) end)

	primary.MouseButton1Click:Connect(function() courierUI.toggle() end)

	UIS.InputBegan:Connect(function(input, processed)
		if not screenGui.Parent then return end
		if processed and input.KeyCode ~= Enum.KeyCode.Escape then return end

		if input.KeyCode == Enum.KeyCode.K then
			if open and windowState == "min" then
				setWindowState("normal")
			else
				setOpen(not open)
			end
			return
		end

		if not open then return end

		if input.KeyCode == Enum.KeyCode.Escape then
			setOpen(false)
			return
		end
	end)

	setOpen(true)

	return {
		open = function() setOpen(true) end,
	}
end

getgenv().DDSC_OpenUI = mountDashboard({
    isRunning = function() return isRunningCourier == true or isStartPending == true end,
    isPending = function() return isStartPending == true end,
    setRunning = function(on)
        if on then
            if RequestStartCourier then
                RequestStartCourier()
            else
                task.spawn(StartCourier)
            end
        else
            task.spawn(StopCourier)
        end
        return isRunningCourier == true or isStartPending == true
    end,
    getAtur = getConfigValue,
    setAtur = setConfigValue,
    getAntiAFK = function() return AntiAFK == true end,
    setAntiAFK = function(on) AntiAFKHandler(on == true) end,
    status = function()
        return {
            running = isRunningCourier == true,
            pending = isStartPending == true,
            phase = CourierStatus,
            orders = CourierDelivered,
            total = SessionTotalEarned,
            rate = CourierRatePerHour,
            last = CourierGained,
            wallet = GetWalletMoney(),
            elapsed = courierStartTime and math.max(0, os.time() - courierStartTime) or 0,
        }
    end,
})

local function ClickButton(button)
    if not button then return false end
    local lastPos = button.AbsolutePosition
    local startWait = tick()
    while tick() - startWait < 3 do
        task.wait(0.05)
        local curPos = button.AbsolutePosition
        if curPos == lastPos and button.AbsoluteSize.X > 0 then break end
        lastPos = curPos
    end
    task.wait(0.1)

    local success = false
    pcall(function()
        local GuiService = game:GetService("GuiService")
        local VirtualInputManager = game:GetService("VirtualInputManager")
        local oldSelected = GuiService.SelectedObject
        GuiService.SelectedObject = button
        task.wait(0.1)
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
        task.wait(0.1)
        GuiService.SelectedObject = oldSelected
        success = true
    end)

    if not success and firesignal then
        pcall(function() firesignal(button.MouseButton1Down) end)
        task.wait(0.05)
        pcall(function() firesignal(button.MouseButton1Up) end)
        pcall(function() firesignal(button.MouseButton1Click) end)
        pcall(function() firesignal(button.Activated) end)
    end
    return success
end

local function waitForMenuAndDeploy(timeout, keepWaiting)
    if not isMainMenuVisible() then return true end
    local ownsDeploy = false
    if not menuDeployRunning then
        menuDeployRunning = true
        ownsDeploy = true
    end
    local function finish(result)
        if ownsDeploy then menuDeployRunning = false end
        return result
    end
    local deadline = tick() + (timeout or 60)
    local attempted = false
    repeat
        if keepWaiting and not keepWaiting() then return finish(false) end
        if not isMainMenuVisible() then return finish(true) end
        local mainMenu = playerGui:FindFirstChild("mainMenuSystem")
        local baseFrame = mainMenu and mainMenu:FindFirstChild("baseFrame")
        if baseFrame and baseFrame.Visible and not attempted and ownsDeploy then
            attempted = true
            local applySelect = baseFrame:FindFirstChild("applySelect", true)
            if applySelect then
                ClickButton(applySelect)
            end

            local deploySelect = baseFrame:FindFirstChild("deploySelect", true)
            local deployWait = tick()
            while (not deploySelect or not deploySelect.Visible) and (tick() - deployWait < 15) do
                task.wait(0.2)
                deploySelect = baseFrame:FindFirstChild("deploySelect", true)
            end
            task.wait(1)
            if deploySelect then
                ClickButton(deploySelect)
            end
        end
        task.wait(0.5)
    until tick() > deadline
    return finish(not isMainMenuVisible())
end

RequestStartCourier = function()
    if isRunningCourier then return end

    if not isMainMenuVisible() then
        isStartPending = false
        startPendingToken = startPendingToken + 1
        task.spawn(StartCourier)
        return
    end

    isStartPending = true
    startPendingToken = startPendingToken + 1
    local token = startPendingToken
    SetStatus("Waiting for main menu...")

    task.spawn(function()
        while isStartPending and startPendingToken == token and isMainMenuVisible() do
            waitForMenuAndDeploy(60, function()
                return isStartPending and startPendingToken == token
            end)
        end

        if not isStartPending or startPendingToken ~= token then return end
        if isMainMenuVisible() then
            isStartPending = false
            return
        end

        isStartPending = false
        StartCourier()
        if not isRunningCourier then
            RequestStartCourier()
        end
    end)
end

task.spawn(function()
    if not ResumeRequested then return end
    task.wait(2)

    -- Fase 1: beri waktu menu utama muncul setelah rejoin.
    local appearDeadline = tick() + 60
    while not isMainMenuVisible() and tick() < appearDeadline do
        task.wait(0.5)
    end

    -- Fase 2: selama menu masih terlihat, klik Apply/Deploy dan JANGAN mulai courier.
    while isMainMenuVisible() do
        SetStatus("Waiting for main menu...")
        waitForMenuAndDeploy(60)
    end

    -- Fase 3: pastikan menu tidak muncul lagi sesaat sebelum start.
    task.wait(2)
    if isMainMenuVisible() then
        SetStatus("Waiting for main menu...")
        while isMainMenuVisible() do
            waitForMenuAndDeploy(60)
        end
    end

    if isMainMenuVisible() then
        warn("[DDS Courier] Auto courier tidak dimulai: menu utama masih terlihat.")
        return
    end

    if not isRunningCourier then
        StartCourier()
    end
end)
