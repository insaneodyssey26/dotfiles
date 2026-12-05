import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

Rectangle {
    id: root
    implicitHeight: 26
    implicitWidth: wifiRow.implicitWidth + 14
    radius: 13
    color: (wifiHover.containsMouse || PopupManager.isPopupOpen("wifi")) ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    property string activeTab: "wifi" // "wifi" | "bluetooth"
    property bool wifiRadioOn: true
    property bool btRadioOn: false
    property string activeWifiSsid: ""
    property var wifiNetworks: []
    property var btDevices: []

    readonly property int connectedBtCount: {
        let count = 0
        for (let i = 0; i < btDevices.length; i++) {
            if (btDevices[i].connected) count++
        }
        return count
    }

    Process {
        id: wirelessQueryProc
        command: ["python3", "/home/masum/dotfiles/scripts/wireless-devices.py"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!data || data.trim() === "") return
                try {
                    let parsed = JSON.parse(data.trim())
                    if (parsed.wifi) {
                        root.wifiRadioOn = parsed.wifi.radio
                        root.activeWifiSsid = parsed.wifi.activeSsid || ""
                        root.wifiNetworks = parsed.wifi.networks || []
                    }
                    if (parsed.bt) {
                        root.btRadioOn = parsed.bt.powered
                        root.btDevices = parsed.bt.devices || []
                    }
                } catch(e) {}
            }
        }
    }

    Timer {
        interval: 8000
        running: wifiPopup.active
        repeat: true
        onTriggered: {
            if (!wirelessQueryProc.running) {
                wirelessQueryProc.running = true
            }
        }
    }

    Process {
        id: cmdProc
        onExited: {
            wirelessQueryProc.running = true
        }
    }

    NetworkService {
        id: net
    }

    // Topbar Pill
    RowLayout {
        id: wifiRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            horizontalAlignment: Text.AlignHCenter
            text: {
                if (!net.isConnected) return "󰤮"
                if (net.signalStrength > 75) return "󰤨"
                if (net.signalStrength > 50) return "󰤥"
                if (net.signalStrength > 25) return "󰤢"
                return "󰤟"
            }
            font.family: "Symbols Nerd Font"
            font.pixelSize: 13
            color: net.isConnected ? Colors.colPrimary : Colors.colError
        }

        Text {
            horizontalAlignment: Text.AlignLeft
            text: net.speedStr
            font.family: "Geist"
            font.pixelSize: 12
            font.bold: true
            color: Colors.colText
        }
    }

    MouseArea {
        id: wifiHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            PopupManager.openPopup("wifi")
            wirelessQueryProc.running = true
        }
    }

    // Minimalist Wireless Center
    BarPopup {
        id: wifiPopup
        name: "wifi"
        target: root
        bodyWidth: 330
        readonly property int activeCount: root.activeTab === "wifi"
            ? (root.wifiRadioOn ? root.wifiNetworks.length : 0)
            : (root.btRadioOn ? root.btDevices.length : 0)
        bodyHeight: 132 + Math.max(76, Math.min(250, activeCount * 40))
        onOpened: wirelessQueryProc.running = true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Hero Status Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // Status Icon Badge
                Rectangle {
                    width: 32
                    height: 32
                    radius: 10
                    color: (root.activeTab === "wifi" ? (root.wifiRadioOn && root.activeWifiSsid !== "") : (root.btRadioOn && root.connectedBtCount > 0))
                        ? Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.15)
                        : Qt.rgba(1, 1, 1, 0.06)
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Text {
                        anchors.centerIn: parent
                        text: root.activeTab === "wifi"
                            ? (root.wifiRadioOn ? (root.activeWifiSsid !== "" ? "󰤨" : "󰤯") : "󰤮")
                            : (root.btRadioOn ? (root.connectedBtCount > 0 ? "󰂱" : "󰂯") : "󰂲")
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 16
                        color: (root.activeTab === "wifi" ? (root.wifiRadioOn && root.activeWifiSsid !== "") : (root.btRadioOn && root.connectedBtCount > 0))
                            ? Colors.colPrimary
                            : Colors.colTextMuted
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: root.activeTab === "wifi"
                            ? (root.wifiRadioOn ? (root.activeWifiSsid !== "" ? root.activeWifiSsid : "Not Connected") : "Wi-Fi Disabled")
                            : (root.btRadioOn ? (root.connectedBtCount > 0 ? root.connectedBtCount + " Device" + (root.connectedBtCount > 1 ? "s" : "") + " Active" : "Bluetooth Ready") : "Bluetooth Disabled")
                        font.family: "Geist"
                        font.pixelSize: 14
                        font.bold: true
                        color: Colors.colText
                        elide: Text.ElideRight
                    }
                    Text {
                        text: root.activeTab === "wifi"
                            ? (net.isConnected ? net.speedStr : "Wireless")
                            : "Paired Devices"
                        font.family: "Geist"
                        font.pixelSize: 11
                        color: Colors.colTextMuted
                    }
                }

                // Refresh
                Rectangle {
                    width: 26; height: 26; radius: 13
                    color: refreshMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰑐"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 14
                        color: Colors.colTextMuted
                    }
                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: wirelessQueryProc.running = true
                    }
                }

                // nmtui
                Rectangle {
                    width: 26; height: 26; radius: 13
                    color: nmtuiMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󱘖"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 14
                        color: Colors.colTextMuted
                    }
                    MouseArea {
                        id: nmtuiMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            cmdProc.command = ["kitty", "-e", "nmtui"]
                            cmdProc.running = true
                            PopupManager.closeAll()
                        }
                    }
                }
            }

            // Minimal Underline Tabs + Inline Power Toggle
            Item {
                Layout.fillWidth: true
                height: 30

                RowLayout {
                    anchors.fill: parent
                    spacing: 18

                    // Wi-Fi Tab
                    Item {
                        id: wifiTabBtn
                        implicitWidth: wifiTabLabel.implicitWidth
                        Layout.fillHeight: true
                        Text {
                            id: wifiTabLabel
                            anchors.centerIn: parent
                            text: "Wi-Fi"
                            font.family: "Geist"
                            font.pixelSize: 12
                            font.bold: root.activeTab === "wifi"
                            color: root.activeTab === "wifi" ? Colors.colText : Colors.colTextMuted
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeTab = "wifi"
                        }
                    }

                    // Bluetooth Tab
                    Item {
                        id: btTabBtn
                        implicitWidth: btTabLabel.implicitWidth
                        Layout.fillHeight: true
                        Text {
                            id: btTabLabel
                            anchors.centerIn: parent
                            text: "Bluetooth"
                            font.family: "Geist"
                            font.pixelSize: 12
                            font.bold: root.activeTab === "bluetooth"
                            color: root.activeTab === "bluetooth" ? Colors.colText : Colors.colTextMuted
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeTab = "bluetooth"
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Inline Radio Toggle for Active Tab
                    Rectangle {
                        readonly property bool isOn: root.activeTab === "wifi" ? root.wifiRadioOn : root.btRadioOn
                        width: 34; height: 18; radius: 9
                        color: isOn ? Colors.colPrimary : Qt.rgba(1, 1, 1, 0.16)
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 14; height: 14; radius: 7
                            y: 2
                            x: parent.isOn ? 18 : 2
                            color: "#ffffff"
                            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.activeTab === "wifi") {
                                    let state = root.wifiRadioOn ? "off" : "on"
                                    root.wifiRadioOn = !root.wifiRadioOn
                                    cmdProc.command = ["nmcli", "radio", "wifi", state]
                                } else {
                                    let state = root.btRadioOn ? "off" : "on"
                                    root.btRadioOn = !root.btRadioOn
                                    if (state === "on") {
                                        cmdProc.command = ["sh", "-c", "rfkill unblock bluetooth && bluetoothctl power on"]
                                    } else {
                                        cmdProc.command = ["bluetoothctl", "power", "off"]
                                    }
                                }
                                cmdProc.running = true
                            }
                        }
                    }
                }

                // Sliding Tab Underline
                Rectangle {
                    anchors.bottom: parent.bottom
                    height: 2
                    radius: 1
                    color: Colors.colPrimary
                    x: root.activeTab === "wifi" ? wifiTabBtn.x : btTabBtn.x
                    width: root.activeTab === "wifi" ? wifiTabBtn.width : btTabBtn.width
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

            // Sliding & Fading Scrollable Lists
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Flickable {
                    id: wifiFlick
                    width: parent.width
                    height: parent.height
                    contentHeight: wifiListCol.implicitHeight
                    x: root.activeTab === "wifi" ? 0 : -24
                    opacity: root.activeTab === "wifi" ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                // Wi-Fi List
                ColumnLayout {
                    id: wifiListCol
                    width: parent.width
                    spacing: 2
                    visible: root.activeTab === "wifi"

                    Repeater {
                        model: root.wifiRadioOn ? root.wifiNetworks : []
                        Rectangle {
                            Layout.fillWidth: true
                            height: 38
                            radius: 8
                            color: wifiItemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

                            // Left active indicator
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
                                    text: modelData.signal > 75 ? "󰤨" : (modelData.signal > 50 ? "󰤥" : (modelData.signal > 25 ? "󰤢" : "󰤟"))
                                    font.family: "Symbols Nerd Font"
                                    font.pixelSize: 14
                                    color: modelData.active ? Colors.colPrimary : Colors.colTextMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.ssid
                                    font.family: "Geist"
                                    font.pixelSize: 13
                                    font.bold: modelData.active
                                    color: modelData.active ? Colors.colPrimary : Colors.colText
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: modelData.security !== "" && modelData.security !== "--"
                                    text: "󰌾"
                                    font.family: "Symbols Nerd Font"
                                    font.pixelSize: 11
                                    color: Colors.colTextMuted
                                }

                                Text {
                                    text: modelData.active ? "Connected" : modelData.signal + "%"
                                    font.family: "Geist"
                                    font.pixelSize: 11
                                    color: modelData.active ? Colors.colPrimary : Colors.colTextMuted
                                }
                            }

                            MouseArea {
                                id: wifiItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.active) {
                                        cmdProc.command = ["nmcli", "con", "down", modelData.ssid]
                                    } else {
                                        cmdProc.command = ["nmcli", "dev", "wifi", "connect", modelData.ssid]
                                    }
                                    cmdProc.running = true
                                }
                            }
                        }
                    }

                    Text {
                        visible: !root.wifiRadioOn || root.wifiNetworks.length === 0
                        text: root.wifiRadioOn ? "No networks found" : "Wi-Fi is turned off"
                        font.family: "Geist"
                        font.pixelSize: 12
                        color: Colors.colTextMuted
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 60
                    }
                    }
                }

                Flickable {
                    id: btFlick
                    width: parent.width
                    height: parent.height
                    contentHeight: btListCol.implicitHeight
                    x: root.activeTab === "bluetooth" ? 0 : 24
                    opacity: root.activeTab === "bluetooth" ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                    // Bluetooth List
                    ColumnLayout {
                        id: btListCol
                        width: parent.width
                        spacing: 2

                    Repeater {
                        model: root.btRadioOn ? root.btDevices : []
                        Rectangle {
                            Layout.fillWidth: true
                            height: 38
                            radius: 8
                            color: btItemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

                            Rectangle {
                                visible: modelData.connected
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
                                    text: modelData.icon || "󰂯"
                                    font.family: "Symbols Nerd Font"
                                    font.pixelSize: 14
                                    color: modelData.connected ? Colors.colPrimary : Colors.colTextMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    font.family: "Geist"
                                    font.pixelSize: 13
                                    font.bold: modelData.connected
                                    color: modelData.connected ? Colors.colPrimary : Colors.colText
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: modelData.connected ? "Connected" : "Paired"
                                    font.family: "Geist"
                                    font.pixelSize: 11
                                    color: modelData.connected ? Colors.colPrimary : Colors.colTextMuted
                                }
                            }

                            MouseArea {
                                id: btItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    let action = modelData.connected ? "disconnect" : "connect"
                                    cmdProc.command = ["bluetoothctl", action, modelData.mac]
                                    cmdProc.running = true
                                }
                            }
                        }
                    }

                    Text {
                        visible: !root.btRadioOn || root.btDevices.length === 0
                        text: root.btRadioOn ? "No paired devices" : "Bluetooth is turned off"
                        font.family: "Geist"
                        font.pixelSize: 12
                        color: Colors.colTextMuted
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 60
                    }
                }
            }
            }
        }
    }
}
