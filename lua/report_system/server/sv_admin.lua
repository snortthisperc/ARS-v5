-- sv_admin.lua - Server-side admin functionality

-- Register network strings for admin menu
util.AddNetworkString("ReportSystem_RequestStats")
util.AddNetworkString("ReportSystem_ReceiveStats")

-- Handle statistics requests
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
    
    -- Send statistics to requesting admin
    net.Start("ReportSystem_ReceiveStats")
        net.WriteTable(ReportSystem.Statistics or {
            TotalReports = 0,
            DailyReports = 0,
            LastResetDay = os.date("%d/%m/%Y"),
            StaffStats = {},
            StartTime = os.time()
        })
        net.WriteInt(playerCount, 16)
        net.WriteInt(staffCount, 16)
    net.Send(ply)
    
    print("[Report System] Sent statistics to " .. ply:Nick() .. " (Players: " .. playerCount .. ", Staff: " .. staffCount .. ")")
end)
