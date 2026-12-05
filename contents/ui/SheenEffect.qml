pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

Item {
    id: sheenRoot

    property color sheenColor: "#ffffff"
    property int sheenSize: 2
    property real sheenSpeed: 1.0
    property Item maskSource: null
    property bool animationRunning: true
    property real sweepProgress: 0.0
    property bool isSweeping: false

    readonly property real clampedSpeed: Math.max(0.1, Math.min(5.0, sheenSpeed))
    // At 96 DPI, 2cm is ~75px; default effSize=2 -> 24px crisp blade, scaling up to 72px+ at effSize=6+
    readonly property real bandWidth: Math.max(10, sheenSize * 12)
    readonly property real diagLen: Math.sqrt(width * width + height * height) + bandWidth * 2
    readonly property real travelMargin: (height * 0.5) + bandWidth + 16

    // Offscreen 45-degree diagonal light band source (hidden from direct draw by ShaderEffectSource)
    Item {
        id: sheenSourceItem

        x: 0
        y: 0
        width: Math.max(1, sheenRoot.width)
        height: Math.max(1, sheenRoot.height)
        clip: true
        visible: sheenRoot.visible

        Rectangle {
            id: sheenBlade

            width: sheenRoot.bandWidth
            height: sheenRoot.diagLen
            y: (sheenSourceItem.height - height) / 2
            x: (-sheenRoot.travelMargin) + sheenRoot.sweepProgress * (sheenSourceItem.width + sheenRoot.travelMargin * 2) - (width / 2)
            rotation: 45
            transformOrigin: Item.Center

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0.0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.28
                    color: Qt.rgba(sheenRoot.sheenColor.r, sheenRoot.sheenColor.g, sheenRoot.sheenColor.b, 0.35)
                }

                GradientStop {
                    position: 0.5
                    color: sheenRoot.sheenColor
                }

                GradientStop {
                    position: 0.72
                    color: Qt.rgba(sheenRoot.sheenColor.r, sheenRoot.sheenColor.g, sheenRoot.sheenColor.b, 0.35)
                }

                GradientStop {
                    position: 1.0
                    color: "transparent"
                }
            }
        }
    }

    ShaderEffectSource {
        id: sheenSourceGrabber

        sourceItem: sheenSourceItem
        width: sheenSourceItem.width
        height: sheenSourceItem.height
        hideSource: true
        live: sheenRoot.animationRunning && sheenRoot.visible && sheenRoot.isSweeping
        visible: false
    }

    MultiEffect {
        id: sheenMaskedOutput

        anchors.fill: parent
        source: sheenSourceGrabber
        maskEnabled: sheenRoot.maskSource !== null
        maskSource: sheenRoot.maskSource
        autoPaddingEnabled: false
    }

    SequentialAnimation {
        id: sheenSweepAnim

        loops: Animation.Infinite
        running: sheenRoot.animationRunning && sheenRoot.visible

        ScriptAction {
            script: sheenRoot.isSweeping = true
        }

        NumberAnimation {
            id: sheenBladeAnim

            target: sheenRoot
            property: "sweepProgress"
            from: 0.0
            to: 1.0
            duration: Math.max(150, Math.round(2200 / sheenRoot.clampedSpeed))
            easing.type: Easing.InOutSine
        }

        ScriptAction {
            script: {
                sheenRoot.isSweeping = false;
                sheenSourceGrabber.scheduleUpdate();
            }
        }

        PauseAnimation {
            duration: Math.max(200, Math.round(3200 / sheenRoot.clampedSpeed))
        }
    }
}
