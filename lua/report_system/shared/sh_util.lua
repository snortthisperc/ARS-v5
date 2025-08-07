-- Report System Utilities
-- Shared utility functions

ReportSystem = ReportSystem or {}
ReportSystem.Util = {}

-- Debug print function
function ReportSystem.Util.DebugPrint(...)
    if ReportSystem.Config and ReportSystem.Config.Debug then
        print("[Report System Debug]", ...)
    end
end

-- Sanitize text input
function ReportSystem.Util.SanitizeText(text)
    if not text then return "" end
    
    -- Remove potentially harmful characters
    text = string.gsub(text, "[<>\"'&]", "")
    
    -- Trim whitespace
    text = string.Trim(text)
    
    return text
end

-- Generate unique case ID
function ReportSystem.Util.GenerateCaseID()
    return string.format("RS_%d_%d", os.time(), math.random(1000, 9999))
end

-- Check if text contains urgent keywords
function ReportSystem.Util.IsUrgentReport(text)
    if not text then return false end
    
    local urgentKeywords = {
        "hacker", "cheater", "exploit", "rdm", "mass rdm",
        "grief", "spam", "crash", "ddos", "urgent", "emergency"
    }
    
    local lowerText = string.lower(text)
    for _, keyword in ipairs(urgentKeywords) do
        if string.find(lowerText, keyword) then
            return true
        end
    end
    
    return false
end

-- Get player display name with safety checks
function ReportSystem.Util.GetPlayerName(ply)
    if not IsValid(ply) then return "Unknown Player" end
    return ply:Nick() or "Unknown Player"
end

if not ReportSystem.Util then
    ReportSystem.Util = {}
end

if not ReportSystem.Util.WrapText then
    function ReportSystem.Util.WrapText(text, font, maxWidth)
        local lines = {}
        local words = string.Explode(" ", text)
        local currentLine = ""
        
        surface.SetFont(font)
        
        for _, word in ipairs(words) do
            local testLine = currentLine .. (currentLine ~= "" and " " or "") .. word
            local width = surface.GetTextSize(testLine)
            
            if width <= maxWidth then
                currentLine = testLine
            else
                table.insert(lines, currentLine)
                currentLine = word
            end
        end
        
        if currentLine ~= "" then
            table.insert(lines, currentLine)
        end
        
        return lines
    end
end

-- Add this if you don't have a FormatTime function
if not ReportSystem.Util.FormatTime then
    function ReportSystem.Util.FormatTime(seconds)
        if seconds < 60 then
            return seconds .. " sec"
        elseif seconds < 3600 then
            return math.floor(seconds / 60) .. " min"
        elseif seconds < 86400 then
            return math.floor(seconds / 3600) .. " hr"
        else
            return math.floor(seconds / 86400) .. " days"
        end
    end
end

-- Color lerp function for animations
function ReportSystem.Util.LerpColor(frac, from, to)
    return Color(
        Lerp(frac, from.r, to.r),
        Lerp(frac, from.g, to.g),
        Lerp(frac, from.b, to.b),
        Lerp(frac, from.a, to.a)
    )
end

-- Network string registration (only on server)
if SERVER then
    -- Safely add network strings
    local networkStrings = {
        "ReportSystem_NewReport",
        "ReportSystem_ClaimReport", 
        "ReportSystem_CloseReport",
        "ReportSystem_UpdateReport",
        "ReportSystem_AdminAction",
        "ReportSystem_Notification"
    }
    
    for _, str in ipairs(networkStrings) do
        util.AddNetworkString(str)
    end
    
    ReportSystem.Util.DebugPrint("Network strings registered")
end
