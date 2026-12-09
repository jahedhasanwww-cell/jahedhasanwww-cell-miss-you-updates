class AppConfig {
  static const String firebaseDbUrl =
      'https://miss-you-app-7d33c-default-rtdb.firebaseio.com';
  static const String oneSignalAppId =
      'ba5247be-972d-4878-8673-29e9b17961a1';
  static const String pushWorkerUrl =
      'https://purple-thunder-1b1bmiss-you-push.jahedhasan-www.workers.dev';

  static const String githubOwner = 'jahedhasanwww-cell';
  static const String githubRepo = 'jahedhasanwww-cell-miss-you-updates';
  static const String githubLatestReleaseApi =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  static const int maxClicksPerHour = 10;

  static String avatarUrlFor(String uid, int version) {
    final v = version > 0 ? version : DateTime.now().millisecondsSinceEpoch ~/ 60000;
    return '$pushWorkerUrl/avatar/$uid.jpg?v=$v';
  }

  static String mediaUrlFor(String mediaId) {
    return '$pushWorkerUrl/media/$mediaId.jpg';
  }
}
