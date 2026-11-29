import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "Plugin" as Plugin

ShellRoot {
  // Safety net in addition to the Python runner's finally cleanup.
  Timer { interval: 180000; running: true; onTriggered: Qt.quit() }
  PanelWindow {
    id: backdrop
    screen: Quickshell.screens.find(s => s.name === "DICTDRAWER-QA")
    visible: Quickshell.screens.some(s => s.name === "DICTDRAWER-QA")
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dictdrawer-qa-backdrop"
    color: Color.background
    Image {
      id: wallpaper
      anchors.fill: parent
      source: Quickshell.env("DICTDRAWER_QA_WALLPAPER")
      fillMode: Image.PreserveAspectFit
    }
  }
  PanelWindow {
    id: previewBar
    screen: backdrop.screen
    visible: backdrop.visible
    anchors { top: fullScreenSurface || position !== "bottom"; bottom: fullScreenSurface || position !== "top"; left: fullScreenSurface || position !== "right"; right: fullScreenSurface || position !== "left" }
    implicitHeight: thickness
    implicitWidth: thickness
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dictdrawer-qa-bar"
    color: "transparent"
    property bool fullScreenSurface: false
    property string position: "top"
    property bool vertical: position === "left" || position === "right"
    property int barSize: 38
    // Omarchy 4.5+ thickens the painted strip by a per-screen notch floor
    // that only barSizeFor() reports; barSize stays the widget size.
    property int notchFloor: 0
    readonly property int thickness: barSize + notchFloor
    function barSizeFor(screenName) { return screen && screenName === screen.name ? thickness : barSize }
    property color foreground: Color.bar.text
    property color barForeground: foreground
    property color urgent: Color.urgent
    property string fontFamily: Style.font.family
    property bool foregroundAnimationEnabled: false
    property var activePopout: null
    property var clickTargets: []
    function hideTooltip(item) {}
    function showTooltip(item, text) {}
    function registerClickTarget(item) { clickTargets = [item] }
    function unregisterClickTarget(item) { clickTargets = [] }
    function requestPopout(item) { activePopout = item }
    function releasePopout(item) { activePopout = null }
    Rectangle {
      id: barStrip
      width: previewBar.vertical ? previewBar.thickness : parent.width
      height: previewBar.vertical ? parent.height : previewBar.thickness
      x: previewBar.position === "right" ? parent.width - width : 0
      y: previewBar.position === "bottom" ? parent.height - height : 0
      color: Color.bar.background
      Plugin.Panel {
        id: widget
        anchors.centerIn: parent
        bar: previewBar
      }
    }
  }
  IpcHandler {
    target: "preview"
    function setup(side: string, thickness: int, fontSize: int): void {
      widget.close()
      previewBar.position = side
      previewBar.barSize = thickness
      Style.fontBaseSize = fontSize
      Style.spacingScale = 1
      Style.spacingScaleWithFont = true
      reopen.restart()
    }
    function query(value: string): void { widget.qaQuery(value) }
    function surface(fullScreen: bool): void { previewBar.fullScreenSurface = fullScreen }
    function notch(floor: int): void { previewBar.notchFloor = floor }
    function close(): void { widget.close() }
    function state(): string { return widget.qaState() }
    function appearance(): string {
      return JSON.stringify({bar: barStrip.color.toString(), expectedBar: Color.bar.background.toString(),
        wallpaperReady: wallpaper.status === Image.Ready})
    }
    function quit(): void { Qt.quit() }
  }
  Timer { id: reopen; interval: 100; onTriggered: widget.open() }
}
