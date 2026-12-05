import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

Rectangle {
    id: root
    implicitHeight: 26
    implicitWidth: volRow.implicitWidth + 14
    radius: 13
    color: (volHover.containsMouse || PopupManager.isPopupOpen("volume")) ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

    property real vol: 40.0
    property bool isMuted: false
    property var audioSinks: []
    property var audioSources: []
    property real micVol: 50.0
    property bool isMicMuted: false
    property bool outputExpanded: false
    property bool inputExpanded: false

    function refreshLevels() {
        getVolProcess.running = true
        getMicVolProcess.running = true
    }

    function refreshAll() {
        refreshLevels()
        getDevicesProcess.running = true
    }

    Component.onCompleted: refreshLevels()

    Timer {
        id: settleTimer
        interval: 150
        onTriggered: {
            root.refreshLevels()
            if (volPopup.open) getDevicesProcess.running = true
        }
    }

    Connections {
        target: AudioSignalHub
        function onVolumeChanged() {
            root.refreshAll()
        }
    }

    Process {
        id: pactlSubProc
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                if (/on (sink|source) #|on server/.test(data)) settleTimer.restart()
            }
        }
    }

    Process {
        id: getVolProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                let str = text.trim()
                root.isMuted = str.includes("[MUTED]")
                let match = str.match(/Volume:\s+([0-9.]+)/)
                if (match && match[1]) {
                    root.vol = Math.round(parseFloat(match[1]) * 100)
                }
            }
        }
    }

    Process {
        id: getMicVolProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            onStreamFinished: {
                let str = text.trim()
                root.isMicMuted = str.includes("[MUTED]")
                let match = str.match(/Volume:\s+([0-9.]+)/)
                if (match && match[1]) {
                    root.micVol = Math.round(parseFloat(match[1]) * 100)
                }
            }
        }
    }

    Process {
        id: getDevicesProcess
        command: ["/home/masum/dotfiles/scripts/audio-devices.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let parsed = JSON.parse(text.trim())
                    if (parsed) {
                        if (Array.isArray(parsed.sinks)) root.audioSinks = parsed.sinks
                        if (Array.isArray(parsed.sources)) root.audioSources = parsed.sources
                    }
                } catch(e) {}
            }
        }
    }

    Process { id: setVolProc }
    Process { id: setMicVolProc }
    Process {
        id: setMuteProc
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        onExited: root.refreshAll()
    }
    Process {
        id: setMicMuteProc
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
        onExited: root.refreshAll()
    }
    Process {
        id: setSinkPortProc
        onExited: root.refreshAll()
    }
    Process {
        id: setSourcePortProc
        onExited: root.refreshAll()
    }
    Process {
        id: pavuProc
        command: ["pavucontrol"]
    }

    function setVolumePercent(val) {
        let clamped = Math.max(0, Math.min(100, Math.round(val)))
        root.vol = clamped
        root.isMuted = false
        setVolProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (clamped / 100).toFixed(2)]
        setVolProc.running = true
    }

    function setMicVolumePercent(val) {
        let clamped = Math.max(0, Math.min(100, Math.round(val)))
        root.micVol = clamped
        root.isMicMuted = false
        setMicVolProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (clamped / 100).toFixed(2)]
        setMicVolProc.running = true
    }

    function toggleMute() {
        root.isMuted = !root.isMuted
        setMuteProc.running = true
    }

    function toggleMicMute() {
        root.isMicMuted = !root.isMicMuted
        setMicMuteProc.running = true
    }

    function setSinkPort(target, port) {
        setSinkPortProc.command = ["pactl", "set-sink-port", target, port]
        setSinkPortProc.running = true
    }

    function setSourcePort(target, port) {
        setSourcePortProc.command = ["pactl", "set-source-port", target, port]
        setSourcePortProc.running = true
    }

    RowLayout {
        id: volRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: root.isMuted ? "󰝟" : (root.vol > 50 ? "󰕾" : (root.vol > 0 ? "󰖀" : "󰕿"))
            font.family: "Symbols Nerd Font"
            font.pixelSize: 13
            color: root.isMuted ? Colors.colError : Colors.colPrimary
        }

        Text {
            text: root.isMuted ? "Muted" : (Math.round(root.vol) + "%")
            font.family: "Geist"
            font.pixelSize: 12
            font.bold: true
            color: Colors.colText
        }
    }

    MouseArea {
        id: volHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.refreshAll()
            PopupManager.openPopup("volume")
        }
        onWheel: (wheel) => {
            let delta = wheel.angleDelta.y > 0 ? 5 : -5
            root.setVolumePercent(root.vol + delta)
        }
    }

    property string activeTab: "output" // "output" | "input"

    BarPopup {
        id: volPopup
        name: "volume"
        target: root
        bodyWidth: 340
        readonly property int activeCount: root.activeTab === "output"
            ? root.audioSinks.length
            : root.audioSources.length
        bodyHeight: 164 + Math.max(76, Math.min(210, activeCount * 40))
        onOpened: root.refreshAll()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Hero Status Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 32
                    height: 32
                    radius: 10
                    readonly property bool muted: root.activeTab === "output" ? root.isMuted : root.isMicMuted
                    color: muted
                        ? Qt.rgba(Colors.colError.r, Colors.colError.g, Colors.colError.b, 0.16)
                        : Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.14)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: root.activeTab === "output"
                            ? (root.isMuted ? "󰝟" : (root.vol > 50 ? "󰕾" : (root.vol > 0 ? "󰖀" : "󰕿")))
                            : (root.isMicMuted ? "󰍭" : "󰍬")
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 16
                        color: parent.muted ? Colors.colError : Colors.colPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: root.activeTab === "output" ? "Output Volume" : "Input Microphone"
                        font.family: "Geist"
                        font.pixelSize: 14
                        font.bold: true
                        color: Colors.colText
                    }
                    Text {
                        text: root.activeTab === "output"
                            ? (root.isMuted ? "Muted" : Math.round(root.vol) + "%")
                            : (root.isMicMuted ? "Muted" : Math.round(root.micVol) + "%")
                        font.family: "Geist"
                        font.pixelSize: 11
                        color: Colors.colTextMuted
                    }
                }

                Item { Layout.fillWidth: true }

                // pavucontrol button
                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: pavuMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰓃"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 14
                        color: Colors.colTextMuted
                    }
                    MouseArea {
                        id: pavuMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            pavuProc.running = true
                            PopupManager.closeAll()
                        }
                    }
                }
            }

            // Sliding Underline Tabs + Inline Mute Toggle
            Item {
                Layout.fillWidth: true
                height: 30

                RowLayout {
                    anchors.fill: parent
                    spacing: 18

                    Item {
                        id: outTabBtn
                        implicitWidth: outTabLabel.implicitWidth
                        Layout.fillHeight: true
                        Text {
                            id: outTabLabel
                            anchors.centerIn: parent
                            text: "Output"
                            font.family: "Geist"
                            font.pixelSize: 12
                            font.bold: root.activeTab === "output"
                            color: root.activeTab === "output" ? Colors.colText : Colors.colTextMuted
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeTab = "output"
                        }
                    }

                    Item {
                        id: inTabBtn
                        implicitWidth: inTabLabel.implicitWidth
                        Layout.fillHeight: true
                        Text {
                            id: inTabLabel
                            anchors.centerIn: parent
                            text: "Input"
                            font.family: "Geist"
                            font.pixelSize: 12
                            font.bold: root.activeTab === "input"
                            color: root.activeTab === "input" ? Colors.colText : Colors.colTextMuted
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeTab = "input"
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Inline Mute Toggle
                    Rectangle {
                        readonly property bool muted: root.activeTab === "output" ? root.isMuted : root.isMicMuted
                        implicitWidth: muteTxt.implicitWidth + 14
                        height: 22
                        radius: 11
                        color: muted ? Qt.rgba(Colors.colError.r, Colors.colError.g, Colors.colError.b, 0.2) : Qt.rgba(1, 1, 1, 0.08)
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            id: muteTxt
                            anchors.centerIn: parent
                            text: parent.muted ? "Unmute" : "Mute"
                            font.family: "Geist"
                            font.pixelSize: 11
                            font.bold: true
                            color: parent.muted ? Colors.colError : Colors.colText
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.activeTab === "output") root.toggleMute()
                                else root.toggleMicMute()
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    height: 2
                    radius: 1
                    color: Colors.colPrimary
                    x: root.activeTab === "output" ? outTabBtn.x : inTabBtn.x
                    width: root.activeTab === "output" ? outTabBtn.width : inTabBtn.width
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                    z: -1
                }
            }

            // Active Volume Slider
            Rectangle {
                id: volTrack
                Layout.fillWidth: true
                Layout.preferredHeight: 10
                radius: 5
                color: Qt.rgba(1, 1, 1, 0.08)
                readonly property real currentVal: root.activeTab === "output" ? root.vol : root.micVol
                readonly property bool currentMuted: root.activeTab === "output" ? root.isMuted : root.isMicMuted

                Rectangle {
                    height: parent.height
                    radius: 5
                    color: volTrack.currentMuted ? Colors.colError : Colors.colPrimary
                    width: Math.min(volTrack.width, Math.max(0, (volTrack.currentVal / 100) * volTrack.width))
                }

                Rectangle {
                    width: 14
                    height: 14
                    radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(volTrack.width - 14, (volTrack.currentVal / 100) * volTrack.width - 7))
                    color: "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    onClicked: (mouse) => {
                        let ratio = Math.max(0, Math.min(1, mouse.x / volTrack.width))
                        if (root.activeTab === "output") root.setVolumePercent(ratio * 100)
                        else root.setMicVolumePercent(ratio * 100)
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed) {
                            let ratio = Math.max(0, Math.min(1, mouse.x / volTrack.width))
                            if (root.activeTab === "output") root.setVolumePercent(ratio * 100)
                            else root.setMicVolumePercent(ratio * 100)
                        }
                    }
                }
            }

            // Sliding & Fading Device Lists
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Flickable {
                    width: parent.width
                    height: parent.height
                    contentHeight: outListCol.implicitHeight
                    x: root.activeTab === "output" ? 0 : -24
                    opacity: root.activeTab === "output" ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                    ColumnLayout {
                        id: outListCol
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.audioSinks
                            Rectangle {
                                Layout.fillWidth: true
                                height: 38
                                radius: 8
                                color: outItemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

                                Rectangle {
                                    visible: modelData.active
                                    width: 3
                                    height: 18
                                    radius: 1.5
                                    anchors.left: parent.left
                                    anchors.leftMargin: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Colors.colPrimary
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8
                                    spacing: 10

                                    Text {
                                        text: modelData.icon || "󰓃"
                                        font.family: "Symbols Nerd Font"
                                        font.pixelSize: 13
                                        color: modelData.active ? Colors.colPrimary : Colors.colTextMuted
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.displayName || ""
                                        font.family: "Geist"
                                        font.pixelSize: 12
                                        font.bold: modelData.active
                                        color: modelData.active ? Colors.colPrimary : Colors.colText
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: modelData.active
                                        text: "Active"
                                        font.family: "Geist"
                                        font.pixelSize: 11
                                        color: Colors.colPrimary
                                    }
                                }

                                MouseArea {
                                    id: outItemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setSinkPort(modelData.target, modelData.port)
                                }
                            }
                        }

                        Text {
                            visible: root.audioSinks.length === 0
                            text: "No output devices"
                            font.family: "Geist"
                            font.pixelSize: 12
                            color: Colors.colTextMuted
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 40
                        }
                    }
                }

                Flickable {
                    width: parent.width
                    height: parent.height
                    contentHeight: inListCol.implicitHeight
                    x: root.activeTab === "input" ? 0 : 24
                    opacity: root.activeTab === "input" ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                    ColumnLayout {
                        id: inListCol
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.audioSources
                            Rectangle {
                                Layout.fillWidth: true
                                height: 38
                                radius: 8
                                color: inItemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

                                Rectangle {
                                    visible: modelData.active
                                    width: 3
                                    height: 18
                                    radius: 1.5
                                    anchors.left: parent.left
                                    anchors.leftMargin: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Colors.colPrimary
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8
                                    spacing: 10

                                    Text {
                                        text: modelData.icon || "󰍬"
                                        font.family: "Symbols Nerd Font"
                                        font.pixelSize: 13
                                        color: modelData.active ? Colors.colPrimary : Colors.colTextMuted
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.displayName || ""
                                        font.family: "Geist"
                                        font.pixelSize: 12
                                        font.bold: modelData.active
                                        color: modelData.active ? Colors.colPrimary : Colors.colText
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: modelData.active
                                        text: "Active"
                                        font.family: "Geist"
                                        font.pixelSize: 11
                                        color: Colors.colPrimary
                                    }
                                }

                                MouseArea {
                                    id: inItemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setSourcePort(modelData.target, modelData.port)
                                }
                            }
                        }

                        Text {
                            visible: root.audioSources.length === 0
                            text: "No input devices"
                            font.family: "Geist"
                            font.pixelSize: 12
                            color: Colors.colTextMuted
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 40
                        }
                    }
                }
            }
        }
    }
}
