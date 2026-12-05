pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../WidgetHelpers.js" as WidgetHelpers

ColumnLayout {
    id: stackEditor

    required property var effectsList
    required property bool isLoaded
    required property var openColorPicker
    signal effectsUpdated(var nextEffects)

    function updateEffectAt(effIdx, patch) {
        const list = stackEditor.effectsList.slice();
        if (effIdx < 0 || effIdx >= list.length)
            return;
        const cur = list[effIdx];
        const updated = {
            "type": patch.type !== undefined ? patch.type : cur.type,
            "color": patch.color !== undefined ? patch.color : cur.color,
            "size": patch.size !== undefined ? patch.size : cur.size,
            "opacity": patch.opacity !== undefined ? patch.opacity : cur.opacity,
            "speed": patch.speed !== undefined ? patch.speed : (cur.speed !== undefined ? cur.speed : 1.0)
        };
        if (updated.type === "none")
            list.splice(effIdx, 1);
        else
            list[effIdx] = updated;
        stackEditor.effectsUpdated(list);
    }

    Layout.fillWidth: true
    spacing: 4

    Repeater {
        model: stackEditor.effectsList.length

        delegate: RowLayout {
            id: effectEntryRow

            required property int index
            readonly property int effIdx: index
            readonly property var effItem: effIdx < stackEditor.effectsList.length ? stackEditor.effectsList[effIdx] : ({
                "type": "glow",
                "color": "",
                "size": 2,
                "opacity": 1,
                "speed": 1.0
            })
            readonly property bool hasSpeedControl: effItem.type === "fire" || effItem.type === "sheen"
            readonly property real effSpeed: (effItem.speed !== undefined && !isNaN(effItem.speed)) ? Number(effItem.speed) : 1.0

            Layout.fillWidth: true
            spacing: 8

            Label {
                text: effectEntryRow.effIdx === 0 ? i18n("Effect:") : i18n("Effect %1:", effectEntryRow.effIdx + 1)
            }

            ComboBox {
                id: effectCombo

                model: [{
                    "text": i18n("None"),
                    "value": "none"
                }, {
                    "text": i18n("Neon Glow"),
                    "value": "glow"
                }, {
                    "text": i18n("Normal Shadow"),
                    "value": "normalShadow"
                }, {
                    "text": i18n("Drop Shadow"),
                    "value": "shadow"
                }, {
                    "text": i18n("Outer Stroke"),
                    "value": "stroke"
                }, {
                    "text": i18n("Fire"),
                    "value": "fire"
                }, {
                    "text": i18n("Sheen"),
                    "value": "sheen"
                }, {
                    "text": i18n("Inner Shadow"),
                    "value": "innerShadow"
                }]
                textRole: "text"
                valueRole: "value"
                onActivated: function(idx) {
                    const selectedEffect = effectCombo.model[idx].value;
                    stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                        "type": selectedEffect
                    });
                }

                Binding on currentIndex {
                    value: {
                        const e = effectEntryRow.effItem.type || "none";
                        if (e === "glow")
                            return 1;
                        if (e === "normalShadow")
                            return 2;
                        if (e === "shadow")
                            return 3;
                        if (e === "stroke")
                            return 4;
                        if (e === "fire")
                            return 5;
                        if (e === "sheen")
                            return 6;
                        if (e === "innerShadow")
                            return 7;
                        return 0;
                    }
                }
            }

            Label {
                text: i18n("Color:")
            }

            Rectangle {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                radius: 4
                color: effectEntryRow.effItem.color && effectEntryRow.effItem.color.length > 0 ? effectEntryRow.effItem.color : "transparent"
                border.color: Kirigami.Theme.disabledTextColor
                border.width: 1

                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 1
                    color: "#ff0000"
                    visible: !effectEntryRow.effItem.color || effectEntryRow.effItem.color.length === 0
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const defColor = WidgetHelpers.resolveEffectColor(effectEntryRow.effItem.type, "", "#000000");
                        stackEditor.openColorPicker(effectEntryRow.effItem.color || defColor, function(hex) {
                            if (stackEditor.isLoaded) {
                                stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                                    "color": hex
                                });
                            }
                        });
                    }
                }
            }

            TextField {
                Layout.preferredWidth: 80
                placeholderText: WidgetHelpers.resolveEffectColor(effectEntryRow.effItem.type, "", "#000000")
                onTextEdited: {
                    if (stackEditor.isLoaded) {
                        stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                            "color": text
                        });
                    }
                }

                Binding on text {
                    value: effectEntryRow.effItem.color || ""
                }
            }

            Label {
                text: i18n("Size:")
            }

            SpinBox {
                from: 1
                to: 50
                stepSize: 1
                value: effectEntryRow.effItem.size !== undefined ? effectEntryRow.effItem.size : 2
                onValueModified: {
                    stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                        "size": value
                    });
                }
            }

            Label {
                text: i18n("Effect Opacity:")
            }

            Slider {
                Layout.preferredWidth: 100
                from: 0
                to: 1
                stepSize: 0.05
                value: effectEntryRow.effItem.opacity !== undefined ? effectEntryRow.effItem.opacity : 1
                onMoved: {
                    if (stackEditor.isLoaded) {
                        stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                            "opacity": value
                        });
                    }
                }
            }

            Label {
                text: Math.round((effectEntryRow.effItem.opacity !== undefined ? effectEntryRow.effItem.opacity : 1) * 100) + "%"
                Layout.preferredWidth: 35
            }

            Label {
                text: i18n("Speed:")
                visible: effectEntryRow.hasSpeedControl
            }

            Slider {
                Layout.preferredWidth: 80
                visible: effectEntryRow.hasSpeedControl
                from: 0.1
                to: 2.0
                stepSize: 0.05
                value: effectEntryRow.effSpeed
                onMoved: {
                    if (stackEditor.isLoaded) {
                        stackEditor.updateEffectAt(effectEntryRow.effIdx, {
                            "speed": value
                        });
                    }
                }
            }

            Label {
                visible: effectEntryRow.hasSpeedControl
                text: effectEntryRow.effSpeed.toFixed(2).replace(/\.?0+$/, "") + "x"
                Layout.preferredWidth: 38
            }

            Button {
                text: "✕"
                onClicked: {
                    const list = stackEditor.effectsList.slice();
                    list.splice(effectEntryRow.effIdx, 1);
                    stackEditor.effectsUpdated(list);
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Button {
            text: i18n("+ Add Effect")
            icon.name: "list-add"
            onClicked: {
                const list = stackEditor.effectsList.slice();
                list.push({
                    "type": "glow",
                    "color": "",
                    "size": 2,
                    "opacity": 1
                });
                stackEditor.effectsUpdated(list);
            }
        }
    }
}
