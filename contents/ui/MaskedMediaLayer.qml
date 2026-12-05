pragma ComponentBehavior: Bound
import QtMultimedia
import QtQuick
import QtQuick.Effects

Item {
    id: mediaRoot

    required property int mode
    property color solidColor: "#000000"
    property string sourceFile: ""
    property real layerOpacity: 1.0
    required property Item maskSource

    readonly property bool isVideoFile: /\.(mp4|webm|ogv|mov|avi|3gp|mkv)$/i.test(sourceFile)

    visible: mode !== 0

    function scheduleSolidUpdate() {
        if (mode === 1)
            Qt.callLater(mediaSourceGrabber.scheduleUpdate);
    }

    onModeChanged: scheduleSolidUpdate()
    onSolidColorChanged: scheduleSolidUpdate()
    onWidthChanged: scheduleSolidUpdate()
    onHeightChanged: scheduleSolidUpdate()
    Component.onCompleted: scheduleSolidUpdate()

    // Offscreen media/color container (kept out of direct draw via ShaderEffectSource.hideSource)
    Item {
        id: mediaSourceContainer

        x: 0
        y: 0
        width: mediaRoot.width
        height: mediaRoot.height
        visible: mediaRoot.mode === 1 || (mediaRoot.mode === 2 && mediaLoader.item !== null)

        Rectangle {
            id: solidColorRect

            anchors.fill: parent
            color: mediaRoot.solidColor
            visible: mediaRoot.mode === 1
        }

        Loader {
            id: mediaLoader

            anchors.fill: parent
            active: mediaRoot.mode === 2 && mediaRoot.sourceFile !== ""
            sourceComponent: mediaRoot.isVideoFile ? videoComponent : imageComponent
        }
    }

    ShaderEffectSource {
        id: mediaSourceGrabber

        sourceItem: {
            if (mediaRoot.mode === 1)
                return solidColorRect;
            if (mediaRoot.mode === 2)
                return mediaLoader.item as Item;
            return null;
        }
        width: sourceItem ? sourceItem.width : 0
        height: sourceItem ? sourceItem.height : 0
        hideSource: true
        live: mediaRoot.mode === 2 && mediaLoader.item !== null
        visible: false
    }

    MultiEffect {
        id: maskedOutput

        anchors.fill: parent
        source: mediaSourceGrabber
        visible: mediaRoot.mode !== 0
        opacity: mediaRoot.layerOpacity
        maskEnabled: true
        maskSource: mediaRoot.maskSource
        autoPaddingEnabled: false
    }

    Component {
        id: imageComponent

        Image {
            anchors.fill: parent
            source: mediaRoot.sourceFile
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: true
            onStatusChanged: {
                if (status === Image.Ready)
                    mediaSourceGrabber.scheduleUpdate();
            }
        }
    }

    Component {
        id: videoComponent

        VideoOutput {
            id: videoOutputItem

            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop

            MediaPlayer {
                id: player

                source: mediaRoot.sourceFile
                videoOutput: videoOutputItem
                loops: MediaPlayer.Infinite
                Component.onCompleted: play()

                audioOutput: AudioOutput {
                    volume: 0
                }
            }

            Connections {
                target: mediaRoot
                function onSourceFileChanged() {
                    player.play();
                }
            }
        }
    }
}
