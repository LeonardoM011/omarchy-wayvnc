import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "YOUR_GITHUB_USERNAME.wayvnc"

  property bool running: false
  property int clientCount: 0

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

  function toggle() {
    if (root.running) stop(); else start()
  }

  function sendNotification(title, message) {
    Quickshell.execDetached([
      "omarchy-notification-send",
      "-g", "󰍹",
      title,
      message
    ])
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  IpcHandler {
    target: "YOUR_GITHUB_USERNAME.wayvnc"

    function toggle(): string {
      root.toggle()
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
      else root.clientCount = 0
    }
  }

  Process {
    id: clientProc
    command: ["wayvncctl", "-j", "client-list"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var matches = text.match(/"id"\s*:/g)
        root.clientCount = matches ? matches.length : 0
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

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰍹"
    active: root.running
    dimmed: !root.running
    slotSize: Style.bar.statusSlot
    fontSize: Style.font.caption
    tooltipText: root.running
      ? "wayvnc running (" + root.clientCount + " client" + (root.clientCount === 1 ? "" : "s") + ") — click to stop"
      : "wayvnc stopped — click to start"
    onPressed: function(b) {
      root.toggle()
    }
  }
}
