-- Report System Server Networking
-- Handles network communication with clients

ReportSystem = ReportSystem or {}

-- Core functionality
util.AddNetworkString("ReportSystem_NewReport")
util.AddNetworkString("ReportSystem_ClaimReport")
util.AddNetworkString("ReportSystem_CloseReport")
util.AddNetworkString("ReportSystem_UpdateReport")
util.AddNetworkString("ReportSystem_AdminAction")
util.AddNetworkString("ReportSystem_Notification")

-- Admin menu functionality
util.AddNetworkString("ReportSystem_RequestStats")
util.AddNetworkString("ReportSystem_ReceiveStats")
util.AddNetworkString("ReportSystem_RequestActiveReports")
util.AddNetworkString("ReportSystem_ReceiveActiveReports")
util.AddNetworkString("ReportSystem_RequestClosedReports")
util.AddNetworkString("ReportSystem_ReceiveClosedReports")
util.AddNetworkString("ReportSystem_UnclaimReport")
util.AddNetworkString("ReportSystem_DismissReport")
util.AddNetworkString("ReportSystem_RequestReportDetails")
util.AddNetworkString("ReportSystem_ReceiveReportDetails")
util.AddNetworkString("ReportSystem_RequestMessages")
util.AddNetworkString("ReportSystem_ReceiveMessages")
util.AddNetworkString("ReportSystem_PostMessage")
util.AddNetworkString("ReportSystem_DeleteMessage")

-- Initialize data structures
ReportSystem.Reports = ReportSystem.Reports or {}
ReportSystem.ClosedReports = ReportSystem.ClosedReports or {}
ReportSystem.AdminMessages = ReportSystem.AdminMessages or {}
ReportSystem.Statistics = ReportSystem.Statistics or {
    TotalReports = 0,
    DailyReports = 0,
    LastResetDay = os.date("%d/%m/%Y"),
    StaffStats = {},
    StartTime = os.time()
}

-- Data persistence functions
function ReportSystem.SaveAdminMessages()
    if not file.Exists("reportsystem", "DATA") then
        file.CreateDir("reportsystem")
    end
    
    local data = util.TableToJSON(ReportSystem.AdminMessages)
    file.Write("reportsystem/admin_messages.txt", data)
end

function ReportSystem.LoadAdminMessages()
    if file.Exists("reportsystem/admin_messages.txt", "DATA") then
        local data = file.Read("reportsystem/admin_messages.txt", "DATA")
        if data then
            ReportSystem.AdminMessages = util.JSONToTable(data) or {}
        end
    end
end

function ReportSystem.GetClosedReport(reportID)
    for _, report in ipairs(ReportSystem.ClosedReports) do
        if report.caseID == reportID then
            return report
        end
    end
    return nil
end

function ReportSystem.CreateReport(reporter, message, targetPlayer)
    local caseID = "RPT_" .. os.time() .. "_" .. math.random(1000, 9999)
    
    local report = {
        caseID = caseID,
        reporter = reporter,
        reporterName = IsValid(reporter) and reporter:Nick() or "Unknown Player",
        reporterSteamID = IsValid(reporter) and reporter:SteamID() or "Unknown",
        message = message or "No message provided",
        timestamp = os.time(),
        claimed = false,
        claimedBy = nil,
        claimedByName = nil,
        dismissed = false,
        dismissReason = "",
        closed = false,
        closeReason = "",
        closedByName = "",
        targetPlayer = targetPlayer,
        targetPlayerName = IsValid(targetPlayer) and targetPlayer:Nick() or nil,
        targetPlayerSteamID = IsValid(targetPlayer) and targetPlayer:SteamID() or nil
    }
    
    ReportSystem.Reports[caseID] = report
    
    -- Update statistics
    ReportSystem.Statistics.TotalReports = ReportSystem.Statistics.TotalReports + 1
    ReportSystem.Statistics.DailyReports = ReportSystem.Statistics.DailyReports + 1
    
    -- Notify all admins
    ReportSystem.BroadcastToAdmins("New report received from " .. report.reporterName, "info", 5)
    
    return caseID, report
end

-- Admin access check
function ReportSystem.HasAdminAccess(ply)
    if not IsValid(ply) then return false end
    return ply:IsAdmin() or ply:IsSuperAdmin()
end

-- Detect admin mod
function ReportSystem.DetectAdminMod()
    if ULib then return "ulx"
    elseif sam then return "sam"
    elseif FAdmin then return "fadmin"
    else return "default" end
end

-- Handle active reports request
net.Receive("ReportSystem_RequestActiveReports", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local activeReports = {}
    for caseID, report in pairs(ReportSystem.Reports) do
        if not report.dismissed then -- Don't include dismissed reports
            table.insert(activeReports, report)
        end
    end
    
    net.Start("ReportSystem_ReceiveActiveReports")
        net.WriteTable(activeReports)
    net.Send(ply)
end)

net.Receive("ReportSystem_RequestReportDetails", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local reportID = net.ReadString()
    local report = ReportSystem.Reports[reportID]
    
    if report then
        net.Start("ReportSystem_ReceiveReportDetails")
            net.WriteTable(report)
        net.Send(ply)
    else
        -- Try to find in closed reports history
        local closedReport = ReportSystem.GetClosedReport(reportID)
        if closedReport then
            net.Start("ReportSystem_ReceiveReportDetails")
                net.WriteTable(closedReport)
            net.Send(ply)
        else
            -- Send empty report with error
            net.Start("ReportSystem_ReceiveReportDetails")
                net.WriteTable({
                    caseID = reportID,
                    error = "Report not found"
                })
            net.Send(ply)
        end
    end
end)

-- Handle report dismiss requests
net.Receive("ReportSystem_DismissReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local reason = net.ReadString()
    
    local report = ReportSystem.Reports[caseID]
    if not report then return end
    
    -- Mark as dismissed but don't remove
    report.dismissed = true
    report.dismissedBy = ply
    report.dismissReason = reason
    report.dismissTime = os.time()
    
    -- Notify reporter
    if IsValid(report.reporter) then
        report.reporter:ChatPrint("[Report System] Your report has been temporarily dismissed: " .. reason)
        report.reporter:ChatPrint("[Report System] Your report remains in the system and will be handled by another staff member soon.")
    end
    
    -- Notify all admins
    for _, admin in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(admin) then
            net.Start("ReportSystem_UpdateReport")
                net.WriteString(caseID)
                net.WriteString("dismissed")
                net.WriteEntity(ply)
                net.WriteString(reason)
            net.Send(admin)
        end
    end
    
    ply:ChatPrint("[Report System] Report dismissed successfully.")
end)

-- Handle unclaim report request
net.Receive("ReportSystem_UnclaimReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local report = ReportSystem.Reports[caseID]
    
    if report and report.claimed and report.claimedBy == ply then
        report.claimed = false
        report.claimedBy = nil
        
        -- Notify all admins
        for _, admin in ipairs(player.GetAll()) do
            if ReportSystem.HasAdminAccess(admin) then
                net.Start("ReportSystem_UpdateReport")
                    net.WriteString(caseID)
                    net.WriteString("unclaimed")
                    net.WriteEntity(ply)
                net.Send(admin)
            end
        end
        
        ply:ChatPrint("[Report System] Report unclaimed successfully.")
    else
        ply:ChatPrint("[Report System] Failed to unclaim report.")
    end
end)

-- Handle admin message board requests
net.Receive("ReportSystem_RequestMessages", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    -- Load messages from file if empty
    if #ReportSystem.AdminMessages == 0 then
        ReportSystem.LoadAdminMessages()
    end
    
    -- If still no messages exist, create some default messages
    if #ReportSystem.AdminMessages == 0 then
        print("[Report System] No messages found, creating default messages")
        
        table.insert(ReportSystem.AdminMessages, {
            id = "msg_" .. os.time() .. "_1",
            title = "Welcome to the Admin Message Board",
            priority = "high",
            content = "This is the admin message board where staff can communicate important information and updates.",
            authorName = "System",
            authorSteamID = "STEAM_0:0:0",
            timestamp = os.time()
        })
        
        ReportSystem.SaveAdminMessages()
    end
    
    print("[Report System] Sending " .. #ReportSystem.AdminMessages .. " messages to " .. ply:Nick())
    
    net.Start("ReportSystem_ReceiveMessages")
        net.WriteTable(ReportSystem.AdminMessages)
    net.Send(ply)
end)

-- Handle posting new messages
net.Receive("ReportSystem_PostMessage", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local title = net.ReadString()
    local priority = net.ReadString()
    local content = net.ReadString()
    
    -- Validate input
    if title == "" or content == "" then
        ply:ChatPrint("[Report System] Title and content cannot be empty.")
        return
    end
    
    -- Create message
    local message = {
        id = "msg_" .. os.time() .. "_" .. math.random(1000, 9999),
        title = title,
        priority = priority,
        content = content,
        authorName = ply:Nick(),
        authorSteamID = ply:SteamID(),
        timestamp = os.time()
    }
    
    -- Add to messages
    table.insert(ReportSystem.AdminMessages, 1, message) -- Add to beginning
    
    -- Limit number of messages to prevent excessive storage
    if #ReportSystem.AdminMessages > 100 then
        table.remove(ReportSystem.AdminMessages)
    end
    
    -- Save messages to file
    ReportSystem.SaveAdminMessages()
    
    -- Notify all admins
    for _, admin in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(admin) then
            ReportSystem.SendNotification(admin, "New admin message: " .. title, "info", 5)
            
            -- Update message board if open
            net.Start("ReportSystem_ReceiveMessages")
                net.WriteTable(ReportSystem.AdminMessages)
            net.Send(admin)
        end
    end
    
    ply:ChatPrint("[Report System] Message posted successfully.")
end)

-- Handle message deletion
net.Receive("ReportSystem_DeleteMessage", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local messageID = net.ReadString()
    
    -- Find and remove message
    for i, msg in ipairs(ReportSystem.AdminMessages) do
        if msg.id == messageID then
            -- Check if user is author or superadmin
            if msg.authorSteamID == ply:SteamID() or ply:IsSuperAdmin() then
                table.remove(ReportSystem.AdminMessages, i)
                
                -- Save messages to file
                ReportSystem.SaveAdminMessages()
                
                -- Notify all admins
                for _, admin in ipairs(player.GetAll()) do
                    if ReportSystem.HasAdminAccess(admin) then
                        -- Update message board if open
                        net.Start("ReportSystem_ReceiveMessages")
                            net.WriteTable(ReportSystem.AdminMessages)
                        net.Send(admin)
                    end
                end
                
                ply:ChatPrint("[Report System] Message deleted successfully.")
            else
                ply:ChatPrint("[Report System] You don't have permission to delete this message.")
            end
            
            break
        end
    end
end)

-- Report management functions
function ReportSystem.ClaimReport(caseID, admin)
    local report = ReportSystem.Reports[caseID]
    if not report then
        return false, "Report not found."
    end
    
    if report.claimed then
        return false, "Report is already claimed by " .. (IsValid(report.claimedBy) and report.claimedBy:Nick() or "another admin") .. "."
    end
    
    report.claimed = true
    report.claimedBy = admin
    report.claimTime = os.time()
    
    -- Notify all admins
    for _, adminPly in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(adminPly) then
            net.Start("ReportSystem_UpdateReport")
                net.WriteString(caseID)
                net.WriteString("claimed")
                net.WriteEntity(admin)
            net.Send(adminPly)
        end
    end
    
    -- Notify reporter
    if IsValid(report.reporter) then
        report.reporter:ChatPrint("[Report System] Your report is now being handled by " .. admin:Nick())
    end
    
    return true
end

function ReportSystem.CloseReport(caseID, admin, reason)
    local report = ReportSystem.Reports[caseID]
    if not report then return false end
    
    -- Move to closed reports
    report.closed = true
    report.closedBy = admin
    report.closedByName = admin:Nick()
    report.closeReason = reason or "Resolved"
    report.closeTime = os.time()
    
    -- Add to closed reports history
    table.insert(ReportSystem.ClosedReports, 1, report)
    
    -- Limit closed reports history
    if #ReportSystem.ClosedReports > 500 then
        table.remove(ReportSystem.ClosedReports)
    end
    
    -- Remove from active reports
    ReportSystem.Reports[caseID] = nil
    
    -- Notify reporter
    if IsValid(report.reporter) then
        report.reporter:ChatPrint("[Report System] Your report has been closed by " .. admin:Nick() .. ": " .. (reason or "Resolved"))
    end
    
    -- Update statistics
    if not ReportSystem.Statistics.StaffStats[admin:SteamID()] then
        ReportSystem.Statistics.StaffStats[admin:SteamID()] = {
            name = admin:Nick(),
            reportsHandled = 0
        }
    end
    ReportSystem.Statistics.StaffStats[admin:SteamID()].reportsHandled = 
        ReportSystem.Statistics.StaffStats[admin:SteamID()].reportsHandled + 1
    
    return true
end

-- Handle report claim requests
net.Receive("ReportSystem_ClaimReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local success, message = ReportSystem.ClaimReport(caseID, ply)
    
    if not success and message then
        ply:ChatPrint("[Report System] " .. message)
    elseif success then
        ply:ChatPrint("[Report System] Report claimed successfully.")
    end
end)

-- Handle report close requests
net.Receive("ReportSystem_CloseReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local reason = net.ReadString()
    
    local success = ReportSystem.CloseReport(caseID, ply, reason)
    
    if success then
        ply:ChatPrint("[Report System] Report closed successfully.")
        
        -- Notify all admins to ensure the report is removed from everyone's screen
        for _, admin in ipairs(player.GetAll()) do
            if ReportSystem.HasAdminAccess(admin) then
                net.Start("ReportSystem_UpdateReport")
                    net.WriteString(caseID)
                    net.WriteString("closed")
                    net.WriteEntity(ply)
                    net.WriteString(reason or "Resolved")
                net.Send(admin)
            end
        end
    else
        ply:ChatPrint("[Report System] Failed to close report.")
    end
end)

-- Handle admin action requests
net.Receive("ReportSystem_AdminAction", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local action = net.ReadString()
    local targetSteamID = net.ReadString()
    local caseID = net.ReadString()
    
    -- Find target player
    local target = nil
    for _, p in ipairs(player.GetAll()) do
        if p:SteamID() == targetSteamID then
            target = p
            break
        end
    end
    
    if not IsValid(target) then
        ply:ChatPrint("[Report System] Target player not found.")
        return
    end
    
    -- Execute admin action
    ReportSystem.ExecuteAdminAction(ply, target, action, caseID)
end)

-- Execute admin actions
function ReportSystem.ExecuteAdminAction(admin, target, action, caseID)
    local adminMod = ReportSystem.Config and ReportSystem.Config.AdminMod or "auto"
    if adminMod == "auto" then
        adminMod = ReportSystem.DetectAdminMod()
    end
    
    -- Send action to client for execution
    net.Start("ReportSystem_AdminAction")
        net.WriteString(action)
        net.WriteEntity(target)
        net.WriteString(caseID)
        net.WriteString(adminMod)
    net.Send(admin)
    
    print("[Report System] Admin action executed:", action, "by", admin:Nick(), "on", target:Nick())
end

-- Send notification to specific player
function ReportSystem.SendNotification(ply, message, type, duration)
    if not IsValid(ply) then return end
    
    net.Start("ReportSystem_Notification")
        net.WriteString(message)
        net.WriteString(type or "info")
        net.WriteUInt(duration or 5, 8)
    net.Send(ply)
end

-- Broadcast notification to all admins
function ReportSystem.BroadcastToAdmins(message, type, duration)
    for _, ply in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(ply) then
            ReportSystem.SendNotification(ply, message, type, duration)
        end
    end
end

-- Handle closed reports request
net.Receive("ReportSystem_RequestClosedReports", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    -- If no closed reports exist, create some sample data for testing
    if #ReportSystem.ClosedReports == 0 then
        print("[Report System] No closed reports found, creating sample data")
        
        for i = 1, 10 do
            table.insert(ReportSystem.ClosedReports, {
                caseID = "SAMPLE_" .. i,
                reporterName = "SamplePlayer" .. i,
                reporterSteamID = "STEAM_0:0:" .. (1000 + i),
                message = "This is sample report #" .. i .. " demonstrating the closed reports functionality.",
                timestamp = os.time() - (i * 7200),
                claimed = true,
                claimedBy = nil,
                claimedByName = "Admin" .. (i % 3 + 1),
                dismissed = false,
                dismissReason = "",
                closed = true,
                closedBy = nil,
                closedByName = "Admin" .. (i % 3 + 1),
                closeReason = "Sample report resolved - Issue was handled appropriately",
                closeTime = os.time() - (i * 7200) + 1800
            })
        end
    end
    
    print("[Report System] Sending " .. #ReportSystem.ClosedReports .. " closed reports to " .. ply:Nick())
    
    net.Start("ReportSystem_ReceiveClosedReports")
        net.WriteTable(ReportSystem.ClosedReports)
    net.Send(ply)
end)

-- Handle statistics request
net.Receive("ReportSystem_RequestStats", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    -- Count active staff and players
    local playerCount = #player.GetAll()
    local staffCount = 0
    
    for _, p in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(p) then
            staffCount = staffCount + 1
        end
    end
    
    -- Reset daily stats if needed
    local currentDay = os.date("%d/%m/%Y")
    if ReportSystem.Statistics.LastResetDay ~= currentDay then
        ReportSystem.Statistics.DailyReports = 0
        ReportSystem.Statistics.LastResetDay = currentDay
    end
    
    -- Send statistics to the requesting admin
    net.Start("ReportSystem_ReceiveStats")
        net.WriteTable(ReportSystem.Statistics)
        net.WriteInt(playerCount, 16)
        net.WriteInt(staffCount, 16)
    net.Send(ply)
    
    print("[Report System] Sent statistics to " .. ply:Nick() .. " (Players: " .. playerCount .. ", Staff: " .. staffCount .. ")")
end)

-- Initialize on server start
hook.Add("Initialize", "ReportSystem_Initialize", function()
    ReportSystem.LoadAdminMessages()
    print("[Report System] Server networking initialized")
end)

-- Clean up on player disconnect
hook.Add("PlayerDisconnected", "ReportSystem_PlayerDisconnected", function(ply)
    -- Update any reports claimed by this player
    for caseID, report in pairs(ReportSystem.Reports) do
        if report.claimedBy == ply then
            report.claimed = false
            report.claimedBy = nil
            
            -- Notify remaining admins
            for _, admin in ipairs(player.GetAll()) do
                if ReportSystem.HasAdminAccess(admin) then
                    net.Start("ReportSystem_UpdateReport")
                        net.WriteString(caseID)
                        net.WriteString("unclaimed")
                        net.WriteEntity(ply)
                    net.Send(admin)
                end
            end
        end
    end
end)
