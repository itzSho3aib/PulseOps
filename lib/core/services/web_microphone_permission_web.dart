import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Requests the real browser microphone permission inside the user's click
/// gesture. This must be the first asynchronous operation triggered by the
/// button; otherwise Chrome/Firefox may reject it as a non-user-initiated
/// permission request.
Future<bool> requestWebMicrophonePermission() async {
  try {
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
    return true;
  } catch (_) {
    return false;
  }
}
