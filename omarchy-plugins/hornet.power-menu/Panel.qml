import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Power button for the bar: a session menu like DMS's or the Apple menu.
// Clicking it opens a small KeyboardPanel under the icon with one row per
// action. The actions run Omarchy's own commands (the same ones the System
// menu, SUPER+ESCAPE, runs), so apps close cleanly before the session ends.
// Log out, Restart, Restart to BIOS and Shut down arm on the first click and
// run on the second; Lock and Sleep run at once.
Panel {
  id: root
  moduleName: "hornet.power-menu"
  ipcTarget: "hornet.power-menu"
  // This panel owns its IpcHandler so it can also answer `state` and
  // `setDryRun` for testing.
  manageIpc: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---------- Actions ----------
  // Every command is a fixed argv: nothing from outside is ever spliced in.
  // `group` puts a separator between groups; `confirm` arms before running.
  readonly property var allActions: [
    { id: "lock",      group: 0, icon: "\u{F033E}", confirm: false, command: ["omarchy-system-lock"] },
    { id: "sleep",     group: 0, icon: "\u{F04B2}", confirm: false, command: ["systemctl", "suspend"] },
    { id: "hibernate", group: 0, icon: "\u{F0901}", confirm: false, command: ["systemctl", "hibernate"] },
    { id: "logout",    group: 1, icon: "\u{F0343}", confirm: true,  command: ["omarchy", "system", "logout"] },
    { id: "reboot",    group: 2, icon: "\u{F0709}", confirm: true,  command: ["omarchy", "system", "reboot"] },
    { id: "firmware",  group: 2, icon: "\u{F061A}", confirm: true,  command: ["omarchy", "system", "firmware"] },
    { id: "shutdown",  group: 2, icon: "\u{F0425}", confirm: true,  command: ["omarchy", "system", "shutdown"] }
  ]

  // Which optional rows this machine offers, with the System menu's own
  // conditions. Sleep and Restart to BIOS show until the check says
  // otherwise; Hibernate stays hidden until it says yes.
  property bool canSleep: true
  property bool canHibernate: false
  property bool canFirmware: true

  readonly property var actions: allActions.filter(function(a) {
    if (a.id === "sleep") return canSleep
    if (a.id === "hibernate") return canHibernate
    if (a.id === "firmware") return canFirmware
    return true
  })

  // ---------- State ----------
  property int rowIndex: 0
  property bool cursorActive: false
  // The id of the row waiting for its second click, or "".
  property string armed: ""
  // Dry run shows the command in a notification instead of running it. Set
  // with `"dryRun": true` on this widget's shell.json entry, or over IPC.
  property bool ipcDryRun: false
  readonly property bool dryRun: ipcDryRun || String(setting("dryRun", false)) === "true"
  property string lastCommand: ""

  function label(action) {
    if (!action) return ""
    return armed === action.id ? strings.t("confirm." + action.id) : strings.t("action." + action.id)
  }

  function commandText(action) {
    return action ? action.command.join(" ") : ""
  }

  function setCursor(index) {
    if (index < 0 || index >= actions.length) return
    if (index !== rowIndex && armed !== "") armed = ""
    rowIndex = index
    cursorActive = true
  }

  function moveCursor(dy) {
    setCursor(Math.max(0, Math.min(actions.length - 1, rowIndex + dy)))
  }

  function trigger(index) {
    var action = actions[index]
    if (!action) return
    setCursor(index)
    if (action.confirm && armed !== action.id) {
      armed = action.id
      disarmTimer.restart()
      return
    }
    armed = ""
    run(action)
  }

  function run(action) {
    lastCommand = commandText(action)
    close()
    if (dryRun) {
      console.log("hornet.power-menu dry run:", lastCommand)
      Quickshell.execDetached(["omarchy-notification-send", "Power Menu", strings.t("dryRun").arg(lastCommand)])
      return
    }
    Quickshell.execDetached(action.command)
  }

  function refreshAvailability() {
    if (!availability.running) availability.running = true
  }

  onOpenedChanged: {
    if (opened) {
      refreshAvailability()
    } else {
      armed = ""
      cursorActive = false
      rowIndex = 0
      disarmTimer.stop()
    }
  }

  onActionsChanged: if (rowIndex > actions.length - 1) rowIndex = Math.max(0, actions.length - 1)

  Component.onCompleted: refreshAvailability()

  // An armed row forgets itself after a few seconds, so a stray click much
  // later never restarts the machine.
  Timer {
    id: disarmTimer
    interval: 4000
    onTriggered: root.armed = ""
  }

  Process {
    id: availability
    command: ["bash", "-c",
      "ok() { \"$@\" >/dev/null 2>&1 && echo 1 || echo 0; }; "
      + "sleep_off() { omarchy-toggle-enabled suspend-off || omarchy-sleep-disabled; }; "
      + "can_sleep() { ! sleep_off; }; "
      + "can_hibernate() { omarchy-hibernation-available && ! omarchy-sleep-disabled; }; "
      + "echo \"$(ok can_sleep) $(ok can_hibernate) $(ok test -d /sys/firmware/efi)\""]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parts = String(text || "").trim().split(/\s+/)
        if (parts.length !== 3) return
        root.canSleep = parts[0] === "1"
        root.canHibernate = parts[1] === "1"
        root.canFirmware = parts[2] === "1"
      }
    }
  }

  ShellIpc {
    target: root.ipcTarget

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    // The shell hands arguments over as text, so "false" must not read as true.
    function setDryRun(on: string): void { root.ipcDryRun = String(on) === "true" }
    // For tests: what the menu shows and would run, as JSON.
    function state(): string {
      return JSON.stringify({
        opened: root.opened,
        dryRun: root.dryRun,
        cursorActive: root.cursorActive,
        cursor: root.actions[root.rowIndex] ? root.actions[root.rowIndex].id : "",
        armed: root.armed,
        lastCommand: root.lastCommand,
        rows: root.actions.map(function(a) {
          return { id: a.id, label: root.label(a), confirm: a.confirm, command: root.commandText(a) }
        })
      })
    }
  }

  // Measures every label a row can show, in the current language, so the
  // popup is wide enough for the longest without changing width when a row
  // arms. Never seen.
  Column {
    id: labelMeasure
    // Hidden by opacity: a positioner skips children that aren't visible,
    // which would measure nothing.
    opacity: 0
    enabled: false
    Repeater {
      model: root.allActions
      delegate: Column {
        required property var modelData
        Text {
          textFormat: Text.PlainText
          text: strings.t("action." + modelData.id)
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          visible: modelData.confirm
          textFormat: Text.PlainText
          text: strings.t("confirm." + modelData.id)
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }
      }
    }
  }
  // Icon slot, gap and the row's padding either side, as the rows lay out.
  readonly property int rowChrome: Math.round(Style.font.icon * 1.4) + Style.spacing.controlGap
    + Style.spacing.controlPaddingX * 2 - Style.spacing.xs

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F0425}"
    tooltipText: root.opened ? "" : strings.t("tooltip")
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Math.max(Style.space(200), Math.ceil(labelMeasure.implicitWidth) + root.rowChrome + Style.space(4)))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      implicitHeight: column.implicitHeight

      onMoveRequested: function(dx, dy) {
        if (dy === 0) return
        if (!root.cursorActive) { root.setCursor(dy > 0 ? 0 : root.actions.length - 1); return }
        root.moveCursor(dy)
      }
      onActivateRequested: if (root.cursorActive) root.trigger(root.rowIndex)
      onCloseRequested: {
        if (root.armed !== "") root.armed = ""
        else root.close()
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.spacing.xxs

        Repeater {
          model: root.actions

          delegate: Column {
            id: entry
            required property var modelData
            required property int index
            readonly property bool startsGroup: index > 0 && root.actions[index - 1].group !== modelData.group
            width: column.width
            spacing: Style.spacing.xxs

            Item {
              visible: entry.startsGroup
              width: parent.width
              height: Style.spacing.md
              PanelSeparator {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                foreground: root.bar.foreground
              }
            }

            // One row: the kit's cursor surface, with the icon in a fixed
            // slot so every label starts at the same place.
            CursorSurface {
              id: rowSurface
              readonly property bool isArmed: root.armed === entry.modelData.id
              readonly property color ink: isArmed ? root.bar.urgent : root.bar.foreground
              width: parent.width
              implicitHeight: Math.max(Style.spacing.controlHeight, rowLabel.implicitHeight + Style.spacing.controlPaddingY * 2)
              foreground: ink
              hasCursor: root.cursorActive && root.rowIndex === entry.index
              scale: rowMouse.pressed ? 0.97 : 1
              Behavior on scale {
                NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
              }

              Text {
                id: rowIcon
                textFormat: Text.PlainText
                text: entry.modelData.icon
                color: rowSurface.ink
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.icon
                width: Math.round(Style.font.icon * 1.4)
                horizontalAlignment: Text.AlignHCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.spacing.controlPaddingX - Style.spacing.xs
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                id: rowLabel
                textFormat: Text.PlainText
                text: root.label(entry.modelData)
                color: rowSurface.ink
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.body
                font.bold: rowSurface.isArmed
                elide: Text.ElideRight
                anchors.left: rowIcon.right
                anchors.leftMargin: Style.spacing.controlGap
                anchors.right: parent.right
                anchors.rightMargin: Style.spacing.controlPaddingX
                anchors.verticalCenter: parent.verticalCenter
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: if (containsMouse) root.setCursor(entry.index)
                onClicked: root.trigger(entry.index)
              }
            }
          }
        }
      }
    }
  }
}
