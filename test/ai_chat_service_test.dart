import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/user_session.dart';
import 'package:flutter_application_1/services/ai_chat_service.dart';
import 'package:flutter_application_1/services/sentiment_service.dart';

void main() {
  const neutralSentiment = SentimentScore(
    positive: 0.0,
    negative: 0.0,
    neutral: 1.0,
    compound: 0.0,
  );

  group('AiChatService response alignment', () {
    test(
      'answers practical questions directly before next step prompts',
      () async {
        final service = AiChatService();
        final response = await service.generateResponse(
          'What should I do to plan my evening?',
          UserSession(),
          neutralSentiment,
        );

        // Updated to match concrete activity suggestions replacing the old vague meta-advice.
        expect(
          response,
          anyOf(
            contains('Here are three gentle options:'),
            contains('Suggested activities:'),
            contains('Suggested steps:'),
            contains('Simple activities:'),
            contains('Here are some gentle steps for today:'),
            contains('Simple things for today:'),
          ),
        );
        expect(response.toLowerCase().contains('one breath in'), isFalse);
        expect(response.toLowerCase().contains('grounding'), isFalse);
      },
    );

    test('adds grounding only for elevated escalation cues', () async {
      final service = AiChatService();
      final response = await service.generateResponse(
        'I feel panicked and breaking down from all this noise.',
        UserSession(),
        neutralSentiment,
      );

      expect(
        response,
        anyOf(
          contains('unclench your hands'),
          contains('one breath in for 4, out for 6'),
          contains('anchor object'),
        ),
      );
    });

    test('uses social pressure micro-action scripts', () async {
      final service = AiChatService();
      final response = await service.generateResponse(
        'My friends want me to drink and I feel pressure to say yes.',
        UserSession(),
        neutralSentiment,
      );

      expect(
        response,
        anyOf(
          contains('No thanks, I am not drinking tonight.'),
          contains('I am taking care of myself tonight.'),
          contains(
            'You can repeat one short boundary sentence and stay steady.',
          ),
          contains('Text yourself this script'),
        ),
      );
    });

    test('avoids exact consecutive repetition', () async {
      final service = AiChatService();
      final first = await service.generateResponse(
        'I feel stuck and unsure what to do next.',
        UserSession(),
        neutralSentiment,
      );
      final second = await service.generateResponse(
        'I feel stuck and unsure what to do next.',
        UserSession(),
        neutralSentiment,
      );

      expect(second, isNot(equals(first)));
    });

    test('uses a natural check-in reply for a simple greeting', () async {
      final service = AiChatService();
      final response = await service.generateResponse(
        'hi',
        UserSession(),
        neutralSentiment,
      );

      expect(
        response,
        anyOf(
          contains('Hi, I am glad you are here.'),
          contains('Hello, it is good to hear from you.'),
          contains('Hey, thanks for checking in.'),
        ),
      );
      expect(response.contains('Thanks for saying this out loud.'), isFalse);
    });

    test('does not treat words containing hi as a greeting', () async {
      final service = AiChatService();
      final response = await service.generateResponse(
        'this feels hard today',
        UserSession(),
        neutralSentiment,
      );

      expect(response.contains('Hi, I am glad you are here.'), isFalse);
      expect(response.contains('Hello, it is good to hear from you.'), isFalse);
      expect(response.contains('Hey, thanks for checking in.'), isFalse);
    });
  });
}
