import 'downloader_stub.dart'
    if (dart.library.html) 'downloader_web.dart'
    as impl;

void triggerFileDownload(String url, String fileName) {
  impl.downloadFile(url, fileName);
}
