import QtQuick

// A picture from the league. They share a connection, so closing a page while
// it's loading can take others down with it: those try again.
Image {
  id: picture

  property string address: ""
  property int tries: 0

  asynchronous: true
  mipmap: true
  source: address
  onAddressChanged: { tries = 0; source = address }
  onStatusChanged: if (status === Image.Error && tries < 4) again.start()

  Timer {
    id: again
    interval: 400 * (picture.tries + 1)
    onTriggered: {
      picture.tries++
      picture.source = ""
      picture.source = picture.address
    }
  }
}
