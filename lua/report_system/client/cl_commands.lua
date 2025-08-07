-- Report System Client Commands
-- Handles admin command execution for different admin mods

ReportSystem = ReportSystem or {}
ReportSystem.Commands = {}

-- Execute admin action based on admin mod
function ReportSystem.Commands.ExecuteAction(action, target, adminMod)
    if not IsValid(target) then return end
    
    local targetName = target:Nick()
    local commands = ReportSystem.Commands.GetCommands(adminMod)
    
    if not commands[action] then
        chat.AddText(Color(255, 100, 100), "[Report System] Unknown action: " .. action)
        return
    end
    
    local command = commands[action]
    if isfunction(command) then
        command(target)
    elseif isstring(command) then
        -- Replace placeholders
        command = string.gsub(command, "{target}", targetName)
        command = string.gsub(command, "{steamid}", target:SteamID())
        command = string.gsub(command, "{userid}", target:UserID())
        
        -- Execute command
        LocalPlayer():ConCommand(command)
    end
    
    ReportSystem.Util.DebugPrint("Executed command:", action, "on", targetName)
end

-- Get commands for specific admin mod
function ReportSystem.Commands.GetCommands(adminMod)
    local commands = {}
    
    if adminMod == "ulx" then
        commands = {
            goto = "ulx goto {target}",
            bring = "ulx bring {target}",
            spectate = "ulx spectate {target}",
            freeze = "ulx freeze {target}",
            unfreeze = "ulx unfreeze {target}",
            kick = "ulx kick {target}",
            ban = "ulx ban {target}",
            jail = "ulx jail {target}",
            unjail = "ulx unjail {target}",
            gag = "ulx gag {target}",
            ungag = "ulx ungag {target}",
            mute = "ulx mute {target}",
            unmute = "ulx unmute {target}",
            slay = "ulx slay {target}",
            noclip = "ulx noclip {target}",
            god = "ulx god {target}",
            ungod = "ulx ungod {target}"
        }
    elseif adminMod == "sam" then
        commands = {
            goto = "sam goto {steamid}",
            bring = "sam bring {steamid}",
            spectate = "sam spectate {steamid}",
            freeze = "sam freeze {steamid}",
            unfreeze = "sam unfreeze {steamid}",
            kick = "sam kick {steamid}",
            ban = "sam ban {steamid}",
            jail = "sam jail {steamid}",
            unjail = "sam unjail {steamid}",
            gag = "sam gag {steamid}",
            ungag = "sam ungag {steamid}",
            mute = "sam mute {steamid}",
            unmute = "sam unmute {steamid}",
            slay = "sam slay {steamid}",
            noclip = "sam noclip {steamid}"
        }
    elseif adminMod == "xadmin" then
        commands = {
            goto = "xa goto {target}",
            bring = "xa bring {target}",
            spectate = "xa spectate {target}",
            freeze = "xa freeze {target}",
            unfreeze = "xa unfreeze {target}",
            kick = "xa kick {target}",
            ban = "xa ban {target}",
            jail = "xa jail {target}",
            unjail = "xa unjail {target}",
            gag = "xa gag {target}",
            ungag = "xa ungag {target}",
            mute = "xa mute {target}",
            unmute = "xa unmute {target}",
            slay = "xa slay {target}",
            noclip = "xa noclip {target}"
        }
    elseif adminMod == "serverguard" then
        commands = {
            goto = "sg goto {target}",
            bring = "sg bring {target}",
            spectate = "sg spectate {target}",
            freeze = "sg freeze {target}",
            unfreeze = "sg unfreeze {target}",
            kick = "sg kick {target}",
            ban = "sg ban {target}",
            jail = "sg jail {target}",
            unjail = "sg unjail {target}",
            gag = "sg gag {target}",
            ungag = "sg ungag {target}",
            mute = "sg mute {target}",
            unmute = "sg unmute {target}",
            slay = "sg slay {target}",
            noclip = "sg noclip {target}"
        }
    elseif adminMod == "fadmin" then
        commands = {
            goto = "fadmin_goto {target}",
            bring = "fadmin_bring {target}",
            spectate = "fadmin_spectate {target}",
            freeze = "fadmin_freeze {target}",
            unfreeze = "fadmin_unfreeze {target}",
            kick = "fadmin_kick {target}",
            ban = "fadmin_ban {target}",
            jail = "fadmin_jail {target}",
            unjail = "fadmin_unjail {target}",
            slay = "fadmin_slay {target}",
            noclip = "fadmin_noclip {target}"
        }
    elseif adminMod == "evolve" then
        commands = {
            goto = "ev goto {target}",
            bring = "ev bring {target}",
            spectate = "ev spectate {target}",
            freeze = "ev freeze {target}",
            unfreeze = "ev unfreeze {target}",
            kick = "ev kick {target}",
            ban = "ev ban {target}",
            jail = "ev jail {target}",
            unjail = "ev unjail {target}",
            gag = "ev gag {target}",
            ungag = "ev ungag {target}",
            mute = "ev mute {target}",
            unmute = "ev unmute {target}",
            slay = "ev slay {target}",
            noclip = "ev noclip {target}"
        }
    elseif adminMod == "maestro" then
        commands = {
            goto = "m goto {target}",
            bring = "m bring {target}",
            spectate = "m spectate {target}",
            freeze = "m freeze {target}",
            unfreeze = "m unfreeze {target}",
            kick = "m kick {target}",
            ban = "m ban {target}",
            jail = "m jail {target}",
            unjail = "m unjail {target}",
            gag = "m gag {target}",
            ungag = "m ungag {target}",
            mute = "m mute {target}",
            unmute = "m unmute {target}",
            slay = "m slay {target}",
            noclip = "m noclip {target}"
        }
    else
        -- Fallback commands (basic Garry's Mod commands)
        commands = {
            goto = function(target)
                if IsValid(target) then
                    LocalPlayer():SetPos(target:GetPos())
                end
            end,
            bring = function(target)
                -- Can't bring players without admin mod
                chat.AddText(Color(255, 100, 100), "[Report System] Bring command requires an admin mod")
            end,
            spectate = function(target)
                if IsValid(target) then
                    LocalPlayer():SpectateEntity(target)
                    LocalPlayer():SetObserverMode(OBS_MODE_CHASE)
                end
            end,
            freeze = function(target)
                chat.AddText(Color(255, 100, 100), "[Report System] Freeze command requires an admin mod")
            end,
            unfreeze = function(target)
                chat.AddText(Color(255, 100, 100), "[Report System] Unfreeze command requires an admin mod")
            end,
            kick = function(target)
                if IsValid(target) then
                    LocalPlayer():ConCommand("kickid " .. target:UserID())
                end
            end,
            ban = function(target)
                if IsValid(target) then
                    LocalPlayer():ConCommand("banid 0 " .. target:UserID())
                end
            end,
            noclip = function(target)
                chat.AddText(Color(255, 100, 100), "[Report System] Noclip command requires an admin mod")
            end
        }
    end
    
    return commands
end

-- Custom command functions for special cases
-- Custom command functions for special cases
ReportSystem.Commands.CustomFunctions = {
    -- Spectate function that works across admin mods
    spectate = function(target)
        if not IsValid(target) then return end
        
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        
        -- Set spectator mode
        ply:SpectateEntity(target)
        ply:SetObserverMode(OBS_MODE_CHASE)
        
        -- Notify player
        chat.AddText(Color(100, 255, 100), "[Report System] Now spectating ", Color(255, 255, 255), target:Nick())
    end,
    
    -- Goto function with position validation
    goto = function(target)
        if not IsValid(target) then return end
        
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        
        local targetPos = target:GetPos()
        if targetPos then
            ply:SetPos(targetPos + Vector(0, 0, 10)) -- Slight offset to avoid getting stuck
            chat.AddText(Color(100, 255, 100), "[Report System] Teleported to ", Color(255, 255, 255), target:Nick())
        end
    end,
    
    -- Check if player is still valid before executing command
    validateAndExecute = function(target, commandFunc)
        if not IsValid(target) then
            chat.AddText(Color(255, 100, 100), "[Report System] Target player is no longer valid")
            return false
        end
        
        if isfunction(commandFunc) then
            commandFunc(target)
            return true
        end
        
        return false
    end
}

-- Execute command with validation
function ReportSystem.Commands.ExecuteWithValidation(action, target, adminMod, extraData)
    if not IsValid(target) then
        chat.AddText(Color(255, 100, 100), "[Report System] Target player not found")
        return
    end
    
    -- Check if we have a custom function for this action
    if ReportSystem.Commands.CustomFunctions[action] then
        ReportSystem.Commands.CustomFunctions[action](target, extraData)
        return
    end
    
    -- Otherwise use the standard execution
    ReportSystem.Commands.ExecuteAction(action, target, adminMod)
end

-- Get available actions for current admin mod
function ReportSystem.Commands.GetAvailableActions(adminMod)
    local commands = ReportSystem.Commands.GetCommands(adminMod)
    local actions = {}
    
    for action, _ in pairs(commands) do
        table.insert(actions, action)
    end
    
    return actions
end

concommand.Add("rs_check_network", function()
    print("[Report System] Checking network strings...")
    
    local networkStrings = {
        "ReportSystem_RequestStats",
        "ReportSystem_ReceiveStats",
        "ReportSystem_RequestActiveReports",
        "ReportSystem_ReceiveActiveReports",
        "ReportSystem_RequestClosedReports",
        "ReportSystem_ReceiveClosedReports",
        "ReportSystem_ClaimReport",
        "ReportSystem_UnclaimReport",
        "ReportSystem_CloseReport",
        "ReportSystem_DismissReport",
        "ReportSystem_RequestReportDetails",
        "ReportSystem_ReceiveReportDetails",
        "ReportSystem_RequestMessages",
        "ReportSystem_ReceiveMessages",
        "ReportSystem_PostMessage",
        "ReportSystem_DeleteMessage",
        "ReportSystem_UpdateReport",
        "ReportSystem_NewReport",
        "ReportSystem_Notification"
    }
    
    for _, name in ipairs(networkStrings) do
        local exists = net.Exists and net.Exists(name) or "Function not available"
        print(string.format("  %-30s: %s", name, tostring(exists)))
    end
    
    chat.AddText(Color(100, 255, 100), "[Report System] Network check complete. See console for details.")
end)

concommand.Add("rs_test_popup", function(ply, cmd, args)
    local testReport = {
        caseID = "TEST_" .. math.random(1000, 9999),
        reporterName = LocalPlayer():Nick(),
        message = "This is a test report message.\nPlease ignore.",
        reporterSteamID = LocalPlayer():SteamID(),
        timestamp = os.time(),
        claimed = false,
        urgent = false
    }
    
    print("[Report System] Creating test popup")
    ReportSystem.UI.CreateReportPopup(testReport)
    print("[Report System] Test popup created")
end)

-- Console command to test admin actions
concommand.Add("rs_test_action", function(ply, cmd, args)
    if not ReportSystem.HasAdminAccess(LocalPlayer()) then
        chat.AddText(Color(255, 100, 100), "[Report System] Access denied")
        return
    end
    
    if not args[1] or not args[2] then
        chat.AddText(Color(255, 255, 100), "[Report System] Usage: rs_test_action <action> <player_name>")
        return
    end
    
    local action = args[1]
    local targetName = args[2]
    
    -- Find target player
    local target = nil
    for _, ply in ipairs(player.GetAll()) do
        if string.lower(ply:Nick()) == string.lower(targetName) then
            target = ply
            break
        end
    end
    
    if not IsValid(target) then
        chat.AddText(Color(255, 100, 100), "[Report System] Player not found: " .. targetName)
        return
    end
    
    local adminMod = ReportSystem.Config.AdminMod
    if adminMod == "auto" then
        adminMod = ReportSystem.DetectAdminMod()
    end
    
    ReportSystem.Commands.ExecuteAction(action, target, adminMod)
    chat.AddText(Color(100, 255, 100), "[Report System] Executed action: " .. action .. " on " .. target:Nick())
end)
