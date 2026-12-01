_: let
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

  # Linux pt size that renders as large as `macPt` does on macOS.
  getLinuxPt = macPt: macPt * macPxPerPt / linuxPxPerPt;

  # macOS's system UI text size.
  macSystemFontPt = 13.0;
  macSystemFontPx = macSystemFontPt * macPxPerPt;

  # Scale that brings UI designed around `defaultPx` text to macOS's system text size,
  # shrinking its paddings and icons along with the text.
  getUiScale = defaultPx: macSystemFontPx / defaultPx;
in {
  # GTK's default UI text size, which Qt also follows through the gtk3 platform theme.
  # Their paddings and icons are designed around it.
  gtkDefaultPt = 11.0;

  # getUiScale for a toolkit whose default text is `defaultLinuxPt`.
  # GTK uses 11pt (14.67px), so its windows get 13 / 14.67 = 0.886.
  getToolkitScale = defaultLinuxPt: getUiScale (defaultLinuxPt * linuxPxPerPt);

  # Niri can take fractional scales directly, so keep the ideal float without rounding.
  getScale = display:
    getPhysicalDpi display / getTargetDpi display;

  inherit getLinuxPt getPhysicalDpi getTargetDpi getUiScale;
}
