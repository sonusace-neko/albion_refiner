import 'dart:js_interop';
import 'dart:typed_data';

@JS('albionDownloadPdf')
external void _downloadPdf(JSUint8Array bytes, JSString filename);
bool downloadPdf(Uint8List bytes, String filename) {
  _downloadPdf(bytes.toJS, filename.toJS);
  return true;
}
