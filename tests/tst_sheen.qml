import QtQuick
import QtTest
import "../contents/ui" as UI

TestCase {
    name: "SheenEffectTests"
    when: windowShown

    Component {
        id: sheenHarnessComp

        Item {
            id: rootBox
            width: 300
            height: 120

            Item {
                id: maskContainer
                x: -9999
                y: -9999
                width: rootBox.width
                height: rootBox.height

                Text {
                    anchors.fill: parent
                    text: "12:34"
                    font.pixelSize: 48
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: "#ffffff"
                }
            }

            ShaderEffectSource {
                id: maskGrabber
                sourceItem: maskContainer
                width: maskContainer.width
                height: maskContainer.height
                hideSource: true
                live: true
                visible: false
            }

            UI.SheenEffect {
                id: sheen
                anchors.fill: parent
                sheenColor: "#38bdf8"
                sheenSize: 4
                maskSource: maskGrabber
                animationRunning: false
            }

            function getSheen() { return sheen; }
            function findBlade() {
                // First child of sheen is sheenSourceItem, whose first child is sheenBlade
                var src = sheen.children[0];
                return src && src.children.length > 0 ? src.children[0] : null;
            }
        }
    }

    function test_sheen_geometry_angle_and_left_to_right_sweep() {
        const item = createTemporaryObject(sheenHarnessComp, this, {});
        verify(item !== null, "SheenEffect harness must instantiate");

        const sheen = item.getSheen();
        const blade = item.findBlade();
        verify(blade !== null, "SheenEffect must create diagonal sheenBlade");

        compare(blade.rotation, 45, "Sheen blade must be tilted at 45 degrees");
        compare(sheen.bandWidth, 48, "bandWidth should scale with sheenSize (4 * 12 = 48)");
        compare(String(sheen.sheenColor), "#38bdf8");

        sheen.sweepProgress = 0.0;
        const startX = blade.x;
        verify(startX < 0, "At sweepProgress=0.0, blade must start off the left edge");

        sheen.sweepProgress = 0.5;
        const midX = blade.x;
        verify(midX > startX && midX < sheen.width, "At sweepProgress=0.5, blade must be sweeping across middle");

        sheen.sweepProgress = 1.0;
        const endX = blade.x;
        verify(endX > sheen.width, "At sweepProgress=1.0, blade must exit past the right edge");
    }
}
