import QtQuick
import qs.Common
import "AstralEngine.js" as Engine

// "Astral" style: a ribbon of stardust over a planet horizon, drawn on a
// Canvas by AstralEngine.js (shared with the browser preview).
Item {
    id: root

    // ── Inputs from the overlay ──────────────────────────────────────
    property var pluginData: ({})
    property bool recording: false
    property real level: 0
    property bool idleDim: true
    property bool lightMode: false
    property int maxFps: 60

    // ── Outputs to the overlay ───────────────────────────────────────
    // True while the scene moves: recording, or playing its exit animation.
    property bool active: false
    property real smooth: 0
    readonly property color accent: Theme.primary

    function num(key, def, lo, hi) {
        var v = Number(pluginData[key] ?? def)
        if (!isFinite(v))
            v = def
        return Math.max(lo, Math.min(hi, v))
    }

    function rgb(c) {
        return [Math.round(c.r * 255), Math.round(c.g * 255), Math.round(c.b * 255)]
    }

    readonly property string paletteMode: pluginData.palette ?? "theme"
    readonly property color custom1: pluginData.customColor1 ?? Theme.primary
    readonly property color custom2: pluginData.customColor2 ?? Theme.secondary
    readonly property color custom3: pluginData.customColor3 ?? Theme.tertiary

    readonly property var paletteColors: {
        switch (root.paletteMode) {
        case "astral":
            return [[223, 233, 255], [159, 180, 255], [200, 168, 255]]
        case "ember":
            return [[242, 207, 122], [232, 154, 90], [255, 241, 201]]
        case "primary":
            return [rgb(Theme.primary), rgb(Qt.lighter(Theme.primary, 1.25)), rgb(Theme.primary)]
        case "duo":
            return [rgb(Theme.primary), rgb(Theme.secondary), rgb(Theme.primary)]
        case "custom":
            return [rgb(root.custom1), rgb(root.custom2), rgb(root.custom3)]
        default:
            return [rgb(Theme.primary), rgb(Theme.secondary), rgb(Theme.tertiary)]
        }
    }

    // Everything the engine reads; merged in place on change (grains are only
    // rebuilt when the star count changes).
    readonly property var engineOptions: ({
        "sensitivity": num("sensitivity", 200, 50, 500) / 100,
        "autoGain": num("autoGain", 70, 0, 100) / 100,
        "motionSpeed": num("motionSpeed", 100, 25, 250) / 100,
        "centerEnvelope": pluginData.envelopeShape ?? true,
        "exitDuration": num("exitDuration", 450, 0, 2000) / 1000,
        "peakBoost": num("peakBoost", 160, 0, 300) / 100,
        "onsetSparkle": num("onsetSparkle", 100, 0, 200) / 100,
        "reactivity": num("reactivity", 150, 0, 300) / 100,
        "rippleSpread": num("rippleSpread", 100, 0, 200) / 100,
        "starCount": num("starCount", 220, 40, 600),
        "ribbonHeight": num("ribbonHeight", 100, 20, 150) / 100,
        "starSize": num("starSize", 100, 50, 250) / 100,
        "twinkle": num("twinkle", 100, 0, 100) / 100,
        "bandGlow": num("bandGlow", 100, 0, 200) / 100,
        "driftAmount": num("driftAmount", 100, 0, 300) / 100,
        "driftSpeed": num("driftSpeed", 100, 25, 250) / 100,
        "maxMotes": num("maxMotes", 500, 0, 1500),
        "linkDensity": parseFloat(pluginData.linkDensity ?? "1") || 0,
        "linkReach": num("linkReach", 100, 40, 250) / 100,
        "linkLifetime": num("linkLifetime", 100, 25, 300) / 100,
        "constellations": pluginData.constellations ?? true,
        "exitStyle": pluginData.exitStyle ?? "dissolve",
        "horizon": pluginData.horizon ?? true,
        "horizonOpacity": num("horizonOpacity", 70, 0, 100) / 100,
        "horizonShade": num("horizonShade", 90, 0, 100) / 100,
        "planetSize": num("planetSize", 100, 60, 200) / 100,
        "rimGlow": num("rimGlow", 100, 0, 200) / 100,
        "lightMode": root.lightMode,
        "glowQuality": parseInt(pluginData.glowQuality ?? "2") || 0,
        "colors": root.paletteColors
    })

    property var engine: Engine.create(engineOptions)

    onEngineOptionsChanged: {
        Engine.configure(root.engine, root.engineOptions)
        if (!root.active)
            canvas.requestPaint()
    }

    onRecordingChanged: if (root.recording) root.active = true
    // Switching style mid-recording creates this item with recording already set.
    Component.onCompleted: if (root.recording) root.active = true
    onIdleDimChanged: if (!root.active) canvas.requestPaint()

    // Frame-synced loop, only while active. Frames are throttled to maxFps;
    // skipped frames accumulate into the next dt so motion stays real-time.
    property real pendingDt: 0
    property real sinceLastPaint: 0

    FrameAnimation {
        running: root.active && root.visible
        onTriggered: {
            root.pendingDt += frameTime
            root.sinceLastPaint += frameTime
            if (root.sinceLastPaint >= 1 / root.maxFps - 0.002) {
                root.sinceLastPaint = 0
                canvas.requestPaint()
            }
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.Image

        onWidthChanged: if (!root.active) requestPaint()
        onHeightChanged: if (!root.active) requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            Engine.setSize(root.engine, width, height)
            if (root.active) {
                var dt = root.pendingDt
                root.pendingDt = 0
                Engine.frame(root.engine, ctx, dt, root.level, root.recording)
                root.smooth = root.engine.smooth
                if (!Engine.isActive(root.engine, root.recording)) {
                    Engine.clear(root.engine)
                    root.smooth = 0
                    root.active = false
                    requestPaint()
                }
            } else if (root.idleDim) {
                Engine.drawIdle(root.engine, ctx)
            } else {
                ctx.clearRect(0, 0, width, height)
            }
        }
    }
}
