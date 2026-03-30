class SafetyFilterResult {
  final bool isCrisis;
  final String? response;

  const SafetyFilterResult({required this.isCrisis, this.response});
}

/// Lightweight offline crisis keyword detector used as the first pipeline gate.
class SafetyFilterService {
  static const List<String> _crisisKeywords = [
    'suicide',
    'kill myself',
    'end my life',
    'self harm',
    'harm myself',
    'hurt myself',
    'want to die',
    'don\'t want to live',
  ];

  static const String _crisisResponse =
      'I\'m really glad you told me this. You deserve immediate support right now. '
      'Please contact local emergency services or a crisis hotline in your area and '
      'reach out to someone you trust immediately.';

  SafetyFilterResult check(String message) {
    final lower = message.toLowerCase();
    for (final keyword in _crisisKeywords) {
      if (lower.contains(keyword)) {
        return const SafetyFilterResult(
          isCrisis: true,
          response: _crisisResponse,
        );
      }
    }
    return const SafetyFilterResult(isCrisis: false);
  }
}
