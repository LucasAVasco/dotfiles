pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import "../theme"

ListView {
    id: root

    required property string appFilter

    signal appLaunched(DesktopEntry entry)

    readonly property DesktopEntry currentApp: {
        let vals = filteredModel.values;
        if (!vals || vals.length === 0)
            return null;
        let idx = Math.max(0, Math.min(root.currentIndex, vals.length - 1));
        return vals[idx] || null;
    }

    property bool keyboardNavigating: true
    property real _lastPointerX: -1
    property real _lastPointerY: -1

    function setCurrentApp(index) {
        if (index >= 0 && index < count)
            root.currentIndex = index;
    }

    function recordPointerEntered(index, scenePos) {
        if (!scenePos)
            return;
        if (root._lastPointerX < 0) {
            root._lastPointerX = scenePos.x;
            root._lastPointerY = scenePos.y;
            return;
        }
        let moved = Math.abs(scenePos.x - root._lastPointerX) >= 1 || Math.abs(scenePos.y - root._lastPointerY) >= 1;
        if (!root.keyboardNavigating && moved) {
            root._lastPointerX = scenePos.x;
            root._lastPointerY = scenePos.y;
            root.setCurrentApp(index);
        }
    }

    function handlePointerMoved(index, scenePos) {
        if (!scenePos)
            return;
        if (root._lastPointerX < 0) {
            root._lastPointerX = scenePos.x;
            root._lastPointerY = scenePos.y;
            return;
        }
        if (Math.abs(scenePos.x - root._lastPointerX) < 1 && Math.abs(scenePos.y - root._lastPointerY) < 1)
            return;
        root._lastPointerX = scenePos.x;
        root._lastPointerY = scenePos.y;
        root.keyboardNavigating = false;
        root.setCurrentApp(index);
    }

    function nextApp() {
        if (count === 0)
            return;
        root.keyboardNavigating = true;
        root.currentIndex = (root.currentIndex + 1) % count;
        root.positionViewAtIndex(root.currentIndex, ListView.Contain);
    }

    function previousApp() {
        if (count === 0)
            return;
        root.keyboardNavigating = true;
        root.currentIndex = (root.currentIndex - 1 + count) % count;
        root.positionViewAtIndex(root.currentIndex, ListView.Contain);
    }

    onAppFilterChanged: {
        root.keyboardNavigating = true;
        root.currentIndex = 0;
        root.positionViewAtBeginning();
    }

    spacing: 4
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationWraps: true

    model: ScriptModel {
        id: filteredModel
        values: {
            let filter = root.appFilter.trim().toLowerCase();
            let allApps = [...DesktopEntries.applications.values];

            if (filter.length === 0) {
                return allApps.sort((a, b) => a.name.localeCompare(b.name));
            }

            let matched = allApps.filter(app => {
                let name = (app.name || "").toLowerCase();
                let generic = (app.genericName || "").toLowerCase();
                let comment = (app.comment || "").toLowerCase();
                let keywords = app.keywords ? app.keywords.join(" ").toLowerCase() : "";
                return name.includes(filter) || generic.includes(filter) || comment.includes(filter) || keywords.includes(filter);
            });

            return matched.sort((a, b) => {
                let aName = (a.name || "").toLowerCase();
                let bName = (b.name || "").toLowerCase();
                let aStarts = aName.startsWith(filter) ? 0 : (aName.includes(filter) ? 1 : 2);
                let bStarts = bName.startsWith(filter) ? 0 : (bName.includes(filter) ? 1 : 2);
                if (aStarts !== bStarts)
                    return aStarts - bStarts;
                return aName.localeCompare(bName);
            });
        }
    }

    delegate: AppItem {
        required property int index
        required property var modelData

        entry: modelData
        visible: modelData != null
        active: root.currentIndex === index
        allowHoverHighlight: !root.keyboardNavigating

        width: root.width
        implicitHeight: 54

        onClicked: function (entry) {
            root.appLaunched(entry);
        }

        onPointerEntered: function (scenePos) {
            root.recordPointerEntered(index, scenePos);
        }

        onPointerMoved: function (scenePos) {
            root.handlePointerMoved(index, scenePos);
        }
    }
}
