pragma ComponentBehavior: Bound

import QtQuick
import QtQml
import Quickshell.Io

Item {
    id: root

    required property int updateInterval
    // Optional explicit single-device override; when empty, all sysfs Caps Lock LEDs are monitored.
    property string deviceFile: ""
    property bool active: false

    property var _discoveredFiles: []
    readonly property var _watchedFiles: {
        let overridePath = root.deviceFile.trim();
        return overridePath.length > 0 ? [overridePath] : root._discoveredFiles;
    }

    function refresh() {
        for (let i = 0; i < watchers.count; i++) {
            let watcher = watchers.objectAt(i);
            if (watcher)
                watcher.reload();
        }
    }

    function _recomputeActive() {
        let anyActive = false;
        for (let i = 0; i < watchers.count; i++) {
            let watcher = watchers.objectAt(i);
            if (watcher && watcher.capsActive) {
                anyActive = true;
                break;
            }
        }
        root.active = anyActive;
    }

    function _discoverDevices() {
        if (root.deviceFile.trim().length > 0 || discoverProc.running)
            return;
        discoverProc.running = true;
    }

    function _scheduleRediscover() {
        if (root.deviceFile.trim().length === 0 && !rediscoverDebounce.running)
            rediscoverDebounce.restart();
    }

    // Discover all readable Caps Lock LED sysfs files (supports multiple & hot-plugged keyboards)
    Process {
        id: discoverProc
        command: [
            "sh", "-c",
            "for f in /sys/class/leds/*::capslock/brightness; do [ -r \"$f\" ] && printf '%s\\n' \"$f\"; done"
        ]
        property string _out: ""

        stdout: StdioCollector {
            onStreamFinished: discoverProc._out = this.text
        }

        onExited: function (exitCode) {
            if (exitCode === 0) {
                let next = discoverProc._out
                    .split("\n")
                    .map(s => s.trim())
                    .filter(s => s.length > 0);
                if (next.join("\n") !== root._discoveredFiles.join("\n")) {
                    root._discoveredFiles = next;
                }
                if (next.length === 0)
                    root.active = false;
            }
            discoverProc._out = "";
        }
    }

    // One zero-subprocess FileView per Caps Lock LED device
    Instantiator {
        id: watchers
        model: root._watchedFiles

        delegate: FileView {
            id: view
            required property string modelData
            property bool capsActive: false

            path: view.modelData
            printErrors: false

            onLoaded: {
                let val = parseInt(view.text().trim(), 10);
                view.capsActive = !isNaN(val) && val > 0;
                root._recomputeActive();
            }

            onLoadFailed: {
                view.capsActive = false;
                root._recomputeActive();
                root._scheduleRediscover();
            }
        }

        onObjectAdded: function (index, object) {
            object.reload();
        }

        onObjectRemoved: function (index, object) {
            Qt.callLater(root._recomputeActive);
        }
    }

    // Sysfs LED files do not emit inotify events, so poll with FileView.reload()
    Timer {
        interval: root.updateInterval
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    // Periodic re-discovery to detect newly connected USB/Bluetooth keyboards
    Timer {
        interval: 5000
        repeat: true
        running: root.deviceFile.trim().length === 0
        onTriggered: root._discoverDevices()
    }

    Timer {
        id: rediscoverDebounce
        interval: 500
        repeat: false
        onTriggered: root._discoverDevices()
    }

    Component.onCompleted: _discoverDevices()
}
