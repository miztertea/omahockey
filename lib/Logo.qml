import QtQuick

// A team's logo, drawn from twice its size to keep the edges crisp.
Image {
  sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
  fillMode: Image.PreserveAspectFit
  mipmap: true
  asynchronous: true
}
