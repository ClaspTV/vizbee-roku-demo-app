'********************************************************************
sub init()
m.top.functionName = "execute"
end sub
function execute() as void
m.top.onRRCmdResponse = vizbee_rr_controller_send(m.top.rrCommand)
end function
