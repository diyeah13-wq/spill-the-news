String formatTime(String rawTime) {
  try {
    final parsed = DateTime.parse(rawTime);
    final diff = DateTime.now().difference(parsed);

    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return '1 day ago';
    return '${diff.inDays} days ago';
  } catch (_) {
    return 'recently';
  }
}
