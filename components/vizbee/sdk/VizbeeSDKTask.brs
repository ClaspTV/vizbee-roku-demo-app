'********************************************************************
sub init()
m.port = CreateObject("roMessagePort")
m.top.observeField("rafCallbackData", m.port)
m.top.observeField("ssaiAdCallbackData", m.port)
m.top.observeField("eventInfo", m.port)
m.top.observeField("metricsEventInfo", m.port)
m.top.observeField("customAttributesForMetrics", m.port)
m.top.observeField("preferredAudioLanguage", m.port)
m.top.observeField("startVideoFailureInfo", m.port)
m.top.observeField("videoStopReasonInfo", m.port)
m.currentVideoInfo = invalid
m.currentVideoIDFromSync = invalid
m.top.observeField("videoStatus", m.port)
m.lastConnectedDevicesSignature = invalid
m.lastVideoPlayerState = ""
m.hadSenders = false
m.top.functionName = "execute"
end sub
function execute() as boolean
sdkInitParams = m.top.sdkInitParams
if sdkInitParams = invalid
return false
end if
if sdkInitParams.options.isProduction
VZB().GetOptions().SetProduction()
else
VZB().GetOptions().SetStaging()
end if
VZB().GetOptions().setLaunchParameters(sdkInitParams.rokuLaunchParams)
VZB().GetOptions().SetCustomAttributesForMetrics(sdkInitParams.options.customAttributes)
VZB().GetOptions().SetConfigServiceHostProxy(sdkInitParams.options.configServiceHostProxy)
VZB().Start(sdkInitParams.appId, getSDKAdapter())
isVizbeeSDKInitialized = VZB().config.isActive
if NOT isVizbeeSDKInitialized
return isVizbeeSDKInitialized
end if
m.global.addFields({ VizbeeConfig: VZB().config.properties })
m.top.onHostAppFeatureFlags = VZB().GetHostAppFeatureFlags()
cloudConfig = m.global.VizbeeConfig
TASK_LOOP_POLL_INTERVAL_WHEN_SENDER_CONNECTED_MS = getTaskLoopPollIntervalWhenSenderConnectedMs(cloudConfig)
TASK_LOOP_POLL_INTERVAL_WHEN_NO_SENDER_CONNECTED_MS = getTaskLoopPollIntervalWhenNoSenderConnectedMs(cloudConfig)
m.taskLoopPollIntervalMs = TASK_LOOP_POLL_INTERVAL_WHEN_SENDER_CONNECTED_MS
while(true)
waitMs = m.taskLoopPollIntervalMs
if vizbee_metrics_sender_wants_fast_wake() then waitMs = 100
msg = wait(waitMs, m.port)
VZB().MonitorScreen(msg, m.port, "MainScreen", true)
connectedSenders = VZB().GetConnectedSenders()
updateConnectedDevices(m, connectedSenders)
m.taskLoopPollIntervalMs = TASK_LOOP_POLL_INTERVAL_WHEN_NO_SENDER_CONNECTED_MS
hasSenders = type(connectedSenders) = "roArray" and connectedSenders.count() > 0
if hasSenders
m.taskLoopPollIntervalMs = TASK_LOOP_POLL_INTERVAL_WHEN_SENDER_CONNECTED_MS
end if
m.hadSenders = hasSenders
checkVideoFinished()
if type(msg) = "roSGNodeEvent"
field = msg.getField()
if field = "rafCallbackData"
rafCallBackData = msg.getData()
VZB().onRafCallbackData(rafCallBackData)
else if field = "ssaiAdCallbackData"
ssaiAdCallbackData = msg.getData()
VZB().onSSAIAdCallbackData(ssaiAdCallbackData)
else if field = "eventInfo"
eventInfo = msg.getData()
VZB().onEventInfo(eventInfo)
else if field = "metricsEventInfo"
metricsEventInfo = msg.getData()
if metricsEventInfo <> invalid then VZB().logEvent(metricsEventInfo.name, metricsEventInfo.properties)
else if field = "customAttributesForMetrics"
customAttributes = msg.getData()
VZB().GetOptions().SetCustomAttributesForMetrics(customAttributes)
else if field = "preferredAudioLanguage"
preferredAudioLanguage = msg.getData()
VZB().onPreferredAudioLanguageChange(preferredAudioLanguage)
else if field = "startVideoFailureInfo"
startVideoFailureInfo = msg.getData()
if startVideoFailureInfo <> invalid then VZB().SendStartVideoFailure(startVideoFailureInfo)
else if field = "videoStopReasonInfo"
videoStopReasonInfo = msg.getData()
if videoStopReasonInfo <> invalid then VZB().SendVideoStopWithReason(videoStopReasonInfo)
else if field = "videoStatus"
onVideoStatus(msg.getData())
end if
end if
end while
return true
end function
function getTaskLoopPollIntervalWhenSenderConnectedMs(config as object) as integer
defaultValue = 900
if config = invalid or config.features = invalid then return defaultValue
configValue = config.features.sdkTaskPollIntervalWhenSenderConnectedMs
if configValue <> invalid and type(configValue) = "roInt" then return configValue
return defaultValue
end function
function getTaskLoopPollIntervalWhenNoSenderConnectedMs(config as object) as integer
defaultValue = 1500
if config = invalid or config.features = invalid then return defaultValue
configValue = config.features.sdkTaskPollIntervalWhenNoSenderConnectedMs
if configValue <> invalid and type(configValue) = "roInt" then return configValue
return defaultValue
end function
sub updateConnectedDevices(taskScope as object, connectedSenders as object)
signature = FormatJson(connectedSenders)
if signature = taskScope.lastConnectedDevicesSignature then return
taskScope.lastConnectedDevicesSignature = signature
taskScope.top.onConnectedDevices = connectedSenders
end sub
sub onVideoStatus(status as dynamic)
if type(status) <> "roAssociativeArray" then return
state = status.state
if type(state) = "String" or type(state) = "roString" then m.lastVideoPlayerState = state
if type(status.vzbVideoInfo) = "roAssociativeArray" then m.currentVideoInfo = status.vzbVideoInfo
VZB().MonitorVideoStatus(status)
checkVideoFinished()
end sub
sub checkVideoFinished()
if NOT isVideoFinished(m.lastVideoPlayerState) then return
if NOT isVideoStartedFromSync() then return
m.currentVideoIDFromSync = invalid
m.top.onFinishVideo = { reason: m.lastVideoPlayerState }
end sub
function isVideoFinished(state as string) as boolean
return vizbee_videostate_isEnd(state)
end function
function isVideoStartedFromSync() as boolean
if m.currentVideoIDFromSync = invalid then return false
videoInfo = m.currentVideoInfo
return videoInfo <> invalid and vizbee_guards_isEqual(m.currentVideoIDFromSync, videoInfo.guid)
end function
function shouldPollVideoPlayer(lastPlayerState as dynamic, checkVideoNow as boolean, isVideoIdle as boolean) as boolean
if checkVideoNow then return true
if NOT isPlayerStoppedState(lastPlayerState) then return true
return NOT isVideoIdle
end function
function isPlayerStoppedState(state as dynamic) as boolean
if type(state) <> "String" and type(state) <> "roString" then return false
return state = "none" OR state = "stopped" OR state = "finished" OR state = "error"
end function
function getSDKAdapter() as object
myTask = m
return {
task: myTask
startVideo: startVideo
pauseVideo: pauseVideo
playVideo: playVideo
seekVideoSegment: seekVideo
stopVideo: stopVideo
changeAudioTrackById: changeAudioTrackById
onEvent: onEvent
onPresenceEvent: onPresenceEvent
}
end function
sub startVideo(videoInfo as object)
if videoInfo <> invalid
m.task.currentVideoIDFromSync = videoInfo.guid
m.task.lastVideoPlayerState = ""
m.task.top.onStartVideo = videoInfo
end if
end sub
sub pauseVideo()
m.task.top.onPauseVideo = {}
end sub
sub playVideo()
m.task.top.onPlayVideo = {}
end sub
sub seekVideo(offsetMs as longinteger)
m.task.top.onSeekVideo = {
offsetMs: offsetMs
}
end sub
sub changeAudioTrackById(trackId as string)
m.task.top.onChangeAudioTrackById = {
trackId: trackId
}
end sub
sub stopVideo(stopReason as dynamic)
m.task.top.onStopVideo = {
stopReason: stopReason
}
end sub
sub onEvent(eventInfo as object)
m.task.top.onEvent = eventInfo
end sub
sub onPresenceEvent(presenceEventInfo as object)
updateConnectedDevices(m.task, VZB().GetConnectedSenders())
m.task.top.onPresenceEvent = presenceEventInfo
end sub
