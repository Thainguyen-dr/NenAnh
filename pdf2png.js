// osascript -l JavaScript pdf2png.js <file.pdf> <thư mục ra> <tên gốc>
ObjC.import('AppKit');
ObjC.import('Quartz');
function run(argv) {
  var doc = $.PDFDocument.alloc.initWithURL($.NSURL.fileURLWithPath(argv[0]));
  if (!doc || doc.isNil()) return "0";
  var n = doc.pageCount, scale = 200 / 72; // 200 dpi
  var pad = Math.max(2, String(n).length);
  for (var i = 0; i < n; i++) {
    var page = doc.pageAtIndex(i);
    var b = page.boundsForBox($.kPDFDisplayBoxMediaBox);
    var w = Math.round(b.size.width * scale), h = Math.round(b.size.height * scale);
    var img = page.thumbnailOfSizeForBox($.NSMakeSize(w, h), $.kPDFDisplayBoxMediaBox);
    var rep = $.NSBitmapImageRep.imageRepWithData(img.TIFFRepresentation);
    var png = rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $());
    var num = ("0000" + (i + 1)).slice(-pad);
    png.writeToFileAtomically(argv[1] + "/" + argv[2] + "-" + num + ".png", true);
  }
  return String(n);
}
