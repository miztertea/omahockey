import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../data/Clean.js" as Clean
import "../../lib/Changelog.js" as Changelog
import "../controls"

// What this is, which version, and what's new in it.
SettingsPage {
  id: root
  name: "about"

  readonly property string repository: "https://github.com/miztertea/omahockey"
  readonly property var manifest: Clean.parseJson(manifestFile.text()) ?? {}
  readonly property var versions: Changelog.parse(changelogFile.text())
  signal leaving()                      // for the browser

  FileView { id: manifestFile; path: Qt.resolvedUrl("../../manifest.json"); blockLoading: true }
  FileView { id: changelogFile; path: Qt.resolvedUrl("../../CHANGELOG.md"); blockLoading: true }

  Rectangle {
    width: parent.width; height: hero.height
    radius: Style.cornerRadius
    color: "#0c1110"                    // the logo's own
    clip: true
    Column {
      id: hero
      width: parent.width
      spacing: Style.space(12)
      Image {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.86; height: width * sourceSize.height / Math.max(1, sourceSize.width)
        source: Qt.resolvedUrl("../../docs/logo.png")
        fillMode: Image.PreserveAspectFit
        mipmap: true
      }
      Label {
        x: Style.space(24); width: parent.width - 2 * x
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: root.strings.t("about.what")
        color: "#e6efe9"
      }
      Item { width: 1; height: 1 }
      Shootout {
        width: parent.width
        strings: root.strings
        jersey: root.config.teams.length ? root.feed.kit(root.config.teams[0]).primary : "#4e9a4a"
      }
    }
  }

  Section {
    title: root.strings.t("about.details")
    corner: Row {
      spacing: Style.space(8)
      Repeater {
        model: [["source", ""], ["bug", "/issues"], ["releases", "/releases"]]
        delegate: TextButton {
          required property var modelData
          text: root.strings.t("about." + modelData[0])
          onClicked: { Util.execArgv(["xdg-open", root.repository + modelData[1]]); root.leaving() }
        }
      }
    }
    Repeater {
      model: [
        ["version", root.manifest.version], ["author", root.manifest.author], ["license", root.manifest.license],
        ["data", root.strings.t("about.league")], ["made", root.strings.t("about.madeWith")]
      ]
      delegate: Item {
        id: fact
        required property var modelData
        width: parent.width; height: Style.space(20)
        Label { text: root.strings.t("about." + fact.modelData[0]) }
        Label { x: root.answersAt; text: fact.modelData[1] ?? ""; font.bold: true }
      }
    }
    About { text: root.strings.t("about.unofficial") }
  }

  Section {
    title: root.strings.t("about.changelog")
    corner: Dropdown {
      id: versions
      width: Style.space(140)
      options: root.versions.map(({ version }) => version)
      value: root.versions[0]?.version ?? ""
      onChanged: version => value = version
    }
    Repeater {
      model: root.versions.find(({ version }) => version === versions.value)?.groups ?? []
      delegate: Column {
        id: group
        required property var modelData
        width: parent.width
        spacing: Style.space(6)
        Heading { visible: text !== ""; text: group.modelData.title }
        Repeater {
          model: group.modelData.items
          delegate: Item {
            id: item
            required property string modelData
            width: group.width; height: line.height
            Label { text: "•"; color: Commons.Color.accent }
            Label {
              id: line
              x: Style.space(16); width: parent.width - x
              wrapMode: Text.WordWrap
              text: item.modelData
            }
          }
        }
      }
    }
  }
}
