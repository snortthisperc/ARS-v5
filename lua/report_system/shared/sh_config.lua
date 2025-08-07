-- Report System Configuration
-- All configurable settings for the report system

ReportSystem = ReportSystem or {}
ReportSystem.Config = {}

-- Debug Settings
ReportSystem.Config.Debug = true

-- Admin Mod Selection
-- Options: "ulx", "sam", "xadmin", "serverguard", "fadmin", "evolve", "maestro", "auto"
ReportSystem.Config.AdminMod = "auto"

-- Report Command Settings
ReportSystem.Config.ReportCommand = "!r"
ReportSystem.Config.ReportCommandAlt = "!R"
ReportSystem.Config.MinReportLength = 2
ReportSystem.Config.MaxReportLength = 200

-- UI Settings
ReportSystem.Config.PopupWidth = 400
ReportSystem.Config.PopupHeight = 200
ReportSystem.Config.PopupMargin = 10
ReportSystem.Config.PopupSpacing = 10
ReportSystem.Config.MaxVisiblePopups = 3

-- Position Settings (0 = left/top, 1 = center, 2 = right/bottom)
ReportSystem.Config.HorizontalPosition = 2 -- Right side
ReportSystem.Config.VerticalPosition = 0   -- Top

-- Timing Settings
ReportSystem.Config.AutoCloseTime = 900 -- 15 minutes
ReportSystem.Config.ReportCooldown = 5 -- 30 seconds between reports
ReportSystem.Config.FadeTime = 0.5

-- Color Settings
ReportSystem.Config.Colors = {
    Background = Color(40, 40, 40, 240),
    Header = Color(60, 60, 60, 255),
    Text = Color(255, 255, 255, 255),
    Button = Color(70, 130, 180, 255),
    ButtonHover = Color(100, 149, 237, 255),
    Claimed = Color(255, 165, 0, 255),
    Urgent = Color(220, 20, 60, 255),
    Success = Color(46, 125, 50, 255)
}

-- Sound Settings
ReportSystem.Config.Sounds = {
    NewReport = "buttons/button15.wav",
    ReportClaimed = "buttons/button14.wav",
    ReportClosed = "buttons/button18.wav"
}

-- Duty Mode Settings
ReportSystem.Config.DutyMode = {
    Enabled = true,
    OnDutyJobs = {
        "admin",
        "superadmin",
        "moderator"
    }
}

-- Admin Permissions
ReportSystem.Config.AdminGroups = {
    ulx = {"admin", "superadmin", "owner"},
    sam = {"admin", "superadmin", "headadmin"},
    serverguard = {"admin", "superadmin", "owner"},
    xadmin = {"admin", "superadmin"},
    fadmin = {"admin", "superadmin"},
    evolve = {"admin", "superadmin"},
    maestro = {"admin", "superadmin"}
}

-- Feature Toggles
ReportSystem.Config.Features = {
    ClaimSystem = true,
    AutoClose = true,
    ReportHistory = true,
    Statistics = true,
    Notifications = true
}
