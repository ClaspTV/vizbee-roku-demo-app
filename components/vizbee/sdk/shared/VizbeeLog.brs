'********************************************************************
'********************************************************************
sub vizbee_log(level as dynamic, msg as dynamic, msgJson = {} as object)
if type(level) <> "String" and type(level) <> "roString" then return
if type(msg) <> "String" and type(msg) <> "roString" then return
levels = vizbee_log_levels()
levelValue = levels[level]
if levelValue = invalid then return
loglevel = levels["PROD"]
if (levelValue <= loglevel)
if (level = "PROD") then level = "LOG"
timestamp = vizbee_log_timestamp()
if type(msgJson) = "roAssociativeArray" and msgJson.Count() > 0
msg = msg + " - " + FormatJson(msgJson)
end if
print "VIZBEE [" + level + "]: [" + timestamp + "] " + msg
end if
end sub
function vizbee_log_levels() as object
levels = GetGlobalAA().Lookup("VizbeeLogLevels")
if (type(levels) = "roAssociativeArray") then
return levels
end if
levels = {
VIZBEE_LOG_LEVEL_UNDEFINED: 0,
PROD: 1,
ERROR: 2,
WARN: 3,
INFO: 4,
VERB: 5
}
GetGlobalAA().AddReplace("VizbeeLogLevels", levels)
return levels
end function
function vizbee_log_timestamp(date = CreateObject("roDateTime") as object) as string
t = vizbee_log_padLeft(date.GetYear().ToStr(), 4)
t = t + ":" + vizbee_log_padLeft(date.GetMonth().ToStr(), 2)
t = t + ":" + vizbee_log_padLeft(date.GetDayOfMonth().ToStr(), 2)
t = t + ":" + vizbee_log_padLeft(date.GetHours().ToStr(), 2)
t = t + ":" + vizbee_log_padLeft(date.GetMinutes().ToStr(), 2)
t = t + ":" + vizbee_log_padLeft(date.GetSeconds().ToStr(), 2)
t = t + ":" + vizbee_log_padLeft(date.GetMilliseconds().ToStr(), 3)
return t
end function
function vizbee_log_padLeft(value as string, length as integer) as string
while (value.Len() < length)
value = "0" + value
end while
return value
end function
