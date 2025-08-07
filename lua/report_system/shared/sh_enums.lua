-- Report System Enumerations
-- Defines constants and enums used throughout the system

ReportSystem = ReportSystem or {}
ReportSystem.Enums = {}

-- Report Status
ReportSystem.Enums.Status = {
    OPEN = 0,
    CLAIMED = 1,
    CLOSED = 2,
    EXPIRED = 3
}

-- Report Priority
ReportSystem.Enums.Priority = {
    LOW = 0,
    NORMAL = 1,
    HIGH = 2,
    URGENT = 3
}

-- Admin Actions
ReportSystem.Enums.Actions = {
    GOTO = "goto",
    BRING = "bring",
    SPECTATE = "spectate",
    FREEZE = "freeze",
    UNFREEZE = "unfreeze",
    KICK = "kick",
    BAN = "ban",
    JAIL = "jail",
    UNJAIL = "unjail",
    GAG = "gag",
    UNGAG = "ungag",
    MUTE = "mute",
    UNMUTE = "unmute",
    SLAY = "slay",
    NOCLIP = "noclip",
    GOD = "god",
    UNGOD = "ungod"
}

-- Notification Types
ReportSystem.Enums.NotificationTypes = {
    INFO = "info",
    SUCCESS = "success",
    WARNING = "warning",
    ERROR = "error",
    URGENT = "urgent"
}

-- Admin Mods
ReportSystem.Enums.AdminMods = {
    ULX = "ulx",
    SAM = "sam",
    XADMIN = "xadmin",
    SERVERGUARD = "serverguard",
    FADMIN = "fadmin",
    EVOLVE = "evolve",
    MAESTRO = "maestro",
    AUTO = "auto",
    NONE = "none"
}

-- UI Positions
ReportSystem.Enums.Positions = {
    LEFT = 0,
    CENTER = 1,
    RIGHT = 2,
    TOP = 0,
    BOTTOM = 2
}

-- Network Messages
ReportSystem.Enums.NetworkMessages = {
    NEW_REPORT = "ReportSystem_NewReport",
    CLAIM_REPORT = "ReportSystem_ClaimReport",
    CLOSE_REPORT = "ReportSystem_CloseReport",
    UPDATE_REPORT = "ReportSystem_UpdateReport",
    ADMIN_ACTION = "ReportSystem_AdminAction",
    NOTIFICATION = "ReportSystem_Notification"
}
