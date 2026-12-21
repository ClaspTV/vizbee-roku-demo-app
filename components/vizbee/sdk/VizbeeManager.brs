'********************************************************************
sub init()
m.videoPlayer = invalid
m.videoInfoCache = invalid
m.deferredStartEvent = invalid
m.repauseAfterSeek = invalid
m.didSetMonitorIntervals = false
m.hostAppFeatureFlags = {}
m.connectedDevices = []
m.top.observeField("shouldMonitorVideoNode", "setVideoNodeMonitoring")
m.top.observeField("rafCallbackData", "setRafCallbackData")
m.top.observeField("ssaiAdCallbackData", "setSSAIAdCallbackData")
m.top.observeField("isSignInInProgress", "onSignInStatusChange")
m.sdkTask = createObject("roSGNode", "VizbeeSDKTask")
m.sdkTask.observeField("onHostAppFeatureFlags", "onHostAppFeatureFlagsImpl")
m.sdkTask.observeField("onConnectedDevices", "onVizbeeConnectedDevices")
m.sdkTask.observeField("onConnectedDevices", "onConnectedDevicesChanged")
m.sdkTask.observeField("onStartVideo", "onStartVideoDefaultImpl")
m.sdkTask.observeField("onPauseVideo", "onVizbeePlaybackCommand")
m.sdkTask.observeField("onPlayVideo", "onVizbeePlaybackCommand")
m.sdkTask.observeField("onSeekVideo", "seekVideo")
m.sdkTask.observeField("onStopVideo", "onVizbeePlaybackCommand")
m.sdkTask.observeField("onChangeAudioTrackById", "changeAudioTrackById")
m.sdkTask.observeField("onFinishVideo", "finishVideo")
m.sdkTask.observeField("onEvent", "onEventImpl")
m.sdkTask.observeField("onPresenceEvent", "onPresenceEventImpl")
m.rrTask = createObject("roSGNode", "VizbeeRRTask")
m.rrTask.observeField("onRRCmdResponse", "rrCmdResponse")
m.vzbEventManager = CreateObject("roSGNode", "VizbeeEventManager")
m.vzbEventManager.observeField("eventInfo", "onEventDefaultImpl")
m.vizbeeStatusMonitor = CreateObject("roSGNode", "VizbeeVideoStatusMonitor")
m.vizbeeStatusMonitor.observeField("videoStatus", "onVizbeeMonitorStatus")
end sub
function initVizbeeSDK(vizbeeAppId as string, rokuLaunchParams as object, options = { isProduction: true } as object) as boolean
if not canInitVizbeeSDK(vizbeeAppId, rokuLaunchParams)
return false
end if
vzbLaunchParameter = rokuLaunchParams.vzb
if vzbLaunchParameter <> invalid and vzbLaunchParameter <> ""
m.top.wasAppLaunchedByVizbee = true
end if
m.sdkTask.sdkInitParams = getSDKTaskInput(vizbeeAppId, rokuLaunchParams, options)
m.sdkTask.control = "RUN"
return true
end function
function getHostAppFeatureFlags() as object
return m.hostAppFeatureFlags
end function
sub setActiveVideoNode(videoPlayer as object)
setActiveVideoNodeDefaultImpl(videoPlayer)
end sub
sub setActiveVideoNodeDefaultImpl(videoPlayer as object)
if videoPlayer = invalid then return
if m.videoPlayer <> invalid and m.videoPlayer.isSameNode(videoPlayer) then return
m.videoPlayer = videoPlayer
m.repauseAfterSeek = invalid
end sub
sub onVizbeeMonitorStatus(statusEvent as object)
status = statusEvent.getData()
if type(status) <> "roAssociativeArray" then return
retainPausedStateAfterSeek(status.state)
if m.sdkTask = invalid then return
status.vzbVideoInfo = getVideoInfoOncePerContent(m.vizbeeStatusMonitor.videoNode)
m.sdkTask.videoStatus = status
end sub
function getVideoInfoOncePerContent(videoNode as dynamic) as dynamic
if type(videoNode) <> "roSGNode" then return invalid
content = videoNode.content
if type(content) <> "roSGNode"
m.videoInfoCache = invalid
return invalid
end if
url = content.url
cache = m.videoInfoCache
if cache <> invalid and cache.content.isSameNode(content) and cache.url = url then return cache.videoInfo
m.videoInfoCache = invalid
videoInfo = getVideoInfo(videoNode)
if videoInfo <> invalid then m.videoInfoCache = { content: content, url: url, videoInfo: videoInfo }
return videoInfo
end function
sub setVideoNodeMonitoring(monitorEvent as object)
shouldMonitor = monitorEvent.getData()
m.videoInfoCache = invalid
if shouldMonitor then setActiveVideoNode(m.top.activeVideoNode)
setMonitorIntervals()
if shouldMonitor = true then m.vizbeeStatusMonitor.videoNode = m.top.activeVideoNode
m.vizbeeStatusMonitor.shouldMonitor = shouldMonitor = true
end sub
sub setRafCallbackData(rafCallbackEvent as object)
if m.sdkTask <> invalid
m.sdkTask.rafCallbackData = rafCallbackEvent.getData()
end if
end sub
sub setSSAIAdCallbackData(ssaiCallbackEvent as object)
ssaiAdCallbackData = ssaiCallbackEvent.getData()
if ssaiAdCallbackData = invalid
return
end if
adapterType = ssaiAdCallbackData.adapterType
adEventData = ssaiAdCallbackData.adEventData
if m.sdkTask <> invalid
m.sdkTask.ssaiAdCallbackData = {
adapterType: adapterType
adEventData: adEventData
}
end if
end sub
function registerForEvent(eventName as string, eventHandler as object) as void
m.vzbEventManager.callFunc("registerForEvent", eventName, eventHandler)
end function
function unregisterForEvent(eventName as string, eventHandler as object) as void
m.vzbEventManager.callFunc("unregisterForEvent", eventName, eventHandler)
end function
function sendEventWithName(eventName as string, eventData as object) as void
if m.sdkTask <> invalid
m.sdkTask.eventInfo = { eventName: eventName, eventData: eventData }
end if
end function
function logMetricsEvent(eventName as string, eventProperties as object) as void
if m.sdkTask <> invalid
m.sdkTask.metricsEventInfo = { name: eventName, properties: eventProperties }
end if
end function
function setCustomAttributesForMetrics(customAttributes as object) as void
if m.sdkTask <> invalid
m.sdkTask.customAttributesForMetrics = customAttributes
end if
end function
function getConnectedDevices() as object
return m.connectedDevices
end function
sub onConnectedDevicesChanged(connectedDevicesEvent as object)
end sub
sub onVizbeeConnectedDevices(connectedDevicesEvent as object)
connectedDevices = connectedDevicesEvent.getData()
if connectedDevices <> invalid
m.connectedDevices = connectedDevices
end if
setMonitorIntervals()
m.vizbeeStatusMonitor.hasSenders = m.connectedDevices <> invalid and m.connectedDevices.Count() > 0
end sub
sub setMonitorIntervals()
if m.didSetMonitorIntervals = true then return
if NOT m.global.hasField("VizbeeConfig") then return
config = m.global.VizbeeConfig
if type(config) <> "roAssociativeArray" then return
m.vizbeeStatusMonitor.intervalWithSendersMs = vizbee_videostate_sendIntervalMs(config.features, true)
m.vizbeeStatusMonitor.intervalWithNoSendersMs = vizbee_videostate_sendIntervalMs(config.features, false)
m.didSetMonitorIntervals = true
end sub
sub onStartVideoDefaultImpl(startEvent as object)
m.repauseAfterSeek = invalid
if m.top.isSignInInProgress = false
m.top.wasVideoStartedByVizbee = true
startVideo(startEvent)
else
m.deferredStartEvent = startEvent
end if
end sub
sub startVideo(startEvent as object)
vizbee_log("PROD", "WARNING!! VizbeeManager::startVideo() - startVideo method NOT implemented in your component class that extended this class")
end sub
sub onVizbeePlaybackCommand(commandEvent as object)
event = vizbeeCommandEventWithPlayer(commandEvent)
field = commandEvent.getField()
if field <> "onPauseVideo" then m.repauseAfterSeek = invalid
if field = "onPauseVideo"
pauseVideo(event)
else if field = "onPlayVideo"
playVideo(event)
else if field = "onStopVideo"
stopVideo(event)
end if
end sub
function vizbeeCommandEventWithPlayer(event as object) as object
data = {}
eventData = event.getData()
if vizbee_guards_isAA(eventData) then data.Append(eventData)
data.player = m.videoPlayer
return {
data        : data
field       : event.getField()
node        : event.getNode()
roSGNode    : event.getRoSGNode()
info        : event.getInfo()
getData     : vizbeeCommandEventGetData
getField    : vizbeeCommandEventGetField
getNode     : vizbeeCommandEventGetNode
getRoSGNode : vizbeeCommandEventGetRoSGNode
getInfo     : vizbeeCommandEventGetInfo
}
end function
function vizbeeCommandEventGetData() as dynamic
return m.data
end function
function vizbeeCommandEventGetField() as dynamic
return m.field
end function
function vizbeeCommandEventGetNode() as dynamic
return m.node
end function
function vizbeeCommandEventGetRoSGNode() as dynamic
return m.roSGNode
end function
function vizbeeCommandEventGetInfo() as dynamic
return m.info
end function
sub pauseVideo(pauseEvent as object)
pauseVideoDefaultImpl()
end sub
sub pauseVideoDefaultImpl()
if vizbee_rr_config_helper_is_enabled()
m.rrTask.rrCommand = "pause"
m.rrTask.control = "RUN"
else
if m.videoPlayer <> invalid
m.videoPlayer.control = "pause"
end if
end if
end sub
sub playVideo(playEvent as object)
playVideoDefaultImpl()
end sub
sub playVideoDefaultImpl()
if vizbee_rr_config_helper_is_enabled()
m.rrTask.rrCommand = "play"
m.rrTask.control = "RUN"
else
if m.videoPlayer <> invalid
m.videoPlayer.control = "resume"
end if
end if
end sub
sub seekVideo(seekEvent as object)
seekVideoDefaultImpl(seekEvent)
end sub
sub seekVideoDefaultImpl(seekEvent as object)
seekParams = seekEvent.getData()
if type(seekParams) <> "roAssociativeArray" then return
offsetMs = seekParams.offsetMs
if m.videoPlayer = invalid or NOT vizbee_guards_isNumber(offsetMs) then return
ssaiOffsetMs = getSSAIOffsetMs()
seekToMs = offsetMs + ssaiOffsetMs
m.repauseAfterSeek = invalid
if m.videoPlayer.state = "paused"
m.repauseAfterSeek = { sawBuffering: false, didPause: false, atSecs: UpTime(0) }
end if
m.videoPlayer.seek = cint(seekToMs / 1000)
end sub
function getSSAIOffsetMs() as integer
if m.videoPlayer = invalid then return 0
if NOT m.videoPlayer.hasField("vzbSSAIContentPositionMs") then return 0
contentPosMs = m.videoPlayer.vzbSSAIContentPositionMs
if contentPosMs = invalid or contentPosMs < 0 then return 0
ssaiOffsetMs = cint(m.videoPlayer.position * 1000) - contentPosMs
if ssaiOffsetMs < 0 then ssaiOffsetMs = 0
return ssaiOffsetMs
end function
sub changeAudioTrackById(audioTrackChangeEvent as object)
audioTrackChangeParams = audioTrackChangeEvent.getData()
if type(audioTrackChangeParams) <> "roAssociativeArray" then return
trackId = audioTrackChangeParams.trackId
if m.videoPlayer = invalid or NOT vizbee_guards_isNonEmptyString(trackId) then return
m.videoPlayer.audioTrack = trackId
end sub
sub setPreferredAudioLanguage(language as dynamic)
if NOT vizbee_guards_isString(language) then return
if m.sdkTask <> invalid
m.sdkTask.preferredAudioLanguage = language
end if
if m.videoPlayer <> invalid and (m.videoPlayer.state = "playing" or m.videoPlayer.state = "paused")
changeAudioTrackByLanguage(language)
end if
end sub
function getPreferredAudioLanguage() as string
if m.sdkTask <> invalid and m.sdkTask.preferredAudioLanguage <> invalid
return m.sdkTask.preferredAudioLanguage
end if
return ""
end function
sub changeAudioTrackByLanguage(language as string)
if m.videoPlayer = invalid or language = invalid then return
availableAudioTracks = m.videoPlayer.availableAudioTracks
if type(availableAudioTracks) <> "roArray" then return
for each audioTrack in availableAudioTracks
if type(audioTrack) = "roAssociativeArray" and audioTrack.language = language
m.videoPlayer.audioTrack = audioTrack.track
return
end if
end for
end sub
sub stopVideo(stopEvent as object)
stopVideoDefaultImpl()
end sub
sub stopVideoDefaultImpl()
if vizbee_rr_config_helper_is_enabled()
m.rrTask.rrCommand = "back"
m.rrTask.control = "RUN"
else
if m.videoPlayer <> invalid
m.videoPlayer.control = "stop"
end if
end if
end sub
sub finishVideo(finishEvent as object)
m.top.wasVideoStartedByVizbee = false
end sub
function getVideoInfo(sgVideoNode as object) as dynamic
content = sgVideoNode.content
if content = invalid
return invalid
end if
videoInfo = {
guid: ""
isLive : false
}
if content.id <> invalid
videoInfo.guid = content.id.toStr()
end if
if (content.live = true)
videoInfo.isLive = true
end if
videoInfo.title = content.title
videoInfo.subtitle = content.subtitle
videoInfo.imgurl = getPosterURL(content)
return videoInfo
end function
sub onEventImpl(event as object)
eventInfo = event.getData()
if eventInfo <> invalid AND eventInfo.type <> invalid AND eventInfo.data <> invalid
m.vzbEventManager.callFunc("onEvent", eventInfo)
end if
end sub
sub onEventDefaultImpl(event as object)
eventInfo = event.getData()
if eventInfo <> invalid AND eventInfo.type <> invalid AND eventInfo.data <> invalid
eventType = LCase(eventInfo.type)
if eventType = "tv.vizbee.homesso.signin" or eventType = "tv.vizbee.homesign.signin"
onSigninEvent(eventInfo.data.authInfo)
end if
end if
onEvent(event)
end sub
sub onEvent(event as object)
end sub
sub onSigninEvent(signinInfo as object)
if signinInfo = invalid
return
end if
welcomePopover = invalid
scene = m.top.getScene()
if scene <> invalid
welcomePopover = scene.findNode("vizbeeWelcomePopover")
end if
if welcomePopover = invalid
return
end if
username = ""
if vizbee_guards_isNonEmptyString(signinInfo.userFullName)
username = signinInfo.userFullName
else if vizbee_guards_isNonEmptyString(signinInfo.userLogin)
username = signinInfo.userLogin
end if
if username <> ""
welcomePopover.callFunc("show", username)
end if
end sub
sub onPresenceEventImpl(event as object)
eventInfo = event.getData()
if eventInfo <> invalid AND eventInfo.event <> invalid AND eventInfo.device <> invalid
onPresenceEvent(event)
end if
end sub
sub onPresenceEvent(event as object)
end sub
sub sendVideoStopWithReason(reason as string, additionalInfo=invalid as dynamic)
m.sdkTask.videoStopReasonInfo = {
reason: reason
additionalInfo: additionalInfo
}
end sub
sub onSignInStatusChange()
if m.top.isSignInInProgress = false and m.deferredStartEvent <> invalid
onStartVideoDefaultImpl(m.deferredStartEvent)
m.deferredStartEvent = invalid
end if
end sub
sub onHostAppFeatureFlagsImpl(event as object)
eventInfo = event.getData()
if eventInfo <> invalid
m.hostAppFeatureFlags = eventInfo
end if
end sub
sub rrCmdResponse(rrCmdResponseEvent as object)
m.rrTask.control = "STOP"
end sub
function canInitVizbeeSDK(vizbeeAppId as string, rokuLaunchParams as object) as boolean
if vizbeeAppId = invalid or vizbeeAppId = ""
vizbee_log("PROD", "WARNING! VizbeeManager::canInitVizbeeSDK() - vizbee AppID not provided")
return false
end if
if rokuLaunchParams = invalid
vizbee_log("PROD", "WARNING! VizbeeManager::canInitVizbeeSDK() - rokuLaunchParams not provided")
return false
end if
return true
end function
function getSDKTaskInput(vizbeeAppId as string, rokuLaunchParams as object, options as object) as object
taskInput = {
appId: vizbeeAppId
rokuLaunchParams: rokuLaunchParams
options: options
}
if options <> invalid and options.isProduction = invalid
options.isProduction = true
end if
if options = invalid
options = {
isProduction: true
}
end if
return taskInput
end function
function getPosterURL(content as dynamic) as string
poster_url = ""
if invalid = content
return poster_url
end if
if vizbee_guards_isNonEmptyString(content.sdPosterUrl)
poster_url = content.sdPosterUrl
else if vizbee_guards_isNonEmptyString(content.hdPosterUrl)
poster_url = content.hdPosterUrl
else if vizbee_guards_isNonEmptyString(content.fhdPosterUrl)
poster_url = content.fhdPosterUrl
end if
return poster_url
end function
sub sendStartVideoFailure(failureInfo as Object)
if validateStartVideoFailureInfo(failureInfo)
m.sdkTask.startVideoFailureInfo = failureInfo
else
end if
end sub
function validateStartVideoFailureInfo(failureInfo as dynamic) as boolean
return failureInfo <> invalid and failureInfo.message <> invalid
end function
sub retainPausedStateAfterSeek(state as dynamic)
repause = m.repauseAfterSeek
if repause = invalid then return
if state = "buffering"
repause.sawBuffering = true
else if state = "playing"
if NOT repause.didPause and UpTime(0) - repause.atSecs < 10
repause.didPause = true
pauseVideoDefaultImpl()
else
m.repauseAfterSeek = invalid
end if
else if state = "paused"
if repause.didPause or repause.sawBuffering then m.repauseAfterSeek = invalid
else
m.repauseAfterSeek = invalid
end if
end sub
