import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Other Application… from an item's Open With menu: any app installed that
// takes a file or a folder, not only those that say they can open its type.
// The type's own apps come first, the default on top, and a typed query
// narrows the list by name; Enter opens the picked one, Escape leaves it
// alone.
FolioDialog {
    id: dialog

    // The file to open, and its type when the menu knew it.
    property string path: ""
    // {id, name, isDefault}, the type's apps first, then the rest by name.
    property var apps: []
    property string query: ""
    property int current: 0
    readonly property var shown: apps.filter(app => app.name.toLocaleLowerCase().includes(query.toLocaleLowerCase()))
    readonly property var picked: shown.length > current ? shown[current] : null

    title: qsTr("Open With")
    visible: path.length > 0
    onScrimClicked: close()
    // A query that leaves fewer apps than the cursor was on picks the first.
    onQueryChanged: current = 0

    function open(target, knownMime) {
        path = target
        // What says it can open the type first, the default at the top, then
        // everything else that takes a file, sorted so it can be found.
        const supported = fileOps.appsFor(target, knownMime || "")
        const preferred = supported.filter(app => app.isDefault === true)
        const others = supported.filter(app => app.isDefault !== true)
                             .sort((a, b) => a.name.localeCompare(b.name))
        const ids = supported.map(app => app.id)
        apps = preferred.concat(others, fileOps.allApps().filter(app => !ids.includes(app.id)))
        query = ""
        current = 0
        field.text = ""
        field.forceActiveFocus()
    }
    function close() { path = "" }
    // The keys step the list without leaving the field, so typing narrows it
    // as the cursor moves. Not `step`, which FolioDialog keeps for Tab.
    function moveSelection(by) {
        if (shown.length === 0)
            return
        current = Math.max(0, Math.min(shown.length - 1, current + by))
    }
    function choose() {
        if (!picked)
            return
        const target = path
        const id = picked.id
        close()
        fileOps.openWith(target, id)
    }

    Keys.onEscapePressed: dialog.close()

    FolioText {
        Layout.fillWidth: true
        text: dialog.path.slice(dialog.path.lastIndexOf("/") + 1)
        textFormat: Text.PlainText
        color: theme.secondaryForeground
        elide: Text.ElideRight
    }
    PlainField {
        id: field
        Layout.fillWidth: true
        placeholderText: qsTr("Search applications")
        onTextChanged: dialog.query = text
        onAccepted: dialog.choose()
        Keys.onDownPressed: dialog.moveSelection(1)
        Keys.onUpPressed: dialog.moveSelection(-1)
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: dialog.shown.length === 0 ? 0 : Math.min(5, dialog.shown.length) * 34
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: dialog.shown
        currentIndex: dialog.current
        // The wheel steps the list as the arrows do, rather than scrolling
        // it away from the cursor.
        WheelHandler {
            onWheel: (event) => dialog.moveSelection(event.angleDelta.y > 0 ? -1 : 1)
        }
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: list.width
            height: 34
            radius: Math.min(4, theme.radius)
            color: index === dialog.current ? Qt.alpha(theme.accent, 0.18) : "transparent"
            FolioText {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: Text.AlignVCenter
                text: modelData.isDefault ? qsTr("%1 (default)").arg(modelData.name) : modelData.name
                textFormat: Text.PlainText
                color: theme.brightForeground
                elide: Text.ElideRight
            }
            // A click picks without taking the keyboard from the field, so
            // typing still narrows the list; a double click opens at once.
            MouseArea {
                anchors.fill: parent
                onClicked: dialog.current = index
                onDoubleClicked: {
                    dialog.current = index
                    dialog.choose()
                }
            }
        }
    }
    FolioText {
        Layout.fillWidth: true
        visible: dialog.shown.length === 0
        text: qsTr("No applications found.")
        color: theme.secondaryForeground
        horizontalAlignment: Text.AlignHCenter
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: 10
        PlainButton {
            text: qsTr("Cancel")
            onClicked: dialog.close()
        }
        PlainButton {
            text: qsTr("Open")
            primary: true
            onClicked: dialog.choose()
        }
    }
}
