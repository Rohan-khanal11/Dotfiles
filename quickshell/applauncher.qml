import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "./theme"

ShellRoot {
    id: root
    property bool open: false

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.open = !root.open }
    }

    PanelWindow {
        id: win
        visible: root.open
        color: "transparent"
        implicitWidth: 560
        implicitHeight: 440
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "launcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // full, alphabetically sorted app list (no filtering)
        property var apps: DesktopEntries.applications.values
            .filter(e => !e.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name))

        onVisibleChanged: if (visible) {
            search.text = ""
            list.currentIndex = 0
            search.forceActiveFocus()
        }

        function launch(entry) {
            if (!entry) return
            entry.execute()
            root.open = false
        }

        function rotateTo(query) {
            const q = query.toLowerCase().trim();
            if (!q) return;
            let i = apps.findIndex(e => e.name.toLowerCase().startsWith(q));
            if (i < 0) i = apps.findIndex(e => e.name.toLowerCase().includes(q));
            if (i >= 0) list.currentIndex = i;
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.popup
            border.color: Theme.borderHover
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                TextInput {
                    id: search
                    Layout.fillWidth: true
                    color: Theme.text
                    font.pixelSize: 18
                    font.family: Theme.font
                    focus: true
                    selectByMouse: true

                    Text {
                        visible: !search.text
                        text: "Search apps…"
                        color: Theme.muted
                        font: search.font
                    }

                    onTextChanged: win.rotateTo(text)
                    Keys.onEscapePressed: root.open = false
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onReturnPressed: win.launch(list.currentItem ? list.currentItem.entry : null)
                    Keys.onEnterPressed: win.launch(list.currentItem ? list.currentItem.entry : null)
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    currentIndex: 0

                    // keep the current item centered; list scrolls ("rotates") to it
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: (height - 44) / 2
                    preferredHighlightEnd: (height + 44) / 2
                    highlightMoveDuration: 250
                    keyNavigationWraps: true

                    model: ScriptModel { values: win.apps }

                    delegate: Rectangle {
                        id: del
                        required property var modelData
                        required property int index
                        property var entry: modelData

                        // distance from vertical center, 0..1
                        property real dist: Math.min(1,
                            Math.abs(y + height / 2 - (list.contentY + list.height / 2))
                            / (list.height / 2))

                        width: list.width
                        height: 44
                        radius: 8
                        color: ListView.isCurrentItem ? Theme.rowHover : "transparent"
                        opacity: 1 - dist * 0.65
                        scale: 1 - dist * 0.2

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            spacing: 10

                            Image {
                                source: Quickshell.iconPath(del.modelData.icon, "application-x-executable")
                                sourceSize: Qt.size(28, 28)
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                            }
                            Text {
                                text: del.modelData.name
                                color: Theme.text
                                font.pixelSize: 15
                                font.family: Theme.font
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (del.ListView.isCurrentItem) win.launch(del.modelData)
                                else list.currentIndex = del.index
                            }
                        }
                    }
                }
            }
        }
    }
}
