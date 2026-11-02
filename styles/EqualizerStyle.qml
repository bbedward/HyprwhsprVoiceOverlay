import QtQuick
import qs.Common
import "AstralEngine.js" as Engine

// "Equalizer" style: a mirrored row of rounded bars. The level goes through
// the same signal stage as the Astral style (auto gain, noise gate,
// attack/release, exit timing), so both styles respond to the voice alike.
Item {
    id: root

    // ── Inputs from the overlay ──────────────────────────────────────
    property var pluginData: ({})
    property bool recording: false
    property real level: 0
    property bool idleDim: true

    // ── Outputs to the overlay ───────────────────────────────────────
    property bool active: false
    property real smooth: 0
    readonly property color accent: root.barColor

    function num(key, def, lo, hi) {
        var v = Number(pluginData[key] ?? def)
        if (!isFinite(v))
            v = def
        return Math.max(lo, Math.min(hi, v))
    }

    readonly property int barCount: num("barCount", 24, 6, 48)
    readonly property real motionSpeed: num("motionSpeed", 100, 25, 250) / 100
    // Bars swell toward the center (classic voice-assistant silhouette).
    readonly property bool envelopeShape: pluginData.envelopeShape ?? true
    readonly property string colorMode: pluginData.colorMode ?? "primary"
    readonly property color customColor: pluginData.customColor ?? Theme.primary

    readonly property color barColor: root.colorMode === "custom" ? root.customColor
        : root.colorMode === "error" ? Theme.error
        : root.colorMode === "secondary" ? Theme.secondary
        : Theme.primary

    // Per-bar color: solid for most modes; "duo" sweeps primary → secondary.
    function barColorAt(i) {
        if (root.colorMode !== "duo")
            return root.barColor
        var t = root.barCount > 1 ? i / (root.barCount - 1) : 0
        var a = Theme.primary
        var b = Theme.secondary
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
    }

    readonly property var signalOptions: ({
        "sensitivity": num("sensitivity", 200, 50, 500) / 100,
        "autoGain": num("autoGain", 70, 0, 100) / 100,
        "exitStyle": "fade",
        "exitDuration": num("exitDuration", 450, 0, 2000) / 1000,
        "starCount": 20,
        "maxMotes": 0,
        "linkDensity": 0
    })
    property var signal: Engine.create(signalOptions)
    onSignalOptionsChanged: Engine.configure(root.signal, root.signalOptions)

    property real phase: 0

    onRecordingChanged: {
        if (root.recording) {
            root.phase = 0
            root.active = true
        }
    }

    // Per-bar constants, rebuilt when the bar count or envelope changes:
    // envelope weight plus randomized wave phases/frequencies so the motion
    // looks organic instead of a marching sine.
    property var _env: []
    property var _rnd: []

    onBarCountChanged: rebuildBars()
    onEnvelopeShapeChanged: rebuildBars()
    Component.onCompleted: {
        rebuildBars()
        // Switching style mid-recording creates this item with recording already set.
        if (root.recording)
            root.active = true
    }

    function rebuildBars() {
        var env = [], rnd = []
        for (var i = 0; i < root.barCount; i++) {
            var t = (i + 0.5) / root.barCount
            env.push(root.envelopeShape ? 0.30 + 0.70 * Math.pow(Math.sin(Math.PI * t), 1.5) : 1)
            rnd.push({
                "p1": Math.random() * 6.283,
                "p2": Math.random() * 6.283,
                "s1": 5.5 + Math.random() * 2.5,
                "s2": 9.0 + Math.random() * 4.0
            })
        }
        root._env = env
        root._rnd = rnd
    }

    // Frame-synced, dt-correct animation that runs only while active.
    FrameAnimation {
        running: root.active && root.visible
        onTriggered: root.step(Math.min(frameTime, 0.05))
    }

    function step(dt) {
        var st = root.signal
        Engine.updateSignal(st, dt, root.level, root.recording)
        Engine.updateExit(st, dt, root.recording)
        root.smooth = st.smooth * st.fade
        root.phase += dt * root.motionSpeed

        var done = !Engine.isActive(st, root.recording)
        for (var i = 0; i < eqRepeater.count; i++) {
            var bar = eqRepeater.itemAt(i)
            var r = root._rnd[i]
            if (!bar || !r)
                continue
            // Two incommensurate sines per bar → organic shimmer, no visible loop.
            var w = 0.34
                + 0.42 * (0.5 + 0.5 * Math.sin(root.phase * r.s1 + r.p1))
                + 0.24 * (0.5 + 0.5 * Math.sin(root.phase * r.s2 + r.p2))
            bar.mag = done ? 0 : Math.min(1, st.smooth * (root._env[i] || 1) * w) * st.fade
        }
        if (done) {
            Engine.clear(st)
            root.smooth = 0
            root.active = false
        }
    }

    // Geometry derived from the user-resizable widget area.
    readonly property real maxBarH: root.height * 0.78
    readonly property real gap: Math.max(2, root.width * 0.012)
    readonly property real barW: Math.max(2.5, (root.width * 0.92 - gap * (barCount - 1)) / barCount)
    readonly property real eqLeft: (root.width - (barCount * barW + (barCount - 1) * gap)) / 2

    // Fixed-size container (no Row): bars position themselves, so per-frame
    // height changes don't trigger a layout pass.
    Item {
        anchors.fill: parent
        visible: root.active || root.idleDim
        scale: root.active ? 1 : 0.9
        transformOrigin: Item.Center
        Behavior on scale {
            NumberAnimation { duration: 300; easing.type: Easing.OutBack }
        }

        Repeater {
            id: eqRepeater
            model: root.barCount
            Rectangle {
                id: bar
                property real mag: 0
                x: root.eqLeft + index * (root.barW + root.gap)
                anchors.verticalCenter: parent.verticalCenter
                width: root.barW
                radius: root.barW / 2
                height: Math.max(root.barW, bar.mag * root.maxBarH)
                opacity: 0.55 + 0.45 * bar.mag
                color: root.barColorAt(index)
            }
        }
    }
}
