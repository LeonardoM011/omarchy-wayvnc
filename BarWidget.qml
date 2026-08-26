import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "leonardom011.wayvnc"

  property bool running: false
  property int clientCount: 0
  property var clients: []
  readonly property Item button: buttonItem

  // Anchor the popup hangs off. Bar containers such as so.den mount this
  // widget inside an invisible host and assign their own visible button here,
  // so the popup has something on screen to sit under.
  property Item anchorItem: buttonItem

  function refreshStatus() {
    if (!versionProc.running) versionProc.running = true
  }

  function refreshClients() {
    if (root.running && !clientProc.running) clientProc.running = true
  }

  function start() {
    if (root.running) return
    Quickshell.execDetached(["wayvnc"])
    sendNotification("WayVNC Started", "Listening for incoming VNC connections")
    settleTimer.restart()
  }

  function stop() {
    if (!root.running) return
    Quickshell.execDetached(["wayvncctl", "wayvnc-exit"])
    sendNotification("WayVNC Stopped", "No longer accepting VNC connections")
    settleTimer.restart()
  }

  // Server start/stop. Deliberately NOT called toggle(): bar containers such
  // as so.den probe toggle() first when their tile is clicked and expect it to
  // mean "toggle my panel", so a bare toggle() here flips wayvnc instead of
  // opening the popup.
  function toggleServer() {
    if (root.running) stop(); else start()
  }

  function disconnectClient(id) {
    if (!id) return
    Quickshell.execDetached(["wayvncctl", "client-disconnect", String(id)])
    clientSettleTimer.restart()
  }

  function sendNotification(title, message) {
    Quickshell.execDetached([
      "omarchy-notification-send",
      "-g", "󰍹",
      title,
      message
    ])
  }

  // ---- Popup panel plumbing (mirrors first-party widgets like
  // omarchy.weather): Panel.qml is loaded as a sibling and BarWidget forwards
  // open/close/opened so the shell's single-popout coordinator works.
  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = root.anchorItem
    if ("hostWidget" in target) target.hostWidget = root
  }

  function togglePanel() {
    console.log("WAYVNC-DBG togglePanel(); panel=" + panelLoader.item
      + " opened=" + root.opened)
    if (panelLoader.item && panelLoader.item.toggle) panelLoader.item.toggle()
    console.log("WAYVNC-DBG after toggle; opened=" + root.opened)
  }

  // Convention hook: for a bar widget, toggle() means "toggle my panel".
  function toggle() {
    console.log("WAYVNC-DBG toggle() called; anchorItem=" + root.anchorItem
      + " visible=" + (root.anchorItem ? root.anchorItem.visible : "n/a"))
    root.togglePanel()
  }

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false

  function open() {
    if (panelLoader.item && panelLoader.item.open) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item && panelLoader.item.close) panelLoader.item.close()
  }

  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  function closeForPopoutSwitch() {
    if (panelLoader.item && panelLoader.item.closeForPopoutSwitch) panelLoader.item.closeForPopoutSwitch()
  }

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()
  onAnchorItemChanged: injectPanel()

  IpcHandler {
    target: "leonardom011.wayvnc"

    function toggle(): string {
      root.toggleServer()
      return root.running ? "stopping" : "starting"
    }

    function start(): string {
      root.start()
      return "starting"
    }

    function stop(): string {
      root.stop()
      return "stopping"
    }

    function status(): string {
      return root.running ? "running" : "stopped"
    }

    function panel(): string {
      root.togglePanel()
      return root.opened ? "opened" : "closed"
    }
  }

  // Polls the wayvnc control socket rather than tracking a child PID, so the
  // widget reflects reality even if wayvnc was started/stopped outside the bar
  // (another terminal, wayvncctl, a crash, ...).
  Process {
    id: versionProc
    command: ["wayvncctl", "-j", "version"]
    onExited: function(exitCode) {
      root.running = exitCode === 0
      if (root.running) root.refreshClients()
      else { root.clientCount = 0; root.clients = [] }
    }
  }

  Process {
    id: clientProc
    command: ["wayvncctl", "-j", "client-list"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var list = []
        try {
          var parsed = JSON.parse(text)
          if (Array.isArray(parsed)) list = parsed
        } catch (e) {}
        root.clients = list
        root.clientCount = list.length
      }
    }
  }

  Timer {
    id: pollTimer
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refreshStatus()
  }

  // Faster follow-up poll right after a start/stop so the icon updates
  // quickly instead of waiting for the next 5s tick.
  Timer {
    id: settleTimer
    interval: 700
    repeat: false
    onTriggered: root.refreshStatus()
  }

  Timer {
    id: clientSettleTimer
    interval: 400
    repeat: false
    onTriggered: root.refreshClients()
  }

  implicitWidth: buttonItem.implicitWidth
  implicitHeight: buttonItem.implicitHeight

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  BarIconButton {
    id: buttonItem
    anchors.fill: parent
    bar: root.bar
    text: "󰍹"
    active: root.running
    useActiveColor: false
    dimmed: !root.running
    slotSize: Style.bar.statusSlot
    fontSize: Style.font.caption
    tooltipText: (root.running
      ? "wayvnc running (" + root.clientCount + " client" + (root.clientCount === 1 ? "" : "s") + ")"
      : "wayvnc stopped") + " — click for details, right-click to toggle"
    onPressed: function(b) {
      if (b === Qt.RightButton) root.toggleServer()
      else root.togglePanel()
    }
  }
}
