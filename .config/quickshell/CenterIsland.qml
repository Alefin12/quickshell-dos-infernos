import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import QtQuick.Effects
import Quickshell.Widgets

MouseArea {

    id: island
    property var mainRadiusNumber: null
    anchors.topMargin: 10
    // ---- merged popup state ----
    property string activePopup: ""
    property var popupData: null
    property var tipItem: null
    readonly property bool menuOpen: activePopup !== ""
    readonly property bool tipOnly: activePopup === "" && tipItem !== null

    // opener centre relative to the island centre
    property real openerDx: 0

    // menus that sit flush against the island's right edge (no right flare / corner)
        // last opened popup, kept while it animates closed so the layout doesn't jump
    property string shownPopup: ""
    onActivePopupChanged: if (activePopup !== "") shownPopup = activePopup
    onPopupContentHeightChanged: {
        if (activePopup === "" && popupContentHeight <= 0.5)
            shownPopup = "";
    }

    // menus that sit flush against the island's right edge (no right flare / corner)
    readonly property bool flushRight: activePopup !== ""
        ? activePopup === "calendar"
        : (tipItem === null && shownPopup === "calendar")
    // hub: the whole island grows (no flares, full width), instead of a menu hanging under the opener
    readonly property bool fullExpand: activePopup !== ""
        ? activePopup === "hub"
        : (tipItem === null && shownPopup === "hub")

    // 0..1, follows the height animation so width and height grow together
    readonly property real expandProgress: (popupArea.contentHeight + bottomPad) > 0
        ? Math.max(0, Math.min(1, popupContentHeight / (popupArea.contentHeight + bottomPad)))
        : 0
    // island colour (the shape and the Workspaces use it)
    property color tint: modulesChanger.currentIndex === 0 ? Qt.alpha(Colors.md3.primary, 1) : Qt.alpha(Qt.darker(Colors.md3.on_primary, 0.5), 1)
    Behavior on tint {
        ColorAnimation { duration: 500; easing.type: Easing.InOutSine }
    }

    // radius of the concave flare
    property real flareRadius: 8
    property real cornerRadius: 10
    property real topRadius: 10
    // radius of the menu's bottom corners
    property real bottomRadius: 0
    // empty space under the menu content, so it clears the rounded corners
    property real bottomPad: 10

    function closeMenu() {
        console.log("closeMenu from:", new Error().stack);
        activePopup = "";
        popupData = null;
    }
    // origin: the item that opened the popup; the menu hangs under it
    function togglePopup(name, data, origin) {
                console.log("togglePopup", name, data, origin);
        const d = data === undefined ? null : data;
        const same = activePopup === name && popupData === d;
        closeMenu();
        tipItem = null;
        if (!same) {
            openerDx = origin
                ? origin.mapToItem(island, origin.width / 2, 0).x - island.width / 2
                : 0;
            popupData = d;
            activePopup = name;
        }
    }

        // stay expanded until the popup has finished shrinking
    readonly property bool popupShrinking: !menuOpen && popupContentHeight > 0.5
    property bool expanded: containsMouse || menuOpen || popupShrinking
    property int animationCount: 0
    // the launcher waits for the island to be fully expanded before it opens
    readonly property bool popupGateOpen: activePopup !== "launcher" || central.settled

    property real popupContentHeight: menuOpen
        ? (popupGateOpen ? popupArea.contentHeight + bottomPad : 0)
        : (tipItem !== null ? popupArea.contentHeight : 0)
    Behavior on popupContentHeight {
        NumberAnimation { duration: 250; easing.type: Easing.linear }
    }

    property real popupWidthBoost: popupGateOpen ? popupArea.contentWidth : 0
    Behavior on popupWidthBoost {
        NumberAnimation { duration: 0; easing.type: Easing.linear }
    }

    // menu geometry (island coordinates)
    readonly property real barW: modulesChanger.width + 2 * shadowMargin
    readonly property real fullW: Math.max(barW, popupArea.contentWidth)

    readonly property real menuW: fullExpand ? width : popupWidthBoost
    readonly property real menuH: tipOnly ? 0 : popupContentHeight
    readonly property real flare: fullExpand ? 0 : Math.max(0, Math.min(flareRadius, menuH / 2, menuW / 2))
    readonly property real bottomR: Math.max(0, Math.min(fullExpand ? cornerRadius : bottomRadius, menuH / 2, menuW / 2))
    readonly property real menuX: fullExpand
        ? 0
        : (flushRight
            ? width - menuW
            : Math.max(flare, Math.min(width - flare - menuW,
                                       width / 2 + openerDx - menuW / 2)))

    width: fullExpand
        ? barW + (fullW - barW) * expandProgress
        : Math.max(modulesChanger.width, popupWidthBoost + (flushRight ? flareRadius : 2 * flareRadius)) + 2 * shadowMargin
    property real shadowMargin: 6
    height: modulesChanger.height + popupContentHeight
    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    hoverEnabled: true
    onWheel: (wheel) => {
                if (!island.expanded || island.menuOpen || island.popupShrinking || wheelCooldown.running) {
            wheel.accepted = true;
            return;
        }

        const delta = Math.abs(wheel.angleDelta.y) > Math.abs(wheel.angleDelta.x)
                        ? wheel.angleDelta.y
                        : wheel.angleDelta.x;

        if (delta < 0 && modulesChanger.currentIndex < modulesChanger.count - 1)
            modulesChanger.currentIndex += 1;
        else if (delta > 0 && modulesChanger.currentIndex > 0)
            modulesChanger.currentIndex -= 1;

        wheelCooldown.restart();
        wheel.accepted = true;
    }

    Timer {
        id: wheelCooldown
        interval: 350
    }

    // keeps `myRect.color` working for Workspaces.qml / Workspacesbak.qml
    Item {
        id: myRect
        anchors.fill: parent
        property color color: island.tint

        // ---- island silhouette: bar row + menu hanging under the opener ----
        Shape {
            id: body
            anchors.fill: parent
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer

            readonly property real bh: modulesChanger.height
            readonly property real r: island.flare            // left flare
            readonly property real b: island.bottomR          // bottom-left corner
            readonly property real rr: island.flushRight ? 0 : island.flare    // right flare
            readonly property real br: island.flushRight ? 0 : island.bottomR  // bottom-right corner
            readonly property real mx: island.menuX
            readonly property real mr: island.menuX + island.menuW
            readonly property real c: Math.min(island.cornerRadius, bh)
            readonly property real t: Math.max(0, Math.min(island.topRadius, bh - c))
            // shrink the corners if a menu sits too close to the edge
            readonly property real rc: island.menuH > 0.5 ? Math.max(0, Math.min(c, width - (mr + rr))) : c
            readonly property real lc: island.menuH > 0.5 ? Math.max(0, Math.min(c, mx - r)) : c

            layer.enabled: true
            layer.samples: 8
            layer.smooth: true
            layer.effect: MultiEffect {
                autoPaddingEnabled: true      // lets the shadow extend past the bounds
                shadowEnabled: true
                shadowColor: Qt.darker(island.tint, 1.6)
                shadowVerticalOffset: 2
                shadowBlur: 0.3
                shadowOpacity: 1
            }

            ShapePath {
                fillColor: island.tint
                strokeColor: Colors.md3.primary
                strokeWidth: 0

                startX: body.t
                startY: 0
                PathLine { x: body.width - body.t; y: 0 }
                // top-right corner
                PathArc {
                    x: body.width
                    y: body.t
                    radiusX: Math.max(0.01, body.t)
                    radiusY: Math.max(0.01, body.t)
                    direction: PathArc.Clockwise
                }
                PathLine { x: body.width; y: body.bh - body.rc }
                // outer bottom-right corner
                PathArc {
                    x: body.width - body.rc
                    y: body.bh
                    radiusX: Math.max(0.01, body.rc)
                    radiusY: Math.max(0.01, body.rc)
                    direction: PathArc.Clockwise
                }
                PathLine { x: body.mr + body.rr; y: body.bh }
                // right concave flare (zero-size when flush)
                PathArc {
                    x: body.mr
                    y: body.bh + body.rr
                    radiusX: Math.max(0.01, body.rr)
                    radiusY: Math.max(0.01, body.rr)
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: body.mr; y: body.height - body.br }
                // bottom-right corner of the menu (zero-size when flush)
                PathArc {
                    x: body.mr - body.br
                    y: body.height
                    radiusX: Math.max(0.01, body.br)
                    radiusY: Math.max(0.01, body.br)
                    direction: PathArc.Clockwise
                }
                PathLine { x: body.mx + body.b; y: body.height }
                // bottom-left corner of the menu
                PathArc {
                    x: body.mx
                    y: body.height - body.b
                    radiusX: Math.max(0.01, body.b)
                    radiusY: Math.max(0.01, body.b)
                    direction: PathArc.Clockwise
                }
                PathLine { x: body.mx; y: body.bh + body.r }
                // left concave flare
                PathArc {
                    x: body.mx - body.r
                    y: body.bh
                    radiusX: Math.max(0.01, body.r)
                    radiusY: Math.max(0.01, body.r)
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: body.lc; y: body.bh }
                // outer bottom-left corner
                PathArc {
                    x: 0
                    y: body.bh - body.lc
                    radiusX: Math.max(0.01, body.lc)
                    radiusY: Math.max(0.01, body.lc)
                    direction: PathArc.Clockwise
                }
                PathLine { x: 0; y: body.t }
                // top-left corner
                PathArc {
                    x: body.t
                    y: 0
                    radiusX: Math.max(0.01, body.t)
                    radiusY: Math.max(0.01, body.t)
                    direction: PathArc.Clockwise
                }
            }
        }

        Item {
            id: modulesChanger
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true

            implicitWidth: currentItem ? currentItem.implicitWidth + leftPadding + rightPadding : 0
            implicitHeight: 35
            property int currentIndex: 0
            property int count: 2
            readonly property var pages: [central, media]
            readonly property var currentItem: pages[currentIndex]

            property int leftPadding: 8
            property int rightPadding: 5
            anchors.topMargin: 0

            property bool pageChanging: false
            readonly property bool sliding: slideAnim.running
            onCurrentIndexChanged: {
                pageChanging = true;
                island.closeMenu();
            }

            Behavior on implicitWidth {
                SequentialAnimation {
                    PauseAnimation { duration: 0 }
                    NumberAnimation { duration: modulesChanger.pageChanging ? 300 : 0 }
                    ScriptAction { script: modulesChanger.pageChanging = false }
                }
            }

            Row {
                id: pagesRow
                anchors.verticalCenter: parent.verticalCenter
                x: modulesChanger.leftPadding - (modulesChanger.currentItem ? modulesChanger.currentItem.x : 0)
                spacing: 100

                Behavior on x {
                    NumberAnimation { id: slideAnim; duration: 300 }
                }

                Item {
                    width: 500
                    height: central.height
                    CentralModules { id: central; secondRadiusNumber: mainRadiusNumber }
                }

                MediaPlayer { id: media; radiusNumber: mainRadiusNumber }
            }
        }

        // the menu sits under its opener
        PopupArea {
            id: popupArea
            host: island
            x: island.tipOnly ? 0 : island.menuX
            y: modulesChanger.height
            width: island.tipOnly ? island.width : island.menuW
            height: island.popupContentHeight
        }
    }
}