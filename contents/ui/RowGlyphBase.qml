pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

Item {
    id: glyphRoot

    required property bool isShapeItem
    required property string text
    required property int fontSize
    required property string fontFamily
    required property int fontWeight
    required property real letterSpacing
    required property int horizontalAlignment
    required property color glyphColor
    required property string svgPath
    property real margin: 0
    property real offsetX: 0
    property real offsetY: 0

    implicitWidth: isShapeItem ? 0 : innerText.implicitWidth
    implicitHeight: isShapeItem ? 0 : innerText.implicitHeight

    Text {
        id: innerText

        visible: !glyphRoot.isShapeItem
        x: glyphRoot.margin + glyphRoot.offsetX
        y: glyphRoot.margin + glyphRoot.offsetY
        width: Math.max(0, glyphRoot.width - (glyphRoot.margin * 2))
        height: Math.max(0, glyphRoot.height - (glyphRoot.margin * 2))
        text: glyphRoot.text
        horizontalAlignment: glyphRoot.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Math.max(1, glyphRoot.fontSize)
        font.family: glyphRoot.fontFamily
        font.weight: glyphRoot.fontWeight
        font.letterSpacing: glyphRoot.letterSpacing
        color: glyphRoot.glyphColor
    }

    Loader {
        active: glyphRoot.isShapeItem
        x: glyphRoot.margin + glyphRoot.offsetX
        y: glyphRoot.margin + glyphRoot.offsetY
        width: Math.max(0, glyphRoot.width - (glyphRoot.margin * 2))
        height: Math.max(0, glyphRoot.height - (glyphRoot.margin * 2))

        sourceComponent: Shape {
            anchors.fill: parent

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: glyphRoot.glyphColor

                PathSvg {
                    path: glyphRoot.svgPath
                }
            }
        }
    }
}
