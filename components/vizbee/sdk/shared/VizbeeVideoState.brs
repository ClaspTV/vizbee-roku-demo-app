'********************************************************************
'********************************************************************
function vizbee_videostate_isEnd(state as dynamic) as boolean
t = type(state)
if t <> "String" and t <> "roString" then return false
return state = "stopped" or state = "finished" or state = "error"
end function
function vizbee_videostate_shouldPush(isMonitoring as dynamic, state as dynamic) as boolean
if isMonitoring = true then return true
return vizbee_videostate_isEnd(state)
end function
function vizbee_videostate_sendIntervalMs(features as dynamic, hasSenders as dynamic) as integer
if hasSenders = true
flag = "videoStatusAndSyncIntervalMs"
else
flag = "videoStatusIntervalNoSendersMs"
end if
value = invalid
if type(features) = "roAssociativeArray" then value = features.Lookup(flag)
return vizbee_videostate_validIntervalMs(value, hasSenders)
end function
function vizbee_videostate_validIntervalMs(value as dynamic, hasSenders as dynamic) as integer
defaultMs = 110000
if hasSenders = true then defaultMs = 900
t = type(value)
isNumber = t = "Integer" or t = "roInt" or t = "LongInteger" or t = "roLongInteger" or t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble"
if NOT isNumber then return defaultMs
if value < 500 or value > 3600000 then return defaultMs
return cint(value)
end function
function vizbee_videostate_timerInterval(hasNode as dynamic, isMonitoring as dynamic, hasSenders as dynamic, withSendersMs as dynamic, withNoSendersMs as dynamic) as float
if hasNode <> true or isMonitoring <> true then return 0
if hasSenders = true then return vizbee_videostate_validIntervalMs(withSendersMs, true) / 1000
return vizbee_videostate_validIntervalMs(withNoSendersMs, false) / 1000
end function
