-- Report System Permissions
-- Handles admin permission checking across different admin mods

ReportSystem = ReportSystem or {}

-- Detect which admin mod is installed
function ReportSystem.DetectAdminMod()
    -- Check for admin mods in order of preference
    if ULib and ULib.ucl then 
        return "ulx" 
    end
    
    if sam and sam.player then 
        return "sam" 
    end
    
    if serverguard and serverguard.player then 
        return "serverguard" 
    end
    
    if xAdmin and xAdmin.Core then 
        return "xadmin" 
    end
    
    if FAdmin and FAdmin.Access then 
        return "fadmin" 
    end
    
    if evolve then 
        return "evolve" 
    end
    
    if maestro and maestro.rankget then 
        return "maestro" 
    end
    
    return "none"
end

-- Check if a player has admin access
function ReportSystem.HasAdminAccess(ply)
    if not IsValid(ply) then 
        print("[Report System] Invalid player in HasAdminAccess")
        return false 
    end
    
    -- Debug output
    print("[Report System] Checking admin access for:", ply:Nick())
    print("[Report System] IsSuperAdmin:", ply:IsSuperAdmin())
    print("[Report System] IsAdmin:", ply:IsAdmin())
    
    -- For testing, allow all players to be admins if debug mode is on
    if ReportSystem.Config and ReportSystem.Config.Debug then
        print("[Report System] Debug mode enabled, granting admin access")
        return true
    end
    
    -- Get admin mod (use config or auto-detect)
    local adminMod = "none"
    if ReportSystem.Config and ReportSystem.Config.AdminMod then
        adminMod = ReportSystem.Config.AdminMod
    end
    
    print("[Report System] Using admin mod:", adminMod)
    
    -- Auto-detect admin mod if set to auto
    if adminMod == "auto" then
        adminMod = ReportSystem.DetectAdminMod()
        print("[Report System] Auto-detected admin mod:", adminMod)
    end
    
    -- Check based on admin mod
    local hasAccess = false
    
    if adminMod == "ulx" and ULib and ULib.ucl then
        hasAccess = ULib.ucl.query(ply, "ulx help") or false
    elseif adminMod == "sam" and sam and sam.player then
        hasAccess = sam.player.has_permission(ply, "base") or false
    elseif adminMod == "serverguard" and serverguard and serverguard.player then
        hasAccess = serverguard.player:HasPermission(ply, "Rank Immunity") or false
    elseif adminMod == "xadmin" and xAdmin and xAdmin.Core then
        local rank = xAdmin.Core.GetPlayerRank(ply)
        hasAccess = rank and rank ~= "user"
    elseif adminMod == "fadmin" and FAdmin and FAdmin.Access then
        hasAccess = FAdmin.Access.PlayerHasPrivilege(ply, "rcon") or false
    elseif adminMod == "evolve" and evolve then
        hasAccess = ply:EV_HasPrivilege("Kick") or false
    elseif adminMod == "maestro" and maestro and maestro.rankget then
        local rank = maestro.rankget(ply)
        hasAccess = rank and rank.immunity and rank.immunity > 0
    else
        -- Fallback to superadmin/admin check
        hasAccess = ply:IsSuperAdmin() or ply:IsAdmin()
    end
    
    print("[Report System] Admin access result:", hasAccess)
    return hasAccess
end

-- Check if player is on duty (if duty mode is enabled)
function ReportSystem.IsPlayerOnDuty(ply)
    if not IsValid(ply) then return false end
    
    -- Check if duty mode is enabled
    if not ReportSystem.Config or 
       not ReportSystem.Config.DutyMode or 
       not ReportSystem.Config.DutyMode.Enabled then
        return true
    end
    
    local job = team.GetName(ply:Team())
    if not job then return true end
    
    local onDutyJobs = ReportSystem.Config.DutyMode.OnDutyJobs or {}
    return table.HasValue(onDutyJobs, string.lower(job))
end

-- Get player's admin rank name
function ReportSystem.GetPlayerRank(ply)
    if not IsValid(ply) then return "Unknown" end
    
    local adminMod = "none"
    if ReportSystem.Config and ReportSystem.Config.AdminMod then
        adminMod = ReportSystem.Config.AdminMod
    end
    
    if adminMod == "auto" then
        adminMod = ReportSystem.DetectAdminMod()
    end
    
    if adminMod == "ulx" and ULib then
        return ply:GetUserGroup() or "user"
    elseif adminMod == "sam" and sam and sam.player then
        return sam.player.get_rank(ply) or "user"
    elseif adminMod == "serverguard" and serverguard and serverguard.player then
        return serverguard.player:GetRank(ply) or "user"
    elseif adminMod == "xadmin" and xAdmin and xAdmin.Core then
        return xAdmin.Core.GetPlayerRank(ply) or "user"
    end
    
    return ply:IsSuperAdmin() and "superadmin" or "user"
end

-- Initialize permissions system
hook.Add("Initialize", "ReportSystem_PermissionsInit", function()
    timer.Simple(2, function() -- Wait for admin mods to load
        local detectedMod = ReportSystem.DetectAdminMod()
        ReportSystem.Util.DebugPrint("Permissions system initialized, detected admin mod:", detectedMod)
    end)
end)
