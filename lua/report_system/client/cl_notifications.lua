-- Report System Client Notifications
-- Handles notification display and management

ReportSystem = ReportSystem or {}
ReportSystem.Notifications = {}
ReportSystem.Notifications.Queue = {}
ReportSystem.Notifications.Active = {}

-- Initialize notifications system
hook.Add("InitPostEntity", "ReportSystem_NotificationsInit", function()
    ReportSystem.Notifications.Queue = {}
    ReportSystem.Notifications.Active = {}
    
    if ReportSystem.Util then
        ReportSystem.Util.DebugPrint("Notifications system initialized")
    end
end)

-- Notification types and their colors
ReportSystem.Notifications.Types = {
    info = Color(70, 130, 180),
    success = Color(46, 125, 50),
    warning = Color(255, 152, 0),
    error = Color(244, 67, 54),
    urgent = Color(220, 20, 60)
}

-- Show a notification
function ReportSystem.Notifications.Show(message, type, duration)
    if not message then return end
    
    type = type or "info"
    duration = duration or 5
    
    local notification = {
        message = message,
        type = type,
        duration = duration,
        startTime = CurTime(),
        alpha = 0,
        id = "notification_" .. CurTime() .. "_" .. math.random(1000, 9999)
    }
    
    table.insert(ReportSystem.Notifications.Queue, notification)
    
    -- Process queue
    ReportSystem.Notifications.ProcessQueue()
end

-- Process notification queue
function ReportSystem.Notifications.ProcessQueue()
    local maxActive = 5 -- Maximum active notifications
    
    while #ReportSystem.Notifications.Queue > 0 and #ReportSystem.Notifications.Active < maxActive do
        local notification = table.remove(ReportSystem.Notifications.Queue, 1)
        table.insert(ReportSystem.Notifications.Active, notification)
        
        -- Start fade in
        notification.fadeIn = true
    end
end

-- Draw notifications
hook.Add("HUDPaint", "ReportSystem_DrawNotifications", function()
    -- Check if notifications are enabled
    if ReportSystem.Config and 
       ReportSystem.Config.Features and 
       not ReportSystem.Config.Features.Notifications then 
        return 
    end
    
    local scrW, scrH = ScrW(), ScrH()
    local notificationWidth = 350
    local notificationHeight = 60
    local margin = 20
    local spacing = 10
    
    local currentTime = CurTime()
    local yOffset = margin
    
    -- Update and draw active notifications
    for i = #ReportSystem.Notifications.Active, 1, -1 do
        local notification = ReportSystem.Notifications.Active[i]
        if not notification then continue end
        
        local elapsed = currentTime - notification.startTime
        
        -- Handle fading
        if notification.fadeIn then
            notification.alpha = math.Approach(notification.alpha, 255, FrameTime() * 500)
            if notification.alpha >= 255 then
                notification.fadeIn = false
            end
        elseif elapsed >= notification.duration - 0.5 then
            notification.alpha = math.Approach(notification.alpha, 0, FrameTime() * 500)
        end
        
        -- Remove expired notifications
        if elapsed >= notification.duration and notification.alpha <= 0 then
            table.remove(ReportSystem.Notifications.Active, i)
            ReportSystem.Notifications.ProcessQueue()
            continue
        end
        
        -- Calculate position
        local x = scrW - notificationWidth - margin
        local y = yOffset
        
        -- Draw notification
        ReportSystem.Notifications.DrawNotification(notification, x, y, notificationWidth, notificationHeight)
        
        yOffset = yOffset + notificationHeight + spacing
    end
end)

-- Draw individual notification
function ReportSystem.Notifications.DrawNotification(notification, x, y, w, h)
    if not notification then return end
    
    local typeColor = ReportSystem.Notifications.Types[notification.type] or ReportSystem.Notifications.Types.info
    local bgColor = Color(40, 40, 40, notification.alpha * 0.9)
    local textColor = Color(255, 255, 255, notification.alpha)
    
    -- Background
    draw.RoundedBox(8, x, y, w, h, bgColor)
    
    -- Type indicator bar
    local barColor = Color(typeColor.r, typeColor.g, typeColor.b, notification.alpha)
    draw.RoundedBoxEx(8, x, y, 5, h, barColor, true, false, true, false)
    
    -- Icon based on type
    local icon = "!"
    if notification.type == "success" then
        icon = "✓"
    elseif notification.type == "warning" then
        icon = "⚠"
    elseif notification.type == "error" then
        icon = "✗"
    elseif notification.type == "urgent" then
        icon = "⚡"
    end
    
    -- Draw icon
    draw.SimpleText(icon, "DermaLarge", x + 20, y + h/2, barColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Draw message
    draw.SimpleText(notification.message, "DermaDefault", x + 35, y + h/2, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    
    -- Progress bar
    local progress = math.Clamp((CurTime() - notification.startTime) / notification.duration, 0, 1)
    local progressWidth = w * progress
    local progressColor = Color(typeColor.r, typeColor.g, typeColor.b, notification.alpha * 0.3)
    draw.RoundedBoxEx(8, x, y + h - 3, progressWidth, 3, progressColor, false, false, true, true)
end

-- Clear all notifications
function ReportSystem.Notifications.Clear()
    ReportSystem.Notifications.Active = {}
    ReportSystem.Notifications.Queue = {}
end

-- Show notification for specific events
function ReportSystem.Notifications.ShowReportEvent(eventType, data)
    if not eventType or not data then return end
    
    local message = ""
    local type = "info"
    local duration = 5
    
    if eventType == "new_report" then
        message = string.format("New report from %s", data.reporterName or "Unknown")
        type = data.urgent and "urgent" or "info"
        duration = data.urgent and 8 or 5
    elseif eventType == "report_claimed" then
        message = string.format("Report claimed by %s", data.adminName or "Unknown")
        type = "success"
        duration = 3
    elseif eventType == "report_closed" then
        message = string.format("Report closed by %s", data.adminName or "System")
        type = "info"
        duration = 4
    elseif eventType == "admin_action" then
        message = string.format("Action executed: %s", data.action or "Unknown")
        type = "success"
        duration = 3
    end
    
    ReportSystem.Notifications.Show(message, type, duration)
end

-- Console command to test notifications
concommand.Add("rs_test_notification", function(ply, cmd, args)
    if not ReportSystem.HasAdminAccess or not ReportSystem.HasAdminAccess(LocalPlayer()) then 
        return 
    end
    
    local type = args[1] or "info"
    local message = table.concat(args, " ", 2) or "Test notification message"
    
    ReportSystem.Notifications.Show(message, type, 5)
end)

-- Settings for notification positioning
ReportSystem.Notifications.Settings = {
    position = "topright", -- topright, topleft, bottomright, bottomleft
    maxVisible = 5,
    fadeTime = 0.5,
    defaultDuration = 5
}

-- Update notification positioning
function ReportSystem.Notifications.UpdatePositioning()
    -- This function can be called to recalculate positions
    -- Useful for when screen resolution changes or settings update
    local scrW, scrH = ScrW(), ScrH()
    
    -- Future implementation for different positioning options
    -- Currently using top-right positioning
end

-- Hook for screen size changes
hook.Add("OnScreenSizeChanged", "ReportSystem_NotificationResize", function()
    if ReportSystem.Notifications.UpdatePositioning then
        ReportSystem.Notifications.UpdatePositioning()
    end
end)
