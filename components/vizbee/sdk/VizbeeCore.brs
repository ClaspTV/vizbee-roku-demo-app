'********************************************************************
'**  Vizbee Screen SDK
'**  Copyright (c) 2014-2015 Vizbee Inc.
'**  All Rights Reserved.
'**  Lightly obfuscated for your reading pleasure.
'********************************************************************
function VZB()
this = m.vizbeeScreenInstance
if (this = invalid)
this_config = vizbee_config()
this_options = vizbee_options()
this = {
GetOptions          : vizbee_get_options
SendStartVideoFailure: vizbee_send_start_video_failure
SendVideoStopWithReason: vizbee_send_video_stop_with_reason
GetConnectedSenders: vizbee_get_connected_senders
Init                : vizbee_init
InitAsync           : vizbee_init_async
Start               : vizbee_start
StartAsync          : vizbee_start_async
MonitorScreen       : vizbee_monitor_screen
ForceMonitorScreen  : vizbee_force_monitor_screen
MonitorVideoStatus  : vizbee_monitor_video_status
IsVideoIdle         : vizbee_is_video_idle
onRafCallbackData   : vizbee_on_raf_callback_data
onSSAIAdCallbackData: vizbee_on_ssai_ad_callback_data
onPreferredAudioLanguageChange: vizbee_on_preferred_audio_language_change
onEventInfo         : vizbee_on_event_info
logEvent            : vizbee_log_metrics_event
isLaunchedWithVizbee : false
vizbeeLaunchServiceType : "UNKNOWN"
deferredStartEnabled : false
GetHostAppFeatureFlags  : vizbee_get_host_app_feature_flags
Log                 : vizbee_log
MonitorCommon       : vizbee_monitor_common
InitCommon          : vizbee_init_common
InitPostConfig      : vizbee_init_post_config
config              : this_config
options             : this_options
appID               : invalid
appAdapter          : invalid
appProxy            : invalid
metrics             : invalid
preferredAudioLanguage: ""
}
m.vizbeeScreenInstance = this
if (m.global <> invalid)
m.global.addFields( {vizbee: this} )
end if
m.AddReplace("VizbeeStatus", "INACTIVE")
end if
return this
end function
function vizbee_get_options() as Dynamic
return m.options
end function
function vizbee_send_start_video_failure(startVideoFailureInfo as Object) as dynamic
if(m.appProxy = invalid) then
return false
end if
if(m.appProxy.syncController = invalid) then
return false
end if
return m.appProxy.syncController.HandleStartVideoFailure(startVideoFailureInfo)
end function
function vizbee_send_video_stop_with_reason(videoStopInfo as Object) as dynamic
if(m.appProxy = invalid) then
return false
end if
if(m.appProxy.syncController = invalid) then
return false
end if
return m.appProxy.syncController.HandleVideoStopWithReason(videoStopInfo)
end function
function vizbee_get_connected_senders() as Object
if (m.appProxy = invalid)
vizbee_log("PROD", "GetConnectedSenders - invalid appProxy")
return []
end if
if (m.appProxy.syncController = invalid)
vizbee_log("PROD", "GetConnectedSenders - invalid syncController.")
return []
end if
return m.appProxy.syncController.connectedSenders
end function
function vizbee_start(appID as String, appAdapter as Object) as Dynamic
m.Init(appID, appAdapter, m.options.isProduction, m.options.launchParameters, m.options.configServiceHostProxy)
end function
function vizbee_start_async(appID as String, appAdapter as Object, port = invalid) as Dynamic
m.InitAsync(appID, appAdapter, m.options.isProduction, m.options.launchParameters, port, m.options.configServiceHostProxy)
end function
function vizbee_init(appID as String, appAdapter as Object, isProduction=true as Boolean, args = invalid, configServiceHostProxy = invalid) as Dynamic
if (NOT m.InitCommon(appID, appAdapter, isProduction, args)) then
return false
end if
config = m.config.Get(appID, isProduction, false, configServiceHostProxy)
m.InitPostConfig()
end function
function vizbee_init_async(appID as String, appAdapter as Object, isProduction=true as Boolean, args = invalid,  port = invalid, configServiceHostProxy = invalid) as Dynamic
if (NOT m.InitCommon(appID, appAdapter, isProduction, args)) then
return false
end if
if (NOT type(port) = "roMessagePort")
vizbee_log("PROD", "Invalid port. Stopping initialization.")
end if
config = m.config.Get(appID, isProduction, true, configServiceHostProxy, port, vizbee_init_post_config)
end function
function vizbee_init_common(appID as String, appAdapter as Object, isProduction as Boolean, args as Object) as Dynamic
if (NOT type(appAdapter) = "roAssociativeArray")
vizbee_log("PROD", "Invalid appAdapter. Stopping initialization.")
return false
end if
if (NOT type(appAdapter.startVideo) = "roFunction")
vizbee_log("PROD", "Invalid startVideo in appAdapter. Stopping initialization.")
return false
end if
if ((args <> invalid) AND (NOT type(args) = "roAssociativeArray"))
vizbee_log("PROD", "Invalid launch arguments. Stopping initialization.")
return false
end if
if (isProduction <> invalid) then
if (NOT vizbee_guards_isBoolean(isProduction)) then
vizbee_log("PROD", "Invalid isProduction flag -- expected boolean. Stopping initialization.")
return false
end if
end if
if (m.config.isActive)
vizbee_log("PROD", "Duplicate Init call, Vizbee SDK is already initialized.")
return false
end if
m.appID = appID
m.appAdapter = appAdapter
m.options.isProduction = isProduction
m.options.launchParameters = args
if ((args <> invalid) AND (args.source <> invalid))
if ((args.source = "external-control") OR (args.source = "dial"))
m.isLaunchedWithVizbee = true
if (args.source = "dial")
m.vizbeeLaunchServiceType = "dial"
else
m.vizbeeLaunchServiceType = "ecp"
end if
if (m.global <> invalid)
m.global.addFields( {vizbee: m} )
end if
end if
end if
return true
end function
function vizbee_init_post_config()
vzbSingleton = VZB()
if (vzbSingleton.config.isActive)
vzbSingleton.appProxy = vizbee_app_proxy(vzbSingleton.appID, vzbSingleton.appAdapter)
vzbSingleton.metrics = vizbee_metrics(vzbSingleton.config, vzbSingleton.options)
vzbSingleton.metrics.trackScreenLaunched()
end if
end function
function vizbee_get_host_app_feature_flags()
hostAppFeatureFlags = {}
if (NOT m.config.isActive)
vizbee_log("PROD", "GetHostAppFeatureFlags - config not active yet.")
return hostAppFeatureFlags
end if
if m.config.properties <> invalid AND m.config.properties.hostApp <> invalid
hostAppFeatureFlags = m.config.properties.hostApp
end if
return hostAppFeatureFlags
end function
function vizbee_monitor_common(msg=invalid as Object, port=invalid as Object, state="SCREEN" as String, screenid="default" as String, isHomeScreen=false as Boolean) as Boolean
if (NOT type(port) = "roMessagePort")
vizbee_log("PROD", "Invalid port in MonitorScreen API")
return false
end if
if (msg <> invalid) AND (type(msg) = "roUrlEvent")
m.config.CheckForConfigResponse(msg, port, state, screenid)
end if
if (m.appProxy = invalid)
return false
end if
if (NOT m.config.isActive)
return false
end if
m.appProxy.UpdateStateAndPort(state, screenid, "", "", port, isHomeScreen)
return true
end function
function vizbee_force_monitor_screen(port=invalid as Object, screenid="default" as String, isHomeScreen=false as Boolean)
m.appProxy.currScreen = ""
m.MonitorCommon(invalid, port, "SCREEN", screenid, isHomeScreen)
end function
function vizbee_monitor_screen(msg=invalid as Object, port=invalid as Object, screenid="default" as String, isHomeScreen=false as Boolean) as Boolean
vizbee_metrics_sender_pump_if_any()
if (NOT m.MonitorCommon(msg, port, "SCREEN", screenid, isHomeScreen))
return false
end if
if m.deferredStartEnabled and m.appProxy.deferredStart
if m.appProxy.IsFirstScreen(screenid)
m.appProxy.deferredStart = false
videoState = {
state : "unknown"
id : "unknown"
isLive : false
enableTrickPlay : true
posms : -1
durms : -1
}
videoState.state = "RESET"
videoState.id = m.appProxy.deferredVideoID
m.appProxy.syncController.state.UpdateVideo(videoState)
m.appProxy.adapter.startVideo(m.appProxy.deferredVideoID, m.appProxy.deferredVideoTime, m.appProxy.deferredVideoUrl)
return false
else
return true
end if
end if
breakLoop = false
if (msg <> invalid)
if (type(msg) = "roUrlEvent")
breakLoop = m.appProxy.syncController.HandleChannelEvent(msg)
if (NOT m.appProxy.helloSent)
m.appProxy.helloSent = true
m.appProxy.syncController.SendHello()
end if
end if
end if
return breakLoop
end function
function vizbee_monitor_video_status(status)
if (m.appProxy = invalid)
return false
end if
if (NOT m.config.isActive)
return false
end if
m.appProxy.syncController.HandleVideoStatus(status)
end function
function vizbee_is_video_idle() as Boolean
if (m.appProxy = invalid) then return true
if (m.appProxy.syncController = invalid) then return true
state = m.appProxy.syncController.state
if (state = invalid) then return true
return NOT state.DidGetVideoUpdateFromPlayer()
end function
function vizbee_on_preferred_audio_language_change(preferredAudioLanguage as String) as Boolean
if (m.appProxy = invalid)
vizbee_log("PROD", "onPreferredAudioLanguageChange - invalid appAdapter. Vizbee SDK was not initialized correctly.")
return false
end if
m.preferredAudioLanguage = preferredAudioLanguage
return true
end function
function vizbee_log_metrics_event(eventName as String, eventProperties as Object) as Boolean
if (m.metrics = invalid)
vizbee_log("PROD", "Metrics not initialized yet.")
return false
end if
m.metrics.LogEvent(eventName, eventProperties)
return true
end function
function vizbee_app_proxy(id, adapter)
this = {
id                : id
adapter           : adapter
currState         : "SCREEN"
currScreen        : ""
currAd            : ""
currVideo         : ""
currPort          : ""
firstScreenSet    : false
firstScreen       : ""
helloSent         : false
UpdateStateAndPort    : vizbee_app_proxy_update_state_and_port
UpdateStateForRAFAd   : vizbee_app_proxy_update_state_for_RAF_ad
IsFirstScreen         : vizbee_app_proxy_is_first_screen
StartVideo              : vizbee_app_proxy_start_video
PauseVideo              : vizbee_app_proxy_pause_video
PlayVideo               : vizbee_app_proxy_play_video
StopVideo               : vizbee_app_proxy_stop_video
Seek                    : vizbee_app_proxy_seek
changeAudioTrackById    : vizbee_app_proxy_change_audio_track_by_id
SetAudioTrack           : vizbee_app_proxy_set_audio_track
OnEvent            : vizbee_app_proxy_on_event
OnPresenceEvent   : vizbee_app_proxy_on_presence_event
deferredVideoID    : ""
deferredVideoTime  : ""
deferredVideoUrl   : ""
deferredStart      : false
syncController     : vizbee_sync_controller()
rrSend      : vizbee_rr_controller_send
isRREnabled    : vizbee_rr_config_helper_is_enabled
}
this.syncController.SetAppProxy(this)
return this
end function
function vizbee_app_proxy_start_video(videoinfo) as Boolean
m.syncController.state.lastVideoIDFromSync = videoinfo.guid
breakWaitLoop = false
isHome = false
if m.adapter.gotoHome <> invalid and type(m.adapter.gotoHome) = "roFunction"
m.adapter.gotoHome()
isHome = true
end if
if ((not VZB().deferredStartEnabled) or (isHome or (m.currState = "SCREEN" AND m.firstScreenSet AND m.currScreen = m.firstScreen)))
videoState = {
state : "unknown"
id : "unknown"
isLive : false
enableTrickPlay : true
posms : -1
durms : -1
customStreamInfo: invalid
customMetadata: invalid
}
videoState.state = "SELECTED"
videoState.id = videoinfo.guid
videoState.isLive = videoinfo.isLive
videoState.title = videoinfo.title
videoState.subtitle = videoinfo.subtitle
videoState.imgurl = videoinfo.imgurl
videoState.deeplink = videoinfo.deeplink
videoState.customStreamInfo = videoinfo.customStreamInfo
videoState.customMetadata = videoinfo.customMetadata
m.syncController.state.UpdateVideo(videoState)
m.rrSend("wakeup")
m.adapter.startVideo(videoinfo)
breakWaitLoop = false
else
m.deferredVideoID = videoinfo.guid
m.deferredVideoTime = videoinfo.startTime
m.deferredVideoUrl = videoinfo.url
m.deferredStart = true
breakWaitLoop = true
end if
return breakWaitLoop
end function
function vizbee_app_proxy_pause_video() as Boolean
if m.adapter.pauseVideo <> invalid and type(m.adapter.pauseVideo) = "roFunction"
m.adapter.pauseVideo()
return true
end if
if m.isRREnabled()
m.rrSend("pause")
return true
end if
return false
end function
function vizbee_app_proxy_play_video() as Boolean
if m.adapter.playVideo <> invalid and type(m.adapter.playVideo) = "roFunction"
m.adapter.playVideo()
return true
end if
if m.isRREnabled()
m.rrSend("play")
return true
end if
return false
end function
function vizbee_app_proxy_stop_video(reason = "stop_reason_unknown") as Boolean
if m.adapter.stopVideo <> invalid and type(m.adapter.stopVideo) = "roFunction"
m.adapter.stopVideo(reason)
return true
end if
if m.isRREnabled()
m.rrSend("back")
return true
end if
return false
end function
function vizbee_app_proxy_seek(offsetMs) as Boolean
if m.adapter.seekVideoSegment <> invalid and type(m.adapter.seekVideoSegment) = "roFunction"
m.adapter.seekVideoSegment(offsetMs)
return true
end if
return false
end function
function vizbee_app_proxy_change_audio_track_by_id(trackId) as Boolean
trackUtil = m.syncController.trackUtil
if trackUtil = invalid then return false
originalTrackId = trackUtil.getOriginalTrackId(trackUtil.VizbeeRokuTrackType().AUDIO, trackId)
return m.SetAudioTrack(originalTrackId)
end function
function vizbee_app_proxy_set_audio_track(originalTrackId) as Boolean
if type(originalTrackId) <> "String" and type(originalTrackId) <> "roString" then return false
if originalTrackId = ""
return false
end if
if m.adapter.changeAudioTrackById <> invalid and type(m.adapter.changeAudioTrackById) = "roFunction"
m.adapter.changeAudioTrackById(originalTrackId)
return true
end if
return false
end function
function vizbee_app_proxy_on_event(einfo = invalid) as Boolean
if m.adapter.onEvent <> invalid and type(m.adapter.onEvent) = "roFunction" and einfo <> invalid
m.adapter.onEvent(einfo)
end if
return true
end function
function vizbee_app_proxy_on_presence_event(presenceEvent = invalid) as Boolean
if m.adapter.OnPresenceEvent <> invalid and type(m.adapter.OnPresenceEvent) = "roFunction" and presenceEvent <> invalid
m.adapter.OnPresenceEvent(presenceEvent)
end if
return true
end function
function vizbee_app_proxy_update_state_for_RAF_ad(ad)
m.syncController.comm.pubnub.CheckPubRequests()
if (m.currState <> "AD" OR m.currAd <> ad) then
m.syncController.HandleAppEvent("SESSION_UPDATE", "AD", ad)
m.currState = "AD"
m.currAd = ad
m.currScreen = ""
m.currVideo = ""
end if
end function
function vizbee_app_proxy_update_state_and_port(state, screen, video, ad, port, isFirstScreen)
pubnub = m.syncController.comm.pubnub
if (pubnub.pubRequests.Count() > 0) then pubnub.CheckPubRequests()
portChanged = false
if (state = "SCREEN")
if (m.currState = "SCREEN" AND m.currScreen = screen)
portChanged = false
else
if not m.firstScreenSet AND isFirstScreen
m.firstScreen = screen
m.firstScreenSet = true
end if
if (m.currState = "VIDEO")
if ((m.syncController.state.video.po <> -1) AND ((m.syncController.state.video.po + 5000) > m.syncController.state.video.du))
m.syncController.HandleVideoEvent("FINISHED")
else
m.syncController.HandleVideoEvent("INTERRUPTED")
end if
end if
if(m.currState <> "VIDEO" and m.currState <> "AD") then
m.syncController.HandleAppEvent("SESSION_UPDATE", "APP", "")
end if
if (type(m.currPort) <> "roMessagePort")
portChanged = true
else
portChanged = false
end if
m.currState = "SCREEN"
m.currScreen = screen
m.currPort = port
m.currVideo = ""
m.currAd = ""
end if
else if (state = "AD")
if (m.currState = "AD" AND m.currAd = ad)
portChanged = false
else
m.syncController.HandleAppEvent("SESSION_UPDATE", "AD", ad)
m.currState = "AD"
m.currAd = ad
m.currPort = port
m.currScreen = ""
m.currVideo = ""
portChanged = true
end if
else if (state = "VIDEO")
if (m.currState = "VIDEO" AND m.currVideo = video)
portChanged = false
else
m.syncController.HandleAppEvent("SESSION_UPDATE", "VIDEO", video)
m.currState = "VIDEO"
m.currVideo = video
m.currPort = port
m.currScreen = ""
m.currAd = ""
portChanged = true
end if
end if
if (portChanged)
end if
if (portChanged OR NOT pubnub.isSubscribed)
m.syncController.HandleAppEvent("PORT_UPDATE", portChanged, m.currPort)
end if
end function
function vizbee_app_proxy_is_first_screen(screen) as Boolean
if m.firstScreenSet
if screen = m.firstScreen
return true
end if
end if
return false
end function
function vizbee_config()
this = {
Get                     : vizbee_config_get
CheckForConfigResponse  : vizbee_config_check_for_config_response
isActive                : false
properties              : invalid
HandleConfigResponse    : vizbee_config_handle_config_response
GetURL                  : vizbee_config_get_url
AddSDKVersion           : vizbee_config_add_sdk_version
AddAppInfo              : vizbee_config_add_app_info
AddDeviceInfo           : vizbee_config_add_device_info
EnrichSyncInfo          : vizbee_config_enrich_sync_info
Activate                : vizbee_config_activate
PostProcess             : vizbee_config_post_process
configRequest       : invalid
configPortId        : ""
configCallback      : invalid
appID               : invalid
}
return this
end function
function vizbee_config_get(appID as String, isProduction = true, async = false, configServiceHostProxy = invalid, port = invalid, callback = invalid) as Dynamic
m.appID = appID
url = m.GetURL(appID, isProduction, configServiceHostProxy)
request = CreateObject("roUrlTransfer")
request.SetUrl(url)
if ((async) AND (port <> invalid) AND (callback <> invalid))
m.configCallback = callback
m.configRequest = vizbee_http_prepareRequest(request)
m.configRequest.SetPort(port)
timeout = 10
m.configRequest.SetMinimumTransferRate(1,timeout)
m.configRequest.AsyncGetToString()
return {}
else
timeout = 10000
response = vizbee_http_get(request, timeout)
apiconfig =  m.HandleConfigResponse(response)
apideviceconfig = m.PostProcess(apiconfig)
return apideviceconfig
end if
end function
function vizbee_config_handle_config_response(response)
error = (response = invalid) OR (response.data = invalid)
error = error OR (response.data.items = invalid) OR (response.data.items[0] = invalid)
error = error OR (response.error <> invalid)
error = error OR (response.data.items[0].channelKeys = invalid) OR (response.data.items[0].channelKeys.pub_key = invalid) OR (response.data.items[0].channelKeys.sub_key = invalid)
if (error AND (response <> invalid) AND (response.error <> invalid))
vizbee_store_clear("config", vizbee_constants().REGISTRY_SECTION.CONFIG)
vizbee_log("PROD", "Config disabled. Stopping initialization.", { error: response.error })
return invalid
end if
if (error)
vizbee_log("PROD", "AppConfig fetch error, using cached config (if any).")
return vizbee_store_getConfig()
end if
appconfig = response.data.items[0]
if (response.externalIpAddress <> invalid)
appconfig.externalIpAddress = response.externalIpAddress
end if
vizbee_store_set("config", FormatJson(appconfig), vizbee_constants().REGISTRY_SECTION.CONFIG)
return appconfig
end function
function vizbee_config_check_for_config_response(msg, port, state, id = "")
if (m.configRequest = invalid) then return false
newportid = state + id
if (newportid <> m.configPortId)
m.configPortId = newportid
m.configRequest.SetMessagePort(port)
end if
if (msg.GetSourceIdentity() <> m.configRequest.GetIdentity()) then return false
m.configRequest.AsyncCancel()
m.configRequest = invalid
response = invalid
if (msg.GetResponseCode() <> 500)
response = msg.GetString()
end if
if (response = "")
response = invalid
end if
if (response <> invalid)
response = ParseJSON(response)
end if
apiconfig = m.HandleConfigResponse(response)
apideviceconfig = m.PostProcess(apiconfig)
if (m.configCallback <> invalid)
m.configCallback()
m.configCallback = invalid
end if
return apideviceconfig
end function
function vizbee_config_get_url(appID as String, isProduction = true, configServiceHostProxy = invalid) as Dynamic
prodHost = "config.claspws.tv"
if(configServiceHostProxy <> invalid)
prodHost = configServiceHostProxy
end if
stagingHost = "staging-config.claspws.tv"
productionURL = "https://" + prodHost + "/api/v2/"
stagingURL = "https://" + stagingHost + "/api/v2/"
if (isProduction)
url = productionURL
else
url = stagingURL
end if
url = url + "apps/" + appID
url = url + "/screen/roku"
url = url + "?seed=" + Rnd(10000).ToStr()
return url
end function
function vizbee_config_add_sdk_version(config) as Dynamic
if (config = invalid) then return invalid
config.sdkVersion = "4.6.0"
return config
end function
function vizbee_config_add_app_info(config) as Dynamic
if (config = invalid) then return invalid
config.appLaunchTime = vizbee_metrics_utils_get_timestamp()
config.appID = m.appID
config.appVersion = CreateObject("roAppInfo").GetVersion()
return config
end function
function vizbee_config_add_device_info(apiconfig) as Dynamic
if (apiconfig = invalid) then return invalid
config = apiconfig
di = CreateObject("roDeviceInfo")
osVersion = di.GetOSVersion()
config.deviceID                         = "roku:" + di.GetRIDA()
config.idfv                             = LCase(di.GetChannelClientId())
config.serialNumber                     = invalid
config.friendlyName                     = di.GetFriendlyName()
config.macAddress                       = "unknown"
vizbeeRokuUtil                          = vizbee_roku_util_constructor()
config.deviceOSVersion                  = vizbeeRokuUtil.GetRokuOSVersion()
config.connectionType                   = vizbeeRokuUtil.GetRokuConnectionType()
config.internalIpAddress                = vizbeeRokuUtil.GetRokuInternalIPAddress()
config.ipv6AddressesFromPlatform        = vizbeeRokuUtil.GetRokuIPv6AddressesFromPlatform()
config.ssid                             = vizbeeRokuUtil.GetRokuSSID()
config.adID                             = di.GetRIDA()
config.limitAdTracking                  = di.IsRIDADisabled()
config.deviceModelName                  = di.GetModel()
config.deviceModelDisplayName           = di.GetModelDisplayName()
config.deviceModelType                  = di.GetModelType()
config.deviceMake                       = vizbeeRokuUtil.GetRokuMake()
return config
end function
function vizbee_config_enrich_sync_info(config) as Dynamic
if (config = invalid) then return invalid
if (config.syncInfo = invalid) then
config.syncInfo = vizbee_config_get_default_sync_info()
end if
channelInfo = config.syncInfo.channel
if(channelInfo <> invalid AND channelInfo.type <> invalid AND LCase(channelInfo.type) = "pubnub" AND channelInfo.options <> invalid AND channelInfo.options.id <> invalid) then
deviceID = LCase(channelInfo.options.id)
if (config.serialNumber <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "serial_number")) then deviceID = deviceID.Replace("serial_number", config.serialNumber)
if (config.externalIpAddress <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "ext_ip")) then deviceID = deviceID.Replace("ext_ip", config.externalIpAddress)
if (config.internalIpAddress <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "int_ip")) then deviceID = deviceID.Replace("int_ip", config.internalIpAddress)
if (config.friendlyName <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "friendly_name")) then deviceID = deviceID.Replace("friendly_name", config.friendlyName)
if (config.macAddress <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "mac_address")) then deviceID = deviceID.Replace("mac_address", config.macAddress)
if (config.adID <> invalid AND vizbee_config_check_key_exists_in_device_id(deviceID, "idfa")) then deviceID = deviceID.Replace("idfa", config.adID)
config.syncInfo.channel.options.id = deviceID
end if
return config
end function
function vizbee_config_get_default_sync_info() as Dynamic
defaultSyncInfo = {
channel: {
type: "pubnub"
options: {
id: "ext_ip:int_ip"
}
}
}
return defaultSyncInfo
end function
function vizbee_config_check_key_exists_in_device_id(deviceID, key) as Boolean
return vizbee_collection_contains(deviceID.Split(":"), key)
end function
function vizbee_config_activate(apideviceconfig)
if (apideviceconfig =invalid) then
GetGlobalAA().AddReplace("VizbeeStatus", "INACTIVE")
return invalid
end if
GetGlobalAA().AddReplace("VizbeeConfig", apideviceconfig)
GetGlobalAA().AddReplace("VizbeeStatus", "ACTIVE")
m.isActive = true
m.properties = apideviceconfig
end function
function vizbee_config_post_process(apiconfig) as Dynamic
apiconfig = m.AddSDKVersion(apiconfig)
appinfoconfig = m.AddAppInfo(apiconfig)
apideviceconfig = m.AddDeviceInfo(appinfoconfig)
apisyncconfig = m.EnrichSyncInfo(apideviceconfig)
m.Activate(apisyncconfig)
return apisyncconfig
end function
'********************************************************************
'**  Vizbee Constants
'********************************************************************
function vizbee_constants()
this = {
REGISTRY_SECTION: {
CONFIG: "VizbeeConfig"
IDS: "VizbeeIds"
}
}
return this
end function
'********************************************************************
'**  Vizbee Elapsed Playtime Tracker
'********************************************************************
function vizbee_elapsed_playtime_tracker()
this = {
reset           :  vizbee_elapsed_playtime_tracker_reset
setPlaying      :  vizbee_elapsed_playtime_tracker_set_playing
setNotPlaying   :  vizbee_elapsed_playtime_tracker_set_not_playing
elapsedPlayTime :  0
isPlaying       :  false
lastUpdateTime  :  CreateObject("roTimespan")
}
return this
end function
function vizbee_elapsed_playtime_tracker_reset()
m.isPlaying = false
m.elapsedPlayTime = 0
m.lastUpdateTime.mark()
end function
function vizbee_elapsed_playtime_tracker_set_playing()
if (m.isPlaying = true)
m.elapsedPlayTime = m.elapsedPlayTime + m.lastUpdateTime.TotalMilliseconds()
end if
m.isPlaying = true
m.lastUpdateTime.mark()
end function
function vizbee_elapsed_playtime_tracker_set_not_playing()
m.isPlaying = false
m.lastUpdateTime.mark()
end function
function vizbee_on_event_info(eventInfo as dynamic) as boolean
if eventInfo = invalid
return false
end if
if(m.appProxy = invalid) then
return false
end if
if(m.appProxy.syncController = invalid) then
return false
end if
return m.appProxy.syncController.HandleOnEvent(eventInfo)
end function
'********************************************************************
'**  Vizbee Options
'********************************************************************
function vizbee_options()
this = {
SetProduction       : vizbee_options_set_production
SetStaging          : vizbee_options_set_staging
SetLaunchParameters : vizbee_options_set_launch_parameters
SetCustomAttributesForMetrics : vizbee_options_set_custom_attributes_for_metrics
SetConfigServiceHostProxy  : vizbee_options_set_config_host_proxy
isProduction        : true
launchParameters    : invalid
customAttributes    : invalid
configServiceHostProxy     : invalid
}
return this
end function
function vizbee_options_set_production() as Dynamic
m.isProduction = true
return m
end function
function vizbee_options_set_staging() as Dynamic
m.isProduction = false
return m
end function
function vizbee_options_set_launch_parameters(args=invalid as Object) as Dynamic
m.launchParameters = args
return m
end function
function vizbee_options_set_custom_attributes_for_metrics(attrs=invalid as Object) as Dynamic
if attrs <> invalid
if m.customAttributes = invalid
m.customAttributes = attrs
else
for each attrKey in attrs
m.customAttributes[attrKey] = attrs[attrKey]
end for
end if
end if
return m
end function
function vizbee_options_set_config_host_proxy(configServiceProxyHost=invalid as Dynamic) as Dynamic
m.configServiceHostProxy = configServiceProxyHost
return m
end function
function vizbee_presence_extension()
vizbee_sync_comm = vizbee_sync_comm_manager()
vizbee_sync_comm.shouldForwardHeaders = true
vizbee_presence_map = CreateObject("roAssociativeArray")
vizbee_presence_timer = CreateObject("roTimespan")
return {
comm                : vizbee_sync_comm
ResetMsgPort        : vizbee_presence_extension_reset_msg_port
RecvMsg             : vizbee_presence_extension_recv_msg
SendMsg             : vizbee_presence_extension_send_msg
sessionid           : vizbee_sync_comm.sessionid
pubnub              : vizbee_sync_comm.pubnub
FILTER_SENDER_TIMEOUT : 1*60*1000
FILTER_SENDER_WARNING1_TIMEOUT : 1*40*1000
FILTER_SENDER_WARNING2_TIMEOUT : 1*50*1000
enableFilter               : true
sentFirstHelloWarning      : false
sentSecondHelloWarning     : false
senderMap           : vizbee_presence_map
timer               : vizbee_presence_timer
shouldSendWarningMessage : vizbee_presence_extension_should_send_warning_message
sendWarningMessage  : vizbee_presence_extension_send_warning_message
removeOldSenders    : vizbee_presence_extension_remove_old_senders
}
end function
function vizbee_presence_extension_reset_msg_port(port)
m.comm.ResetMsgPort(port)
end function
function vizbee_presence_extension_recv_msg(msg)
messages = m.comm.RecvMsgBody(msg)
if (messages = invalid) return messages
bodies = []
isNewSenderConnected = false
senderInfo = invalid
for i = 0 to (messages.count() - 1)
message = messages[i]
m.sentFirstHelloWarning = false
m.sentSecondHelloWarning = false
timer = invalid
if (m.senderMap.DoesExist(message.h.id)) then
if message.b.cmd.name = "exit" then
disconnectedSenderInfo = m.senderMap.Lookup(message.h.id).deviceInfo
m.senderMap.Delete(message.h.id)
vzbSDKInstance = VZB()
vzbSDKInstance.appProxy.syncController.HandleOnSenderDisconnected(m.senderMap, disconnectedSenderInfo)
else
timer = m.senderMap[message.h.id].timer
senderInfo = m.senderMap[message.h.id].deviceInfo
end if
else
isNewSenderConnected = true
timer = CreateObject("roTimespan")
senderInfo = message.h
end if
if timer <> invalid then
timer.mark()
m.senderMap[message.h.id] = {
timer: timer,
deviceInfo: senderInfo
}
end if
bodies.push(message)
end for
if isNewSenderConnected then
vzbSDKInstance = VZB()
vzbSDKInstance.appProxy.syncController.HandleOnSenderConnected(m.senderMap, senderInfo)
end if
return bodies
end function
function vizbee_presence_extension_send_msg(body, sendFlag)
if (NOT m.enableFilter) then
m.comm.SendMsg(body, sendFlag)
return true
end if
if (NOT (body.cmd.name = "status")) then
m.comm.SendMsg(body, sendFlag)
return true
end if
if ((body.vstatus.st = "INTERRUPTED") OR (body.vstatus.st = "FAILED") OR (body.vstatus.st = "FINISHED")) then
m.comm.SendMsg(body, sendFlag)
return true
end if
if ((NOT m.sentFirstHelloWarning) AND m.shouldSendWarningMessage(m.FILTER_SENDER_WARNING1_TIMEOUT)) then
m.sendWarningMessage()
m.sentFirstHelloWarning = true
else if ((NOT m.sentSecondHelloWarning) AND m.shouldSendWarningMessage(m.FILTER_SENDER_WARNING2_TIMEOUT)) then
m.sendWarningMessage()
m.sentSecondHelloWarning = true
end if
m.removeOldSenders(m.FILTER_SENDER_TIMEOUT)
if (m.senderMap.Count() > 0) then
m.comm.SendMsg(body, sendFlag)
else
end if
end function
function vizbee_presence_extension_remove_old_senders(filterTime)
isAnySenderDisconnected = false
disconnectedSenderInfo = invalid
for each key in m.senderMap
timer = m.senderMap[key].timer
if timer.TotalMilliseconds() > filterTime then
disconnectedSenderInfo = m.senderMap[key].deviceInfo
m.senderMap.Delete(key)
isAnySenderDisconnected = true
end if
end for
if isAnySenderDisconnected = true then
vzbSDKInstance = VZB()
vzbSDKInstance.appProxy.syncController.HandleOnSenderDisconnected(m.senderMap, disconnectedSenderInfo)
end if
end function
function vizbee_presence_extension_should_send_warning_message(filterTime)
for each key in m.senderMap
timer = m.senderMap[key].timer
if timer.TotalMilliseconds() > filterTime then
return true
end if
end for
return false
end function
function vizbee_presence_extension_send_warning_message()
vzbSDKInstance = VZB()
vzbSDKInstance.appProxy.syncController.SendHelloWithType("req")
end function
'********************************************************************
'**  Vizbee Video Update Filter
'********************************************************************
function vizbee_video_update_filter(config)
gapInMilliseconds = 2 * 60 * 1000
vodFrequencyGapInMilliseconds = 2 * 60 * 1000
liveFrequencyGapInMilliseconds = 4 * 60 * 1000
if (config <> invalid) AND (config.properties <> invalid) AND (config.properties.metricsParams <> invalid)
metricsParams = config.properties.metricsParams
screenDurationFrequencyInMins = metricsParams.screenDurationFrequencyInMins
if screenDurationFrequencyInMins <> invalid AND screenDurationFrequencyInMins >= 1
gapInMilliseconds = screenDurationFrequencyInMins * 60 * 1000
end if
if metricsParams.tracking <> invalid AND metricsParams.tracking.viewDuration <> invalid
viewDuration = metricsParams.tracking.viewDuration
vodFrequencyGapInMins = viewDuration.vodFrequencyInMins
if vodFrequencyGapInMins <> invalid AND vodFrequencyGapInMins >= 1
vodFrequencyGapInMilliseconds = vodFrequencyGapInMins * 60 * 1000
end if
liveFrequencyGapInMins = viewDuration.liveFrequencyInMins
if liveFrequencyGapInMins <> invalid AND liveFrequencyGapInMins >= 1
liveFrequencyGapInMilliseconds = liveFrequencyGapInMins * 60 * 1000
end if
end if
end if
this = {
lastVideoID             : invalid
lastVideoUpdateSendTime : invalid
update  : vizbee_video_update_filter_update
gap     : gapInMilliseconds
vodGap  : vodFrequencyGapInMilliseconds
liveGap : liveFrequencyGapInMilliseconds
}
return this
end function
function vizbee_video_update_filter_update(videoID, isLive)
update = false
if ((m.lastVideoID = invalid) OR (m.lastVideoID <> videoID))
update = true
m.lastVideoID = videoID
end if
if (m.lastVideoUpdateSendTime = invalid)
update = true
m.lastVideoUpdateSendTime = CreateObject("roTimeSpan")
end if
if (update)
m.lastVideoUpdateSendTime.mark()
return true
end if
frequencyGap = m.gap
if isLive <> invalid AND isLive = true AND m.liveGap <> invalid then
frequencyGap = m.liveGap
else if isLive <> invalid AND isLive = false AND m.vodGap <> invalid then
frequencyGap = m.vodGap
end if
if (m.lastVideoUpdateSendTime.TotalMilliSeconds() > frequencyGap)
m.lastVideoUpdateSendTime.mark()
return true
end if
return false
end function
function vizbee_on_raf_callback_data(rafCallbackData as dynamic) as void
if rafCallbackData = invalid
return
end if
eventType = rafCallbackData.eventType
ctx = rafCallbackData.ctx
adInfo = vizbee_raf_get_ad_info(eventType, ctx)
adId = adInfo.adId
if m.appProxy <> invalid and adId <> invalid
m.appProxy.UpdateStateForRAFAd(adId)
state = m.appProxy.syncController.state
if eventType = "Start"
state.SetAdDetails(vizbee_ad_details(ctx, "CSAI"))
else if ctx <> invalid and state.adDetails <> invalid
if ctx.adPodDuration <> invalid then state.adDetails.podDurationMs = Int(ctx.adPodDuration * 1000 + 0.5)
if vizbee_guards_isBoolean(ctx.adDurationFinal) then state.adDetails.durationFinal = ctx.adDurationFinal
end if
if eventType = invalid
eventType = "Position"
end if
m.appProxy.syncController.HandleAdEvent(eventType, adId, adInfo.adDuration, adInfo.adPosition)
end if
end function
function vizbee_raf_get_ad_info(eventType as dynamic, ctx as dynamic) as object
adInfo = {}
if ctx = invalid or ctx.ad = invalid
return adInfo
end if
adInfo = {
adIndex: ctx.adIndex
adId: "ADID_unknown"
adPosition: -1
adDuration: -1
}
ad = ctx.ad
if ad.adid <> invalid
adInfo.adId = ad.adid
else if ad.title <> invalid
adInfo.adId = ad.title
else if ctx.adIndex <> invalid
adInfo.adId = "AD" + StrI(ctx.adIndex)
end if
if eventType = invalid
adInfo.adPosition = Int(ctx.time)
else
adInfo.adPosition = -1
end if
if ad.duration <> invalid
adInfo.adDuration = ad.duration
end if
return adInfo
end function
function vizbee_ad_details(ctx as dynamic, defaultInsertionType as string) as object
details = {
adIndex: -1
podDurationMs: -1
durationFinal: true
podType: "UNKNOWN"
insertionType: defaultInsertionType
videoPositionMs: -1
}
if ctx = invalid
return details
end if
if ctx.adIndex <> invalid then details.adIndex = Int(ctx.adIndex)
if ctx.adPodDuration <> invalid then details.podDurationMs = Int(ctx.adPodDuration * 1000 + 0.5)
if vizbee_guards_isBoolean(ctx.adDurationFinal) then details.durationFinal = ctx.adDurationFinal
if vizbee_guards_isNonEmptyString(ctx.adPodType)
details.podType = LCase(ctx.adPodType)
else if vizbee_guards_isNonEmptyString(ctx.rendersequence)
details.podType = LCase(ctx.rendersequence)
end if
if vizbee_guards_isNonEmptyString(ctx.adInsertionType) then details.insertionType = UCase(ctx.adInsertionType)
if ctx.videoPosition <> invalid then details.videoPositionMs = Int(ctx.videoPosition * 1000)
return details
end function
function vizbee_on_ssai_ad_callback_data(ssaiAdCallbackData as dynamic) as void
adapterType = ssaiAdCallbackData.adapterType
adEventData = ssaiAdCallbackData.adEventData
if adapterType = invalid or adEventData = invalid or vizbee_guards_isNonEmptyString(adEventData.eventType) = false
return
end if
adInfo = invalid
if adapterType = "google_ima"
adInfo = vizbee_ads_getAdInfoFromGoogleDAI(adEventData.data)
end if
if adInfo = invalid
return
end if
adId = adInfo.adid
if m.appProxy <> invalid and adId <> invalid
eventType = adEventData.eventType
m.appProxy.UpdateStateForRAFAd(adId)
if eventType = "Start"
details = vizbee_ad_details(invalid, "SSAI")
if adInfo.adIndex <> invalid then details.adIndex = Int(adInfo.adIndex)
m.appProxy.syncController.state.SetAdDetails(details)
end if
if eventType = invalid
eventType = "Position"
end if
m.appProxy.syncController.HandleAdEvent(eventType, adId, adInfo.adduration, adInfo.adposition)
end if
end function
function vizbee_ads_getAdInfoFromGoogleDAI(adObject as object) as object
adInfo = {}
if adObject = invalid or adObject.adid = invalid
return adInfo
end if
adIndex = 0
if adObject.adbreakinfo <> invalid and adObject.adbreakinfo.adposition <> invalid
adIndex = adObject.adbreakinfo.adposition
end if
adInfo = {
adIndex: adIndex
adId: adObject.adid
adPosition: adObject.currenttime
adDuration: adObject.duration
additionalInfo: {
adSystem: adObject.adsystem
adTitle: adObject.adtitle
adName: adObject.advertisername
adCompanions: adObject.companions
universalAdidRegistry: adObject.universaladidregistry
universalAdidValue: adObject.universaladidvalue
}
}
return adInfo
end function
'********************************************************************
'**  Vizbee Metrics
'********************************************************************
function vizbee_metrics(globalconfig, globaloptions) as object
return {
trackScreenLaunched : vizbee_metrics_track_screen_launched
trackScreenSignIn : vizbee_metrics_track_screen_signin
trackScreenViewStart : vizbee_metrics_track_screen_view_start
trackScreenViewDuration : vizbee_metrics_track_screen_view_duration
trackScreenAdView : vizbee_metrics_track_screen_ad_view
trackScreenRemoteConnected: vizbee_metrics_track_screen_remote_connected
logEvent : vizbee_metrics_log_event
setCommonProperties : vizbee_metrics_set_common_properties
getRemoteCustomAttributes : vizbee_metrics_get_remote_custom_attributes
addRemoteCustomAttributes : vizbee_metrics_add_remote_custom_attributes
onSendersUpdate : vizbee_metrics_on_senders_update
shouldSend : vizbee_metrics_should_send
currentSenderInfo : invalid
metricsSenderMap : CreateObject("roAssociativeArray")
workerChain : vizbee_metrics_workers(globalconfig)
config : globalconfig
options : globaloptions
router : vizbee_metrics_router()
videoUpdateFilter : vizbee_video_update_filter(globalconfig)
}
end function
function vizbee_metrics_set_common_properties() as dynamic
if (m.config <> invalid) and (m.config.properties <> invalid) then
message = {}
message.properties = {}
configProperties = m.config.properties
messageProperties = vizbee_metrics_get_static_properties(configProperties)
messageProperties.WIFI_SSID = configProperties.ssid
messageProperties.EXTERNAL_IP_ADDRESS = configProperties.externalIpAddress
messageProperties.INTERNAL_IP_ADDRESS = configProperties.internalIpAddress
messageProperties.SCREEN_INTERNAL_IP = configProperties.internalIpAddress
messageProperties.SCREEN_IPV6_ADDRESSES = []
messageProperties.IPV6_ADDRESS = "UNKNOWN"
ipv6AddressesFromPlatform = configProperties.ipv6AddressesFromPlatform
if vizbee_guards_isNonEmptyArray(ipv6AddressesFromPlatform) then
messageProperties.SCREEN_IPV6_ADDRESSES = ipv6AddressesFromPlatform
for each address in ipv6AddressesFromPlatform
if vizbee_guards_isNonEmptyString(address) and LCase(Left(address, 4)) <> "fe80"
messageProperties.IPV6_ADDRESS = address
exit for
end if
end for
end if
messageProperties.WIFI_CONNECTED = false
connectionType = configProperties.connectionType
inferredConnectionType = connectionType
if (connectionType = "") then
inferredConnectionType = "UNKNOWN"
else if (connectionType = "WiFiConnection") then
inferredConnectionType = "WIFI"
messageProperties.WIFI_CONNECTED = true
else if (connectionType = "WiredConnection") then
inferredConnectionType = "WIRED"
messageProperties.WIFI_CONNECTED = false
end if
messageProperties.CONNECTION_TYPE = inferredConnectionType
messageProperties.TIMEZONE = vizbee_metrics_utils_get_timezone()
messageProperties.VZB_TIMESTAMP = vizbee_metrics_utils_get_timestamp()
messageProperties.SCREEN_APP_FOREGROUND_TIME = configProperties.appLaunchTime
messageProperties.SCREEN_APP_SESSION_ID = messageProperties.APP_ID + ":" + messageProperties.SCREEN_IDFV + ":" + messageProperties.SCREEN_APP_FOREGROUND_TIME
messageProperties.SCREEN_LAUNCHED_WITH_VIZBEE = VZB().isLaunchedWithVizbee
messageProperties.SCREEN_VZB_LAUNCH_SERVICE_TYPE = VZB().vizbeeLaunchServiceType
messageProperties.SCREEN_VZB_LAUNCH_PARAM = "NOT_FOUND"
if(m.options <> invalid and m.options.launchParameters <> invalid)
vzbLaunchParameter = m.options.launchParameters.vzb
if(vzbLaunchParameter <> invalid and vzbLaunchParameter <> "")
messageProperties.SCREEN_VZB_LAUNCH_PARAM = vzbLaunchParameter
end if
end if
if (m.options <> invalid) and (m.options.customAttributes <> invalid) then
for each key in m.options.customAttributes
customKey = "CUSTOM_" + key
messageProperties[customKey] = m.options.customAttributes[key]
end for
end if
if m.currentSenderInfo <> invalid then
messageProperties.CONNECTED_REMOTE = m.currentSenderInfo
end if
message.properties = messageProperties
return message
else
return invalid
end if
end function
function vizbee_metrics_on_senders_update(presenceSenderMap as dynamic, newSenderHeaderInfo as dynamic)
if presenceSenderMap = invalid then
m.metricsSenderMap = CreateObject("roAssociativeArray")
return invalid
end if
if newSenderHeaderInfo <> invalid then
m.currentSenderInfo = newSenderHeaderInfo.ssinfo
m.metricsSenderMap[newSenderHeaderInfo.id] = m.currentSenderInfo
m.trackScreenRemoteConnected()
else
disconnectedSenderId = vizbee_collection_getFirstDiffKey(presenceSenderMap, m.metricsSenderMap)
m.metricsSenderMap.Delete(disconnectedSenderId)
m.currentSenderInfo = vizbee_collection_getLatestObject(m.metricsSenderMap)
end if
end function
function vizbee_metrics_get_remote_custom_attributes(state) as object
remoteCustomAttributes = {}
if state = invalid
return remoteCustomAttributes
end if
if state.customStreamInfo <> invalid
remoteCustomAttributes.customStreamInfo = state.customStreamInfo
end if
if state.customMetadata <> invalid
remoteCustomAttributes.customMetadata = state.customMetadata
end if
return vizbee_json_flatten(remoteCustomAttributes)
end function
function vizbee_metrics_add_remote_custom_attributes(message, state)
shouldAddRemoteCustomAttributes = true
if m.config.properties.metricsParams.shouldAddRemoteCustomAttributes <> invalid
shouldAddRemoteCustomAttributes = m.config.properties.metricsParams.shouldAddRemoteCustomAttributes
end if
if shouldAddRemoteCustomAttributes
message.properties.Append(m.getRemoteCustomAttributes(state))
end if
end function
function vizbee_metrics_get_device_id(configProperties) as string
deviceId = "roku:"
if (configProperties.serialNumber <> "" and configProperties.serialNumber <> invalid) then
deviceId += ("serial:" + LCase(configProperties.serialNumber))
else if ((not configProperties.limitAdTracking) and configProperties.adID <> "" and configProperties.adID <> invalid) then
deviceId += ("idfa:" + LCase(configProperties.adID))
else if (configProperties.idfv <> "" and configProperties.idfv <> invalid) then
deviceId += ("idfv:" + LCase(configProperties.idfv))
end if
return deviceId
end function
function vizbee_metrics_get_static_properties(configProperties as object) as object
globalAA = GetGlobalAA()
staticProperties = globalAA.Lookup("VizbeeMetricsStaticProperties")
if (type(staticProperties) = "roAssociativeArray") then
if staticProperties.SCREEN_FRIENDLY_NAME <> configProperties.friendlyName or staticProperties.SCREEN_IDFA <> configProperties.adID or staticProperties.SCREEN_LIMIT_AD_TRACKING <> configProperties.limitAdTracking then
staticProperties = invalid
end if
end if
if (type(staticProperties) <> "roAssociativeArray") then
deviceId = vizbee_metrics_get_device_id(configProperties)
screenSdkId = vizbee_metrics_get_screen_sdk_id()
staticProperties = {
DISTINCT_ID: deviceId
SCREEN_DEVICE_ID: deviceId
APP_ID: configProperties.appID
SCREEN_APP_VERSION: configProperties.appVersion
SCREEN_SDK_VERSION: configProperties.sdkVersion
SCREEN_DEVICE_TYPE: "ROKU"
SCREEN_NATIVE_OS_VERSION: configProperties.deviceOSVersion
SCREEN_OS_VERSION: configProperties.deviceOSVersion
SCREEN_FRIENDLY_NAME: configProperties.friendlyName
SCREEN_DEVICE_MAKE: configProperties.deviceMake
SCREEN_DEVICE_MANUFACTURER: configProperties.deviceMake
SCREEN_DEVICE_MODEL: configProperties.deviceModelName
SCREEN_DEVICE_MODEL_DISPLAY_NAME: configProperties.deviceModelDisplayName
SCREEN_DEVICE_MODEL_TYPE: configProperties.deviceModelType
SCREEN_IDFV: configProperties.idfv
SCREEN_IDFA: configProperties.adID
SCREEN_LIMIT_AD_TRACKING: configProperties.limitAdTracking
SCREEN_MAC_ADDRESS: configProperties.macAddress
SCREEN_SERIAL_NUMBER: configProperties.serialNumber
SCREEN_SDK_ID: screenSdkId
WIFI_BSSID: "UNKNOWN"
}
globalAA.AddReplace("VizbeeMetricsStaticProperties", staticProperties)
end if
properties = {}
for each key in staticProperties
properties[key] = staticProperties[key]
end for
return properties
end function
function vizbee_metrics_get_screen_sdk_id() as string
screenSdkId = vizbee_store_get("screenSdkId", vizbee_constants().REGISTRY_SECTION.IDS)
if(screenSdkId = invalid)
di = CreateObject("roDeviceInfo")
screenSdkId = di.GetRandomUUID()
vizbee_store_set("screenSdkId", screenSdkId, vizbee_constants().REGISTRY_SECTION.IDS)
end if
return screenSdkId
end function
function vizbee_metrics_should_send(message) as boolean
if m.workerChain = invalid then
return true
end if
if vizbee_guards_isString(message.event) <> true or message.properties = invalid then
return true
end if
result = m.workerChain.process(message.event, message.properties)
if vizbee_guards_isAA(result) and vizbee_guards_isBoolean(result.dropped) and result.dropped = true then
return false
end if
return true
end function
function vizbee_metrics_track_screen_launched() as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
message.event = "SCREEN_LAUNCHED"
if m.shouldSend(message) then
ret = m.router.send(message)
else
ret = false
end if
return ret
end function
function vizbee_metrics_track_screen_signin(authInfo) as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
if authInfo = invalid
authInfo = {}
end if
message.event = "SCREEN_TV_SIGNIN"
messageProperties = message.properties
messageProperties.USER_ID = authInfo.userId
messageProperties.USER_LOGIN = authInfo.userLogin
messageProperties.USER_LOGIN_TYPE = authInfo.userLoginType
message.properties = messageProperties
ret = m.router.send(message)
return ret
end function
function vizbee_metrics_track_screen_view_start(state) as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
message.event = "SCREEN_TV_VIEW_START"
if ((state = invalid) or (state.video = invalid) or (state.video.id = invalid) or (state.video.ss = invalid))
return false
end if
messageProperties = message.properties
messageProperties.DISTINCT_ID = state.video.ss
messageProperties.VIDEO_ID = state.video.id
messageProperties.VIDEO_TITLE = state.title
messageProperties.VIDEO_SUBTITLE = state.subtitle
messageProperties.IS_LIVE = state.isLive
m.addRemoteCustomAttributes(message, state)
if (state.lastVideoIDFromSync = state.video.id)
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = true
else
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = false
end if
messageProperties.VIDEO_DURATION_MS = state.video.du
message.properties = messageProperties
if m.shouldSend(message) then
ret = m.router.send(message)
else
ret = false
end if
return ret
end function
function vizbee_metrics_track_screen_view_duration(state) as boolean
if ((state = invalid) or (state.video = invalid) or (state.video.id = invalid) or (state.video.ss = invalid))
return false
end if
if (m.config = invalid) or (m.config.properties = invalid)
return false
end if
update = m.videoUpdateFilter.update(state.video.id, state.isLive)
if (update)
message = m.setCommonProperties()
message.event = "SCREEN_TV_VIEW_DURATION"
messageProperties = message.properties
messageProperties.DISTINCT_ID = state.video.ss
messageProperties.VIDEO_ID = state.video.id
messageProperties.VIDEO_TITLE = state.title
messageProperties.VIDEO_SUBTITLE = state.subtitle
messageProperties.IS_LIVE = state.isLive
message.properties = messageProperties
m.addRemoteCustomAttributes(message, state)
if (state.lastVideoIDFromSync = state.video.id)
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = true
else
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = false
end if
messageProperties.VIDEO_DURATION_MS = state.video.du
messageProperties.VIDEO_POSITION_MS = state.video.po
if (messageProperties.VIDEO_POSITION_MS > 0)
messageProperties.VIDEO_POSITION_MIN = INT(state.video.po / 60000)
else
messageProperties.VIDEO_POSITION_MIN = 0
end if
messageProperties.VIDEO_ELAPSED_TIME_MS = state.elapsedPlayTimeTracker.elapsedPlayTime
if (messageProperties.VIDEO_ELAPSED_TIME_MS > 0)
messageProperties.VIDEO_ELAPSED_TIME_MIN = INT(message.properties.VIDEO_ELAPSED_TIME_MS / 60000)
else
messageProperties.VIDEO_ELAPSED_TIME_MIN = 0
end if
message.properties = messageProperties
if m.shouldSend(message) then
ret = m.router.send(message)
else
ret = false
end if
return ret
end if
return false
end function
function vizbee_metrics_track_screen_ad_view(state) as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
message.event = "SCREEN_AD_VIEW"
if ((state = invalid) or (state.video = invalid) or (state.video.id = invalid) or (state.video.ss = invalid))
return false
end if
if (state.video.ss = "UNKNOWN")
return false
end if
if ((state.ad = invalid) or (vizbee_guards_isNonEmptyString(state.ad.id) = false))
return false
end if
messageProperties = message.properties
messageProperties.DISTINCT_ID = state.video.ss
messageProperties.VIDEO_ID = state.video.id
messageProperties.VIDEO_TITLE = state.title
messageProperties.VIDEO_SUBTITLE = state.subtitle
messageProperties.IS_LIVE = state.isLive
messageProperties.VIDEO_DURATION_MS = state.video.du
messageProperties.VIDEO_POSITION_MS = state.video.po
messageProperties.AD_ID = state.ad.id
messageProperties.AD_DURATION = state.ad.du
if state.ad.du <> invalid then messageProperties.AD_DURATION = Int(state.ad.du + 0.5)
details = state.adDetails
if details = invalid then details = vizbee_ad_details(invalid, "UNKNOWN")
messageProperties.AD_INDEX = details.adIndex
messageProperties.AD_POD_DURATION = details.podDurationMs
messageProperties.AD_POD_TYPE = details.podType
messageProperties.AD_INSERTION_TYPE = details.insertionType
if details.videoPositionMs >= 0 then messageProperties.VIDEO_POSITION_MS = details.videoPositionMs
m.addRemoteCustomAttributes(message, state)
if (state.lastVideoIDFromSync = state.video.id)
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = true
else
messageProperties.IS_VIDEO_LAUNCHED_FROM_PHONE = false
end if
message.properties = messageProperties
if m.shouldSend(message) then
ret = m.router.send(message)
else
ret = false
end if
return ret
end function
function vizbee_metrics_track_screen_remote_connected() as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
message.event = "SCREEN_REMOTE_CONNECTED"
ret = m.router.send(message)
return ret
end function
function vizbee_metrics_log_event(eventName, eventProperties) as boolean
message = m.setCommonProperties()
if (message = invalid)
return false
end if
if eventName = invalid
return false
end if
if eventProperties = invalid
eventProperties = {}
end if
message.event = eventName
message.properties.Append(eventProperties)
ret = false
if m.shouldSend(message) then
ret = m.router.send(message)
end if
return ret
end function
'********************************************************************
'**  Vizbee Metrics Router
'********************************************************************
function vizbee_metrics_router() as object
config = GetGlobalAA().Lookup("VizbeeConfig")
properties_filter = invalid
if (config <> invalid) AND (config.metricsParams <> invalid)
properties_filter = config.metricsParams.attribute_filter
end if
metrics_senders = {"mixpanel": vizbee_mixpanel_transport(), "vizbee_metrics" : vizbee_metrics_transport()}
return {
send    : vizbee_metrics_router_send
senders : metrics_senders
propertiesFilter: properties_filter
}
end function
function vizbee_metrics_router_send(message) as boolean
if m.propertiesFilter <> invalid and message <> invalid and message.properties <> invalid
message.properties = vizbee_metrics_utils_get_filtered_properties(message.properties, m.propertiesFilter)
end if
ret = true
for each sender in m.senders
didSend = m.senders[sender].send(message)
ret = ret AND didSend
end for
return ret
end function
'********************************************************************
'**  Vizbee Metrics Transport
'********************************************************************
function vizbee_metrics_transport() as object
metrics_init = false
metrics_url = invalid
metrics_filter = invalid
config = GetGlobalAA().Lookup("VizbeeConfig")
if (config <> invalid) AND (config.metricsParams <> invalid)
metrics_init = true
metrics_url = config.metricsParams.vizbee_url
if (invalid <> metrics_url) then
end if
metrics_filter = config.metricsParams.vizbee_filter
if (invalid = metrics_filter) then
metrics_filter = ".*"
end if
end if
return {
send    : vizbee_metrics_transport_send
url     : metrics_url
filter  : metrics_filter
init    : metrics_init
}
end function
function vizbee_metrics_transport_send(message) as boolean
if (NOT m.init) OR (invalid = m.url) then
return false
end if
shouldSend = true
if (INVALID <> m.filter) then
shouldSend = vizbee_metrics_utils_should_send(message, m.filter)
end if
if (NOT shouldSend) then
return false
end if
return vizbee_metrics_utils_send(message, m.url)
end function
'********************************************************************
'**  Vizbee Metrics Utils
'********************************************************************
function vizbee_metrics_utils_should_send(message, filter) as boolean
if (type(message) <> "roAssociativeArray")
return false
end if
if (message = invalid) or (message.properties = invalid) or (message.event = invalid) then
return false
end if
if (invalid = filter) then
return true
end if
regex = CreateObject("roRegex", filter, "i")
if regex.isMatch(message.event) then
return true
else
return false
end if
end function
function vizbee_metrics_utils_send(message, targetURL) as boolean
if (targetURL = invalid) then
return false
end if
if (type(message) <> "roAssociativeArray")
return false
end if
if (message = invalid) or (message.properties = invalid) or (message.event = invalid) then
return false
end if
jsonStringMessage = FormatJson(message, 0)
ba = CreateObject("roByteArray")
ba.FromAsciiString(jsonStringMessage)
base64Message = ba.ToBase64String()
url = targetURL + "?data=" + base64Message
return vizbee_metrics_sender().send(url)
end function
function vizbee_metrics_sender() as object
globalAA = GetGlobalAA()
sender = globalAA.Lookup("VizbeeMetricsSender")
if (sender = invalid)
sender = vizbee_metrics_sender_create(vizbee_metrics_sender_new_transfer, vizbee_metrics_sender_now_ms)
globalAA.AddReplace("VizbeeMetricsSender", sender)
end if
return sender
end function
sub vizbee_metrics_sender_pump_if_any()
sender = GetGlobalAA().Lookup("VizbeeMetricsSender")
if (sender <> invalid) then sender.pump()
end sub
function vizbee_metrics_sender_wants_fast_wake() as boolean
sender = GetGlobalAA().Lookup("VizbeeMetricsSender")
if (sender = invalid) then return false
if (sender.queue.count() = 0) then return false
if (sender.inFlight = invalid) then return true
age = sender.nowMs() - sender.inFlight.startMs
return (age >= 0) and (age < sender.fastWakeMs)
end function
function vizbee_metrics_sender_create(newTransfer as function, nowMs as function) as object
return {
queue       : []
maxQueue    : 20
timeoutMs   : 10000
fastWakeMs  : 1000
transfer    : invalid
inFlight    : invalid
dropped     : 0
completed   : 0
failed      : 0
timedOut    : 0
newTransfer : newTransfer
nowMs       : nowMs
send        : vizbee_metrics_sender_send
pump        : vizbee_metrics_sender_pump
pending     : vizbee_metrics_sender_pending
dropTransfer: vizbee_metrics_sender_drop_transfer
}
end function
function vizbee_metrics_sender_send(url as string) as boolean
if (m.queue.count() >= m.maxQueue)
m.queue.shift()
m.dropped = m.dropped + 1
end if
m.queue.push(url)
m.pump()
return true
end function
function vizbee_metrics_sender_pending() as integer
n = m.queue.count()
if (m.inFlight <> invalid) then n = n + 1
return n
end function
sub vizbee_metrics_sender_drop_transfer()
if (m.transfer <> invalid) and (m.transfer.request <> invalid)
m.transfer.request.AsyncCancel()
end if
m.transfer = invalid
end sub
sub vizbee_metrics_sender_pump()
if (m.inFlight <> invalid)
msg = m.transfer.port.GetMessage()
while (msg <> invalid) and (msg.GetInt() <> 1)
msg = m.transfer.port.GetMessage()
end while
now = m.nowMs()
if (msg <> invalid)
m.inFlight = invalid
code = msg.GetResponseCode()
if (code < 200) or (code >= 400)
m.failed = m.failed + 1
if (code < 0) then m.dropTransfer()
else
m.completed = m.completed + 1
end if
else if (now - m.inFlight.startMs >= m.timeoutMs) or (now < m.inFlight.startMs)
m.inFlight = invalid
m.timedOut = m.timedOut + 1
m.dropTransfer()
else
return
end if
end if
if (m.queue.count() = 0) then return
if (m.transfer = invalid) then m.transfer = m.newTransfer()
url = m.queue.shift()
m.transfer.request.SetUrl(url)
if (m.transfer.request.AsyncGetToString())
m.inFlight = { url: url, startMs: m.nowMs() }
return
end if
m.failed = m.failed + 1
m.dropTransfer()
end sub
function vizbee_metrics_sender_new_transfer() as object
request = CreateObject("roUrlTransfer")
port = CreateObject("roMessagePort")
request.SetMessagePort(port)
request.SetCertificatesFile("common:/certs/ca-bundle.crt")
request.InitClientCertificates()
return { request: request, port: port }
end function
function vizbee_metrics_sender_now_ms() as longinteger
if (m.clock = invalid) then m.clock = CreateObject("roTimespan")
return m.clock.TotalMilliseconds()
end function
function vizbee_metrics_utils_get_filtered_properties(properties, filter) as dynamic
if (type(properties) <> "roAssociativeArray")
return false
end if
if (invalid = filter) then
return properties
end if
filteredProperties = {}
regex = CreateObject("roRegex", filter, "i")
for each key in properties
if regex.isMatch(key) then
filteredProperties[key] = properties[key]
end if
end for
return filteredProperties
end function
function vizbee_metrics_utils_get_timestamp() as string
dt = CreateObject ("roDateTime")
ms = dt.AsSeconds().ToStr() + Right("00" + dt.GetMilliseconds().ToStr(), 3)
return ms
end function
function vizbee_metrics_utils_get_timezone() as string
dt = CreateObject ("roDateTime")
timezone = ""
timeOffset = dt.GetTimeZoneOffset()
totalSeconds = timeOffset * 60
if totalSeconds < 0
totalSeconds = totalSeconds * -1
timezone = "GMT+" + vizbee_metrics_formatSecondsToHHMM(totalSeconds)
else
timezone = "GMT-" + vizbee_metrics_formatSecondsToHHMM(totalSeconds)
end if
return timezone
end function
function vizbee_metrics_formatSecondsToHHMM(TotalSeconds = 0 as integer) as string
dt = CreateObject("roDateTime")
dt.FromSeconds(TotalSeconds)
hours = dt.GetHours().ToStr()
minutes = dt.GetMinutes().ToStr()
if Len(hours) = 1
hours = "0" + hours
end if
if Len(minutes) = 1
minutes = "0" + minutes
end if
return hours + ":" + minutes
end function
function vizbee_metrics_workers(globalConfig as Object) as Object
return {
workers: invalid
globalConfig: globalConfig
init: vizbee_worker_chain_init
process: vizbee_worker_chain_process
}
end function
function vizbee_worker_chain_init() as Void
if m.workers = invalid then
m.workers = []
castOnlyWorker = vizbee_create_cast_only_worker(m.globalConfig)
if castOnlyWorker <> invalid then
m.workers.Push(castOnlyWorker)
end if
filterWorker = vizbee_create_filter_worker(m.globalConfig)
if filterWorker <> invalid then
m.workers.Push(filterWorker)
end if
end if
end function
function vizbee_worker_chain_process(event as String, attrs as Object) as Object
if event = invalid or event = "" then
return {
dropped: true
reason: "Invalid event name"
worker: "ValidationCheck"
}
end if
m.init()
if m.workers = invalid or m.workers.Count() = 0 then
return {success: true}
end if
for each worker in m.workers
if worker = invalid then
continue for
end if
if worker.process = invalid then
continue for
end if
result = worker.process(event, attrs)
if result = invalid then
continue for
end if
if result.drop = true then
reason = "unknown"
if result.reason <> invalid and result.reason <> "" then
reason = result.reason
end if
return {
dropped: true
reason: reason
worker: worker.name
}
end if
end for
return {success: true}
end function
'********************************************************************
'**  Vizbee Mixpanel Transport
'********************************************************************
function vizbee_mixpanel_transport() as object
mixpanel_init = false
mixpanel_url = invalid
mixpanel_token = invalid
mixpanel_filter = invalid
config = GetGlobalAA().Lookup("VizbeeConfig")
if (config <> invalid) AND (config.metricsParams <> invalid)
mixpanel_init = true
mixpanel_url = config.metricsParams.mixpanel_url
if (invalid <> mixpanel_url) then
end if
mixpanel_token = config.metricsParams.mixpanel_token
if (invalid <> mixpanel_token) then
end if
mixpanel_filter = config.metricsParams.mixpanel_filter
if (invalid = mixpanel_filter) then
mixpanel_filter = ".*"
end if
end if
return {
send    : vizbee_mixpanel_transport_send
url     : mixpanel_url
token   : mixpanel_token
filter  : mixpanel_filter
init    : mixpanel_init
}
end function
function vizbee_mixpanel_transport_send(message) as boolean
if (NOT m.init) OR (invalid = m.url) then
return false
end if
shouldSend = true
if (invalid <> m.filter) then
shouldSend = vizbee_metrics_utils_should_send(message, m.filter)
end if
if (NOT shouldSend) then
return false
end if
if (type(message) <> "roAssociativeArray")
return false
end if
if (message = invalid) OR (message.properties = invalid) or (message.event = invalid) then
return false
end if
message.properties.token = m.token
return vizbee_metrics_utils_send(message, m.url)
end function
function vizbee_create_cast_only_worker(globalConfig as Object) as Object
return {
name: "CastOnlyWorker"
config: invalid
globalConfig: globalConfig
initialized: false
shouldSendViewEventsOnlyOnCast: false
init: vizbee_cast_only_worker_init
loadConfig: vizbee_cast_only_worker_loadConfig
isViewEvent: vizbee_cast_only_worker_isViewEvent
process: vizbee_cast_only_worker_process
}
end function
function vizbee_cast_only_worker_init() as Void
if m.initialized then
return
end if
m.shouldSendViewEventsOnlyOnCast = m.loadConfig()
if m.shouldSendViewEventsOnlyOnCast then
else
end if
m.initialized = true
end function
function vizbee_cast_only_worker_loadConfig() as Boolean
if m.globalConfig = invalid then
return false
end if
if m.globalConfig.properties = invalid then
return false
end if
if m.globalConfig.properties.metricsParams = invalid then
return false
end if
flag = m.globalConfig.properties.metricsParams.shouldSendViewEventsOnlyOnCast
return vizbee_guards_isBoolean(flag) and flag = true
end function
function vizbee_cast_only_worker_isViewEvent(event as String) as Boolean
return event = "SCREEN_TV_VIEW_START" or event = "SCREEN_TV_VIEW_DURATION" or event = "SCREEN_AD_VIEW"
end function
function vizbee_cast_only_worker_process(event as String, attrs as Object) as Object
if not m.initialized then
m.init()
end if
if not m.shouldSendViewEventsOnlyOnCast then
return { drop: false }
end if
if not m.isViewEvent(event) then
return { drop: false }
end if
if attrs = invalid then
return {
drop: true
reason: "View event without attributes (shouldSendViewEventsOnlyOnCast enabled)"
}
end if
launchedFromPhone = attrs.IS_VIDEO_LAUNCHED_FROM_PHONE
if not (vizbee_guards_isBoolean(launchedFromPhone) and launchedFromPhone = true) then
return {
drop: true
reason: "View event not launched from phone (shouldSendViewEventsOnlyOnCast enabled)"
}
end if
return { drop: false }
end function
function vizbee_create_filter_worker(globalConfig as Object) as Object
return {
name: "FilterWorker"
config: invalid
filterUtil: invalid
globalConfig: globalConfig
initialized: false
init: vizbee_filter_worker_init
loadFilterConfig: vizbee_filter_worker_loadFilterConfig
process: vizbee_filter_worker_process
}
end function
function vizbee_filter_worker_init() as Void
if m.initialized then
return
end if
m.filterUtil = vizbee_filter_util()
if m.filterUtil = invalid then
m.initialized = true
return
end if
m.config = m.loadFilterConfig()
if m.config <> invalid then
else
end if
m.initialized = true
end function
function vizbee_filter_worker_loadFilterConfig() as Dynamic
if m.globalConfig = invalid then
return invalid
end if
if m.globalConfig.properties = invalid then
return invalid
end if
if m.globalConfig.properties.metricsParams = invalid then
return invalid
end if
if m.globalConfig.properties.metricsParams.filter = invalid then
return invalid
end if
return m.globalConfig.properties.metricsParams.filter
end function
function vizbee_filter_worker_process(event as String, attrs as Object) as Object
if not m.initialized then
m.init()
end if
if m.filterUtil = invalid then
return { drop: false }
end if
if m.config = invalid then
return { drop: false }
end if
eventData = { event: event }
if attrs <> invalid and GetInterface(attrs, "ifAssociativeArray") <> invalid then
for each key in attrs
if key <> invalid and key <> "" then
eventData[key] = attrs[key]
end if
end for
end if
matches = m.filterUtil.matchesFilter(m.config, eventData)
if matches then
return {
drop: true
reason: "Event matches filter rules"
}
else
return { drop: false }
end if
end function
function vizbee_pubnub()
config = GetGlobalAA().Lookup("VizbeeConfig")
pub_key = "pub-c-1de7d026-c32b-409b-aa5a-519dca7781c0"
sub_key = "sub-c-23d1a802-b377-11e3-bec6-02ee2ddab7fe"
sub_timeout = 310
if (config <> invalid) AND (config.channelKeys <> invalid)
pub_key = config.channelKeys.pub_key
sub_key = config.channelKeys.sub_key
if vizbee_guards_isInteger(config.channelKeys.sub_timeout)
sub_timeout = config.channelKeys.sub_timeout
end if
end if
channel_id = vizbee_get_channel_id()
subscribe_timer = CreateObject("roTimespan")
subscribe_timer.Mark()
return {
origin          : "https://pubsub.pubnub.com"
pub_key         : pub_key
sub_key         : sub_key
sub_timeout     : sub_timeout
channel         : channel_id
timetoken       : "0"
subURIClient    : invalid
pubRequests     : {}
pubClientPool   : []
pubRequestsPort : CreateObject("roMessagePort")
CheckPubRequests: vizbee_check_pub_requests
msgPort         : invalid
isMsgPortSet    : false
ResetMsgPort    : vizbee_pubnub_reset_msg_port
subscribeTimer  : subscribe_timer
isSubscribed    : false
Publish         : vizbee_pubnub_publish
Subscribe       : vizbee_pubnub_subscribe
IsMyResponse    : vizbee_pubnub_is_my_response
ParseResponse   : vizbee_pubnub_parse_response
}
end function
function VIZBEE_PUBLISH_CLIENT_POOL_MAX() as integer
return 4
end function
function vizbee_get_channel_id() as String
ba = CreateObject("roByteArray")
config = GetGlobalAA().Lookup("VizbeeConfig")
if (config = invalid) then return ""
appID          = config.appID
deviceID       = vizbee_get_device_id_for_channel(config)
channelFormula = LCase(appID + ":roku:" + deviceID)
ba.fromAsciiString(channelFormula)
digest = CreateObject("roEVPDigest")
digest.Setup("md5")
channel_id = LCase(digest.Process(ba))
vizbee_log("PROD", "Sync channel: " + channel_id)
return channel_id
end function
function vizbee_get_device_id_for_channel(config) as String
if (config = invalid) then return ""
syncInfo = config.syncInfo
deviceID = LCase(config.externalIpAddress + ":" + config.internalIpAddress)
if (syncInfo <> invalid AND syncInfo.channel <> invalid AND syncInfo.channel.type <> invalid AND LCase(syncInfo.channel.type) = "pubnub")
deviceID = syncInfo.channel.options.id
end if
return deviceID
end function
function vizbee_pubnub_reset_msg_port(port)
if m.subURIClient <> invalid
m.subURIClient.AsyncCancel()
end if
m.subURIClient = CreateObject("roUrlTransfer")
m.subURIClient.SetMessagePort(port)
m.subURIClient.SetCertificatesFile("common:/certs/ca-bundle.crt")
m.subURIClient.InitClientCertificates()
m.subURIClient.SetMinimumTransferRate(1,m.sub_timeout)
m.msgPort = port
m.isMsgPortSet = true
m.isSubscribed = false
m.Subscribe()
end function
function vizbee_pubnub_publish(message)
if not m.isMsgPortSet
return false
end if
if (m.pubClientPool.Count() > 0)
request = m.pubClientPool.Pop()
else
request = CreateObject("roUrlTransfer")
request.SetMessagePort(m.pubRequestsPort)
request.SetCertificatesFile("common:/certs/ca-bundle.crt")
request.InitClientCertificates()
end if
params = request.Escape(FormatJson(message,0))
config = GetGlobalAA().Lookup("VizbeeConfig")
if (type(config) <> "<uninitialized>") then
meta = "%7B%22uuid%22%3A%22" + m.subURIClient.Escape(config.deviceID) + "%22%7D"
uuid = m.subURIClient.Escape(config.deviceID)
url = m.origin + "/publish/" + m.pub_key + "/" + m.sub_key + "/0/" + m.channel + "/0/" + params + "?uuid=" + uuid + "&meta=" + meta
else
url = m.origin + "/publish/" + m.pub_key + "/" + m.sub_key + "/0/" + m.channel + "/0/" + params
end if
request.SetUrl(url)
ret = request.AsyncGetToString()
if NOT ret
if (m.pubClientPool.Count() < VIZBEE_PUBLISH_CLIENT_POOL_MAX())
m.pubClientPool.Push(request)
end if
return invalid
end if
id = request.GetIdentity()
m.pubRequests[Stri(id)] = request
return id
end function
function vizbee_check_pub_requests()
msg = m.pubRequestsPort.getMessage()
while ((msg <> invalid) AND (type(msg) = "roUrlEvent"))
code = msg.GetResponseCode()
if (code <> 200)
end if
key = Stri(msg.GetSourceIdentity())
req = m.pubRequests[key]
m.pubRequests.Delete(key)
if (req <> invalid)
if (m.pubClientPool.Count() < VIZBEE_PUBLISH_CLIENT_POOL_MAX())
m.pubClientPool.Push(req)
end if
end if
msg = m.pubRequestsPort.getMessage()
end while
end function
function vizbee_pubnub_subscribe()
if (GetGlobalAA().Lookup("VizbeeStatus") = "INACTIVE")
return false
end if
if not m.isMsgPortSet
return false
end if
if m.isSubscribed
return true
end if
timetoken = m.timetoken
if (m.subscribeTimer.TotalMilliseconds() > (m.sub_timeout * 2 * 1000))
timetoken = "0"
end if
config = GetGlobalAA().Lookup("VizbeeConfig")
uuid = m.subURIClient.Escape(config.deviceID)
filter = m.subURIClient.Escape("uuid!=") + "%27" + m.subURIClient.Escape(config.deviceID) + "%27"
url = m.origin + "/subscribe/" + m.sub_key + "/" + m.channel + "/0/" + timetoken + "?uuid=" + uuid + "&filter-expr=" + filter
m.subURIClient.SetUrl(url)
ret = m.subURIClient.AsyncGetToString()
if ret
else
end if
m.isSubscribed = ret
if (m.isSubscribed) then m.subscribeTimer.Mark()
return ret
end function
function vizbee_pubnub_is_my_response(msg) as Boolean
if (type(msg) = "roUrlEvent")
id = msg.GetSourceIdentity()
if (id = m.subURIClient.GetIdentity())
return true
end if
return false
else
return false
end if
end function
function vizbee_pubnub_parse_response(msg)
code = msg.GetResponseCode()
reason = msg.GetFailureReason()
response = msg.GetString()
if (response = "")
m.isSubscribed = false
m.Subscribe()
return invalid
end if
jo = ParseJson(response)
if ((jo = invalid) OR (NOT (type(jo) = "roArray")))
m.isSubscribed = false
m.Subscribe()
return invalid
end if
if (type(jo[0]) = "roArray")
m.isSubscribed = false
m.timetoken = jo[1]
m.Subscribe()
if (jo[0].Count() > 0)
return jo[0]
else
return invalid
end if
else
if (jo[0] = 0)
else
end if
m.isSubscribed = false
m.Subscribe()
return invalid
end if
end function
function vizbee_sync_comm_manager()
vizbee_sync_comm_map = CreateObject("roAssociativeArray")
vizbee_sync_comm_timer = CreateObject("roTimespan")
vizbee_sync_comm_timer.Mark()
config = GetGlobalAA().Lookup("VizbeeConfig")
deviceID = invalid
if type(config) = "roAssociativeArray" then deviceID = config.deviceID
return {
id        : deviceID
sessionid : vizbee_log_timestamp()
tx        : -1
txidMap             : vizbee_sync_comm_map
updateFrequencyMS   : vizbee_sync_comm_send_interval_ms(config)
timer               : vizbee_sync_comm_timer
ResetMsgPort        : vizbee_sync_comm_reset_msg_port
RecvMsgBody         : vizbee_sync_comm_recv_msg_body
SendMsg             : vizbee_sync_comm_send_msg
GetHeader           : vizbee_sync_comm_get_header
GetMsg              : vizbee_sync_comm_get_msg
shouldForwardHeaders : false
pubnub : vizbee_pubnub()
}
end function
function vizbee_sync_comm_send_interval_ms(config as dynamic) as integer
features = invalid
if type(config) = "roAssociativeArray" then features = config.features
return vizbee_videostate_sendIntervalMs(features, true) - 100
end function
function vizbee_sync_comm_get_header()
return {
id : m.id
tx : m.tx
ss : m.sessionid
}
end function
function vizbee_sync_comm_get_msg(header, body)
return {
h : header
b : body
}
end function
function vizbee_sync_comm_reset_msg_port(port)
m.pubnub.ResetMsgPort(port)
end function
function vizbee_sync_comm_recv_msg_body(msg)
if (NOT m.pubnub.IsMyResponse(msg)) then return invalid
jo = m.pubnub.ParseResponse(msg)
if (invalid = jo) then return invalid
bodies = []
for i = 0 to (jo.count() - 1)
obj = jo[i]
if ((invalid <> obj.h) AND (invalid <> obj.b))
header = obj.h
if ((invalid <> header.id) AND (invalid <> header.tx))
id = LCase(header.id)
tx = header.tx
if ((id <> LCase(m.id)) AND (Left(LCase(id),4) <> "roku"))
key = id
if (invalid <> header.ss) then key = key + header.ss
if m.txidMap.DoesExist(key) AND (tx <> 0)
if (m.txidMap.Lookup(key) < tx)
m.txidMap.AddReplace(key, tx)
if (m.shouldForwardHeaders) then
bodies.push(obj)
else
bodies.push(obj.b)
end if
else
end if
else
m.txidMap.AddReplace(key, tx)
if (m.shouldForwardHeaders) then
bodies.push(obj)
else
bodies.push(obj.b)
end if
end if
else
end if
end if
end if
end for
if (bodies.count() > 0)
return bodies
else
return invalid
end if
end function
function vizbee_sync_comm_send_msg(body, sendFlag)
send = true
if (NOT sendFlag) AND (m.timer.TotalMilliseconds() < m.updateFrequencyMS)
send = false
end if
if (GetGlobalAA().Lookup("VizbeeStatus") = "INACTIVE")
send = false
end if
if (send)
m.tx = m.tx + 1
msg = m.GetMsg(m.getHeader(), body)
m.pubnub.Publish(msg)
if vizbee_sync_comm_is_status(body)
m.timer.Mark()
end if
end if
end function
function vizbee_sync_comm_is_status(body as dynamic) as boolean
return type(body) = "roAssociativeArray" AND type(body.cmd) = "roAssociativeArray" AND body.cmd.name = "status"
end function
function vizbee_sync_controller()
config = GetGlobalAA().Lookup("VizbeeConfig")
audioTrackEnabled = {
vod: false,
live: false
}
if (config <> invalid) AND (config.features <> invalid) AND (config.features.audioTrackEnabled <> invalid)
audioTrackEnabled = config.features.audioTrackEnabled
end if
return {
state                     : vizbee_sync_state_manager()
comm                      : vizbee_presence_extension()
trackUtil                 : vizbee_roku_track_util()
isPreferredLanguageSet    : false
audioTrackEnabled         : audioTrackEnabled
appProxy                  : ""
remotePresent             : false
sendNextVideoStatus       : false
SetRemotePresent          : vizbee_sync_set_remote_present
SetAppProxy               : vizbee_sync_set_app_proxy
HandleAppEvent            : vizbee_sync_handle_app_event
HandleVideoEvent          : vizbee_sync_handle_video_event
HandleVideoStatus         : vizbee_sync_handle_video_status
HandleStartVideoFailure   : vizbee_sync_handle_start_video_failure
HandleVideoStopWithReason : vizbee_sync_handle_video_stop_with_reason
HandleAdEvent             : vizbee_sync_handle_ad_event
HandleChannelEvent        : vizbee_sync_handle_channel_event
HandleOnEvent             : vizbee_sync_handle_on_event
HandleVideoReq            : vizbee_sync_handle_video_req
connectedSenders            : []
HandleOnSenderConnected     : vizbee_sync_handle_on_sender_connected
HandleOnSenderDisconnected  : vizbee_sync_handle_on_sender_disconnected
Message                   : vizbee_sync_message
SendHello                 : vizbee_sync_send_hello
SendHelloWithType         : vizbee_sync_send_hello_with_type
}
end function
function vizbee_sync_set_remote_present()
m.remotePresent = true
end function
function vizbee_sync_set_app_proxy(proxy)
m.appProxy = proxy
end function
function vizbee_sync_send_hello()
m.SendHellowithType("upd")
end function
function vizbee_sync_send_hello_with_type(typeString)
config = GetGlobalAA().Lookup("VizbeeConfig")
status = {
hstatus: {
id   : config.deviceID
type : "SCREEN"
vip  : "false"
}
}
if (m.state.session = "VIDEO") OR (m.state.session = "AD")
state = m.state.GetState()
if (state <> invalid)
if (state.vstatus <> invalid) AND (state.vstatus.st <> "LOADING")
status.hstatus.vip = "true"
status.vinfo = state.vinfo
status.vinfoext = state.vinfoext
status.vstatus = state.vstatus
end if
end if
end if
m.comm.SendMsg(m.Message({
ns   : "video"
name : "hello"
type : typeString
}, status), true)
end function
function vizbee_sync_handle_app_event(event, param1, param2)
send = false
if (event = "SESSION_UPDATE")
state = param1
id = param2
if state = "APP"
send = m.state.UpdateSession("APP")
else if state = "VIDEO"
videoState = {
state : "unknown"
id : "unknown"
isLive : false
enableTrickPlay : true
posms : -1
durms : -1
tr: {}
}
videoState.state = "SELECTED"
videoState.id = id
send = m.state.UpdateVideo(videoState)
else if state = "AD"
send = m.state.UpdateAd("SELECTED", id, "")
end if
else if (event = "PORT_UPDATE")
portChanged = param1
port = param2
if portChanged
m.comm.ResetMsgPort(port)
else
m.comm.pubnub.Subscribe()
end if
end if
end function
function vizbee_sync_handle_video_event(msg, guid = invalid, video = invalid) As Boolean
send = false
videoState = {
state : "unknown"
id : "unknown"
isLive : false
enableTrickPlay : true
posms : -1
durms : -1
tr: {}
}
if (type(msg) = "String")
if ((msg = "INTERRUPTED") OR (msg = "FINISHED"))
videoState.state = msg
send = m.state.UpdateVideo(videoState)
end if
end if
if (m.remotePresent)
m.comm.SendMsg(m.state.GetState(), send)
end if
if (m.state.video.st = "INTERRUPTED") OR (m.state.video.st = "FINISHED")
videoState.state = "RESET"
m.state.UpdateVideo(videoState)
end if
return false
end function
function vizbee_sync_handle_video_status(status) As Boolean
if invalid = status
return false
end if
if m.state.IsAdPlaying()
return false
end if
playerFields = status
state = playerFields.state
isStoppedState = (state = "none" OR state = "stopped" OR state = "finished" OR state = "error")
if isStoppedState
m.isPreferredLanguageSet = false
if (NOT m.state.DidGetVideoUpdateFromPlayer())
return false
else if (m.state.video.st = "PAUSED_BY_AD")
return false
end if
end if
send = false
videoState = {
state : "unknown"
id : "unknown"
isLive : false
title : invalid
subtitle: invalid
imgurl : invalid
enableTrickPlay : true
posms : -1
durms : -1
tr: {}
}
if isStoppedState
if (m.state.video.st <> "FINISHED" AND m.state.video.st <> "INTERRUPTED") then
if (state = "finished") then
videoState.state = "FINISHED"
send = m.state.UpdateVideo(videoState)
else
videoState.state = "INTERRUPTED"
send = m.state.UpdateVideo(videoState)
end if
else
videoState.state = "RESET"
m.state.UpdateVideo(videoState)
m.state.UpdateSession("SCREEN")
return false
end if
else
videoInfo = vizbee_sync_normalizeVideoInfo(playerFields.vzbVideoInfo)
if videoInfo = invalid
return false
end if
videoState.id = videoInfo.guid
videoState.isLive = videoInfo.isLive
videoState.title = videoInfo.title
videoState.subtitle = videoInfo.subtitle
videoState.imgurl = videoInfo.imgurl
videoState.isDvrSupported = videoInfo.isDvrSupported
if (NOT m.state.DidGetVideoUpdateFromPlayer())
videoState.state = "SELECTED"
m.state.UpdateVideo(videoState)
end if
contentPosMs = playerFields.vzbSSAIContentPositionMs
if contentPosMs <> invalid and contentPosMs >= 0
posMs = contentPosMs
else
positionSecs = playerFields.position
if positionSecs = invalid then positionSecs = 0
posMs = positionSecs * 1000
end if
contentDurMs = playerFields.vzbSSAIContentDurationMs
if contentDurMs <> invalid and contentDurMs >= 0
durMs = contentDurMs
else
durationSecs = playerFields.duration
if durationSecs = invalid then durationSecs = 0
durMs = durationSecs * 1000
end if
videoState.posms = posMs
videoState.durms = durMs
videoState.enableTrickPlay = playerFields.enableTrickPlay
m.trackUtil.setPlayerStatus(videoState.id, playerFields)
videoState.tr = m.trackUtil.GetTrackStatus()
if (not m.audioTrackEnabled.vod = true and not videoState.isLive) or (not m.audioTrackEnabled.live = true and videoState.isLive) then
videoState.tr.availableAudioTracks = []
videoState.tr.currentAudioTrack = {}
end if
if state = "buffering" then
videoState.state = "BUFFERING"
m.state.UpdateVideo(videoState)
else if state = "playing" then
videoState.state = "PLAYING"
m.state.UpdateVideo(videoState)
if (m.audioTrackEnabled.vod = true and not videoState.isLive) or (m.audioTrackEnabled.live = true and videoState.isLive) then
if (VZB().preferredAudioLanguage <> invalid and m.isPreferredLanguageSet = false) then
originalTrackId = m.trackUtil.getTrackIdByLanguage(m.trackUtil.VizbeeRokuTrackType().AUDIO, VZB().preferredAudioLanguage)
if originalTrackId <> "" then m.appProxy.SetAudioTrack(originalTrackId)
m.isPreferredLanguageSet = true
end if
end if
else if state = "paused" then
videoState.state = "PAUSED_BY_USER"
m.state.UpdateVideo(videoState)
end if
end if
if m.sendNextVideoStatus = true
send = true
m.sendNextVideoStatus = false
end if
if (m.remotePresent)
m.comm.SendMsg(m.state.GetState(), send)
else
end if
return true
end function
function vizbee_sync_normalizeVideoInfo(videoInfo as dynamic) as dynamic
if NOT vizbee_guards_isAA(videoInfo) then return invalid
normalized = {}
normalized.Append(videoInfo)
guid = videoInfo.guid
if vizbee_guards_isString(guid)
normalized.guid = guid
else if vizbee_guards_isNumber(guid)
normalized.guid = guid.ToStr()
else
normalized.guid = ""
end if
for each field in ["isLive", "isDvrSupported"]
value = false
if vizbee_guards_isBoolean(videoInfo[field]) then value = videoInfo[field]
normalized[field] = value
end for
for each field in ["title", "subtitle", "imgurl"]
if NOT vizbee_guards_isString(videoInfo[field]) then normalized[field] = invalid
end for
return normalized
end function
function vizbee_sync_handle_start_video_failure(startVideoFailureInfo as Object) as dynamic
m.isPreferredLanguageSet = false
videoState = {
state: "INTERRUPTED"
id: "unknown"
isLive: false
title: invalid
subtitle: invalid
imgurl: invalid
enableTrickPlay: true
posms: -1
durms: -1
tr: {}
}
m.state.UpdateVideo(videoState)
m.state.UpdateSession("VIDEO")
m.comm.SendMsg(m.state.GetState(), true)
videoState.state = "RESET"
m.state.UpdateVideo(videoState)
m.state.UpdateSession("SCREEN")
end function
function vizbee_sync_handle_video_stop_with_reason(videoStopReasonInfo as object) as dynamic
m.isPreferredLanguageSet = false
videoState = {
state: "INTERRUPTED"
id: "unknown"
isLive: false
title: invalid
subtitle: invalid
imgurl: invalid
enableTrickPlay: true
posms: -1
durms: -1
tr: {}
}
m.state.UpdateVideo(videoState)
m.state.UpdateSession("VIDEO")
m.comm.SendMsg(m.state.GetState(), true)
videoState.state = "RESET"
m.state.UpdateVideo(videoState)
m.state.UpdateSession("SCREEN")
end function
function vizbee_sync_handle_ad_event(eventType, adId, duration, position) As Boolean
knownEvent = true
send = false
if (duration <> -1) then
durationMs = duration * 1000
else
durationMs = -1
end if
if (position <> -1) then
positionMs = position * 1000
else
positionMs = -1
end if
if eventType = "Start" then
send = m.state.UpdateAd("LOADING", -1, durationMs)
else if eventType = "playingStart"
send = m.state.UpdateAd("PLAYING", 0, durationMs)
else if eventType = "playingFirstQuartile" then
positionMs = Int(0.25 * durationMs)
send = m.state.UpdateAd("PLAYING", positionMs, durationMs)
else if eventType = "playingMidpoint" then
positionMs = Int(0.5 * durationMs)
send = m.state.UpdateAd("PLAYING", positionMs, durationMs)
else if eventType = "playingThirdQuartile" then
positionMs = Int(0.75 * durationMs)
send = m.state.UpdateAd("PLAYING", positionMs, durationMs)
else if eventType = "Position" then
send = m.state.UpdateAd("PLAYING", positionMs, durationMs)
else if eventType = "Close" or eventType = "Error" or eventType = "Skipped" or eventType = "Skip" then
send = m.state.UpdateAd("INTERRUPTED", "", durationMs)
else if eventType = "Complete" or eventType = "PodComplete" then
send = m.state.UpdateAd("FINISHED", "", durationMs)
else
knownEvent = false
end if
if (knownEvent AND m.remotePresent)
m.comm.SendMsg(m.state.GetState(), send)
end if
end function
function vizbee_sync_handle_channel_event(msg) As Boolean
m.state.LogState()
messages = m.comm.RecvMsg(msg)
if (messages = invalid) return false
for i = 0 to (messages.count() - 1)
body = messages[i].b
header = messages[i].h
if (m.HandleVideoReq(header, body)) then return true
end for
return false
end function
function vizbee_sync_handle_on_event(eventInfo as object) As Boolean
if eventInfo = invalid then return false
eventName = eventInfo.eventName
if eventName = invalid or eventName = "" then return false
eventData = eventInfo.eventData
if eventData = invalid then return false
m.comm.SendMsg(m.Message({
ns   : "video"
name : "event"
type : "req"
}, {
einfo: {
"type": eventName
"data": eventData
}
}), true)
return true
end function
function vizbee_sync_handle_video_req(header, body) as Boolean
breakLoop = false
if (invalid = body) then return breakLoop
if (invalid = body.cmd) OR (invalid = body.cmd.ns) then return breakLoop
cmd_ns   = LCase(body.cmd.ns)
cmd_name = LCase(body.cmd.name)
cmd_type = LCase(body.cmd.type)
if (cmd_ns <> "video") then return breakLoop
if (cmd_type <> "req") AND (cmd_type <> "rsp") AND (cmd_type <> "upd") then return breakLoop
if (cmd_type <> "req") then return breakLoop
m.SetRemotePresent()
if (cmd_name = "start_video")
m.isPreferredLanguageSet = false
if (body.vinfo <> invalid) AND (body.vinfo.id <> invalid)
starttime = vizbee_sync_validate_time(body.cmd.param)
if (starttime = invalid) then starttime = 0
starttime = Int(starttime / 1000)
url = ""
if body.vinfo.url <> invalid then
url = body.vinfo.url
end if
isLive = false
if body.vinfo.isLive <> invalid then
isLive = body.vinfo.islive
end if
videoInfo = {
guid: body.vinfo.id
deeplink: body.vinfo.deeplink
url: url
startTime : starttime
isLive : isLive
}
if body.vinfoext <> invalid then
if body.vinfoext.title <> invalid then
videoInfo.title = body.vinfoext.title
end if
if body.vinfoext.subtitle <> invalid then
videoInfo.subtitle = body.vinfoext.subtitle
end if
if body.vinfoext.desc <> invalid then
videoInfo.desc = body.vinfoext.desc
end if
if body.vinfoext.imgurl <> invalid then
videoInfo.imgurl = body.vinfoext.imgurl
end if
if body.vinfoext.cuepoints <> invalid then
videoInfo.adsInfo = {}
videoInfo.adsInfo.cuepoints = body.vinfoext.cuepoints
end if
if body.vinfoext.protocoltype <> invalid then
videoInfo.protocoltype = body.vinfoext.protocoltype
end if
if body.vinfoext.drmtype <> invalid then
videoInfo.drmtype = body.vinfoext.drmtype
end if
if body.vinfoext.drmlicenseurl <> invalid then
videoInfo.drmlicenseurl = body.vinfoext.drmlicenseurl
end if
if body.vinfoext.drmcustomdata <> invalid then
videoInfo.drmcustomdata = body.vinfoext.drmcustomdata
end if
if body.vinfoext.customstreaminfo <> invalid then
videoInfo.customstreaminfo = body.vinfoext.customstreaminfo
end if
if body.vinfoext.custommetadata <> invalid then
videoInfo.custommetadata = body.vinfoext.custommetadata
end if
if (m.audioTrackEnabled.vod = true and not videoInfo.isLive) or (m.audioTrackEnabled.live = true and videoInfo.isLive) then
if body.vinfoext.tracks <> invalid then
videoInfo.preferredTracks = {}
if body.vinfoext.tracks.currentAudioTrack <> invalid and vizbee_guards_isString(body.vinfoext.tracks.currentAudioTrack.languageCode) then
preferredAudioTrack = body.vinfoext.tracks.currentAudioTrack
videoInfo.preferredTracks.currentAudioTrack = {
lang: preferredAudioTrack.languageCode
}
VZB().preferredAudioLanguage = preferredAudioTrack.languageCode
end if
end if
end if
end if
breakLoop = m.appProxy.StartVideo(videoInfo)
if breakLoop then
end if
end if
else if (cmd_name = "status")
if (m.state.session = "VIDEO")
state = m.state.GetState()
m.comm.SendMsg(state, true)
else
end if
else if (cmd_name = "play")
if (m.state.session = "VIDEO")
success = m.appProxy.PlayVideo()
else
end if
else if (cmd_name = "pause")
if (m.state.session = "VIDEO")
success = m.appProxy.PauseVideo()
else
end if
else if (cmd_name = "seek")
if (type(body.cmd.param) = "String") AND (m.state.session = "VIDEO")
time = vizbee_sync_validate_time(body.cmd.param)
if (time <> invalid)
success = m.appProxy.Seek(time)
end if
end if
else if (cmd_name = "changeaudiotrack")
if (m.audioTrackEnabled.vod = true and not m.state.isLive) or (m.audioTrackEnabled.live = true and m.state.isLive) then
param = body.cmd.param
trackId = invalid
if vizbee_guards_isInteger(param)
trackId = param
else if vizbee_guards_isNonEmptyString(param) and CreateObject("roRegex", "^\d+$", "").IsMatch(param)
trackId = StrToI(param)
end if
if trackId <> invalid AND (m.state.session = "VIDEO")
success = m.appProxy.changeAudioTrackById(trackId)
preferredLanguage = m.trackUtil.getTrackLanguageById(m.trackUtil.VizbeeRokuTrackType().AUDIO, trackId)
if (preferredLanguage <> invalid) then
VZB().preferredAudioLanguage = preferredLanguage
end if
end if
end if
else if (cmd_name = "stop")
if (m.state.session = "VIDEO" or m.state.session = "AD")
reason = "stop_reason_unknown"
if (type(body.cmd.param) = "String")
reason = LCase(body.cmd.param)
end if
success = m.appProxy.StopVideo(reason)
else
end if
else if (cmd_name = "exit")
else if (cmd_name = "hello")
if ((cmd_type = "req") AND (LCASE(body.hstatus.type) <> "screen")) then
m.SendHelloWithType("rsp")
else
end if
else if (cmd_name = "event")
if body.einfo <> invalid
eventInfo = body.einfo
if eventInfo <> invalid AND eventInfo.type <> invalid AND eventInfo.data <> invalid
eventType = LCase(eventInfo.type)
if eventType = "tv.vizbee.homesign.signin"
ret = VZB().metrics.trackScreenSignIn(eventInfo.data.authInfo)
end if
if header <> invalid and header.ssinfo <> invalid then
senderInfo = vizbee_sync_parse_sender_info_from_sender_session_info(header.ssinfo)
eventInfo.append({senderInfo: senderInfo})
end if
end if
success = m.appProxy.OnEvent(eventInfo)
end if
end if
return breakLoop
end function
function vizbee_sync_validate_time(time) as Dynamic
if (type(time) <> "String") then return invalid
time = time.toInt()
if (time = invalid) then return invalid
if (time < 0) then return invalid
return time
end function
function vizbee_sync_handle_on_sender_connected(senderMap as Object, newSenderInfo as Dynamic)
m.connectedSenders = vizbee_sync_convert_sender_map_to_list(senderMap)
m.sendNextVideoStatus = true
ret = VZB().metrics.onSendersUpdate(senderMap, newSenderInfo)
if (m.appProxy <> invalid AND newSenderInfo <> invalid AND newSenderInfo.ssinfo <> invalid)
device = vizbee_sync_parse_device_info_from_sender_session_info(newSenderInfo.ssinfo)
m.appProxy.onPresenceEvent({
event: "JOIN"
device: device
})
end if
end function
function vizbee_sync_handle_on_sender_disconnected(senderMap as Object, disconnectedSenderInfo as Dynamic)
m.connectedSenders = vizbee_sync_convert_sender_map_to_list(senderMap)
ret = VZB().metrics.onSendersUpdate(senderMap, invalid)
if (m.appProxy <> invalid AND disconnectedSenderInfo <> invalid AND disconnectedSenderInfo.ssinfo <> invalid)
device = vizbee_sync_parse_device_info_from_sender_session_info(disconnectedSenderInfo.ssinfo)
m.appProxy.onPresenceEvent({
event: "LEAVE"
device: device
})
end if
end function
function vizbee_sync_message(cmd, objects = invalid)
body = {
vers: 1
}
if (cmd <> invalid) then body.cmd = cmd
if (type(objects) = "roAssociativeArray")
for each key in objects
body[key] = objects[key]
next
end if
return body
end function
function vizbee_sync_parse_sender_info_from_sender_session_info(senderSessionInfo as object) as object
senderInfo = {}
if senderSessionInfo <> invalid
senderInfo = {
"deviceId": senderSessionInfo.REMOTE_DEVICE_ID
"deviceType": senderSessionInfo.REMOTE_DEVICE_TYPE
"friendlyName": senderSessionInfo.REMOTE_FRIENDLY_NAME
"sessionId": senderSessionInfo.REMOTE_NETWORK_SESSION_ID
}
end if
return senderInfo
end function
function vizbee_sync_parse_device_info_from_sender_session_info(senderSessionInfo as object) as object
senderInfo = {}
if senderSessionInfo <> invalid
senderInfo = {
"deviceId": senderSessionInfo.REMOTE_DEVICE_ID
"deviceType": senderSessionInfo.REMOTE_DEVICE_TYPE
"friendlyName": senderSessionInfo.REMOTE_FRIENDLY_NAME
"modelName": senderSessionInfo.REMOTE_MODEL_NAME
"modelNumber": senderSessionInfo.REMOTE_MODEL_NUMBER
"manufacturer": senderSessionInfo.REMOTE_MANUFACTURER
"sessionId": senderSessionInfo.REMOTE_NETWORK_SESSION_ID
}
end if
return senderInfo
end function
function vizbee_sync_convert_sender_map_to_list(senderMap as Object) as Object
deviceList = []
if (senderMap <> invalid)
for each key in senderMap
senderDeviceInfo = senderMap[key].deviceInfo
if (senderDeviceInfo <> invalid AND senderDeviceInfo.ssinfo <> invalid)
deviceInfoFromSender = vizbee_sync_parse_device_info_from_sender_session_info(senderDeviceInfo.ssinfo)
deviceList.push(deviceInfoFromSender)
end if
next
end if
return deviceList
end function
function vizbee_sync_state_manager()
return {
session         : "SCREEN"
video           : vizbee_sync_state_video()
ad              : vizbee_sync_state_ad()
lastVideoIDFromSync : invalid
UpdateSession   : vizbee_sync_update_session
UpdateVideo     : vizbee_sync_update_video
UpdateAd        : vizbee_sync_update_ad
ResetAd         : vizbee_sync_reset_ad
SetAdDetails    : vizbee_sync_set_ad_details
IsAdPlaying     : vizbee_sync_is_ad_playing
GetState        : vizbee_sync_get_state
DidGetVideoUpdateFromPlayer : vizbee_sync_did_get_video_update_from_player
LogState        : vizbee_sync_state_log
isLive          : false
title          : invalid
subtitle       : invalid
imgurl         : invalid
customStreamInfo : invalid
customMetadata : invalid
GetVideoSessionID           : vizbee_sync_state_video_session_id
TrackAdView                 : vizbee_sync_track_ad_view
FlushAdView                 : vizbee_sync_flush_ad_view
TrackAdViewIfDurationFinal  : vizbee_sync_track_ad_view_if_duration_final
SendPendingAdViews          : vizbee_sync_send_pending_ad_views
elapsedPlayTimeTracker      : vizbee_elapsed_playtime_tracker()
lasttime        : 0
adlasttime      : 0
adViewTrackedId : ""
adDetails       : invalid
pendingAdViews  : []
}
end function
function vizbee_sync_state_log()
end function
function vizbee_sync_get_state() as Object
state = {
vers: 1
cmd: {
type: "upd"
ns:   "video"
name: "status"
}
}
if (m.session = "VIDEO")
state.vinfo = {
id: m.video.id
url: ""
isLive: m.isLive
}
state.vinfoext = {
title: ""
imgurl: ""
}
if (invalid <> m.title)
state.vinfoext.title = m.title
end if
if (invalid <> m.subtitle)
state.vinfoext.subtitle = m.subtitle
end if
if (invalid <> m.imgurl)
state.vinfoext.imgurl = m.imgurl
end if
if (invalid <> m.customStreamInfo)
state.vinfoext.customStreamInfo = m.customStreamInfo
end if
if (invalid <> m.customMetadata)
state.vinfoext.customMetadata = m.customMetadata
end if
if (m.isLive = true)
state.vinfoext.isdvrsupported = (m.isDvrSupported = true)
end if
state.vstatus = m.video
else if (m.session = "AD")
state.vinfo = {
id: m.video.id
url: ""
isLive : m.isLive
}
state.vinfoext = {
title: ""
imgurl: ""
}
if (invalid <> m.title)
state.vinfoext.title = m.title
end if
if (invalid <> m.subtitle)
state.vinfoext.subtitle = m.subtitle
end if
if (invalid <> m.imgurl)
state.vinfoext.imgurl = m.imgurl
end if
if (invalid <> m.customStreamInfo)
state.vinfoext.customStreamInfo = m.customStreamInfo
end if
if (invalid <> m.customMetadata)
state.vinfoext.customMetadata = m.customMetadata
end if
if (m.isLive = true)
state.vinfoext.isdvrsupported = (m.isDvrSupported = true)
end if
state.vstatus = m.video
state.adstatus = m.ad
else if (m.session = "SCREEN")
end if
return state
end function
function vizbee_sync_update_session(ss)
m.LogState()
if (m.session = "VIDEO" AND ss = "SCREEN")
if (m.video.st <> "FINISHED")
m.video.st = "INTERRUPTED"
end if
end if
if (m.session = "AD" AND ss = "SCREEN")
if (m.video.st <> "FINISHED")
m.video.st = "INTERRUPTED"
end if
if (m.ad.st <> "FINISHED")
m.ad.st = "INTERRUPTED"
end if
end if
m.session = ss
return true
end function
function vizbee_sync_did_get_video_update_from_player() as Boolean
if ((m.session = "SCREEN") OR (m.session = "VIDEO" AND m.video.st = "LOADING"))
return false
end if
return true
end function
function vizbee_sync_update_video(videoState)
m.LogState()
m.session = "VIDEO"
sendFlag = true
m.title = videoState.title
m.imgurl = videoState.imgurl
if videoState.subtitle <> invalid
m.subtitle = videoState.subtitle
end if
event = videoState.state
if ((event <> "SELECTED") AND (event <> "INTERRUPTED") AND (event <> "FINISHED") AND (event <> "RESET")) then
if (videoState.id <> m.video.id) then
event = "SELECTED"
end if
end if
if (event = "SELECTED")
m.FlushAdView()
duplicate = false
if ((m.video.st = "LOADING") AND (m.video.id = videoState.id))
duplicate = true
end if
m.video.st = "LOADING"
m.video.id = videoState.id
if (m.video.id <> m.lastVideoIDFromSync)
m.lastVideoIDFromSync = invalid
end if
if (videoState.isLive = true)
m.isLive = true
else
m.isLive = false
end if
if (videoState.isDvrSupported = true)
m.isDvrSupported = true
else
m.isDvrSupported = false
end if
m.video.po = -1
m.video.du = -1
if videoState.customStreamInfo <> invalid
m.customStreamInfo = videoState.customStreamInfo
end if
if videoState.customMetadata <> invalid
m.customMetadata = videoState.customMetadata
end if
m.elapsedPlayTimeTracker.reset()
m.lasttime = 0
m.ResetAd()
if (NOT duplicate)
m.video.ss = m.GetVideoSessionID()
ret = VZB().metrics.trackScreenViewStart(m)
m.SendPendingAdViews()
end if
return true
else if (event = "LOADING")
if (m.video.st = "LOADING")
sendFlag = false
end if
m.video.st = "LOADING"
m.elapsedPlayTimeTracker.setNotPlaying()
m.lasttime = 0
return sendFlag
else if (event = "BUFFERING")
if (m.video.st = "BUFFERING")
sendFlag = false
end if
m.video.st = "BUFFERING"
m.elapsedPlayTimeTracker.setNotPlaying()
m.lasttime = 0
return sendFlag
else if (event = "PLAYING")
if (m.video.st = "PLAYING")
sendFlag = false
end if
if (videoState.posms >= (m.lasttime + 1000))
m.lasttime = videoState.posms
sendFlag = true
end if
m.video.st = "PLAYING"
m.video.po = videoState.posms
m.video.du = videoState.durms
m.video.tr = videoState.tr
m.video.tp = videoState.enableTrickPlay
m.elapsedPlayTimeTracker.setPlaying()
ret = VZB().metrics.trackScreenViewDuration(m)
return sendFlag
else if (event = "PAUSED_BY_USER")
m.video.st = "PAUSED_BY_USER"
m.video.po = videoState.posms
m.video.du = videoState.durms
m.video.tr = videoState.tr
m.elapsedPlayTimeTracker.setNotPlaying()
return true
else if (event = "RESUMED")
m.video.st = "PLAYING"
m.video.tr = videoState.tr
m.elapsedPlayTimeTracker.setPlaying()
return true
else if (event = "PAUSED_FOR_AD")
m.video.st = "PAUSED_BY_AD"
m.video.tr = videoState.tr
m.elapsedPlayTimeTracker.setNotPlaying()
return true
else if (event = "PLAY_PAUSE_TOGGLE")
if (m.video.st = "PLAYING")
m.video.st = "PAUSED_BY_USER"
m.elapsedPlayTimeTracker.setNotPlaying()
else
m.video.st = "PLAYING"
m.elapsedPlayTimeTracker.setPlaying()
end if
m.video.tr = videoState.tr
return true
else if (event = "INTERRUPTED")
if (m.video.st = "INTERRUPTED" OR m.video.st = "FINISHED")
return false
end if
m.video.st = "INTERRUPTED"
m.elapsedPlayTimeTracker.setNotPlaying()
m.lasttime = 0
return true
else if (event = "FINISHED")
m.video.st = "FINISHED"
m.elapsedPlayTimeTracker.setNotPlaying()
m.lasttime = 0
return true
else if (event = "RESET")
m.FlushAdView()
m.video.id = videoState.id
if (m.video.id <> m.lastVideoIDFromSync)
m.lastVideoIDFromSync = invalid
end if
m.video.ss = "UNKNOWN"
m.video.po = -1
m.video.du = -1
m.video.tr = {}
m.title = invalid
m.subtitle = invalid
m.imgurl = invalid
m.isDvrSupported = false
m.customStreamInfo = invalid
m.customMetadata = invalid
m.elapsedPlayTimeTracker.reset()
m.lasttime = 0
m.ResetAd()
return false
end if
end function
function vizbee_sync_update_ad(event, param1, param2) as Boolean
m.session = "AD"
sendFlag = true
if (event = "SELECTED")
if (m.ad.id <> param1) then m.FlushAdView()
m.video.st = "PAUSED_BY_AD"
m.ad.st = "LOADING"
m.ad.id = param1
m.ad.po = -1
m.ad.du = -1
m.adlasttime = 0
return true
else if (event = "LOADING")
if (m.ad.st = "LOADING")
sendFlag = false
end if
m.ad.st = "LOADING"
m.video.st = "PAUSED_BY_AD"
m.adlasttime = 0
m.ad.po = -1
m.ad.du = param2
if (m.adDetails <> invalid and m.adDetails.videoPositionMs < 0)
m.adDetails.videoPositionMs = m.video.po
end if
m.TrackAdViewIfDurationFinal()
return sendFlag
else if (event = "PLAYING")
if (m.ad.st = "PLAYING")
sendFlag = false
end if
if (param1 >= (m.adlasttime + 1000))
m.adlasttime = param1
sendFlag = true
end if
m.ad.st = "PLAYING"
m.video.st = "PAUSED_BY_AD"
m.ad.po = param1
m.ad.du = param2
m.TrackAdViewIfDurationFinal()
return sendFlag
else if (event = "INTERRUPTED")
if (vizbee_guards_isNumber(param2) and param2 > 0) then m.ad.du = param2
m.FlushAdView()
m.ad.st = "INTERRUPTED"
m.adlasttime = 0
return true
else if (event = "FINISHED")
if (vizbee_guards_isNumber(param2) and param2 > 0) then m.ad.du = param2
m.ad.st = "FINISHED"
m.adlasttime = 0
m.ad.po = m.ad.du
m.TrackAdView()
return true
end if
return true
end function
function vizbee_sync_track_ad_view() as Boolean
if ((m.ad = invalid) or (vizbee_guards_isNonEmptyString(m.ad.id) = false))
return false
end if
if (m.adViewTrackedId = m.ad.id)
return false
end if
if (m.video = invalid)
return false
end if
if ((vizbee_guards_isNonEmptyString(m.video.ss) = false) or (m.video.ss = "UNKNOWN"))
vizbee_sync_hold_ad_view(m)
return false
end if
vizbee = VZB()
if ((vizbee = invalid) or (vizbee.metrics = invalid))
return false
end if
m.adViewTrackedId = m.ad.id
return vizbee.metrics.trackScreenAdView(m)
end function
function vizbee_sync_hold_ad_view(state as object) as void
details = invalid
if (state.adDetails <> invalid)
details = {}
details.Append(state.adDetails)
if (vizbee_guards_isNumber(details.adIndex) and details.adIndex = 1) then state.pendingAdViews = []
end if
ad = {}
ad.Append(state.ad)
if (state.pendingAdViews.Count() >= 10) then state.pendingAdViews.Shift()
state.pendingAdViews.Push({ ad: ad, adDetails: details, heldAtSec: vizbee_sync_now_seconds() })
state.adViewTrackedId = state.ad.id
end function
function vizbee_sync_send_pending_ad_views() as Boolean
pending = m.pendingAdViews
if (pending.Count() = 0) then return false
m.pendingAdViews = []
vizbee = VZB()
if ((vizbee = invalid) or (vizbee.metrics = invalid)) then return false
nowSec = vizbee_sync_now_seconds()
for each held in pending
if ((nowSec - held.heldAtSec) <= 300)
view = {}
view.Append(m)
view.ad = held.ad
view.adDetails = held.adDetails
vizbee.metrics.trackScreenAdView(view)
end if
end for
return true
end function
function vizbee_sync_now_seconds() as integer
return CreateObject("roDateTime").AsSeconds()
end function
function vizbee_sync_track_ad_view_if_duration_final() as Boolean
if (m.adDetails <> invalid and m.adDetails.durationFinal <> invalid and m.adDetails.durationFinal = false)
return false
end if
return m.TrackAdView()
end function
function vizbee_sync_flush_ad_view() as Boolean
if ((m.ad = invalid) or (m.ad.st <> "PLAYING"))
return false
end if
return m.TrackAdView()
end function
function vizbee_sync_reset_ad() as Boolean
m.ad.st = "NONE"
m.ad.id = ""
m.ad.po = -1
m.ad.du = -1
m.ad.qu = -1
m.adlasttime = 0
m.adViewTrackedId = ""
m.adDetails = invalid
return true
end function
function vizbee_sync_set_ad_details(details as dynamic) as Boolean
m.adDetails = details
return true
end function
function vizbee_sync_state_video()
return {
id : ""
ss : ""
st : "NONE"
po : -1
du : -1
}
end function
function vizbee_sync_state_ad()
return {
id : ""
st : "NONE"
po : -1
du : -1
qu : -1
}
end function
function vizbee_sync_is_ad_playing() as Boolean
if m.ad.st <> "NONE" and m.ad.st <> "INTERRUPTED" and m.ad.st <> "FINISHED" and m.video.st = "PAUSED_BY_AD"
return true
end if
return false
end function
function vizbee_sync_state_video_session_id()
sessionID = "UNKNOWN"
config = VZB().config
if (config <> invalid)
properties = config.properties
if (properties <> invalid)
appId = ""
if vizbee_guards_isString(properties.appID) = true
appId = properties.appID
end if
deviceType = "ROKU"
uuid = CreateObject("roDeviceInfo").GetRandomUUID()
currentTimeStamp = vizbee_metrics_utils_get_timestamp()
sessionID = appId + ":" + deviceType + ":" + uuid + ":" + currentTimeStamp
end if
end if
return sessionID
end function
function vizbee_tracks_createAudioTrack() as Object
return {
_trackType: "AUDIO",
_originalId: "",
_id: -1,
_label: "",
_lang: "",
getOriginalId: vizbee_tracks_getOriginalId,
getId: vizbee_tracks_getId,
getLabel: vizbee_tracks_getLabel,
getLang: vizbee_tracks_getLang,
fromJSON: vizbee_tracks_fromJSON
}
end function
function vizbee_tracks_getLabel() as String
return m._label
end function
function vizbee_tracks_createTextTrack() as Object
return {
_trackType: "TEXT",
_originalId: "",
_id: -1,
_lang: "",
getOriginalId: vizbee_tracks_getOriginalId,
getId: vizbee_tracks_getId,
getLang: vizbee_tracks_getLang,
fromJSON: vizbee_tracks_fromJSON
}
end function
function vizbee_tracks_getOriginalId() as String
return m._originalId
end function
function vizbee_tracks_getId() as Integer
return m._id
end function
function vizbee_tracks_getLang() as String
return m._lang
end function
function vizbee_tracks_fromJSON(trackInfo as Object) as Void
if trackInfo = invalid then
return
end if
if trackInfo.trackType = invalid then
trackInfo.trackType = m._trackType
end if
m._trackType = trackInfo.trackType
m._originalId = trackInfo.originalId
m._id = trackInfo.id
m._lang = trackInfo.lang
if m.DoesExist("_label") then m._label = trackInfo.label
end function
function vizbee_collection_contains(arr as object, value as string) as boolean
for each entry in arr
if vizbee_guards_isString(entry) and entry = value
return true
end if
end for
return false
end function
function vizbee_collection_getFirstDiffKey(assocArray1 as dynamic, assocArray2 as dynamic) as dynamic
if not vizbee_guards_isAA(assocArray1) or not vizbee_guards_isAA(assocArray2) then
return invalid
end if
for each key in assocArray2
if assocArray1[key] = invalid
return key
end if
end for
return invalid
end function
function vizbee_collection_getLatestObject(assocArray as dynamic) as dynamic
if not vizbee_guards_isAA(assocArray) then
return invalid
end if
keys = assocArray.Keys()
if keys.Count() > 0 then
return assocArray[keys[keys.Count() - 1]]
end if
return invalid
end function
function vizbee_filter_util() as Object
return {
_regexCache: {}
matchesFilter: vizbee_filter_util_matchesFilter
matchesActionObject: vizbee_filter_util_matchesActionObject
matchesPattern: vizbee_filter_util_matchesPattern
matchesRegexPattern: vizbee_filter_util_matchesRegexPattern
escapeRegexAndConvertWildcards: vizbee_filter_util_escapeRegexAndConvertWildcards
getOrCreateRegex: vizbee_filter_util_getOrCreateRegex
}
end function
function vizbee_filter_util_matchesFilter(filter as Object, eventData as Object) as Boolean
if eventData = invalid or GetInterface(eventData, "ifAssociativeArray") = invalid then
return false
end if
if filter = invalid or filter.actionRules = invalid or filter.actionRules.actionMatcher = invalid then
return true
end if
actionMatcher = filter.actionRules.actionMatcher
if actionMatcher.Count() = 0 then
return true
end if
for each matcherRule in actionMatcher
if m.matchesActionObject(matcherRule, eventData) then
return true
end if
end for
return false
end function
function vizbee_filter_util_matchesActionObject(matcherRule as Object, eventData as Object) as Boolean
if matcherRule = invalid or eventData = invalid then
return false
end if
for each key in matcherRule
pattern = matcherRule[key]
if not eventData.DoesExist(key) then
return false
end if
eventValue = eventData[key]
if not m.matchesPattern(eventValue, pattern) then
return false
end if
end for
return true
end function
function vizbee_filter_util_matchesPattern(value as Dynamic, pattern as Dynamic) as Boolean
if value = invalid or pattern = invalid then
return false
end if
if GetInterface(pattern, "ifBoolean") <> invalid then
if GetInterface(value, "ifBoolean") <> invalid then
return value = pattern
end if
return false
end if
if GetInterface(pattern, "ifString") <> invalid and GetInterface(value, "ifString") <> invalid then
return m.matchesRegexPattern(value, pattern)
end if
return false
end function
function vizbee_filter_util_matchesRegexPattern(value as String, pattern as String) as Boolean
if value = "" or pattern = "" then
return value = pattern
end if
isNegation = false
if Left(pattern, 1) = "!" then
isNegation = true
pattern = Mid(pattern, 2)
if pattern = "" then
return false
end if
end if
regexPattern = m.escapeRegexAndConvertWildcards(pattern)
regex = m.getOrCreateRegex(regexPattern)
if regex = invalid then
matchFound = (value = pattern)
else
matchFound = regex.IsMatch(value)
end if
if isNegation then
return not matchFound
else
return matchFound
end if
end function
function vizbee_filter_util_escapeRegexAndConvertWildcards(pattern as String) as String
pattern = pattern.Replace(".*", "<!WILDCARD!>")
regexPattern = pattern.Replace("\", "\\")
regexPattern = regexPattern.Replace(".", "\.")
regexPattern = regexPattern.Replace("+", "\+")
regexPattern = regexPattern.Replace("?", "\?")
regexPattern = regexPattern.Replace("^", "\^")
regexPattern = regexPattern.Replace("$", "\$")
regexPattern = regexPattern.Replace("(", "\(")
regexPattern = regexPattern.Replace(")", "\)")
regexPattern = regexPattern.Replace("[", "\[")
regexPattern = regexPattern.Replace("]", "\]")
regexPattern = regexPattern.Replace("{", "\{")
regexPattern = regexPattern.Replace("}", "\}")
regexPattern = regexPattern.Replace("|", "\|")
regexPattern = regexPattern.Replace("*", ".*")
regexPattern = regexPattern.Replace("<!WILDCARD!>", ".*")
if Left(regexPattern, 2) <> ".*" then
regexPattern = "^" + regexPattern
end if
if Right(regexPattern, 2) <> ".*" then
regexPattern = regexPattern + "$"
end if
return regexPattern
end function
function vizbee_filter_util_getOrCreateRegex(pattern as String) as Dynamic
if m._regexCache.DoesExist(pattern) then
return m._regexCache[pattern]
end if
regex = invalid
try
regex = CreateObject("roRegex", pattern, "i")
if regex <> invalid then
m._regexCache[pattern] = regex
end if
catch e
regex = invalid
end try
return regex
end function
function vizbee_http_get(request as dynamic, timeout = 2500 as integer) as dynamic
response = invalid
if (request = invalid) then return response
request = vizbee_http_prepareRequest(request)
request.SetPort(CreateObject("roMessagePort"))
timer = CreateObject("roTimespan")
timer.Mark()
if (request.AsyncGetToString())
event = wait(timeout, request.GetPort())
if (type(event) = "roUrlEvent")
if (event.GetResponseCode() <> 500)
response = event.GetString()
end if
else if (event = invalid)
request.AsyncCancel()
end if
end if
if (response <> invalid)
response = ParseJSON(response)
end if
return response
end function
function vizbee_http_prepareRequest(request as object) as object
request.EnablePeerVerification(false)
request.SetCertificatesFile("common:/certs/ca-bundle.crt")
request.InitClientCertificates()
request.AddHeader("Content-Type", "application/json")
request.AddHeader("Vizbee-Version", "1.0.0 " + vizbee_http_iso8601Date(CreateObject("roDateTime")))
request.RetainBodyOnError(true)
return request
end function
function vizbee_http_iso8601Date(date as object) as string
d = vizbee_log_padLeft(date.GetYear().ToStr(), 4)
d = d + "-" + vizbee_log_padLeft(date.GetMonth().ToStr(), 2)
d = d + "-" + vizbee_log_padLeft(date.GetDayOfMonth().ToStr(), 2)
d = d + "T" + vizbee_log_padLeft(date.GetHours().ToStr(), 2)
d = d + ":" + vizbee_log_padLeft(date.GetMinutes().ToStr(), 2)
d = d + ":" + vizbee_log_padLeft(date.GetSeconds().ToStr(), 2) + ".000Z"
return d
end function
function vizbee_json_flatten(data as dynamic) as object
result = {}
if type(data) = "roAssociativeArray" or type(data) = "roArray"
vizbee_json_flattenInto(result, data, "")
end if
return result
end function
sub vizbee_json_flattenInto(result as object, cur as dynamic, prop as string)
if type(cur) = "roAssociativeArray"
for each key in cur
fullKey = key
if prop <> ""
fullKey = prop + "." + fullKey
end if
vizbee_json_flattenInto(result, cur[key], fullKey)
end for
else if type(cur) = "roArray"
if (cur.count() = 0 and prop <> "")
result[prop] = []
else
for i = 0 to (cur.count() - 1)
vizbee_json_flattenInto(result, cur[i], prop + "[" + i.ToStr() + "]")
end for
end if
else if prop <> ""
result[prop] = cur
end if
end sub
function vizbee_roku_connection_info_util_constructor()
this = {}
rokuDeviceInfo = CreateObject("roDeviceInfo")
this._connectionInfo = rokuDeviceInfo.GetConnectionInfo()
this.getRokuConnectionType = vizbee_roku_connection_info_util_getRokuConnectionType
this.getRokuInternalIPAddress = vizbee_roku_connection_info_util_getRokuInternalIPAddress
this.getRokuIPv6Addresses = vizbee_roku_connection_info_util_getRokuIPv6Addresses
this.getRokuSSID = vizbee_roku_connection_info_util_getRokuSSID
return this
end function
function vizbee_roku_connection_info_util_getRokuConnectionType() as String
connectionType = m._connectionInfo.type
if vizbee_guards_isString(connectionType) then return connectionType
return ""
end function
function vizbee_roku_connection_info_util_getRokuInternalIPAddress() as String
internalIPAddress = ""
ipAddress = m._connectionInfo.ip
if vizbee_guards_isNonEmptyString(ipAddress)
internalIPAddress = ipAddress
end if
return internalIPAddress
end function
function vizbee_roku_connection_info_util_getRokuIPv6Addresses() as dynamic
ipv6Addresses = m._connectionInfo.ipv6
if vizbee_guards_isNonEmptyArray(ipv6Addresses)
validIPv6Addresses = []
for each ipv6Address in ipv6Addresses
if vizbee_guards_isString(ipv6Address) and not vizbee_roku_connection_info_util_isLocalOrLoopbackIPv6(ipv6Address)
ipv6Address = vizbee_roku_connection_info_util_removeIPv6Subnet(ipv6Address)
validIPv6Addresses.push(ipv6Address)
end if
end for
return validIPv6Addresses
end if
return []
end function
function vizbee_roku_connection_info_util_getRokuSSID() as String
ssid = "unknown"
if m.getRokuConnectionType() = "WiFiConnection" then
connectionSSID = m._connectionInfo.ssid
if vizbee_guards_isNonEmptyString(connectionSSID) then ssid = connectionSSID
end if
return ssid
end function
function vizbee_roku_connection_info_util_isLocalOrLoopbackIPv6(value as string) as boolean
regex = CreateObject("roRegEx", "^(f|::)", "i")
return regex.IsMatch(LCase(value.Trim()))
end function
function vizbee_roku_connection_info_util_removeIPv6Subnet(ipv6Address as string) as string
regex = CreateObject("roRegEx", "^(.*?)(\/\d+)$", "i")
if regex.IsMatch(ipv6Address) then
return regex.Replace(ipv6Address, "\1")
end if
return ipv6Address
end function
function vizbee_roku_device_info_util_constructor()
this = {}
this._deviceInfo = CreateObject("roDeviceInfo")
this.getRokuOSVersion = vizbee_roku_device_info_util_getRokuOSVersion
this.getRokuMake = vizbee_roku_device_info_util_getRokuMake
return this
end function
function vizbee_roku_device_info_util_getRokuOSVersion() as String
rokuOSFullVersion = "UNKNOWN"
osVersion = m._deviceInfo.GetOSVersion()
if vizbee_guards_isAA(osVersion) then
if vizbee_guards_isString(osVersion.major) then
rokuOSFullVersion = osVersion.major
end if
if vizbee_guards_isString(osVersion.minor) then
rokuOSFullVersion = rokuOSFullVersion + "." + osVersion.minor
end if
if vizbee_guards_isString(osVersion.revision) then
rokuOSFullVersion = rokuOSFullVersion + "." + osVersion.revision
end if
if vizbee_guards_isString(osVersion.build) then
rokuOSFullVersion = rokuOSFullVersion + " (build " + osVersion.build + ")"
end if
end if
return rokuOSFullVersion
end function
function vizbee_roku_device_info_util_getRokuMake() as String
rokuMake = "UNKNOWN"
modelDetails = m._deviceInfo.GetModelDetails()
if vizbee_guards_isAA(modelDetails) and vizbee_guards_isString(modelDetails.VendorName) then
rokuMake = modelDetails.VendorName
end if
return rokuMake
end function
function vizbee_roku_track_util()
this = {
VizbeeRokuTrackType: vizbee_tracks_type
setPlayerStatus: vizbee_tracks_setPlayerStatus
getTrackStatus: vizbee_tracks_getTrackStatus
getTracks: vizbee_tracks_getTracks
getActiveTrack: vizbee_tracks_getActiveTrack
getTrackIdByLanguage: vizbee_tracks_getTrackIdByLanguage
getTrackLanguageById: vizbee_tracks_getTrackLanguageById
getOriginalTrackId: vizbee_tracks_getOriginalTrackId
getTextTracksFromStatus: vizbee_tracks_getTextTracksFromStatus
getActiveTextTrackFromStatus: vizbee_tracks_getActiveTextTrackFromStatus
getTextTrackInSyncFormat: vizbee_tracks_getTextTrackInSyncFormat
getAudioTracksFromStatus: vizbee_tracks_getAudioTracksFromStatus
getActiveAudioTrackFromStatus: vizbee_tracks_getActiveAudioTrackFromStatus
getAudioTrackInSyncFormat: vizbee_tracks_getAudioTrackInSyncFormat
getLanguageLabelFromCode: vizbee_tracks_getLanguageLabelFromCode
getPlayerField: vizbee_tracks_getPlayerField
getAvailableAudioTracksRaw: vizbee_tracks_getAvailableAudioTracksRaw
getAvailableTextTracksRaw: vizbee_tracks_getAvailableTextTracksRaw
}
return this
end function
function vizbee_tracks_type() as object
return {
TEXT: "TEXT",
AUDIO: "AUDIO"
}
end function
function vizbee_tracks_setPlayerStatus(videoId as dynamic, playerFields = invalid as dynamic) as void
m.playerFields = playerFields
hasKey = (videoId <> invalid)
if hasKey
hasKey = (type(videoId) = "String" or type(videoId) = "roString")
end if
if hasKey
hasKey = (videoId <> "")
end if
if NOT hasKey
m.cachedAudioTracksRaw = invalid
m.cachedTextTracksRaw = invalid
m.cachedTracksVideoId = invalid
else if videoId <> m.cachedTracksVideoId
m.cachedAudioTracksRaw = invalid
m.cachedTextTracksRaw = invalid
m.cachedTracksVideoId = videoId
end if
end function
function vizbee_tracks_getPlayerField(fieldName as String) as Dynamic
if type(m.playerFields) <> "roAssociativeArray" then return invalid
return m.playerFields[fieldName]
end function
function vizbee_tracks_getAvailableAudioTracksRaw() as Dynamic
if m.playerFields = invalid then return []
tracks = m.getPlayerField("availableAudioTracks")
if tracks = invalid then tracks = []
if vizbee_tracks_isSameTrackList(m.cachedAudioTracksRaw, tracks) then return m.cachedAudioTracksRaw
m.cachedAudioTracksRaw = tracks
m.cachedAudioTracks = invalid
m.cachedAudioTracksSync = invalid
m.cachedActiveAudio = invalid
return tracks
end function
function vizbee_tracks_getAvailableTextTracksRaw() as Dynamic
if m.playerFields = invalid then return []
tracks = m.getPlayerField("availableSubtitleTracks")
if tracks = invalid then tracks = []
if vizbee_tracks_isSameTrackList(m.cachedTextTracksRaw, tracks) then return m.cachedTextTracksRaw
m.cachedTextTracksRaw = tracks
m.cachedTextTracks = invalid
m.cachedTextTracksSync = invalid
m.cachedActiveText = invalid
return tracks
end function
function vizbee_tracks_isSameTrackList(cached as Dynamic, tracks as Dynamic) as Boolean
if type(cached) <> "roArray" or type(tracks) <> "roArray" then return false
if cached.Count() <> tracks.Count() then return false
for i = 0 to tracks.Count() - 1
a = cached[i]
b = tracks[i]
if type(a) <> "roAssociativeArray" or type(b) <> "roAssociativeArray" then return false
if a.Count() <> b.Count() then return false
for each key in b
if NOT a.DoesExist(key) then return false
va = a[key]
vb = b[key]
typeA = type(va)
if typeA <> type(vb) then return false
if typeA <> "Invalid" and typeA <> "roInvalid"
if NOT vizbee_tracks_isPlainValueType(typeA) then return false
if va <> vb then return false
end if
end for
end for
return true
end function
function vizbee_tracks_isPlainValueType(t as String) as Boolean
return (t = "String" or t = "roString" or t = "Integer" or t = "roInt" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger" or t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble" or t = "Boolean" or t = "roBoolean")
end function
function vizbee_tracks_getTrackStatus() as Dynamic
availableAudioTracksInSyncFormat = []
availableTextTracksInSyncFormat = []
activeAudioTrackInSyncFormat = {}
activeTextTrackInSyncFormat = {}
availableAudioTracks = []
availableTextTracks = []
activeAudioTrack = {}
activeTextTrack = {}
availableTextTracks = m.getTracks(vizbee_tracks_type().TEXT)
if m.cachedTextTracksSync <> invalid and m.playerFields <> invalid
availableTextTracksInSyncFormat = m.cachedTextTracksSync
else
for i = 0 to availableTextTracks.Count() - 1
availableTextTracksInSyncFormat[i] = m.getTextTrackInSyncFormat(availableTextTracks[i])
end for
if m.cachedTextTracks <> invalid and m.playerFields <> invalid then m.cachedTextTracksSync = availableTextTracksInSyncFormat
end if
activeTextTrack = m.getActiveTrack(vizbee_tracks_type().TEXT)
if activeTextTrack <> invalid then
activeTextTrackInSyncFormat = activeTextTrack.syncFormat
if activeTextTrackInSyncFormat = invalid
activeTextTrackInSyncFormat = m.getTextTrackInSyncFormat(activeTextTrack)
activeTextTrack.syncFormat = activeTextTrackInSyncFormat
end if
end if
availableAudioTracks = m.getTracks(vizbee_tracks_type().AUDIO)
if m.cachedAudioTracksSync <> invalid and m.playerFields <> invalid
availableAudioTracksInSyncFormat = m.cachedAudioTracksSync
else
for i = 0 to availableAudioTracks.Count() - 1
availableAudioTracksInSyncFormat[i] = m.getAudioTrackInSyncFormat(availableAudioTracks[i])
end for
if m.cachedAudioTracks <> invalid and m.playerFields <> invalid then m.cachedAudioTracksSync = availableAudioTracksInSyncFormat
end if
activeAudioTrack = m.getActiveTrack(vizbee_tracks_type().AUDIO)
if activeAudioTrack <> invalid then
activeAudioTrackInSyncFormat = activeAudioTrack.syncFormat
if activeAudioTrackInSyncFormat = invalid
activeAudioTrackInSyncFormat = m.getAudioTrackInSyncFormat(activeAudioTrack)
activeAudioTrack.syncFormat = activeAudioTrackInSyncFormat
end if
end if
return {
"availableAudioTracks": availableAudioTracksInSyncFormat,
"currentAudioTrack": activeAudioTrackInSyncFormat,
"availableTextTracks": availableTextTracksInSyncFormat,
"currentTextTrack": activeTextTrackInSyncFormat
}
end function
function vizbee_tracks_getTracks(trackType as String) as Dynamic
if(trackType = vizbee_tracks_type().TEXT)
return m.getTextTracksFromStatus()
end if
if(trackType = vizbee_tracks_type().AUDIO)
return m.getAudioTracksFromStatus()
end if
return []
end function
function vizbee_tracks_getActiveTrack(trackType as String) as Dynamic
if(trackType = vizbee_tracks_type().TEXT)
return m.getActiveTextTrackFromStatus()
end if
if(trackType = vizbee_tracks_type().AUDIO)
return m.getActiveAudioTrackFromStatus()
end if
return {}
end function
function vizbee_tracks_getTrackIdByLanguage(trackType as String, language as String) as String
if language = invalid or language = "" then return ""
availableAudioTracks = m.getAvailableAudioTracksRaw()
selectedAudioTrack = invalid
for each audioTrack in availableAudioTracks
if type(audioTrack) = "roAssociativeArray" and audioTrack.language = language
selectedAudioTrack = audioTrack
exit for
end if
end for
if selectedAudioTrack = invalid then return ""
originalTrackId = selectedAudioTrack.track
if type(originalTrackId) <> "String" and type(originalTrackId) <> "roString" then return ""
return originalTrackId
end function
function vizbee_tracks_getTrackLanguageById(trackType as String, trackId as Integer) as String
if(trackType = vizbee_tracks_type().TEXT)
return m.getActiveTextTrackFromStatus()
end if
if(trackType = vizbee_tracks_type().AUDIO)
availableAudioTracks = m.getAudioTracksFromStatus()
for i = 0 to availableAudioTracks.Count() - 1
if availableAudioTracks[i].getId() = trackId
return availableAudioTracks[i].getLang()
end if
end for
end if
return ""
end function
function vizbee_tracks_getAudioTracksFromStatus() as Dynamic
availableAudioTracks = []
addedLanguages = {}
if m.playerFields = invalid then
return availableAudioTracks
end if
availableAudioTracksFromStatus = m.getAvailableAudioTracksRaw()
if availableAudioTracksFromStatus.Count() = 0 then
return availableAudioTracks
end if
if m.cachedAudioTracks <> invalid then return m.cachedAudioTracks
for i = 0 to availableAudioTracksFromStatus.Count() - 1
availableAudioTrackFromStatus = availableAudioTracksFromStatus[i]
currentLanguage = availableAudioTrackFromStatus.language
if addedLanguages[currentLanguage] = invalid then
availableAudioTrack = vizbee_tracks_createAudioTrack()
trackName = ""
if availableAudioTrackFromStatus.name <> invalid and availableAudioTrackFromStatus.name <> ""
trackName = availableAudioTrackFromStatus.name
else  if availableAudioTrackFromStatus.language <> invalid and availableAudioTrackFromStatus.language <> ""
trackName = availableAudioTrackFromStatus.language
end if
if trackName = availableAudioTrackFromStatus.language then
trackName = m.getLanguageLabelFromCode(trackName)
end if
availableAudioTrack.fromJSON({
"originalId": availableAudioTrackFromStatus.track,
"id": i + 1,
"lang": currentLanguage,
"label": trackName
})
availableAudioTracks.push(availableAudioTrack)
addedLanguages[currentLanguage] = true
end if
end for
m.cachedAudioTracks = availableAudioTracks
return availableAudioTracks
end function
function vizbee_tracks_getActiveAudioTrackFromStatus() as Dynamic
activeAudioTrack = invalid
if m.playerFields = invalid then
return activeAudioTrack
end if
activeAudioTrackId = m.getPlayerField("currentAudioTrack")
availableAudioTracks = m.getAvailableAudioTracksRaw()
cached = m.cachedActiveAudio
if cached <> invalid
if vizbee_tracks_isSameTrackId(cached.forId, activeAudioTrackId) then return cached.track
end if
i = 0
while i < availableAudioTracks.Count()
if availableAudioTracks[i].track = activeAudioTrackId then
activeAudioTrack = availableAudioTracks[i]
exit while
end if
i = i + 1
end while
if activeAudioTrack = invalid then
m.cachedActiveAudio = { forId: activeAudioTrackId, track: invalid }
return invalid
end if
activeAudioTrackInVizbeeFormat = vizbee_tracks_createAudioTrack()
trackName = ""
if activeAudioTrack.name <> invalid and activeAudioTrack.name <> ""
trackName = activeAudioTrack.name
else if activeAudioTrack.language <> invalid and activeAudioTrack.language <> ""
trackName = activeAudioTrack.language
end if
if trackName = activeAudioTrack.language then
trackName = m.getLanguageLabelFromCode(trackName)
end if
activeAudioTrackInVizbeeFormat.fromJSON({
"originalId": activeAudioTrack.track,
"id": i + 1,
"lang": activeAudioTrack.language,
"label": trackName
})
m.cachedActiveAudio = { forId: activeAudioTrackId, track: activeAudioTrackInVizbeeFormat }
return activeAudioTrackInVizbeeFormat
end function
function vizbee_tracks_getAudioTrackInSyncFormat(audioTrack as Object) as Dynamic
return {
"screenTrackId": audioTrack.getId(),
"languageCode": audioTrack.getLang(),
"displayName": audioTrack.getLabel()
}
end function
function vizbee_tracks_getTextTracksFromStatus() as Dynamic
availableTextTracks = []
addedLanguages = {}
if m.playerFields = invalid then
return availableTextTracks
end if
availableTextTracksFromStatus = m.getAvailableTextTracksRaw()
if availableTextTracksFromStatus.Count() = 0 then
return availableTextTracks
end if
if m.cachedTextTracks <> invalid then return m.cachedTextTracks
for i = 0 to availableTextTracksFromStatus.Count() - 1
availableTextTrackFromStatus = availableTextTracksFromStatus[i]
currentLanguage = availableTextTrackFromStatus.language
if addedLanguages[currentLanguage] = invalid then
availableTextTrack = vizbee_tracks_createTextTrack()
availableTextTrack.fromJSON({
"originalId": availableTextTrackFromStatus.trackName,
"id": i + 1,
"lang": currentLanguage,
})
availableTextTracks.push(availableTextTrack)
addedLanguages[currentLanguage] = true
end if
end for
m.cachedTextTracks = availableTextTracks
return availableTextTracks
end function
function vizbee_tracks_getActiveTextTrackFromStatus() as Dynamic
activeTextTrack = invalid
if m.playerFields = invalid then
return activeTextTrack
end if
activeTextTrackId = m.getPlayerField("currentSubtitleTrack")
availableTextTracks = m.getAvailableTextTracksRaw()
cached = m.cachedActiveText
if cached <> invalid
if vizbee_tracks_isSameTrackId(cached.forId, activeTextTrackId) then return cached.track
end if
i = 0
while i < availableTextTracks.Count()
if availableTextTracks[i].track = activeTextTrackId then
activeTextTrack = availableTextTracks[i]
exit while
end if
i = i + 1
end while
if activeTextTrack = invalid then
m.cachedActiveText = { forId: activeTextTrackId, track: invalid }
return invalid
end if
activeTextTrackInVizbeeFormat = vizbee_tracks_createTextTrack()
activeTextTrackInVizbeeFormat.fromJSON({
"originalId": activeTextTrack.trackName,
"id": i + 1,
"lang": activeTextTrack.language
})
m.cachedActiveText = { forId: activeTextTrackId, track: activeTextTrackInVizbeeFormat }
return activeTextTrackInVizbeeFormat
end function
function vizbee_tracks_isSameTrackId(a as Dynamic, b as Dynamic) as Boolean
typeA = type(a)
typeB = type(b)
if typeA = "roInvalid" or typeA = "Invalid" then return (typeB = "roInvalid" or typeB = "Invalid")
if NOT (typeA = "String" or typeA = "roString") then return false
if NOT (typeB = "String" or typeB = "roString") then return false
return a = b
end function
function vizbee_tracks_getTextTrackInSyncFormat(textTrack as Object) as Dynamic
return {
"screenTrackId": textTrack.getId(),
"languageCode": textTrack.getLang()
}
end function
function vizbee_tracks_getOriginalTrackId(trackType, trackId) as String
if m.playerFields <> invalid
availableTracks = []
if(trackType = m.VizbeeRokuTrackType().AUDIO) then
availableTracks = m.getAudioTracksFromStatus()
else if(trackType = m.VizbeeRokuTrackType().TEXT) then
availableTracks = m.getTextTracksFromStatus()
end if
if availableTracks = invalid
return ""
end if
track = invalid
for each availableTrack in availableTracks
if availableTrack.getId() = trackId
track = availableTrack
exit for
end if
end for
if track = invalid
return ""
end if
originalTrackId = track.getOriginalId()
if originalTrackId <> invalid
return track.getOriginalId()
else
return ""
end if
end if
return ""
end function
function vizbee_tracks_getLanguageLabelFromCode(languageCode as String) as String
languageCodeToLabelMap = {
"en": "English",
"en-US": "English (United States)",
"en-GB": "English (United Kingdom)",
"en-CA": "English (Canada)",
"et-ET": "Estonian (Estonia)"
"en-AU": "English (Australia)",
"es": "Spanish",
"es-ES": "Spanish (Spain)",
"es-MX": "Spanish (Mexico)",
"fr": "French",
"fr-FR": "French (France)",
"fr-CA": "French (Canada)",
"fr-BE": "French (Belgium)",
"de": "German",
"de-DE": "German (Germany)",
"de-AT": "German (Austria)",
"de-CH": "German (Switzerland)",
"it": "Italian",
"it-IT": "Italian (Italy)",
"pt": "Portuguese",
"pt-PT": "Portuguese (Portugal)",
"pt-BR": "Portuguese (Brazil)",
"ru": "Russian",
"ru-RU": "Russian (Russia)",
"zh": "Chinese",
"zh-CN": "Chinese (Simplified)",
"zh-TW": "Chinese (Traditional)",
"ja": "Japanese",
"ko": "Korean",
"ar": "Arabic",
"ar-SA": "Arabic (Saudi Arabia)",
"ar-EG": "Arabic (Egypt)",
"hi": "Hindi",
"bn": "Bengali",
"pa": "Punjabi",
"mr": "Marathi",
"te": "Telugu",
"tr": "Turkish",
"vi": "Vietnamese",
"th": "Thai",
"id": "Indonesian",
"ms": "Malay",
"tl": "Tagalog",
"sw": "Swahili",
"fi": "Finnish",
"sv": "Swedish",
"no": "Norwegian",
"da": "Danish",
"pl": "Polish",
"hu": "Hungarian",
"cs": "Czech",
"sk": "Slovak",
"el": "Greek",
"ro": "Romanian",
"bg": "Bulgarian",
"sr": "Serbian",
"hr": "Croatian",
"uk": "Ukrainian",
"he": "Hebrew",
"ur": "Urdu",
"fa": "Persian",
"gu": "Gujarati",
"kn": "Kannada",
"ml": "Malayalam",
"ta": "Tamil",
"si": "Sinhalese",
"cy": "Welsh",
"sq": "Albanian",
"mk": "Macedonian",
"bs": "Bosnian",
"et": "Estonian",
"lv": "Latvian",
"lt": "Lithuanian",
"ka": "Georgian",
"am": "Amharic",
"yo": "Yoruba",
"ig": "Igbo",
"zu": "Zulu",
"xh": "Xhosa",
"ne": "Nepali",
"ms": "Malay",
"hi-IN": "Hindi (India)",
"bn-IN": "Bengali (India)",
"pa-IN": "Punjabi (India)",
}
if languageCodeToLabelMap[languageCode] <> invalid
return languageCodeToLabelMap[languageCode]
else
return languageCode
end if
end function
function vizbee_roku_util_constructor()
this = {}
this._rokuUtilImpl = vizbee_roku_connection_info_util_constructor()
this._rokuDeviceInfoImpl = vizbee_roku_device_info_util_constructor()
this.getRokuConnectionType = vizbee_roku_util_getRokuConnectionType
this.getRokuInternalIPAddress = vizbee_roku_util_getRokuInternalIPAddress
this.getRokuIPv6AddressesFromPlatform = vizbee_roku_util_getRokuIPv6AddressesFromPlatform
this.getRokuSSID = vizbee_roku_util_getRokuSSID
this.getRokuOSVersion = vizbee_roku_util_getRokuOSVersion
this.getRokuMake = vizbee_roku_util_getRokuMake
return this
end function
function vizbee_roku_util_getRokuConnectionType() as String
return m._rokuUtilImpl.getRokuConnectionType()
end function
function vizbee_roku_util_getRokuInternalIPAddress() as String
return m._rokuUtilImpl.getRokuInternalIPAddress()
end function
function vizbee_roku_util_getRokuIPv6AddressesFromPlatform() as dynamic
return m._rokuUtilImpl.getRokuIPv6Addresses()
end function
function vizbee_roku_util_getRokuSSID() as String
return m._rokuUtilImpl.getRokuSSID()
end function
function vizbee_roku_util_getRokuOSVersion() as String
return m._rokuDeviceInfoImpl.getRokuOSVersion()
end function
function vizbee_roku_util_getRokuMake() as String
return m._rokuDeviceInfoImpl.getRokuMake()
end function
function vizbee_store_get(key as string, registrySection as string) as dynamic
reg = CreateObject("roRegistrySection", registrySection)
if reg.Exists(key) then return reg.Read(key)
return invalid
end function
sub vizbee_store_set(key as string, value as string, registrySection as string)
reg = CreateObject("roRegistrySection", registrySection)
reg.Write(key, value)
reg.Flush()
end sub
sub vizbee_store_clear(key as string, registrySection as string)
reg = CreateObject("roRegistrySection", registrySection)
reg.Delete(key)
reg.Flush()
end sub
function vizbee_store_getConfig() as dynamic
config = vizbee_store_get("config", vizbee_constants().REGISTRY_SECTION.CONFIG)
if (config <> invalid) then config = ParseJson(config)
if (config = invalid)
vizbee_log("PROD", "No cached config available (none saved yet, or it could not be read)")
end if
return config
end function
