import QtQuick
import qs.Commons
import qs.Commons as Commons

// Plain-text wrapper enforcing Text.PlainText everywhere in the plugin so
// untrusted network or user strings can never be parsed as QML RichText.
Text {
  textFormat: Text.PlainText
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body
  renderType: Text.NativeRendering
}
