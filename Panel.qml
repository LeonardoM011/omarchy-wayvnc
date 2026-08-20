import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "YOUR_GITHUB_USERNAME.wayvnc"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property bool running: hostWidget ? hostWidget.running : false
  readonly property var clients: hostWidget ? hostWidget.clients : []
  readonly property color fg: bar ? bar.foreground : Color.foreground
  readonly property string fontFam: bar ? bar.fontFamily : Style.font.family

  function open() {
    root.controller.show()
    if (hostWidget) hostWidget.refreshStatus()
  }

  function close() { root.controller.hide() }

  function toggle() { root.opened ? root.close() : root.open() }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function primaryAction() {
    if (hostWidget) hostWidget.toggle()
  }

  function disconnectClient(id) {
    if (hostWidget && id) hostWidget.disconnectClient(id)
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(280))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onActivateRequested: root.primaryAction()

      Column {
        id: column
        width: parent.width
        spacing: Style.spacing.lg

        // ---- Header: title + running/stopped status ----
        Item {
          width: parent.width
          height: Math.max(titleText.implicitHeight, statusRow.implicitHeight)

          Text {
            id: titleText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "WayVNC"
            color: root.fg
            font.family: root.fontFam
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Row {
            id: statusRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.spacing.sm

            Rectangle {
              width: Style.space(8)
              height: Style.space(8)
              radius: width / 2
              anchors.verticalCenter: parent.verticalCenter
              color: root.running ? Color.accent : Qt.darker(root.fg, 1.6)
            }

            Text {
              text: root.running ? "Running" : "Stopped"
              color: root.running ? Color.accent : Qt.darker(root.fg, 1.4)
              font.family: root.fontFam
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PanelSeparator { foreground: root.fg }

        // ---- Connected clients (only meaningful while running) ----
        Column {
          width: parent.width
          spacing: Style.spacing.sm
          visible: root.running

          PanelSectionHeader {
            text: root.clients.length > 0 ? "CONNECTED (" + root.clients.length + ")" : "CONNECTED"
            foreground: root.fg
          }

          Repeater {
            model: root.clients

            delegate: Item {
              id: clientRow
              required property var modelData
              width: parent.width
              height: Math.max(addrText.implicitHeight, disconnectBtn.implicitHeight)

              readonly property string clientId: modelData && modelData.id !== undefined && modelData.id !== null
                ? String(modelData.id) : ""
              readonly property string clientLabel: modelData && modelData.address
                ? String(modelData.address)
                : (modelData && modelData.username ? String(modelData.username) : "Unknown client")

              Text {
                id: addrText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: disconnectBtn.left
                anchors.rightMargin: Style.spacing.sm
                elide: Text.ElideRight
                text: clientRow.clientLabel
                color: root.fg
                font.family: root.fontFam
                font.pixelSize: Style.font.bodySmall
              }

              PanelActionButton {
                id: disconnectBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconText: "󰅙"
                tooltipText: "Disconnect"
                foreground: root.fg
                hoverColor: root.bar ? root.bar.urgent : Color.urgent
                fontFamily: root.fontFam
                onClicked: root.disconnectClient(clientRow.clientId)
              }
            }
          }

          Text {
            visible: root.clients.length === 0
            width: parent.width
            text: "No clients connected"
            color: Qt.darker(root.fg, 1.4)
            font.family: root.fontFam
            font.pixelSize: Style.font.bodySmall
          }
        }

        Text {
          visible: !root.running
          width: parent.width
          wrapMode: Text.WordWrap
          text: "wayvnc is not running."
          color: Qt.darker(root.fg, 1.4)
          font.family: root.fontFam
          font.pixelSize: Style.font.bodySmall
        }

        PanelSeparator { foreground: root.fg }

        // ---- Primary start/stop action ----
        Button {
          width: parent.width
          text: root.running ? "Stop wayvnc" : "Start wayvnc"
          iconText: root.running ? "󰏤" : "󰐊"
          bordered: true
          foreground: root.fg
          fontFamily: root.fontFam
          onClicked: root.primaryAction()
        }
      }
    }
  }
}
