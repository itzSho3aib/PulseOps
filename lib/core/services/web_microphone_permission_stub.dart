/// Non-web fallback. The real implementation is selected by conditional import.
Future<bool> requestWebMicrophonePermission() async => false;
