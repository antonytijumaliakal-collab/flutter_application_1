import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/message.dart';
import 'package:flutter_application_1/providers/chat_provider.dart';
import 'package:flutter_application_1/services/ai_chat_service.dart';
import 'package:flutter_application_1/services/log_service.dart';
import 'package:flutter_application_1/services/safety_filter_service.dart';
import 'package:flutter_application_1/services/sentiment_service.dart';
import 'package:flutter_application_1/utils/notification_service.dart';

void main() {
  test(
    'reminder message schedules notification and sends AI confirmation',
    () async {
      final notifier = ChatNotifier(
        AiChatService(),
        LogService(),
        NotificationService(),
        SafetyFilterService(),
        SentimentService(),
      );

      await notifier.sendUserMessage(
        'could you create a notification reminder to remind me about the walk',
      );

      expect(notifier.state.messages.length, 1);
      final aiMsg = notifier.state.messages.first;
      expect(aiMsg.sender, Sender.ai);
      expect(aiMsg.text.contains('notification'), isTrue);
      expect(aiMsg.text.contains('walk'), isTrue);
    },
  );
}
