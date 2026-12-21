library "Roku_Ads.brs"
sub RunUserInterface(args)

    m.screen = CreateObject("roSGScreen")

    ' --------------------------------------------------------
    ' make sure that launchParams are available to vizbee SDK
    ' --------------------------------------------------------
    m.global = m.screen.GetGlobalNode()
    m.global.addFields({ launchParams: args })

    m.scene = m.screen.CreateScene("HomeScene")
    m.port = CreateObject("roMessagePort")
    m.screen.SetMessagePort(m.port)
    m.screen.Show()

    m.GridScreen = m.scene.findNode("GridScreen")
    m.videoPlayer = m.scene.findNode("videoPlayer")

    'added handler on item selecting event in grid screen
    m.scene.observeField("rowItemSelected", m.port)
    m.scene.observeField("selectedVideoContent", m.port)
    m.selectedVideoContentReset = false

    m.getItem = GetItemByGUID
    m.playlist = GetPlaylistArray()
    list = [
        {
            Title: "Demo Videos"
            ContentList : m.playlist
        }
    ]
    m.scene.gridContent = ParsePlayList(list)

    ' ----------------------------------------------
    ' pass HomeScene and playlist to render thread
    ' ----------------------------------------------
    m.global.addFields({ scene: m.scene, playlist: m.playlist })

    while true
        msg = wait(100, m.port)

        if (m.selectedVideoContentReset) then
            m.selectedVideoContentReset = false
            OnChangeSelectedVideoContent()
        end if

        msgType = type(msg)
        if msgType = "roSGScreenEvent"
            if msg.isScreenClosed() then
                return
            end if
        else if msgType = "roSGNodeEvent"
            if (msg.GetField() = "rowItemSelected") then
                OnRowItemSelected()
            else if (msg.GetField() = "selectedVideoContent") then
                m.selectedVideoContentReset = false
                OnChangeSelectedVideoContent()
            else if (msg.GetField() = "state") then
                OnVideoPlayerStateChange()
            end if
        end if

    end while

    if m.screen <> invalid then
        m.screen.Close()
        m.screen = invalid
    end if
end sub

sub OnVideoPlayerStateChange()
    ? "HomeScene > OnVideoPlayerStateChange : state == ";m.videoPlayer.state

    if m.videoPlayer.state = "error"
        'hide vide player in case of error
        m.videoPlayer.visible = false
        m.GridScreen.visible = true
        m.GridScreen.setFocus(true)
    else if m.videoPlayer.state = "playing"
    else if m.videoPlayer.state = "finished"
        'hide vide player if video is finished
        m.videoPlayer.visible = false
        m.GridScreen.visible = true
        m.GridScreen.setFocus(true)
    end if
end sub

' Row item selected handler
sub OnRowItemSelected()
    ? "[HomeScene] OnRowItemSelected"

    selectedItem = m.GridScreen.focusedContent

    m.videoPlayer.content = selectedItem
    m.videoPlayer.observeField("state", m.port)

    PlayContent()
end sub

sub OnChangeSelectedVideoContent()
    ? "OnChangeSelectedVideoContent "
    m.videoPlayer.content = m.scene.selectedVideoContent
    m.videoPlayer.observeField("state", m.port)

    PlayContent()
end sub

sub PlayContent()
    playAds = false
    if (playAds) then
        PlayContentWithRAFAds()
    else
        PlayContentWithoutAds()
    end if
end sub

sub PlayContentWithoutAds()
    m.GridScreen.visible = false
    m.videoPlayer.visible = true
    m.videoPlayer.setFocus(true)
    m.videoPlayer.control = "play"
end sub

' CMS Playlist etc

function ParsePlayList(list as object)
    RowItems = createObject("RoSGNode", "ContentNode")

    for each rowAA in list
        row = createObject("RoSGNode", "ContentNode")
        row.Title = rowAA.Title

        for each itemAA in rowAA.ContentList
            item = createObject("RoSGNode", "ContentNode")
            ' We don't use item.setFields(itemAA) as doesn't cast streamFormat to proper value
            for each key in itemAA
                item[key] = itemAA[key]
            end for
            row.appendChild(item)
        end for
        RowItems.appendChild(row)
    end for

    return RowItems
end function

function GetPlayListArray()

    result = []

    ' Create a playlist
    item1 = {}
    item1.stream = { url: "https://d2zihajmogu5jn.cloudfront.net/elephantsdream/hls/ed_hd.m3u8" }
    item1.url = "https://d2zihajmogu5jn.cloudfront.net/elephantsdream/hls/ed_hd.m3u8"
    item1.streamFormat = "hls"
    item1.HDPosterUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/elephants_dream.jpg"
    item1.hdBackgroundImageUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/elephants_dream.jpg"
    item1.title = "Elephants Dream"
    item1.description = "Free HLS video"
    item1.guid = "elephants"
    item1.id = "elephants"
    result.push(item1)

    item2 = {}
    item2.stream = { url: "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8" }
    item2.url = "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8"
    item2.streamFormat = "hls"
    item2.HDPosterUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/20732e42e9cec9dcf99dc305cb6615e3.jpg"
    item2.hdBackgroundImageUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/20732e42e9cec9dcf99dc305cb6615e3.jpg"
    item2.title = "Tears of Steel"
    item2.description = "Thousands of years ago, five African tribes war over a meteorite containing the metal vibranium. One warrior ingests a heart-shaped herb affected by the metal and gains superhuman abilities, becoming the first Black Panther."
    item2.guid = "tears"
    item2.id = "tears"
    result.push(item2)

    item3 = {}
    item3.stream = { url: "https://ireplay.tv/test/blender.m3u8" }
    item3.url = "https://ireplay.tv/test/blender.m3u8"
    item3.streamFormat = "hls"
    item3.HDPosterUrl = "https://chiefit.me/wp-content/uploads/2018/04/Akamai-Logo835x396.jpg"
    item3.hdBackgroundImageUrl = "https://chiefit.me/wp-content/uploads/2018/04/Akamai-Logo835x396.jpg"
    item3.title = "Akamai Live Stream"
    item3.description = "Live stream subtitle"
    item3.live = true
    item3.guid = "akamai-live-stream"
    item3.id = "akamai-live-stream"
    result.push(item3)

    item4 = {}
    item4.stream = { url: "https://www.peach.themazzone.com/durian/movies/sintel-1280-surround.mp4" }
    item4.url = "https://www.peach.themazzone.com/durian/movies/sintel-1280-surround.mp4"
    item4.streamFormat = "mp4"
    item4.HDPosterUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/sintel.jpg"
    item4.hdBackgroundImageUrl = "https://s3.amazonaws.com/vizbee/images/demoapp/sintel.jpg"
    item4.title = "Sintel"
    item4.description = ""
    item4.guid = "sintel"
    item4.id = "sintel"
    result.push(item4)

    return result

end function

function GetItemByGUID(guid)

    for each item in m.playlist
        if (item.guid = guid) then
            return item
        end if
    end for

end function
