import QtQuick
import Qt.labs.platform
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
  id: root

  // --- Inputs / config ---
  // sourceMode: "text", "file", "command"
  property string sourceMode: (pluginData && pluginData.sourceMode) || "text"

  property string displayText: (pluginData && pluginData.displayText) || "Welcome to the Text Scroller!"
  property string filePath: (pluginData && pluginData.filePath) || ""
  property string sourceCommand: (pluginData && pluginData.sourceCommand) || ""

  // Actions
  property string onClickCommand: (pluginData && pluginData.onClickCommand) || ""
  property string onRightClickCommand: (pluginData && pluginData.onRightClickCommand) || ""
  property string onScrollUpCommand: (pluginData && pluginData.onScrollUpCommand) || ""
  property string onScrollDownCommand: (pluginData && pluginData.onScrollDownCommand) || ""

  // Refresh
  property int refreshMs: (pluginData && pluginData.refreshMs) || 3000
  property bool refreshOnStart: (pluginData && pluginData.refreshOnStart) || true

  // Visual
  property real scrollSpeed: (pluginData && pluginData.scrollSpeed) || 10
  property real widgetWidth: (pluginData && pluginData.widgetWidth) || 500
  property bool renderAnsi: (pluginData && pluginData.renderAnsi) || true

  // --- Output state ---
  property string outputText: ""
  property bool outputLoaded: false
  property string outputError: ""

  // Base16 palette overrides (same as you had)
  property string base00: (pluginData && pluginData.base00) || "#181818"
  property string base01: (pluginData && pluginData.base01) || "#282828"
  property string base02: (pluginData && pluginData.base02) || "#383838"
  property string base03: (pluginData && pluginData.base03) || "#585858"
  property string base04: (pluginData && pluginData.base04) || "#b8b8b8"
  property string base05: (pluginData && pluginData.base05) || "#d8d8d8"
  property string base06: (pluginData && pluginData.base06) || "#e8e8e8"
  property string base07: (pluginData && pluginData.base07) || "#f8f8f8"
  property string base08: (pluginData && pluginData.base08) || "#ab4642"
  property string base09: (pluginData && pluginData.base09) || "#dc9656"
  property string base0A: (pluginData && pluginData.base0A) || "#f7ca88"
  property string base0B: (pluginData && pluginData.base0B) || "#a1b56c"
  property string base0C: (pluginData && pluginData.base0C) || "#86c1b9"
  property string base0D: (pluginData && pluginData.base0D) || "#7cafc2"
  property string base0E: (pluginData && pluginData.base0E) || "#ba8baf"
  property string base0F: (pluginData && pluginData.base0F) || "#a16946"

  function ansi16FromBase16() {
    var a = []
    a[0]  = base00
    a[1]  = base08
    a[2]  = base0B
    a[3]  = base0A
    a[4]  = base0D
    a[5]  = base0E
    a[6]  = base0C
    a[7]  = base05
    a[8]  = base03
    a[9]  = base08
    a[10] = base0B
    a[11] = base0A
    a[12] = base0D
    a[13] = base0E
    a[14] = base0C
    a[15] = base07
    return a
  }

  function expandPath(p) {
    if (!p) return p
    return p.replace(/^~(?=\/|$)/,
      StandardPaths.writableLocation(StandardPaths.HomeLocation))
  }

  function normalizeText(s) {
    return (s || "").trim().replace(/\r?\n/g, " ")
  }

  function htmlEscape(s) {
    return (s || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
  }

  function stripAnsiNonSgr(input) {
    var s = input || ""
    return s.replace(/\x1b\[[0-9;]*[A-Za-z]/g, function(seq) {
      return (seq.endsWith("m")) ? seq : ""
    })
  }

  function ansiToHtml(input) {
    var s = stripAnsiNonSgr(input || "")
    var a = ansi16FromBase16()

    var fg = {
      30: a[0], 31: a[1], 32: a[2], 33: a[3],
      34: a[4], 35: a[5], 36: a[6], 37: a[7],
      90: a[8], 91: a[9], 92: a[10], 93: a[11],
      94: a[12], 95: a[13], 96: a[14], 97: a[15]
    }
    var bg = {
      40: a[0], 41: a[1], 42: a[2], 43: a[3],
      44: a[4], 45: a[5], 46: a[6], 47: a[7],
      100: a[8], 101: a[9], 102: a[10], 103: a[11],
      104: a[12], 105: a[13], 106: a[14], 107: a[15]
    }

    var state = { fg: "", bg: "", bold: false, underline: false }
    var out = ""
    var open = false

    function closeSpan() {
      if (open) {
        out += "</span>"
        open = false
      }
    }

    function openSpan() {
      closeSpan()
      var styles = []
      if (state.fg) styles.push("color:" + state.fg)
      if (state.bg) styles.push("background-color:" + state.bg)
      if (state.bold) styles.push("font-weight:600")
      if (state.underline) styles.push("text-decoration:underline")
      if (styles.length > 0) {
        out += "<span style=\"" + styles.join(";") + "\">"
        open = true
      }
    }

    var re = /\x1b\[([0-9;]*)m/g
    var last = 0
    var m

    while ((m = re.exec(s)) !== null) {
      out += htmlEscape(s.slice(last, m.index))

      var codes = (m[1] === "") ? [0] : m[1].split(";").map(function(x) {
        var n = parseInt(x, 10)
        return isNaN(n) ? 0 : n
      })

      for (var i = 0; i < codes.length; i++) {
        var c = codes[i]
        if (c === 0) {
          state.fg = ""
          state.bg = ""
          state.bold = false
          state.underline = false
        } else if (c === 1) {
          state.bold = true
        } else if (c === 4) {
          state.underline = true
        } else if (c === 22) {
          state.bold = false
        } else if (c === 24) {
          state.underline = false
        } else if (c === 39) {
          state.fg = ""
        } else if (c === 49) {
          state.bg = ""
        } else if (fg[c]) {
          state.fg = fg[c]
        } else if (bg[c]) {
          state.bg = bg[c]
        }
      }

      openSpan()
      last = re.lastIndex
    }

    out += htmlEscape(s.slice(last))
    closeSpan()

    return "<pre style=\"margin:0;\">" + out + "</pre>"
  }

  // --- Final text selection ---
  property string finalDisplayString: {
    if (outputError !== "")
      return outputError

    if (sourceMode === "text")
      return displayText

    if (outputLoaded)
      return outputText

    // fallback while loading
    if (sourceMode === "file")
      return displayText
    if (sourceMode === "command")
      return displayText

    return displayText
  }

  property string renderedText: {
    var s = finalDisplayString
    if (renderAnsi)
      return ansiToHtml(s)
    return htmlEscape(stripAnsiNonSgr(s))
  }

  // --- Exec helpers ---
  function runShellCommand(cmd, proc) {
    if (!cmd || cmd.trim() === "")
      return
    proc.command = ["sh", "-c", cmd]
    proc.running = false
    proc.running = true
  }

  function reload() {
    console.log("[DANK_DEBUG] reload() called. sourceMode:", sourceMode)
    outputLoaded = false
    outputError = ""
    outputText = ""

    if (sourceMode === "text")
      return

    if (sourceMode === "file") {
      if (filePath === "") {
        outputError = "Err: filePath is empty"
        return
      }
      var p = expandPath(filePath)
      readProcess.command = ["cat", p]
      readProcess.running = false
      readProcess.running = true
      return
    }

    if (sourceMode === "command") {
      if (sourceCommand === "") {
        outputError = "Err: sourceCommand is empty"
        return
      }
      runShellCommand(sourceCommand, readProcess)
      return
    }
  }

  Component.onCompleted: {
    console.log("[DANK_DEBUG] Root PluginComponent completed. sourceMode:", root.sourceMode)
    if (refreshOnStart)
      reload()
  }

  onSourceModeChanged: reload()
  onFilePathChanged: reload()
  onSourceCommandChanged: reload()

  Timer {
    id: refreshTimer
    interval: Math.max(250, root.refreshMs)
    repeat: true
    running: root.sourceMode === "command"
    onTriggered: root.reload()
  }

  Process {
    id: readProcess
    command: ["true"]

    stdout: StdioCollector {
      onStreamFinished: {
        root.outputText = root.normalizeText(text)
        root.outputLoaded = true
        root.outputError = ""
      }
    }

    stderr: StdioCollector {
      onStreamFinished: {
        var err = (text || "").trim()
        if (err) {
          root.outputError = "Err: " + err
          root.outputLoaded = false
          root.outputText = ""
        }
      }
    }
  }

  Process {
    id: actionProcess
    command: ["true"]
    stdout: StdioCollector { }
    stderr: StdioCollector { }
  }

  function runAction(cmd) {
    runShellCommand(cmd, actionProcess)
  }

  // --- UI ---
  horizontalBarPill: Component {
    Rectangle {
      id: mainRect
      Component.onCompleted: console.log("[DANK_DEBUG] horizontalBarPill Rectangle instantiated. widgetWidth:", root.widgetWidth, "safeWidth:", safeWidth)

      property real safeWidth: (root.widgetWidth > 0) ? root.widgetWidth : 500
      property real safeHeight: (parent && parent.widgetThickness > 0) ? parent.widgetThickness : 30

      implicitWidth: safeWidth
      implicitHeight: safeHeight
      width: safeWidth
      height: safeHeight

      radius: Theme.cornerRadius
      color: Theme.widgetBaseBackgroundColor

      Item {
        id: clipper
        anchors.fill: parent
        anchors.leftMargin: Math.min(Theme.cornerRadius, mainRect.height / 2)
        anchors.rightMargin: Math.min(Theme.cornerRadius, mainRect.height / 2)
        clip: true

        Text {
          id: scrollText
          textFormat: root.renderAnsi ? Text.RichText : Text.PlainText
          text: root.renderAnsi ? root.renderedText : root.finalDisplayString

          color: Theme.primary
          font.pixelSize: 16
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter

          x: parent.width

          property real pxPerSec: Math.max(50, (root.scrollSpeed / 100.0) * parent.width)
          property int durationMs: Math.max(
            1000,
            Math.round(((parent.width + width) / pxPerSec) * 1000)
          )

          SequentialAnimation {
            id: scrollAnim
            loops: Animation.Infinite
            running: true

            PropertyAnimation {
              target: scrollText
              property: "x"
              from: scrollText.parent.width
              to: -scrollText.width
              duration: scrollText.durationMs
            }

            PropertyAction {
              target: scrollText
              property: "x"
              value: scrollText.parent.width
            }
          }

          // Restart scroll loop only when rendered output changes materially.
          onWidthChanged: {
            scrollText.x = scrollText.parent.width
            scrollAnim.restart()
          }
        }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton | Qt.MiddleButton | (root.onRightClickCommand !== "" ? Qt.RightButton : 0)
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor

          onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton)
              root.runAction(root.onClickCommand)
            else if (mouse.button === Qt.RightButton)
              root.runAction(root.onRightClickCommand)
            else if (mouse.button === Qt.MiddleButton)
              root.reload()
          }
        }

        WheelHandler {
          target: clipper
          onWheel: (event) => {
            if (event.angleDelta.y > 0)
              root.runAction(root.onScrollUpCommand)
            else if (event.angleDelta.y < 0)
              root.runAction(root.onScrollDownCommand)
          }
        }
      }
    }
  }
}
