import QtQuick

// One of the league's pictures, from the copy on disk.
Image {
  id: picture

  required property var bug
  property string address: ""

  function ask() { bug?.album?.want(address) }
  onAddressChanged: ask()
  Component.onCompleted: ask()

  // Cleared from the disk.
  onSourceChanged: if (source.toString() === "") ask()

  source: bug.album?.saved[address] ?? ""
  asynchronous: true
  // No larger in memory than it's drawn, in steps so that resizing the scorebug
  // doesn't load it over and over.
  sourceSize.height: Math.ceil(height * 1.5 * Screen.devicePixelRatio / 64) * 64
  mipmap: true

  // Until it's there, in case the network wasn't.
  Timer {
    interval: 61000; repeat: true
    running: picture.visible && picture.address !== "" && picture.source.toString() === ""
    onTriggered: picture.ask()
  }
}
