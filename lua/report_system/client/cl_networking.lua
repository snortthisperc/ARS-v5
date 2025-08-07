-- Report System Client Networking
-- Handles network communication with server

ReportSystem = ReportSystem or {}
ReportSystem.ActiveReports = {}

-- Receive new report from server
net.Receive("ReportSystem_NewReport", function()
    print("[Report System] Received new report network message")
    
    local reportData = net.ReadTable()
    if not reportData or not reportData.caseID then
        print("[Report System] ERROR: Invalid report data received")
        return
    end
    
    print("[Report System] Processing report:", reportData.caseID, "from", reportData.reporterName)
    
    -- Add to active reports
    ReportSystem.ActiveReports[reportData.caseID] = reportData
    
    -- Create popup UI
    ReportSystem.UI.CreateReportPopup(reportData)
    
    -- Play notification sound
    if ReportSystem.Config.Sounds and ReportSystem.Config.Sounds.NewReport then
        surface.PlaySound(ReportSystem.Config.Sounds.NewReport)
    end
    
    -- Show notification
    if ReportSystem.Notifications and ReportSystem.Notifications.Show then
        ReportSystem.Notifications.Show(
            "New report from " .. reportData.reporterName,
            reportData.urgent and "urgent" or "info",
            5
        )
    end
    
    print("[Report System] Report popup created successfully")
end)

-- Receive closed reports from server
net.Receive("ReportSystem_ReceiveClosedReports", function()
    local reports = net.ReadTable()
    ReportSystem.AdminMenu.ReceiveClosedReports(reports)
end)

-- Receive report updates from server
net.Receive("ReportSystem_UpdateReport", function()
    local caseID = net.ReadString()
    local updateType = net.ReadString()
    local admin = net.ReadEntity()
    local reason = net.ReadString() or ""
    
    local report = ReportSystem.ActiveReports[caseID]
    if not report then return end
    
    if updateType == "claimed" then
        report.claimed = true
        report.claimedBy = admin
        report.claimTime = CurTime()
        
        -- Update popup appearance
        ReportSystem.UI.UpdateReportPopup(caseID, "claimed")
        
        -- Play sound
        if ReportSystem.Config.Sounds.ReportClaimed then
            surface.PlaySound(ReportSystem.Config.Sounds.ReportClaimed)
        end
        
        -- Show notification
        local adminName = IsValid(admin) and admin:Nick() or "Unknown Admin"
        ReportSystem.Notifications.Show(
            "Report claimed by " .. adminName,
            "success",
            3
        )
        
    elseif updateType == "closed" then
        -- Remove from active reports
        ReportSystem.ActiveReports[caseID] = nil
        
        -- Close popup
        ReportSystem.UI.CloseReportPopup(caseID)
        
        -- Play sound
        if ReportSystem.Config.Sounds.ReportClosed then
            surface.PlaySound(ReportSystem.Config.Sounds.ReportClosed)
        end
        
        -- Show notification
        local adminName = IsValid(admin) and admin:Nick() or "System"
        ReportSystem.Notifications.Show(
            "Report closed by " .. adminName .. (reason ~= "" and " (" .. reason .. ")" or ""),
            "info",
            4
        )
    end
    
    ReportSystem.Util.DebugPrint("Report updated:", caseID, updateType)
end)

-- Receive admin action execution
net.Receive("ReportSystem_AdminAction", function()
    local action = net.ReadString()
    local target = net.ReadEntity()
    local caseID = net.ReadString()
    local adminMod = net.ReadString()
    
    if not IsValid(target) then return end
    
    -- Execute the admin command
    ReportSystem.Commands.ExecuteAction(action, target, adminMod)
    
    ReportSystem.Util.DebugPrint("Executing admin action:", action, "on", target:Nick())
end)

-- Receive notifications from server
net.Receive("ReportSystem_Notification", function()
    local message = net.ReadString()
    local type = net.ReadString()
    local duration = net.ReadUInt(8)
    
    ReportSystem.Notifications.Show(message, type, duration)
end)

net.Receive("ReportSystem_ReceiveActiveReports", function()
    local reports = net.ReadTable()
    
    -- Populate the active reports panel
    if ReportSystem.AdminMenu.PopulateActiveReports then
        ReportSystem.AdminMenu.PopulateActiveReports(reports)
    end
end)

-- Handle receiving report details
net.Receive("ReportSystem_ReceiveReportDetails", function()
    local report = net.ReadTable()
    
    -- Populate the report details panel
    if ReportSystem.AdminMenu.PopulateReportDetails then
        ReportSystem.AdminMenu.PopulateReportDetails(report)
    end
end)

-- Handle receiving admin messages
net.Receive("ReportSystem_ReceiveMessages", function()
    print("[Report System] Received messages from server")
    
    local messages = net.ReadTable() or {}
    print("[Report System] Message count: " .. #messages)
    
    -- Populate the messages panel
    if ReportSystem.AdminMenu and ReportSystem.AdminMenu.PopulateMessages then
        ReportSystem.AdminMenu.PopulateMessages(messages)
    else
        print("[Report System] ERROR: PopulateMessages function not found")
    end
end)

-- Send claim request to server
function ReportSystem.ClaimReport(caseID)
    net.Start("ReportSystem_ClaimReport")
        net.WriteString(caseID)
    net.SendToServer()
end

-- Send close request to server
function ReportSystem.CloseReport(caseID, reason)
    net.Start("ReportSystem_CloseReport")
        net.WriteString(caseID)
        net.WriteString(reason or "Resolved")
    net.SendToServer()
end

-- Send admin action request to server
function ReportSystem.RequestAdminAction(action, targetSteamID, caseID)
    net.Start("ReportSystem_AdminAction")
        net.WriteString(action)
        net.WriteString(targetSteamID)
        net.WriteString(caseID)
    net.SendToServer()
end
