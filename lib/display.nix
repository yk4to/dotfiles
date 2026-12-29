{round, ...}: let
  # Nix builtins do not expose sqrt, so use Newton's method for DPI calculation.
  sqrt = value: let
    iterate = guess: remaining:
      if remaining == 0
      then guess
      else iterate ((guess + value / guess) / 2.0) (remaining - 1);
  in
    if value < 0.0
    then throw "display.sqrt does not accept negative values"
    else if value == 0.0
    then 0.0
    else
      iterate (
        if value < 1.0
        then 1.0
        else value / 2.0
      )
      32;

  # Apple tends to land around these logical DPI targets for laptop vs desktop displays.
  getTargetDpi = {is_laptop ? false, ...}:
    if is_laptop
    then 127.0
    else 109.0;

  # Convert a panel's physical geometry into its actual DPI.
  getPhysicalDpi = {
    resolution,
    inch,
    ...
  }:
    sqrt (
      resolution.width
      * resolution.width
      + resolution.height * resolution.height
    )
    / inch;

  # macOS lays out 1pt as 1 logical px, while Linux toolkits assume 96 dpi: 1pt = 96 / 72 px.
  macPxPerPt = 1.0;
  linuxPxPerPt = 96.0 / 72.0;

  getLinuxPt = macPt: macPt * macPxPerPt / linuxPxPerPt;

  macSystemFontPt = 13.0;
  macSystemFontPx = macSystemFontPt * macPxPerPt;

  getUiScale = defaultPx: macSystemFontPx / defaultPx;

  # Qt follows this too, via the gtk3 platform theme.
  gtkDefaultPt = 11.0;

  getToolkitScale = defaultLinuxPt: getUiScale (defaultLinuxPt * linuxPxPerPt);

  # Xcursor's default size, which GTK desktops pair with their 11pt text.
  xcursorDefaultSize = 24;
in {
  cursorSize = round (xcursorDefaultSize * getToolkitScale gtkDefaultPt);

  # Niri can take fractional scales directly, so keep the ideal float without rounding.
  getScale = display:
    getPhysicalDpi display / getTargetDpi display;

  inherit getLinuxPt getPhysicalDpi getTargetDpi getUiScale gtkDefaultPt getToolkitScale;
}
