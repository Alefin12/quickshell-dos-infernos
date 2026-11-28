import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Loader {
    id: loader
    property var radiusNumber: null
    active: true

    sourceComponent: Item {
        id: root
        
        // module width = width of the entry currently shown (not the widest of all players)
        
        property real currentWidth: 0
        implicitWidth: rep.count === 0 ? emptyText.implicitWidth : currentWidth
        implicitHeight: 20
        
        readonly property int minTextWidth: 0
        readonly property int maxTextWidth: 700
        readonly property int barCount: 4
        readonly property int barMaxHeight: 12
        property var levels: []
        // hide stale players: stopped and with no track
        readonly property var players: Mpris.players.values.filter(
            p => p.playbackState !== MprisPlaybackState.Stopped || p.trackTitle !== ""
        )
        readonly property bool anyPlaying: players.some(p => p.isPlaying)
        // ---- cava (raw ascii output on stdout), only while something plays on this page ----
        Process {
            id: cava
            running: root.anyPlaying && modulesChanger.currentIndex === 1
            command: ["sh", "-c",
                "printf '%s\\n' '[general]' 'bars = 8' 'framerate = 30' '[output]' 'method = raw' "
                + "'raw_target = /dev/stdout' 'data_format = ascii' 'ascii_max_range = 100' "
                + "'bar_delimiter = 59' 'frame_delimiter = 10' > /tmp/quickshell-cava.conf "
                + "&& exec cava -p /tmp/quickshell-cava.conf"]
            stdout: SplitParser {
                onRead: data => {
                    const p = data.split(";");
                    const out = [];
                    for (let i = 0; i < root.barCount; i++)
                        out.push(parseInt(p[i]) || 0);
                    root.levels = out;
                }
            }
            onRunningChanged: if (!running) root.levels = []
        }

        MouseArea {
            id: mouseScroll
            width: root.width
            height: root.height
            anchors.centerIn: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                const p = root.players[mediaName.currentIndex];
                if (p)
                    island.togglePopup("media", p, mouseScroll);
            }

            onWheel: (wheel) => {
                if (wheelCooldown.running) {
                    wheel.accepted = true;
                    return;
                }

                const delta = Math.abs(wheel.angleDelta.y) > Math.abs(wheel.angleDelta.x)
                                ? wheel.angleDelta.y
                                : wheel.angleDelta.x;

                if (delta < 0 && mediaName.currentIndex < rep.count - 1)
                    mediaName.currentIndex += 1;
                else if (delta > 0 && mediaName.currentIndex > 0)
                    mediaName.currentIndex -= 1;

                wheelCooldown.restart();
                wheel.accepted = true;
            }
        }

        Item {
            id: r
            anchors.verticalCenter: parent.verticalCenter
            
            
            ColumnLayout {
                id: mediaName
                
                spacing: 10
                y: currentIndex * -30
                property int currentIndex: 0
                Behavior on y {
                    NumberAnimation { duration: 300 }
                }

                Text {
                    id: emptyText
                    visible: rep.count === 0
                    text: "Nothing playing"
                    color: Colors.md3.primary
                    font.pixelSize: 12
                }

                Repeater {
                    id: rep
                    model: root.players

                    // keep the scroll index valid when the list shrinks
                    onCountChanged: {
                        if (mediaName.currentIndex >= count)
                            mediaName.currentIndex = Math.max(0, count - 1);
                    }

                    Item {
                        id: entry
                        Layout.preferredWidth: row.implicitWidth
                        Layout.preferredHeight: 20

                        // report our width to the module while we are the visible entry
                        readonly property bool isCurrent: index === mediaName.currentIndex
                        Binding {
                            target: root
                            property: "currentWidth"
                            value: row.implicitWidth
                            when: entry.isCurrent
                        }

                        // ---- lyrics state ----
                        property var lines: []              // [{ t: seconds, text }]
                        property string lyricText: ""
                        property string fetchedKey: ""
                        readonly property bool playing: modelData.isPlaying
                        readonly property string key: modelData.trackArtist + "|" + modelData.trackTitle

                        readonly property string shown: playing && lines.length > 0
                            ? (lyricText !== "" ? lyricText : "\u266A")
                            : (modelData.trackTitle || modelData.identity ||"Unknown title")

                        function parseLrc(lrc) {
                            const out = [];
                            const rows = lrc.split("\n");
                            for (let i = 0; i < rows.length; i++) {
                                const m = rows[i].match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
                                if (m)
                                    out.push({ t: parseInt(m[1]) * 60 + parseFloat(m[2]), text: m[3] });
                            }
                            return out;
                        }

                        function get(url, cb, referer) {
                            const xhr = new XMLHttpRequest();
                            xhr.onreadystatechange = () => {
                                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                                let data = null;
                                if (xhr.status === 200) {
                                    try { data = JSON.parse(xhr.responseText); } catch (e) {}
                                }
                                cb(data);
                            };
                            xhr.open("GET", url);
                            if (referer) {
                                try { xhr.setRequestHeader("Referer", referer); } catch (e) {}
                            }
                            xhr.send();
                        }

                        // ---- providers: (player, done) -> done(lrcString | null) ----
                        function fromLrclib(p, done) {
                            const base = "artist_name=" + encodeURIComponent(p.trackArtist)
                                       + "&track_name=" + encodeURIComponent(p.trackTitle);
                            let exact = "https://lrclib.net/api/get?" + base;
                            if (p.lengthSupported && p.length > 0)
                                exact += "&duration=" + Math.round(p.length);

                            entry.get(exact, (d) => {
                                if (d && d.syncedLyrics) { done(d.syncedLyrics); return; }
                                entry.get("https://lrclib.net/api/search?" + base, (list) => {
                                    if (list) {
                                        for (let i = 0; i < list.length; i++) {
                                            if (list[i].syncedLyrics) { done(list[i].syncedLyrics); return; }
                                        }
                                    }
                                    done(null);
                                });
                            });
                        }

                        function fromNetease(p, done) {
                            const ref = "https://music.163.com/";
                            const q = encodeURIComponent(p.trackArtist + " " + p.trackTitle);
                            entry.get("https://music.163.com/api/search/get/web?csrf_token=&type=1&offset=0&limit=5&s=" + q, (res) => {
                                const songs = res && res.result && res.result.songs ? res.result.songs : [];
                                if (songs.length === 0) { done(null); return; }

                                // prefer the result whose duration is closest to the track's
                                let best = songs[0];
                                if (p.lengthSupported && p.length > 0) {
                                    let diff = Infinity;
                                    for (let i = 0; i < songs.length; i++) {
                                        if (!songs[i].duration) continue;
                                        const d = Math.abs(songs[i].duration / 1000 - p.length);
                                        if (d < diff) { diff = d; best = songs[i]; }
                                    }
                                    if (diff !== Infinity && diff > 5) { done(null); return; }
                                }

                                entry.get("https://music.163.com/api/song/lyric?lv=1&kv=1&tv=-1&id=" + best.id, (l) => {
                                    done(l && l.lrc && l.lrc.lyric ? l.lrc.lyric : null);
                                }, ref);
                            }, ref);
                        }

                        function fetchLyrics() {
                            const p = modelData;
                            if (!p.trackTitle || !p.trackArtist || key === fetchedKey)
                                return;
                            const myKey = key;
                            fetchedKey = myKey;

                            // order = priority; add more providers here
                            const chain = [entry.fromLrclib, entry.fromNetease];

                            const next = (i) => {
                                if (i >= chain.length || entry.fetchedKey !== myKey) return;
                                chain[i](p, (lrc) => {
                                    if (entry.fetchedKey !== myKey) return;
                                    const parsed = lrc ? entry.parseLrc(lrc) : [];
                                    if (parsed.length > 0)
                                        entry.lines = parsed;
                                    else
                                        next(i + 1);
                                });
                            };
                            next(0);
                        }

                        function updateLine() {
                            const pos = modelData.position + 0.1;
                            let lo = 0, hi = lines.length - 1, idx = -1;
                            while (lo <= hi) {
                                const mid = (lo + hi) >> 1;
                                if (lines[mid].t <= pos) { idx = mid; lo = mid + 1; }
                                else hi = mid - 1;
                            }
                            lyricText = idx >= 0 ? lines[idx].text : "";
                        }

                        Component.onCompleted: if (playing) fetchLyrics()
                        onPlayingChanged: if (playing) fetchLyrics()
                        onKeyChanged: {
                            lines = [];
                            lyricText = "";
                            fetchedKey = "";
                            if (playing) fetchLyrics();
                        }
                        onLinesChanged: updateLine()

                        Timer {
                            interval: 200
                            repeat: true
                            running: entry.playing && entry.lines.length > 0
                            onTriggered: {
                                modelData.positionChanged();
                                entry.updateLine();
                            }
                        }

                        RowLayout {
                            id: row
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            

                            // ---- cover ----
                            Item{Layout.preferredWidth: 50}
                            Rectangle {
                                width: 25
                                height: 25
                                radius: loader.radiusNumber
                                color: "transparent"
                                border.width: 2
                                border.color: Colors.md3.primary
                                clip: true

                                Image {
                                    id: coverImg
                                    anchors.fill: parent
                                    anchors.margins: 0
                                    source: modelData.trackArtUrl
                                    sourceSize: Qt.size(32, 32)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    visible: status === Image.Ready
                                                                        cache: false
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: coverImg.status !== Image.Ready
                                    text: "\u266A"
                                    color: Colors.md3.primary
                                    font.pixelSize: 11
                                }
                            }

                            // ---- lyric line / title: width follows the text, animated ----
                            Text {
                                id: lyricLabel
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.shown
                                color: Colors.md3.primary
                                font.pixelSize: 12
                                elide: Text.ElideRight

                                width: Math.max(root.minTextWidth, Math.min(implicitWidth, root.maxTextWidth))
                                Behavior on width {
                                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                }
                            }

                            // ---- cava visualizer ----
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                visible: opacity
                                opacity: entry.playing ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 150 } }

                                Repeater {
                                    model: root.barCount

                                    Item {
                                        width: 2
                                        height: root.barMaxHeight

                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            width: parent.width
                                            height: Math.max(2, ((root.levels[index] || 0) / 100) * root.barMaxHeight)
                                            radius: loader.radiusNumber
                                            color: Colors.md3.primary
                                            Behavior on height { NumberAnimation { duration: 60 } }
                                        }
                                    }
                                }
                            }
                            Item{Layout.preferredWidth: 50}
                        }
                    }
                }
            }
        }
    }
}