import '../models/daily_message.dart';

/// Mock service for daily motivational/support messages.
class MessageService {
  final List<DailyMessage> _messages = [];

  Future<List<DailyMessage>> fetchMessages() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _messages;
  }

  Future<void> addMessage(DailyMessage message) async {
    _messages.add(message);
  }
}
