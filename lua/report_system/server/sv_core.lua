-- Report System Server Core
-- Main server-side functionality

ReportSystem = ReportSystem or {}
ReportSystem.ClosedReports = ReportSystem.ClosedReports or {}
ReportSystem.PendingReports = ReportSystem.PendingReports or {}
ReportSystem.AdminMessages = ReportSystem.AdminMessages or {}
ReportSystem.MaxStoredReports = 100
ReportSystem.Reports = {}
ReportSystem.PlayerCooldowns = {}
ReportSystem.Statistics = ReportSystem.Statistics or {
    TotalReports = 0,
    DailyReports = 0,
    LastResetDay = os.date("%d/%m/%Y"),
    StaffStats = {},
    StartTime = os.time()
}

-- Initialize server
hook.Add("Initialize", "ReportSystem_Initialize", function()
    ReportSystem.Util.DebugPrint("Server initialized")
    
    -- Reset daily statistics if needed
    local today = os.date("%Y-%m-%d")
    if ReportSystem.Statistics.LastReset ~= today then
        ReportSystem.Statistics.ReportsToday = 0
        ReportSystem.Statistics.LastReset = today
    end
end)

-- Handle player chat for report commands
hook.Add("PlayerSay", "ReportSystem_ChatCommand", function(ply, text, teamChat)
    if not IsValid(ply) then return end
    
    local command = ReportSystem.Config.ReportCommand
    local altCommand = ReportSystem.Config.ReportCommandAlt
    
    -- Check if message starts with report command
    if string.sub(text, 1, #command) == command then
        local message = string.Trim(string.sub(text, #command + 1))
        ReportSystem.CreateReport(ply, message)
        return ""
    elseif string.sub(text, 1, #altCommand) == altCommand then
        local message = string.Trim(string.sub(text, #altCommand + 1))
        ReportSystem.CreateReport(ply, message)
        return ""
    end
end)

-- Create a new report
function ReportSystem.CreateReport(ply, message)
    if not IsValid(ply) then return end
    
    -- Check cooldown
    local steamID = ply:SteamID()
    local currentTime = CurTime()
    
    -- Check if player already has an active report
    for caseID, report in pairs(ReportSystem.Reports) do
        if report.reporterSteamID == steamID then
            ply:ChatPrint("[Report System] You already have an active report. Please wait for it to be resolved.")
            return
        end
    end
    
    if ReportSystem.PlayerCooldowns[steamID] and 
       (currentTime - ReportSystem.PlayerCooldowns[steamID]) < ReportSystem.Config.ReportCooldown then
        local remaining = ReportSystem.Config.ReportCooldown - (currentTime - ReportSystem.PlayerCooldowns[steamID])
        ply:ChatPrint(string.format("Please wait %d seconds before sending another report.", math.ceil(remaining)))
        return
    end
    
    -- Validate message
    if not message or string.len(message) < ReportSystem.Config.MinReportLength then
        ply:ChatPrint(string.format("Report message must be at least %d characters long.", ReportSystem.Config.MinReportLength))
        return
    end
    
    if string.len(message) > ReportSystem.Config.MaxReportLength then
        ply:ChatPrint(string.format("Report message cannot exceed %d characters.", ReportSystem.Config.MaxReportLength))
        return
    end
    
    -- Sanitize message
    message = ReportSystem.Util.SanitizeText(message)
    
    -- Create report data
    local caseID = ReportSystem.Util.GenerateCaseID()
    local reportData = {
        caseID = caseID,
        reporter = ply,
        reporterName = ply:Nick(),
        reporterSteamID = steamID,
        message = message,
        timestamp = os.time(),
        claimed = false,
        claimedBy = nil,
        urgent = ReportSystem.Util.IsUrgentReport(message),
        position = ply:GetPos()
    }
    
    -- Store report
    ReportSystem.Reports[caseID] = reportData
    
    -- Update statistics
    ReportSystem.UpdateStatistics("create", nil, reportData)
    
    -- Set cooldown
    ReportSystem.PlayerCooldowns[steamID] = currentTime
    
    -- Update statistics
    ReportSystem.Statistics.TotalReports = ReportSystem.Statistics.TotalReports + 1
    ReportSystem.Statistics.ReportsToday = ReportSystem.Statistics.ReportsToday + 1
    
    -- Send to admins
    ReportSystem.SendReportToAdmins(reportData)
    
    -- Confirm to reporter
    ply:ChatPrint("Your report has been sent to online administrators.")
    
    -- Auto-close timer
    if ReportSystem.Config.Features.AutoClose then
        timer.Create("ReportSystem_AutoClose_" .. caseID, ReportSystem.Config.AutoCloseTime, 1, function()
            ReportSystem.CloseReport(caseID, nil, "Auto-closed due to timeout")
        end)
    end
    
    ReportSystem.Util.DebugPrint("Report created:", caseID, "by", ply:Nick())
end

-- Send report to all admins
function ReportSystem.SendReportToAdmins(reportData)
    local adminCount = 0
    for _, admin in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(admin) then
            adminCount = adminCount + 1
            net.Start("ReportSystem_NewReport")
                net.WriteTable(reportData)
            net.Send(admin)
        end
    end
    
    if adminCount == 0 then
        reportData.pendingAdminReview = true
        if IsValid(reportData.reporter) then
            reportData.reporter:ChatPrint("[Report System] No admins are online. Your report is saved and will be shown when one connects.")
        end
        table.insert(ReportSystem.PendingReports, reportData.caseID)
    end
end

-- Claim a report
function ReportSystem.ClaimReport(caseID, admin)
    local report = ReportSystem.Reports[caseID]
    if not report then return false end
    
    if report.claimed then
        return false, "Report already claimed by " .. (IsValid(report.claimedBy) and report.claimedBy:Nick() or "Unknown Admin")
    end
    
    report.claimed = true
    report.claimedBy = admin
    report.claimTime = os.time()
    
    -- Update statistics
    ReportSystem.UpdateStatistics("claim", admin, report)
    
    -- Notify all admins
    for _, ply in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(ply) then
            net.Start("ReportSystem_UpdateReport")
                net.WriteString(caseID)
                net.WriteString("claimed")
                net.WriteEntity(admin)
            net.Send(ply)
        end
    end
    
    ReportSystem.Util.DebugPrint("Report claimed:", caseID, "by", admin:Nick())
    return true
end

-- Load closed reports from file
function ReportSystem.LoadClosedReports()
    if file.Exists("report_system/closed_reports.json", "DATA") then
        local data = file.Read("report_system/closed_reports.json", "DATA")
        ReportSystem.ClosedReports = util.JSONToTable(data) or {}
    else
        ReportSystem.ClosedReports = {}
    end
end

function ReportSystem.SaveClosedReports()
    -- Create directory if it doesn't exist
    if not file.Exists("report_system", "DATA") then
        file.CreateDir("report_system")
    end
    
    -- Prepare data for saving (remove entity references)
    local reportsToSave = {}
    for _, report in ipairs(ReportSystem.ClosedReports) do
        local cleanReport = table.Copy(report)
        cleanReport.reporter = nil -- Remove entity reference
        cleanReport.claimedBy = nil -- Remove entity reference
        cleanReport.closedBy = nil -- Remove entity reference
        table.insert(reportsToSave, cleanReport)
    end
    
    -- Save to file
    local data = util.TableToJSON(reportsToSave, true)
    file.Write("report_system/closed_reports.json", data)
end

-- Close a report
function ReportSystem.CloseReport(caseID, admin, reason)
    local report = ReportSystem.Reports[caseID]
    if not report then return false end
    
    timer.Remove("ReportSystem_AutoClose_" .. caseID)
    
    local closedReport = table.Copy(report)
    closedReport.closed = true
    closedReport.closedBy = admin
    closedReport.closedByName = IsValid(admin) and admin:Nick() or "System"
    closedReport.closeReason = reason or "Resolved"
    closedReport.closeTime = os.time()
    
    table.insert(ReportSystem.ClosedReports, 1, closedReport)
    if #ReportSystem.ClosedReports > ReportSystem.MaxStoredReports then
        table.remove(ReportSystem.ClosedReports)
    end
    ReportSystem.SaveClosedReports()
    
    for _, ply in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(ply) then
            net.Start("ReportSystem_UpdateReport")
                net.WriteString(caseID)
                net.WriteString("closed")
                net.WriteEntity(admin or Entity(0))
                net.WriteString(reason or "Resolved")
            net.Send(ply)
        end
    end
    
    if IsValid(report.reporter) then
        local adminName = IsValid(admin) and admin:Nick() or "System"
        report.reporter:ChatPrint("Your report has been closed by " .. adminName .. (reason and ": " .. reason or "."))
    end
    
    ReportSystem.Reports[caseID] = nil
    ReportSystem.Util.DebugPrint("Report closed:", caseID)
    return true
end

function ReportSystem.InitializeStatistics()
    -- Check if we need to reset daily stats
    local today = os.date("%d/%m/%Y")
    if ReportSystem.Statistics.LastResetDay ~= today then
        ReportSystem.Statistics.DailyReports = 0
        ReportSystem.Statistics.LastResetDay = today
    end
    
    -- Load saved statistics if available
    if file.Exists("report_system/statistics.json", "DATA") then
        local data = file.Read("report_system/statistics.json", "DATA")
        local stats = util.JSONToTable(data) or {}
        
        -- Merge with default values
        ReportSystem.Statistics.TotalReports = stats.TotalReports or 0
        ReportSystem.Statistics.StaffStats = stats.StaffStats or {}
        
        -- Always reset daily reports on server start if it's a new day
        if stats.LastResetDay ~= today then
            ReportSystem.Statistics.DailyReports = 0
        else
            ReportSystem.Statistics.DailyReports = stats.DailyReports or 0
        end
        
        ReportSystem.Statistics.LastResetDay = today
    end
    
    -- Create directory if it doesn't exist
    if not file.Exists("report_system", "DATA") then
        file.CreateDir("report_system")
    end
    
    -- Save initial statistics
    ReportSystem.SaveStatistics()
    
    print("[Report System] Statistics initialized")
    
    -- Set up daily reset timer
    timer.Create("ReportSystem_DailyReset", 3600, 0, function() -- Check every hour
        local currentDay = os.date("%d/%m/%Y")
        if ReportSystem.Statistics.LastResetDay ~= currentDay then
            ReportSystem.Statistics.DailyReports = 0
            ReportSystem.Statistics.LastResetDay = currentDay
            ReportSystem.SaveStatistics()
            print("[Report System] Daily statistics reset")
        end
    end)
end

-- Save admin messages to file
function ReportSystem.SaveAdminMessages()
    -- Create directory if it doesn't exist
    if not file.Exists("report_system", "DATA") then
        file.CreateDir("report_system")
    end
    
    -- Save messages to file
    local data = util.TableToJSON(ReportSystem.AdminMessages or {}, true)
    file.Write("report_system/admin_messages.json", data)
end

-- Load admin messages from file
function ReportSystem.LoadAdminMessages()
    if file.Exists("report_system/admin_messages.json", "DATA") then
        local data = file.Read("report_system/admin_messages.json", "DATA")
        ReportSystem.AdminMessages = util.JSONToTable(data) or {}
    else
        ReportSystem.AdminMessages = {}
    end
end

-- Get closed report from history
function ReportSystem.GetClosedReport(reportID)
    -- This is a placeholder - you would need to implement report history storage
    -- to make this work properly
    return nil
end

-- Save statistics to file
function ReportSystem.SaveStatistics()
    local data = util.TableToJSON(ReportSystem.Statistics, true)
    file.Write("report_system/statistics.json", data)
end

-- Update statistics when a report is claimed
function ReportSystem.UpdateStatistics(action, admin, reportData)
    if action == "claim" and IsValid(admin) then
        local steamID = admin:SteamID()
        local name = admin:Nick()
        
        -- Initialize staff member stats if not exists
        ReportSystem.Statistics.StaffStats[steamID] = ReportSystem.Statistics.StaffStats[steamID] or {
            name = name,
            totalClaims = 0,
            firstClaim = 0,
            lastClaim = 0,
            averageResponseTime = 0,
            totalResponseTime = 0,
            claimHistory = {}
        }
        
        -- Update stats
        local stats = ReportSystem.Statistics.StaffStats[steamID]
        stats.name = name -- Update name in case it changed
        stats.totalClaims = stats.totalClaims + 1
        
        -- Set first claim time if this is their first claim
        if stats.firstClaim == 0 then
            stats.firstClaim = os.time()
        end
        
        stats.lastClaim = os.time()
        
        -- Add to claim history
        table.insert(stats.claimHistory or {}, os.time())
        
        -- Keep history limited to last 100 claims
        if #stats.claimHistory > 100 then
            table.remove(stats.claimHistory, 1)
        end
        
        -- Calculate response time (time between report creation and claim)
        if reportData and reportData.timestamp then
            local responseTime = os.time() - reportData.timestamp
            stats.totalResponseTime = stats.totalResponseTime + responseTime
            stats.averageResponseTime = stats.totalResponseTime / stats.totalClaims
        end
        
        -- Save updated statistics
        ReportSystem.SaveStatistics()
    elseif action == "create" then
        -- Update report counts
        ReportSystem.Statistics.TotalReports = ReportSystem.Statistics.TotalReports + 1
        ReportSystem.Statistics.DailyReports = ReportSystem.Statistics.DailyReports + 1
        
        -- Save updated statistics
        ReportSystem.SaveStatistics()
    end
end

function ReportSystem.SendPendingReportsToAdmin(admin)
    if not IsValid(admin) or not ReportSystem.HasAdminAccess(admin) then return end
    
    -- Check if we have any pending reports
    ReportSystem.PendingReports = ReportSystem.PendingReports or {}
    local pendingCount = 0
    
    -- Send each pending report
    for _, caseID in ipairs(ReportSystem.PendingReports) do
        local report = ReportSystem.Reports[caseID]
        if report and report.pendingAdminReview then
            pendingCount = pendingCount + 1
            
            -- Send with a delay to prevent overwhelming the client
            timer.Simple(pendingCount * 0.5, function()
                if IsValid(admin) then
                    net.Start("ReportSystem_NewReport")
                        net.WriteTable(report)
                    net.Send(admin)
                    
                    -- Mark as no longer pending
                    report.pendingAdminReview = false
                end
            end)
        end
    end
    
    -- Clear the pending list if we sent any reports
    if pendingCount > 0 then
        -- Send notification about pending reports
        timer.Simple(0.1, function()
            if IsValid(admin) then
                net.Start("ReportSystem_Notification")
                    net.WriteString("You have " .. pendingCount .. " pending reports to review")
                    net.WriteString("info")
                    net.WriteUInt(10, 8) -- 10 seconds duration
                net.Send(admin)
            end
        end)
        
        -- Clear pending reports that were sent
        ReportSystem.PendingReports = {}
    end
end

-- Clean up on player disconnect
hook.Add("PlayerDisconnected", "ReportSystem_PlayerDisconnect", function(ply)
    local steamID = ply:SteamID()
    
    -- Remove cooldown
    ReportSystem.PlayerCooldowns[steamID] = nil
    
    -- Close reports by this player
    for caseID, report in pairs(ReportSystem.Reports) do
        if report.reporterSteamID == steamID then
            ReportSystem.CloseReport(caseID, nil, "Reporter disconnected")
        end
    end
end)

hook.Add("Initialize", "ReportSystem_StatsInit", function()
    timer.Simple(2, function() -- Wait for everything to load
        ReportSystem.InitializeStatistics()
    end)
end)

-- Add this to the Initialize hook
hook.Add("Initialize", "ReportSystem_LoadData", function()
    timer.Simple(2, function() -- Wait for everything to load
        ReportSystem.InitializeStatistics()
        ReportSystem.LoadClosedReports()
    end)
end)

hook.Add("PlayerInitialSpawn", "ReportSystem_CheckPendingReports", function(ply)
    -- Wait a bit for the player to fully initialize
    timer.Simple(5, function()
        if not IsValid(ply) then return end
        
        -- Check if player is an admin
        if ReportSystem.HasAdminAccess(ply) then
            -- Send pending reports
            ReportSystem.SendPendingReportsToAdmin(ply)
        end
    end)
end)