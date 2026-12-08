// osascript -l JavaScript pdf2png.js <file.pdf> <thư mục ra> <tên gốc>
ObjC.import('AppKit');
function run(argv) {
  var data = $.NSData.dataWithContentsOfFile(argv[0]);
  var rep = $.NSPDFImageRep.imageRepWithData(data);
  if (!rep || rep.isNil()) return "0";
  var n = rep.pageCount, scale = 200 / 72; // 200 dpi
  for (var i = 0; i < n; i++) {
    rep.currentPage = i;
    var b = rep.bounds;
    var w = Math.round(b.size.width * scale), h = Math.round(b.size.height * scale);
    var bmp = $.NSBitmapImageRep.alloc.initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(
      null, w, h, 8, 4, true, false, $.NSDeviceRGBColorSpace, 0, 0);
    $.NSGraphicsContext.saveGraphicsState;
    $.NSGraphicsContext.currentContext = $.NSGraphicsContext.graphicsContextWithBitmapImageRep(bmp);
    $.NSColor.whiteColor.set;
    $.NSRectFill($.NSMakeRect(0, 0, w, h));
    rep.drawInRect($.NSMakeRect(0, 0, w, h));
    $.NSGraphicsContext.restoreGraphicsState;
    var png = bmp.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $());
    var num = ("000" + (i + 1)).slice(-String(n).length < 2 ? -2 : -String(n).length);
    png.writeToFileAtomically(argv[1] + "/" + argv[2] + "-" + num + ".png", true);
  }
  return String(n);
}
