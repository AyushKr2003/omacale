import QtQuick
import QtQuick.Effects
import "../.."

// Clip an item's layer to the alpha of another item (e.g. an MShape).
MultiEffect {
  id: root
  property Item maskItem
  maskEnabled: true
  maskThresholdMin: 0.5
  maskSpreadAtMin: 1
  maskSource: maskSrc

  // A child, not an inline `maskSource: ShaderEffectSource { ... }`. One with
  // no parent item refs maskItem's window and never gives it back (Qt 6.12
  // setSourceItem), so when that window is destroyed (a screen removed on
  // resume or unplug) maskItem keeps pointing at it and its next redraw (an
  // MShape morph) crashes the shell. Hidden, it still renders for the mask.
  ShaderEffectSource { id: maskSrc; sourceItem: root.maskItem; hideSource: false; live: true; visible: false }
}
