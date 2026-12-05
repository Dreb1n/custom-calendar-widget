#!/bin/bash
# Automated Test Runner for Custom Calendar Widget

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(dirname "$0")"
QML_RUNNER="/usr/lib/qt6/bin/qmltestrunner"
[ -x "$QML_RUNNER" ] || QML_RUNNER="qmltestrunner"
QML_FORMAT="/usr/lib/qt6/bin/qmlformat"
[ -x "$QML_FORMAT" ] || QML_FORMAT="qmlformat"

if [ -z "$QT_QPA_PLATFORM" ]; then
    if [ -z "$XDG_RUNTIME_DIR" ] || [ ! -d "$XDG_RUNTIME_DIR" ] || { [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; }; then
        export QT_QPA_PLATFORM=offscreen
    fi
fi

echo -e "=== Starting Automated Test Runner ===\n"

# 1. Run QML Unit Tests
echo "Step 1: Running QML Unit Tests (DateFormatter)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_dateformatter.qml"
TEST1_EXIT=$?

echo "Step 2: Running QML Unit Tests (Timezone Resolution & Plasma Engine)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_timezone.qml"
TEST_TZ_EXIT=$?

echo "Step 3: Running QML Unit Tests (WidgetHelpers CRUD, Config, Security, SVG)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_widget_helpers.qml"
TEST_HELPERS_EXIT=$?

echo "Step 4: Running QML Integration Tests (Rendering, Fill Types & Inline Scripts)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_rendering_and_scripts.qml"
TEST_RENDER_EXIT=$?

echo "Step 5: Running QML Unit & Integration Tests (Doom Fire Effect, 1x & 2x HiDPI)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_doom_fire.qml"
TEST_FIRE_1X=$?
QT_SCALE_FACTOR=2 "$QML_RUNNER" -input "$SCRIPT_DIR/tst_doom_fire.qml"
TEST_FIRE_2X=$?
TEST_FIRE_EXIT=1
[ $TEST_FIRE_1X -eq 0 ] && [ $TEST_FIRE_2X -eq 0 ] && TEST_FIRE_EXIT=0

echo "Step 6: Running QML Integration Tests (Sheen Effect)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_sheen.qml"
TEST_SHEEN_EXIT=$?

echo "Step 7: Running QML Unit Tests (Overlay Alignment)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_overlay_alignment.qml"
TEST2_EXIT=$?

echo "Step 8: Running QML Unit Tests (Text Effect Mask)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_texteffect_mask.qml"
TEST3_EXIT=$?

echo "Step 9: Running QML Unit Tests (Click Area Offset)..."
"$QML_RUNNER" -input "$SCRIPT_DIR/tst_click_area.qml"
TEST4_EXIT=$?

if [ $TEST1_EXIT -eq 0 ] && [ $TEST_TZ_EXIT -eq 0 ] && [ $TEST_HELPERS_EXIT -eq 0 ] && [ $TEST_RENDER_EXIT -eq 0 ] && [ $TEST_FIRE_EXIT -eq 0 ] && [ $TEST_SHEEN_EXIT -eq 0 ] && [ $TEST2_EXIT -eq 0 ] && [ $TEST3_EXIT -eq 0 ] && [ $TEST4_EXIT -eq 0 ]; then
    echo -e "${GREEN}PASS: All QML Unit Tests succeeded.${NC}\n"
else
    echo -e "${RED}FAIL: QML Unit Tests failed.${NC}\n"
fi

# 2. Run QML Syntax Check (qmlformat validation)
echo "Step 10: Validating QML Syntax (qmlformat)..."
"$QML_FORMAT" "$SCRIPT_DIR/../contents/ui/main.qml" >/dev/null 2>&1
MAIN_SYNTAX=$?
"$QML_FORMAT" "$SCRIPT_DIR/../contents/ui/DoomFireEffect.qml" >/dev/null 2>&1
FIRE_SYNTAX=$?
"$QML_FORMAT" "$SCRIPT_DIR/../contents/ui/SheenEffect.qml" >/dev/null 2>&1
SHEEN_SYNTAX=$?
"$QML_FORMAT" "$SCRIPT_DIR/../contents/ui/config/ConfigGeneral.qml" >/dev/null 2>&1
CONFIG_SYNTAX=$?
"$QML_FORMAT" "$SCRIPT_DIR/../contents/ui/config/ConfigRowDelegate.qml" >/dev/null 2>&1
DELEGATE_SYNTAX=$?

if [ $MAIN_SYNTAX -eq 0 ] && [ $FIRE_SYNTAX -eq 0 ] && [ $SHEEN_SYNTAX -eq 0 ] && [ $CONFIG_SYNTAX -eq 0 ] && [ $DELEGATE_SYNTAX -eq 0 ]; then
    echo -e "${GREEN}PASS: QML syntax is valid (main.qml, DoomFireEffect.qml, SheenEffect.qml, ConfigGeneral.qml, ConfigRowDelegate.qml).${NC}\n"
else
    echo -e "${RED}FAIL: QML syntax validation failed.${NC}"
    [ $MAIN_SYNTAX -ne 0 ] && echo -e "  - main.qml contains syntax errors (exit code: $MAIN_SYNTAX)"
    [ $FIRE_SYNTAX -ne 0 ] && echo -e "  - DoomFireEffect.qml contains syntax errors (exit code: $FIRE_SYNTAX)"
    [ $SHEEN_SYNTAX -ne 0 ] && echo -e "  - SheenEffect.qml contains syntax errors (exit code: $SHEEN_SYNTAX)"
    [ $CONFIG_SYNTAX -ne 0 ] && echo -e "  - ConfigGeneral.qml contains syntax errors (exit code: $CONFIG_SYNTAX)"
    [ $DELEGATE_SYNTAX -ne 0 ] && echo -e "  - ConfigRowDelegate.qml contains syntax errors (exit code: $DELEGATE_SYNTAX)"
    echo ""
fi

# 3. Overall Summary
if [ $TEST1_EXIT -eq 0 ] && [ $TEST_TZ_EXIT -eq 0 ] && [ $TEST_HELPERS_EXIT -eq 0 ] && [ $TEST_RENDER_EXIT -eq 0 ] && [ $TEST_FIRE_EXIT -eq 0 ] && [ $TEST_SHEEN_EXIT -eq 0 ] && [ $TEST2_EXIT -eq 0 ] && [ $TEST3_EXIT -eq 0 ] && [ $TEST4_EXIT -eq 0 ] && [ $MAIN_SYNTAX -eq 0 ] && [ $FIRE_SYNTAX -eq 0 ] && [ $SHEEN_SYNTAX -eq 0 ] && [ $CONFIG_SYNTAX -eq 0 ] && [ $DELEGATE_SYNTAX -eq 0 ]; then
    echo -e "${GREEN}======================================"
    echo -e "  ALL TESTS PASSED SUCCESSFULLY!"
    echo -e "======================================${NC}"
    exit 0
else
    echo -e "${RED}======================================"
    echo -e "  TEST SUITE FAILURE!"
    echo -e "======================================${NC}"
    exit 1
fi
