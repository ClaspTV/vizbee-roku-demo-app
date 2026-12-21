'********************************************************************
sub init()
m.player = invalid
m.isFast = false
m.top.observeField("shouldMonitor", "onShouldMonitor")
m.top.observeField("hasSenders", "onHasSenders")
m.timer = CreateObject("roSGNode", "Timer")
m.timer.repeat = true
m.timer.observeField("fire", "onTick")
end sub
sub onShouldMonitor(shouldMonitorEvent as object)
if shouldMonitorEvent.getData() = true
watch(m.top.videoNode)
updateTimer()
readStatus()
return
end if
updateTimer()
if m.player <> invalid and vizbee_videostate_isEnd(m.player.state) then unwatch()
end sub
sub onHasSenders(hasSendersEvent as object)
hadFast = m.isFast
m.isFast = hasSendersEvent.getData() = true
updateTimer()
if m.isFast and NOT hadFast then readStatus()
end sub
sub onPlayerState(stateEvent as object)
readStatus()
if NOT m.top.shouldMonitor and m.player <> invalid and vizbee_videostate_isEnd(m.player.state) then unwatch()
end sub
sub onTick()
readStatus()
end sub
sub readStatus()
if m.player = invalid then return
state = m.player.state
if NOT vizbee_videostate_shouldPush(m.top.shouldMonitor, state) then return
status = {
state: state
position: m.player.position
duration: m.player.duration
enableTrickPlay: m.player.enableTrickPlay
availableAudioTracks: m.player.availableAudioTracks
availableSubtitleTracks: m.player.availableSubtitleTracks
currentAudioTrack: m.player.currentAudioTrack
currentSubtitleTrack: m.player.currentSubtitleTrack
}
if m.player.hasField("vzbSSAIContentPositionMs")
status.vzbSSAIContentPositionMs = m.player.vzbSSAIContentPositionMs
end if
if m.player.hasField("vzbSSAIContentDurationMs")
status.vzbSSAIContentDurationMs = m.player.vzbSSAIContentDurationMs
end if
m.top.videoStatus = status
end sub
sub watch(videoNode as dynamic)
if type(videoNode) <> "roSGNode"
unwatch()
return
end if
if m.player <> invalid and m.player.isSameNode(videoNode) then return
unwatch()
m.player = videoNode
videoNode.observeFieldScoped("state", "onPlayerState")
end sub
sub unwatch()
if m.player <> invalid then m.player.unobserveFieldScoped("state")
m.player = invalid
updateTimer()
end sub
sub updateTimer()
seconds = vizbee_videostate_timerInterval(m.player <> invalid, m.top.shouldMonitor, m.isFast, m.top.intervalWithSendersMs, m.top.intervalWithNoSendersMs)
if seconds = 0
m.timer.control = "stop"
return
end if
m.timer.duration = seconds
m.timer.control = "start"
end sub
