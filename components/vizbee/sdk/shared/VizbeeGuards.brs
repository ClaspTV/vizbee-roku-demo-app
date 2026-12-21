'********************************************************************
'********************************************************************
function vizbee_guards_isString(value as dynamic) as boolean
t = type(value)
return t = "String" or t = "roString"
end function
function vizbee_guards_isNonEmptyString(value as dynamic) as boolean
t = type(value)
return (t = "String" or t = "roString") and value <> ""
end function
function vizbee_guards_isBoolean(value as dynamic) as boolean
t = type(value)
return t = "Boolean" or t = "roBoolean"
end function
function vizbee_guards_isInteger(value as dynamic) as boolean
t = type(value)
return t = "Integer" or t = "roInt" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger"
end function
function vizbee_guards_isNumber(value as dynamic) as boolean
t = type(value)
return t = "Integer" or t = "roInt" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger" or t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble"
end function
function vizbee_guards_isAA(value as dynamic) as boolean
return type(value) = "roAssociativeArray"
end function
function vizbee_guards_isNonEmptyAA(value as dynamic) as boolean
return type(value) = "roAssociativeArray" and value.Count() > 0
end function
function vizbee_guards_isArray(value as dynamic) as boolean
return type(value) = "roArray"
end function
function vizbee_guards_isNonEmptyArray(value as dynamic) as boolean
return type(value) = "roArray" and value.Count() > 0
end function
function vizbee_guards_isEqual(value1 as dynamic, value2 as dynamic) as boolean
if vizbee_guards_isString(value1) and vizbee_guards_isString(value2) then return value1 = value2
if vizbee_guards_isNumber(value1) and vizbee_guards_isNumber(value2) then return value1 = value2
if vizbee_guards_isBoolean(value1) and vizbee_guards_isBoolean(value2) then return value1 = value2
return false
end function
