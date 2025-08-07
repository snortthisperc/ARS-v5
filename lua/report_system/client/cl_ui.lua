-- Report System Client UI
-- Creates and manages the popup interface

ReportSystem = ReportSystem or {}
ReportSystem.UI = {}
ReportSystem.UI.ActivePopups = {}
ReportSystem.UI.PopupQueue = {}

-- Create a new report popup
function ReportSystem.UI.CreateReportPopup(reportData)
    local caseID = reportData.caseID
    
    -- Check if popup already exists
    if IsValid(ReportSystem.UI.ActivePopups[caseID]) then
        return
    end
    
    -- Calculate position (now on left side)
    local scrW, scrH = ScrW(), ScrH()
    local popupWidth = 350
    local popupHeight = 180
    local margin = 20
    local spacing = 10
    local popupCount = table.Count(ReportSystem.UI.ActivePopups)
    local x = margin
    local y = margin + (popupCount * (popupHeight + spacing))
    
    -- Create main frame
    local frame = vgui.Create("DFrame")
    frame:SetSize(popupWidth, popupHeight)
    frame:SetPos(x, y)
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:SetSizable(false)
    frame:ShowCloseButton(false)
    
    -- IMPORTANT: Don't steal focus from the game
    frame:SetMouseInputEnabled(true)
    frame:SetKeyboardInputEnabled(false) -- This prevents keyboard focus
    frame:MakePopup()
    frame:SetPopupStayAtBack(true) -- Stay in background
    
    -- Immediately return focus to game
    timer.Simple(0, function()
        if IsValid(frame) then
            frame:MoveToBack()
            gui.EnableScreenClicker(false)
        end
    end)
    
    -- Store reference
    ReportSystem.UI.ActivePopups[caseID] = frame
    frame.caseID = caseID
    frame.reportData = reportData
    
    -- Custom paint function for sleek transparent background
    frame.Paint = function(self, w, h)
        -- Sleek transparent background
        draw.RoundedBox(8, 0, 0, w, h, Color(40, 40, 40, 220))
        
        -- Status header
        local statusColor = reportData.claimed and Color(255, 165, 0, 220) or Color(60, 60, 60, 220)
        draw.RoundedBoxEx(8, 0, 0, w, 30, statusColor, true, true, false, false)
        
        -- Status text
        local statusText = reportData.claimed and "CLAIMED" or "UNCLAIMED"
        draw.SimpleText(statusText, "DermaDefaultBold", w - 10, 15, Color(255, 255, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    
    -- Reporter name
    local reporterLabel = vgui.Create("DLabel", frame)
    reporterLabel:SetPos(10, 8)
    reporterLabel:SetSize(popupWidth - 100, 20)
    reporterLabel:SetText(reportData.reporterName)
    reporterLabel:SetFont("DermaDefaultBold")
    reporterLabel:SetTextColor(Color(255, 255, 255))
    
    -- Message panel (SIT contents)
    local messagePanel = vgui.Create("DPanel", frame)
    messagePanel:SetPos(10, 40)
    messagePanel:SetSize(popupWidth - 20, popupHeight - 90)
    messagePanel.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 180))
    end
    
    -- Message text
    local messageText = vgui.Create("RichText", messagePanel)
    messageText:SetPos(5, 5)
    messageText:SetSize(popupWidth - 30, popupHeight - 100)
    messageText:SetText(reportData.message)
    messageText:SetVerticalScrollbarEnabled(true)
    
    function messageText:PerformLayout()
        self:SetFontInternal("DermaDefault")
        self:SetFGColor(Color(255, 255, 255))
    end
    
    -- Button panel
    local buttonPanel = vgui.Create("DPanel", frame)
    buttonPanel:SetPos(10, popupHeight - 40)
    buttonPanel:SetSize(popupWidth - 20, 30)
    buttonPanel.Paint = function() end
    
    -- Create buttons as per mockup
    local buttonWidth = 70
    local buttonHeight = 25
    local buttonSpacing = 5
    local currentX = 0
    
    -- Claim/Close button
    local claimButton = vgui.Create("DButton", buttonPanel)
    claimButton:SetPos(currentX, 2)
    claimButton:SetSize(buttonWidth, buttonHeight)
    claimButton:SetText(reportData.claimed and "Close" or "Claim")
    claimButton:SetEnabled(not (reportData.claimed and reportData.claimedBy ~= LocalPlayer()))
    
    claimButton.DoClick = function()
        if not reportData.claimed then
            -- Claim the report
            ReportSystem.ClaimReport(reportData.caseID)
            claimButton:SetText("Close")
        else
            -- Close the report
            ReportSystem.CloseReport(reportData.caseID, "Resolved by admin")
            
            -- Ensure the popup is removed completely
            if IsValid(frame) then
                frame:AlphaTo(0, 0.3, 0, function()
                    if IsValid(frame) then
                        frame:Remove()
                    end
                end)
                ReportSystem.UI.ActivePopups[caseID] = nil
            end
        end
        
        -- Return focus to game
        gui.EnableScreenClicker(false)
    end
    
    claimButton.Paint = function(self, w, h)
        local color = Color(70, 130, 180, 220)
        
        if reportData.claimed then
            color = Color(220, 60, 60, 220) -- Red for close button
        end
        
        if self:IsHovered() and self:IsEnabled() then
            color = Color(color.r + 20, color.g + 20, color.b + 20, color.a)
        end
        
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText(self:GetText(), "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    currentX = currentX + buttonWidth + buttonSpacing
    
    -- Goto button
    local gotoButton = vgui.Create("DButton", buttonPanel)
    gotoButton:SetPos(currentX, 2)
    gotoButton:SetSize(buttonWidth, buttonHeight)
    gotoButton:SetText("Goto")
    gotoButton:SetTooltip("Teleport to the player")
    
    gotoButton.DoClick = function()
        ReportSystem.RequestAdminAction("goto", reportData.reporterSteamID, reportData.caseID)
        -- Return focus to game
        gui.EnableScreenClicker(false)
    end
    
    gotoButton.Paint = function(self, w, h)
        local color = Color(60, 100, 150, 220)
        if self:IsHovered() then
            color = Color(80, 120, 170, 220)
        end
        
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText(self:GetText(), "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    currentX = currentX + buttonWidth + buttonSpacing
    
    -- Bring button
    local bringButton = vgui.Create("DButton", buttonPanel)
    bringButton:SetPos(currentX, 2)
    bringButton:SetSize(buttonWidth, buttonHeight)
    bringButton:SetText("Bring")
    bringButton:SetTooltip("Bring the player to you")
    
    bringButton.DoClick = function()
        ReportSystem.RequestAdminAction("bring", reportData.reporterSteamID, reportData.caseID)
        -- Return focus to game
        gui.EnableScreenClicker(false)
    end
    
    bringButton.Paint = function(self, w, h)
        local color = Color(60, 100, 150, 220)
        if self:IsHovered() then
            color = Color(80, 120, 170, 220)
        end
        
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText(self:GetText(), "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    currentX = currentX + buttonWidth + buttonSpacing
    
    -- Return button
    local returnButton = vgui.Create("DButton", buttonPanel)
    returnButton:SetPos(currentX, 2)
    returnButton:SetSize(buttonWidth, buttonHeight)
    returnButton:SetText("Return")
    returnButton:SetTooltip("Return the player to their previous position")
    
    returnButton.DoClick = function()
        ReportSystem.RequestAdminAction("return", reportData.reporterSteamID, reportData.caseID)
        -- Return focus to game
        gui.EnableScreenClicker(false)
    end
    
    returnButton.Paint = function(self, w, h)
        local color = Color(60, 100, 150, 220)
        if self:IsHovered() then
            color = Color(80, 120, 170, 220)
        end
        
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText(self:GetText(), "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    -- More options button (small)
    local moreButton = vgui.Create("DButton", frame)
    moreButton:SetPos(popupWidth - 25, 5)
    moreButton:SetSize(20, 20)
    moreButton:SetText("⋮")
    moreButton:SetTooltip("More options")
    
    moreButton.DoClick = function()
        ReportSystem.UI.ShowActionsMenu(moreButton, reportData)
    end
    
    moreButton.Paint = function(self, w, h)
        -- No background, just text
        draw.SimpleText(self:GetText(), "DermaDefaultBold", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    -- Close button (X in corner)
    local closeButton = vgui.Create("DButton", frame)
    closeButton:SetPos(popupWidth - 45, 5)
    closeButton:SetSize(20, 20)
    closeButton:SetText("✕")
    closeButton:SetTooltip("Close this window")
    
    closeButton.DoClick = function()
        -- Just hide the window without closing the report
        if IsValid(frame) then
            frame:AlphaTo(0, 0.3, 0, function()
                if IsValid(frame) then
                    frame:Remove()
                end
            end)
            ReportSystem.UI.ActivePopups[caseID] = nil
        end
        
        -- Return focus to game
        gui.EnableScreenClicker(false)
    end
    
    closeButton.Paint = function(self, w, h)
        -- No background, just text
        draw.SimpleText(self:GetText(), "DermaDefaultBold", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    
    -- Slide-in animation
    frame:SetPos(-popupWidth, y)
    frame:MoveTo(x, y, 0.3, 0, -1)
    
    -- Play sound
    surface.PlaySound("buttons/button15.wav")
    
    ReportSystem.Util.DebugPrint("Created popup for case:", caseID)
end

-- Close a specific popup
function ReportSystem.UI.CloseReportPopup(caseID)
    local popup = ReportSystem.UI.ActivePopups[caseID]
    if not IsValid(popup) then return end
    
    -- Slide-out animation
    local x, y = popup:GetPos()
    popup:MoveTo(-popup:GetWide(), y, 0.3, 0, -1, function()
        if IsValid(popup) then
            popup:Remove()
        end
    end)
    
    -- Play sound
    surface.PlaySound("buttons/button17.wav")
    
    -- Remove from active popups immediately to prevent issues
    ReportSystem.UI.ActivePopups[caseID] = nil
    
    -- Reposition remaining popups
    timer.Simple(0.3, function()
        ReportSystem.UI.RepositionPopups()
    end)
end

-- Reposition all popups
function ReportSystem.UI.RepositionPopups()
    local margin = 20
    local spacing = 10
    local index = 0
    
    for caseID, popup in pairs(ReportSystem.UI.ActivePopups) do
        if IsValid(popup) then
            local popupHeight = popup:GetTall()
            local y = margin + (index * (popupHeight + spacing))
            
            popup:MoveTo(margin, y, 0.3, 0, -1)
            index = index + 1
        end
    end
end

-- Update popup appearance
function ReportSystem.UI.UpdateReportPopup(caseID, updateType)
    local popup = ReportSystem.UI.ActivePopups[caseID]
    if not IsValid(popup) then return end
    
    if updateType == "claimed" then
        popup.reportData.claimed = true
        
        -- Update claim button
        local buttonPanel = popup:GetChildren()[4] -- This might need adjustment based on your panel hierarchy
        if IsValid(buttonPanel) and buttonPanel:GetChildren()[1] then
            local claimButton = buttonPanel:GetChildren()[1]
            if IsValid(claimButton) then
                claimButton:SetText("Close")
            end
        end
    end
end

-- Show actions menu
function ReportSystem.UI.ShowActionsMenu(parent, reportData)
    local menu = DermaMenu()
    
    menu:AddOption("Spectate", function()
        ReportSystem.RequestAdminAction("spectate", reportData.reporterSteamID, reportData.caseID)
        gui.EnableScreenClicker(false)
    end):SetIcon("icon16/eye.png")
    
    menu:AddOption("Freeze", function()
        ReportSystem.RequestAdminAction("freeze", reportData.reporterSteamID, reportData.caseID)
        gui.EnableScreenClicker(false)
    end):SetIcon("icon16/lock.png")
    
    menu:AddOption("Unfreeze", function()
        ReportSystem.RequestAdminAction("unfreeze", reportData.reporterSteamID, reportData.caseID)
        gui.EnableScreenClicker(false)
    end):SetIcon("icon16/lock_open.png")
    
    menu:AddSpacer()
    
    menu:AddOption("Kick", function()
        ReportSystem.UI.ShowKickDialog(reportData)
    end):SetIcon("icon16/door_out.png")
    
    menu:AddOption("Ban", function()
        ReportSystem.UI.ShowBanDialog(reportData)
    end):SetIcon("icon16/exclamation.png")
    
    menu:AddSpacer()
    
    menu:AddOption("Copy SteamID", function()
        SetClipboardText(reportData.reporterSteamID)
        chat.AddText(Color(100, 255, 100), "[Report System] ", Color(255, 255, 255), "SteamID copied to clipboard.")
        gui.EnableScreenClicker(false)
    end):SetIcon("icon16/page_copy.png")
    
    menu:Open()
end

function ReportSystem.UI.AddAdminMenuButton(frame)
    if not ReportSystem.HasAdminAccess(LocalPlayer()) then return end
    
    local adminButton = vgui.Create("DButton", frame)
    adminButton:SetPos(frame:GetWide() - 70, 5)
    adminButton:SetSize(60, 20)
    adminButton:SetText("Stats")
    adminButton:SetTooltip("Open Admin Statistics")
    
    adminButton.DoClick = function()
        if ReportSystem.AdminMenu and type(ReportSystem.AdminMenu.Open) == "function" then
            ReportSystem.AdminMenu.Open()
        else
            chat.AddText(Color(255, 100, 100), "[Report System] Admin menu not available.")
            print("[Report System] ERROR: Admin menu function not found!")
            print("ReportSystem.AdminMenu:", ReportSystem.AdminMenu)
            if ReportSystem.AdminMenu then
                print("ReportSystem.AdminMenu.Open:", ReportSystem.AdminMenu.Open)
            end
        end
    end
    
    adminButton.Paint = function(self, w, h)
        local color = Color(70, 130, 180, 220)
        if self:IsHovered() then
            color = Color(90, 150, 200, 220)
        end
        
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText(self:GetText(), "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
end

hook.Add("HUDPaint", "ReportSystem_StatsButton", function()
    -- Only show for admins
    if not ReportSystem.HasAdminAccess or not ReportSystem.HasAdminAccess(LocalPlayer()) then
        return
    end
    
    local buttonSize = 30
    local margin = 10
    local x = ScrW() - buttonSize - margin
    local y = margin
    
    -- Check if mouse is hovering over button
    local mouseX, mouseY = gui.MousePos()
    local isHovering = mouseX >= x and mouseX <= x + buttonSize and 
                       mouseY >= y and mouseY <= y + buttonSize
    
    -- Draw button
    draw.RoundedBox(4, x, y, buttonSize, buttonSize, 
                   isHovering and Color(80, 120, 170, 220) or Color(60, 100, 150, 180))
    draw.SimpleText("📊", "DermaLarge", x + buttonSize/2, y + buttonSize/2, 
                   Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Handle click
    if isHovering and input.IsMouseDown(MOUSE_LEFT) and not ReportSystem.UI.StatsButtonClicked then
        ReportSystem.UI.StatsButtonClicked = true
        
        -- Open stats menu
        if ReportSystem.AdminMenu and type(ReportSystem.AdminMenu.Open) == "function" then
            ReportSystem.AdminMenu.Open()
        else
            chat.AddText(Color(255, 100, 100), "[Report System] Admin menu not available.")
            print("[Report System] ERROR: Admin menu function not found!")
            print("ReportSystem.AdminMenu:", ReportSystem.AdminMenu)
            if ReportSystem.AdminMenu then
                print("ReportSystem.AdminMenu.Open:", ReportSystem.AdminMenu.Open)
            end
        end
        
        -- Prevent multiple clicks
        timer.Simple(0.3, function()
            ReportSystem.UI.StatsButtonClicked = false
        end)
    elseif not input.IsMouseDown(MOUSE_LEFT) then
        ReportSystem.UI.StatsButtonClicked = false
    end
end)

-- Add a hook to handle mouse input
hook.Add("Think", "ReportSystem_MouseControl", function()
    -- Only enable mouse when hovering over a report
    local mouseEnabled = false
    local mouseX, mouseY = gui.MousePos()
    
    for caseID, popup in pairs(ReportSystem.UI.ActivePopups) do
        if IsValid(popup) then
            local x, y = popup:GetPos()
            local w, h = popup:GetSize()
            
            if mouseX >= x and mouseX <= x + w and mouseY >= y and mouseY <= y + h then
                mouseEnabled = true
                break
            end
        end
    end
    
    -- Only toggle if needed to avoid constant changes
    if input.IsMouseDown(MOUSE_LEFT) and mouseEnabled then
        gui.EnableScreenClicker(true)
    elseif input.IsMouseDown(MOUSE_LEFT) and not mouseEnabled then
        local activePanel = vgui.GetHoveredPanel()
        if not activePanel or not activePanel:IsVisible() then
            gui.EnableScreenClicker(false)
        end
    end
end)
