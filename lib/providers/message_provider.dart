import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_message.dart';
import '../services/message_service.dart';

class MessageNotifier extends StateNotifier<List<DailyMessage>> {
  final MessageService _service;

  MessageNotifier(this._service) : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.fetchMessages();
  }

  Future<void> addMessage(DailyMessage msg) async {
    await _service.addMessage(msg);
    state = [...state, msg];
  }
}

final messageProvider =
    StateNotifierProvider<MessageNotifier, List<DailyMessage>>(
      (ref) => MessageNotifier(MessageService()),
    );
