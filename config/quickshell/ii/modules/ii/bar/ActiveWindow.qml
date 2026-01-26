import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

Item {
    id: root
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    property string activeWindowAddress: `0x${activeWindow?.HyprlandToplevel?.address}`
    property bool focusingThisMonitor: HyprlandData.activeWorkspace?.monitor == monitor?.name
    property var biggestWindow: HyprlandData.biggestWindowForWorkspace(HyprlandData.monitors[root.monitor?.id]?.activeWorkspace.id)

    implicitWidth: appIcon.implicitWidth
    implicitHeight: appIcon.implicitHeight

    IconImage {
        id: appIcon
        anchors.centerIn: parent
        source: Quickshell.iconPath(
            AppSearch.guessIcon(root.activeWindow?.appId ?? root.biggestWindow?.class),
            "image-missing"
        )
        implicitSize: Appearance.font.pixelSize.normal
    }

}
