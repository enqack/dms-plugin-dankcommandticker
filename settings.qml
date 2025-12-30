import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
  id: root
  pluginId: "dankcommandticker"

  StringSetting {
    settingKey: "displayText"
    label: "Fallback Display Text"
    description: "Used when text mode, or while loading file/command output"
    placeholder: "Enter your text here..."
    defaultValue: "Welcome to the Dank Command Ticker!"
  }

  SelectionSetting {
    settingKey: "sourceMode"
    label: "Source Mode"
    description: "Where the ticker content comes from"
    options: [
      { label: "Text", value: "text" },
      { label: "File", value: "file" },
      { label: "Command", value: "command" }
    ]
    defaultValue: "text"
  }

  StringSetting {
    settingKey: "filePath"
    label: "File Path"
    description: "Used only in File mode"
    placeholder: "/path/to/file.txt"
    defaultValue: ""
  }

  StringSetting {
    settingKey: "sourceCommand"
    label: "Source Command"
    description: "Used only in Command mode (executed via sh -c)"
    placeholder: "echo hello"
    defaultValue: ""
  }

  SliderSetting {
    settingKey: "refreshMs"
    label: "Command Refresh Interval"
    description: "How often to refresh command output"
    minimum: 250
    maximum: 60000
    defaultValue: 3000
    unit: "ms"
  }

  ToggleSetting {
    settingKey: "renderAnsi"
    label: "Render ANSI Colors"
    description: "Interpret ANSI SGR sequences and render colored output"
    defaultValue: true
  }

  SliderSetting {
    settingKey: "scrollSpeed"
    label: "Scroll Speed"
    description: "Speed as percentage of widget width per second (1-30%)"
    minimum: 1
    maximum: 30
    defaultValue: 10
    unit: "%/s"
  }

  SliderSetting {
    settingKey: "widgetWidth"
    label: "Widget Width"
    description: "Width of the scroller widget"
    minimum: 200
    maximum: 2000
    defaultValue: 500
    unit: "px"
  }

  // Actions
  StringSetting {
    settingKey: "onClickCommand"
    label: "On Click Command"
    description: "Run when left-clicking the widget"
    placeholder: ""
    defaultValue: ""
  }

  StringSetting {
    settingKey: "onRightClickCommand"
    label: "On Right-Click Command"
    description: "Run when right-clicking the widget"
    placeholder: ""
    defaultValue: ""
  }

  StringSetting {
    settingKey: "onScrollUpCommand"
    label: "On Scroll Up Command"
    description: "Run when scrolling up over the widget"
    placeholder: ""
    defaultValue: ""
  }

  StringSetting {
    settingKey: "onScrollDownCommand"
    label: "On Scroll Down Command"
    description: "Run when scrolling down over the widget"
    placeholder: ""
    defaultValue: ""
  }
}
