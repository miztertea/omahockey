import QtQuick

// Where in a list this is.
Rectangle {
  required property var bug
  required property ListView view

  x: view.x + view.width - width
  y: view.y + view.visibleArea.yPosition * view.height
  width: Math.max(2, bug.px(4))
  height: view.visibleArea.heightRatio * view.height
  radius: width / 2
  color: "#6A6A6A"
}
