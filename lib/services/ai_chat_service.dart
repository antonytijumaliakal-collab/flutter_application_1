import 'dart:math';

import '../models/user_session.dart';
import 'sentiment_service.dart';
import 'response_sentence_blocks.dart';

enum ResponseCategory {
  support,
  grounding,
  celebration,
  cravingSupport,
  triggerSupport,
}

enum ToneProfile { soft, neutral, light }

enum MoodCategory { negative, neutral, positive }

enum TimeOfDaySegment { morning, afternoon, evening, night }

enum ChatIntent { craving, trigger, celebration, distress, checkIn, unknown }

enum EmotionalTheme {
  loneliness,
  shameGuilt,
  overwhelm,
  socialPressure,
  meaningMaking,
  practicalPlanning,
  curiosity,
  neutralFactual,
  drinkAlternatives,
  urges,
  general,
}

enum EscalationLevel { none, mild, elevated, high }

/// Deterministic, rule-based response engine.
///
/// Pipeline responsibilities inside this service:
/// 1) Read outputs from prior stages (sentiment + mood/craving extraction).
/// 2) Run deterministic intent classification (rule-first + TF-IDF similarity).
/// 3) Select response category.
/// 4) Compose a concise 2-3 block response from predefined sentence libraries.
///
/// No generative model and no randomness are used.
class AiChatService {
  // Keep a short in-memory history so we can avoid repeating identical
  // grounding phrasing across consecutive assistant replies.
  final List<String> _recentResponses = <String>[];

  // Track the most recent template by response slot (validation/theme/grounding
  // etc.) so we can avoid selecting the same sentence twice in a row while
  // staying deterministic.
  final Map<String, String> _lastTemplateBySlot = <String, String>{};

  /// Main entry used by ChatNotifier after safety and sentiment stages complete.
  Future<String> generateResponse(
    String userMessage,
    UserSession session,
    SentimentScore sentiment, {
    int? moodScore,
    int? cravingIntensity,
    List<String>? triggers,
    DateTime? timestamp,
  }) async {
    final trimmed = userMessage.trim();
    final lower = trimmed.toLowerCase();
    final now = timestamp ?? DateTime.now();
    final latestLog = session.logs.isEmpty ? null : session.logs.last;
    final resolvedMoodScore = moodScore ?? latestLog?.mood ?? 3;
    final resolvedCraving = cravingIntensity ?? latestLog?.cravings ?? 0;
    final resolvedTriggers =
        triggers ?? latestLog?.triggers ?? const <String>[];

    final tone = _toneFromSentiment(sentiment.compound);
    final moodCategory = _moodFromSignals(
      resolvedMoodScore,
      sentiment.compound,
    );
    final timeSegment = _timeOfDaySegment(now);
    final intent = _classifyIntent(lower, resolvedTriggers);

    // Category selection is deterministic and driven by prior pipeline outputs.
    final category = _selectCategory(
      intent: intent,
      mood: moodCategory,
      cravingIntensity: resolvedCraving,
      sentimentCompound: sentiment.compound,
      triggers: resolvedTriggers,
    );

    final previousMessage = _previousUserMessage(session, trimmed);

    // Composition rules pick concise 2-3 blocks depending on emotional and craving risk.
    final blocks = _composeResponse(
      category: category,
      tone: tone,
      mood: moodCategory,
      timeSegment: timeSegment,
      cravingIntensity: resolvedCraving,
      sentimentCompound: sentiment.compound,
      userMessage: trimmed,
      previousUserMessage: previousMessage,
      triggers: resolvedTriggers,
    );

    final rawResponse = blocks.join(' ');
    final response = avoidRepetition(_recentResponses, rawResponse);
    _rememberResponse(response);
    return response;
  }

  ChatIntent _classifyIntent(String lower, List<String> triggers) {
    if (_containsAny(lower, const ['crav', 'drink', 'alcohol', 'urge'])) {
      return ChatIntent.craving;
    }
    if (triggers.isNotEmpty ||
        _containsAny(lower, const [
          'trigger',
          'party',
          'bar',
          'friend drank',
          'stress at night',
        ])) {
      return ChatIntent.trigger;
    }
    // Casual-positive phrases were falling through to heavy emotional validation; map them to celebration intent.
    if (_containsAny(lower, const [
      'proud',
      'better',
      'happy',
      'did it',
      'calm',
      'not too bad',
      'doing okay',
      'pretty good',
      'alright',
      'good today',
      'feeling okay',
      'feeling better',
    ])) {
      return ChatIntent.celebration;
    }
    if (_containsAny(lower, const [
      'sad',
      'anx',
      'depress',
      'hopeless',
      'overwhelmed',
      'stressed',
    ])) {
      return ChatIntent.distress;
    }
    // Fix false positives: substring checks matched "hi" inside words like "this".
    if (_containsWholeWordAny(lower, const ['hi', 'hello']) ||
        _containsAny(lower, const ['check in', 'how are you'])) {
      return ChatIntent.checkIn;
    }
    return _classifyIntentByTfidf(lower);
  }

  // Keeps intent classification deterministic while preserving a similarity stage.
  ChatIntent _classifyIntentByTfidf(String text) {
    final docs = <ChatIntent, List<String>>{
      ChatIntent.craving: const [
        'i have an urge to drink',
        'i am craving alcohol right now',
      ],
      ChatIntent.trigger: const [
        'this place is triggering me',
        'my environment is a trigger tonight',
      ],
      ChatIntent.celebration: const [
        'i feel proud and better today',
        'i handled it well and stayed calm',
      ],
      ChatIntent.distress: const [
        'i feel anxious and low',
        'today feels heavy and hard',
      ],
      ChatIntent.checkIn: const ['just checking in', 'hello i want to talk'],
    };

    final queryTokens = _tokenize(text);
    if (queryTokens.isEmpty) return ChatIntent.unknown;

    final corpus = <List<String>>[
      queryTokens,
      ...docs.values.expand((v) => v.map(_tokenize)),
    ];
    final idf = _idfMap(corpus);
    final queryVector = _tfidfVector(queryTokens, idf);

    var bestIntent = ChatIntent.unknown;
    var bestScore = 0.0;

    for (final entry in docs.entries) {
      var intentScore = 0.0;
      for (final sample in entry.value) {
        final sampleVector = _tfidfVector(_tokenize(sample), idf);
        final score = _cosineSimilarity(queryVector, sampleVector);
        if (score > intentScore) {
          intentScore = score;
        }
      }
      if (intentScore > bestScore) {
        bestScore = intentScore;
        bestIntent = entry.key;
      }
    }

    return bestScore >= 0.08 ? bestIntent : ChatIntent.unknown;
  }

  ResponseCategory _selectCategory({
    required ChatIntent intent,
    required MoodCategory mood,
    required int cravingIntensity,
    required double sentimentCompound,
    required List<String> triggers,
  }) {
    if (intent == ChatIntent.craving || cravingIntensity >= 3) {
      return ResponseCategory.cravingSupport;
    }
    if (intent == ChatIntent.trigger || triggers.isNotEmpty) {
      return ResponseCategory.triggerSupport;
    }
    if (intent == ChatIntent.celebration || sentimentCompound > 0.4) {
      return ResponseCategory.celebration;
    }
    if (mood == MoodCategory.negative || sentimentCompound < -0.4) {
      return ResponseCategory.grounding;
    }
    return ResponseCategory.support;
  }

  List<String> _composeResponse({
    required ResponseCategory category,
    required ToneProfile tone,
    required MoodCategory mood,
    required TimeOfDaySegment timeSegment,
    required int cravingIntensity,
    required double sentimentCompound,
    required String userMessage,
    required String previousUserMessage,
    required List<String> triggers,
  }) {
    final selector =
        '$userMessage|$previousUserMessage|$cravingIntensity|$sentimentCompound|$timeSegment';
    final toneKey = _toneKey(tone);
    final blocks = <String>[];
    final theme = detectEmotionalTheme(userMessage);
    final escalation = detectEscalationLevel(userMessage);
    final lowerUser = userMessage.toLowerCase();
    final explicitUrgeLanguage = _containsAny(lowerUser, const [
      'crav',
      'urge',
      'relapse',
      'i need a drink',
      'cant stop',
      'can\'t stop',
      'want a drink',
      'a drink right now',
      'drinking feels',
      'drinking will',
      'drinking is the only',
      'staring at the',
      'about to go buy',
      'going to buy',
      'buy alcohol',
      'going to drink',
      'tempted to drink',
      'reaching for',
    ]);
    // Broadened to match detectEmotionalTheme so craving/deescalation path is not skipped.
    final askedQuestion = _looksLikeQuestion(userMessage);

    // A simple greeting should receive a natural greeting reply, not heavy validation language.
    // Very short ambiguous replies ("no", "yes", "ok") carry no emotional signal;
    // heavy validation mismatches. A gentle clarifying question is more aligned.
    final isAmbiguousShort = RegExp(
      r'^\s*(no|yes|ok|okay|nope|yeah|yep|nah|maybe|sure)\s*[!?.]?\s*$',
      caseSensitive: false,
    ).hasMatch(userMessage.trim());
    if (isAmbiguousShort) {
      return <String>[
        _pickAvoidingLast(
          const [
            'I am here with you.',
            'Got it.',
            'Thanks for letting me know.',
          ],
          '$selector:ambiguous-ack',
          'ambiguous:ack',
        ),
        _pickAvoidingLast(
          const [
            'Would you like to talk about how you are feeling right now?',
            'Is there something specific on your mind today?',
            'Feel free to share whatever feels important right now.',
          ],
          '$selector:ambiguous-next',
          'ambiguous:next',
        ),
      ];
    }

    if (_isSimpleGreeting(userMessage)) {
      return <String>[
        _pickAvoidingLast(
          const [
            'Hi, I am glad you are here.',
            'Hello, it is good to hear from you.',
            'Hey, thanks for checking in.',
          ],
          '$selector:greeting-open',
          'greeting:open',
        ),
        _pickAvoidingLast(
          const [
            'How are you feeling right now?',
            'What feels most important to talk through right now?',
            'Would you like a quick check-in or support with something specific?',
          ],
          '$selector:greeting-next',
          'greeting:next',
        ),
      ];
    }

    // Mild-positive casual messages ("not too bad", "alright") must not receive
    // heavy emotional validation — a light acknowledgment is more aligned.
    final isMildPositive =
        category == ResponseCategory.celebration &&
        theme == EmotionalTheme.general &&
        escalation == EscalationLevel.none;
    if (isMildPositive) {
      return <String>[
        _pickAvoidingLast(
          const [
            'That sounds like a good sign.',
            'Glad to hear it.',
            'It is good that things feel manageable right now.',
          ],
          '$selector:mild-positive',
          'mild-positive:open',
        ),
        _pickAvoidingLast(
          const [
            'Is there anything specific you want to check in about today?',
            'Would it help to set a small intention for the rest of the day?',
            'What has been helping you feel this way?',
          ],
          '$selector:mild-positive-next',
          'mild-positive:next',
        ),
      ];
    }

    // Practical planning requests need concrete activity suggestions up front;
    // skipping the validation block avoids a mismatched "I hear you" before a to-do list.
    if (theme == EmotionalTheme.practicalPlanning) {
      return <String>[
        _pickAvoidingLast(
          const [
            'Here are some gentle steps for today: 1) Take a 10-minute walk, 2) Drink a full glass of water, 3) Write one thing you feel good about.',
            'Suggested activities: 1) A short walk or light stretch, 2) Text one supportive person, 3) Make a calming drink and rest for 10 minutes.',
            'Simple things for today: 1) Five slow breaths, 2) Tidy one small area, 3) Write what you need most right now.',
          ],
          '$selector:practical-list',
          'practical:list',
        ),
        _pickAvoidingLast(
          const [
            'Start with whichever feels easiest right now.',
            'You do not need to do them all at once.',
            'One small step is enough to begin.',
          ],
          '$selector:practical-next',
          'practical:next',
        ),
      ];
    }

    // When category is cravingSupport (set by the intent pipeline), always return craving
    // containment. Without this guard, askedQuestion or a misclassified theme would intercept
    // and return a factual/curiosity answer instead of urge support.
    // socialPressure is excluded: "friends want me to drink" contains 'drink' but
    // is interpersonal, not a pure craving, so it needs its own boundary-scripting path.
    if (category == ResponseCategory.cravingSupport &&
        theme != EmotionalTheme.socialPressure) {
      return <String>[
        _pickAvoidingLast(
          const [
            'I am here with you right now. Let us slow this down together.',
            'I hear you, and this moment does not have to decide everything.',
            'You reached out — that matters. Let us take this one breath at a time.',
          ],
          '$selector:craving-open',
          'craving:open',
        ),
        _pickAvoidingLast(
          const [
            'Move away from the kitchen or wherever the drink is. Notice five things you can see right now.',
            'Step away for 10 minutes — urges peak then pass. Put something in your hands: water, a snack, your phone.',
            'Distance helps. Move to another room, drink a glass of water, and take three slow breaths.',
          ],
          '$selector:craving-action',
          'craving:action',
        ),
        _pickAvoidingLast(
          const [
            'You are stronger than this urge. The next 10 minutes are all that matter right now.',
            'Each minute you wait is a win. I am here with you through this.',
            'This wave will pass. You do not have to act on it.',
          ],
          '$selector:craving-close',
          'craving:close',
        ),
      ];
    }

    // For factual/info requests and non-alcoholic alternatives, answer
    // directly with no grounding so the bot stays aligned with user intent.
    if (theme == EmotionalTheme.neutralFactual) {
      final factualBlocks = <String>[
        generateFactualAnswer(userMessage, seed: '$selector:factual'),
        _pickAvoidingLast(
          const [
            'If helpful, I can give one short clarification.',
            'If you want, I can explain this in even simpler words.',
            'If needed, I can answer one specific follow-up question clearly.',
          ],
          '$selector:factual-next',
          'factual:next',
        ),
      ];
      return factualBlocks;
    }

    if (theme == EmotionalTheme.drinkAlternatives) {
      final alternativeBlocks = <String>[
        generateDrinkAlternatives(seed: '$selector:drinks'),
        _pickAvoidingLast(
          const [
            'You deserve options that feel safe and steady tonight.',
            'These choices can help you stay grounded in social spaces.',
            'Having alcohol-free choices ready can reduce pressure in the moment.',
          ],
          '$selector:drinks-next',
          'drinks:next',
        ),
      ];
      return alternativeBlocks;
    }

    // Start with a concise validation line so the user feels heard before
    // solution steps. This improves emotional alignment while staying brief.
    blocks.add(
      _pickAvoidingLast(
        ResponseSentenceBlocks.emotionalValidation[toneKey]!,
        '$selector:v',
        'validation',
      ),
    );

    // Answer the user's direct question before offering grounding. This avoids
    // mismatched responses where practical or reflective asks get interrupted
    // by regulation prompts.
    if (askedQuestion) {
      blocks.add(
        _buildQuestionAnswer(
          theme: theme,
          escalation: escalation,
          userMessage: userMessage,
          seed: '$selector:q',
        ),
      );
    } else {
      blocks.add(
        generateThemeResponse(theme, tone: tone, seed: '$selector:theme'),
      );
    }

    final shouldGround =
        escalation == EscalationLevel.elevated ||
        escalation == EscalationLevel.high;
    final emotionallyActivated =
        shouldGround ||
        theme == EmotionalTheme.overwhelm ||
        theme == EmotionalTheme.shameGuilt ||
        theme == EmotionalTheme.loneliness ||
        theme == EmotionalTheme.urges;

    if (theme == EmotionalTheme.urges ||
        (category == ResponseCategory.cravingSupport && explicitUrgeLanguage)) {
      // De-escalation replaces task language in activated urge states so the
      // response stays calming, containing, and emotionally aligned.
      blocks.add(
        generateDeescalationResponse(
          theme,
          level: escalation,
          seed: '$selector:deescalate-urge',
        ),
      );
      // Social pressure needs concrete boundary scripting even without high arousal.
    } else if (theme == EmotionalTheme.socialPressure) {
      blocks.add(
        generateDeescalationResponse(
          theme,
          level: escalation,
          seed: '$selector:deescalate-social',
        ),
      );
      // Elevated/high states should get explicit grounding prompts, not only reflective support.
    } else if (shouldGround) {
      blocks.add(generateGroundingPrompt(escalation, seed: '$selector:ground'));
    } else if (emotionallyActivated) {
      // Grounding is added only for dysregulation/escalation, reducing generic
      // grounding repetition in non-escalated reflective or planning contexts.
      blocks.add(
        generateDeescalationResponse(
          theme,
          level: escalation,
          seed: '$selector:deescalate',
        ),
      );
    } else {
      // For non-activated states we keep responses supportive and concise
      // without asking the user to pick or complete tasks.
      blocks.add(
        _pickAvoidingLast(
          const [
            'I am with you, and we can keep this gentle.',
            'You are not alone with this right now.',
            'We can stay with this moment without rushing it.',
          ],
          '$selector:support-close',
          'support:close',
        ),
      );
    }

    // Enforce 2-3 blocks exactly for concise responses.
    if (blocks.length < 2) {
      blocks.add(
        _pickAvoidingLast(
          const [
            'I am here with you.',
            'We can keep this calm and steady.',
            'You are doing your best in a hard moment.',
          ],
          '$selector:pad',
          'support:pad',
        ),
      );
    }
    if (blocks.length > 3) {
      return blocks.sublist(0, 3);
    }
    return blocks;
  }

  /// Theme mapping keeps responses explainable and emotionally aligned by
  /// choosing deterministic language patterns for each emotional need.
  EmotionalTheme detectEmotionalTheme(String message) {
    final text = message.toLowerCase();

    // Identify explicit requests for alcohol-free options first so the bot can
    // provide concrete alternatives instead of generic urge language.
    if (_containsAny(text, const [
      'non-alcoholic',
      'non alcoholic',
      'alcohol-free',
      'alcohol free',
      'mocktail',
      'instead of alcohol',
      'drink alternative',
      'what can i drink',
    ])) {
      return EmotionalTheme.drinkAlternatives;
    }

    // Prioritize interpersonal pressure cues before urge cues so statements
    // like "friends want me to drink" map to confidence/script support.
    if (_containsAny(text, const [
      'everyone expects',
      'pressure',
      'people expect',
      'judge me',
      'say no',
      'friends want',
      'peer pressure',
    ])) {
      return EmotionalTheme.socialPressure;
    }
    if (_containsAny(text, const [
      'crav',
      'urge',
      'relapse',
      'i need a drink',
      'want a drink',
      'a drink right now',
      'drinking feels',
      'drinking will',
      'drinking is the only',
      'staring at the',
      'eyeing the',
      'about to go buy',
      'going to buy',
      'buy alcohol',
      'going to drink',
      'tempted to drink',
      'reaching for',
    ])) {
      // Expanded: covers proximity cues, intent-to-act cues, and stress-driven drinking signals.
      return EmotionalTheme.urges;
    }
    if (_containsAny(text, const [
      'alone',
      'lonely',
      'nobody',
      'isolat',
      'no one',
    ])) {
      return EmotionalTheme.loneliness;
    }
    if (_containsAny(text, const [
      'ashamed',
      'shame',
      'guilt',
      'guilty',
      'embarrass',
      'my fault',
    ])) {
      return EmotionalTheme.shameGuilt;
    }
    if (_containsAny(text, const [
      'overwhelmed',
      'too much',
      'noise',
      'chaos',
      'spiral',
      'panic',
    ])) {
      return EmotionalTheme.overwhelm;
    }
    if (_containsAny(text, const [
      'what does this mean',
      'purpose',
      'value',
      'meaning',
      'lesson',
      'perspective',
    ])) {
      return EmotionalTheme.meaningMaking;
    }
    // 'suggest', 'activities', 'things to do' were missing, causing planning requests to fall to general theme.
    if (_containsAny(text, const [
      'plan',
      'steps',
      'what should i do',
      'next step',
      'schedule',
      'routine',
      'suggest',
      'activities',
      'activity',
      'things to do',
      'what can i do',
    ])) {
      return EmotionalTheme.practicalPlanning;
    }
    // Distinguish neutral factual asks from emotional curiosity so neutral
    // questions receive direct, no-grounding answers.
    if (_looksLikeQuestion(message) && _isNeutralFactualQuestion(text)) {
      return EmotionalTheme.neutralFactual;
    }
    if (_containsAny(text, const [
      'help me understand',
      'what does this mean for me',
      'is it normal',
      'why do i feel',
      'information',
    ])) {
      return EmotionalTheme.curiosity;
    }
    if (_looksLikeQuestion(message)) {
      return EmotionalTheme.curiosity;
    }
    return EmotionalTheme.general;
  }

  /// Escalation is only marked high for explicit acute-risk language, so
  /// regulation or safety prompts are not overused in routine check-ins.
  EscalationLevel detectEscalationLevel(String message) {
    final text = message.toLowerCase();

    if (_containsAny(text, const [
      'i might relapse now',
      'i am going to drink',
      'i cannot stay safe',
      'hurt myself',
      'end it',
      'out of control',
    ])) {
      return EscalationLevel.high;
    }
    if (_containsAny(text, const [
      'panic',
      'spiraling',
      'can\'t cope',
      'cannot cope',
      'desperate',
      'breaking down',
    ])) {
      return EscalationLevel.elevated;
    }
    if (_containsAny(text, const [
      'stressed',
      'anxious',
      'tense',
      'worried',
      'hard right now',
    ])) {
      return EscalationLevel.mild;
    }
    return EscalationLevel.none;
  }

  String generateThemeResponse(
    EmotionalTheme theme, {
    ToneProfile tone = ToneProfile.neutral,
    String seed = 'theme',
  }) {
    final responses = <String>[];
    switch (theme) {
      case EmotionalTheme.loneliness:
        responses.addAll(const [
          'You do not have to carry this alone in this moment.',
          'Feeling disconnected hurts, and your need for connection matters.',
          'I am here with you while this wave settles.',
        ]);
        break;
      case EmotionalTheme.shameGuilt:
        responses.addAll(const [
          'Shame can feel loud, but it does not define your worth.',
          'Guilt often means your values matter to you.',
          'You are allowed to learn from this without attacking yourself.',
        ]);
        break;
      case EmotionalTheme.overwhelm:
        responses.addAll(const [
          'This sounds like a lot at once; we can narrow it to one piece.',
          'When everything feels loud, smaller steps help your system settle.',
          'Let us contain this to the next few minutes, not the whole day.',
        ]);
        break;
      case EmotionalTheme.socialPressure:
        responses.addAll(const [
          'Pressure from others is real, and your boundary still counts.',
          'You can be firm and respectful at the same time.',
          'You are allowed to protect your recovery.',
        ]);
        break;
      case EmotionalTheme.meaningMaking:
        responses.addAll(const [
          'It makes sense to ask what this experience means for you.',
          'This can be a values moment, not just a hard moment.',
          'Looking for meaning here shows reflection, not weakness.',
        ]);
        break;
      case EmotionalTheme.practicalPlanning:
        // Replaced vague meta-advice with concrete activity suggestions.
        responses.addAll(const [
          'A short walk, a glass of water, and one small task can carry you through today.',
          'Light movement, a calming drink, and one supportive connection are solid starting points.',
          'Try: five slow breaths, one small tidy, and writing one thing you are grateful for.',
        ]);
        break;
      case EmotionalTheme.curiosity:
        responses.addAll(const [
          'That is a good question, and we can keep the answer simple.',
          'We can approach this with clear, supportive steps.',
          'It helps to ask directly when you need clarity.',
        ]);
        break;
      case EmotionalTheme.neutralFactual:
        responses.addAll(const [
          'I can give a direct, simple answer.',
          'We can keep this factual and brief.',
          'Here is a concise answer you can use right away.',
        ]);
        break;
      case EmotionalTheme.drinkAlternatives:
        responses.addAll(const [
          'You have solid alcohol-free options.',
          'There are good non-alcoholic choices you can use tonight.',
          'You can still have a satisfying drink without alcohol.',
        ]);
        break;
      case EmotionalTheme.urges:
        responses.addAll(const [
          'Urges rise and fall; your next few minutes matter most.',
          'You can protect yourself with calm, immediate support.',
          'Strong urges are temporary, and support steps can reduce intensity.',
        ]);
        break;
      case EmotionalTheme.general:
        responses.addAll(const [
          'I hear you, and your feelings make sense.',
          'Thank you for sharing this honestly.',
          'I am here with you while this settles.',
        ]);
        break;
    }
    return _pickAvoidingLast(
      responses,
      '$seed:${theme.name}:${tone.name}',
      'theme:${theme.name}',
    );
  }

  String generateGroundingPrompt(
    EscalationLevel level, {
    String seed = 'ground',
  }) {
    switch (level) {
      case EscalationLevel.high:
        return _pickAvoidingLast(
          const [
            'Right now, place both feet on the floor and take three slow breaths.',
            'Pause and name five things you can see before making any next decision.',
            'For this minute, keep your body still and breathe out longer than you breathe in.',
          ],
          '$seed:high',
          'ground:high',
        );
      case EscalationLevel.elevated:
        return _pickAvoidingLast(
          const [
            'Take one minute: unclench your hands, lower your shoulders, and breathe slowly.',
            'Try a short reset now: one breath in for 4, out for 6, repeated three times.',
            'Notice one anchor object in the room and describe it silently for 30 seconds.',
          ],
          '$seed:elevated',
          'ground:elevated',
        );
      case EscalationLevel.mild:
      case EscalationLevel.none:
        return _pickAvoidingLast(
          const [
            'Take one calm breath and let your shoulders soften.',
            'A brief pause can help your body settle.',
            'Slow down for ten seconds and feel your feet on the floor.',
          ],
          '$seed:low',
          'ground:low',
        );
    }
  }

  /// De-escalation language replaces task-oriented prompts.
  ///
  /// This keeps activated users in a containment and nervous-system-calming
  /// mode rather than adding cognitive load.
  String generateDeescalationResponse(
    EmotionalTheme theme, {
    EscalationLevel level = EscalationLevel.none,
    String seed = 'deescalation',
  }) {
    if (theme == EmotionalTheme.socialPressure) {
      return _pickAvoidingLast(
        const [
          'Script to try: "No thanks, I am not drinking tonight."',
          'A calm line can help: "I am taking care of myself tonight."',
          'You can repeat one short boundary sentence and stay steady.',
        ],
        '$seed:social',
        'deescalate:social',
      );
    }
    // When category is cravingSupport (set by intent pipeline), always return craving
    // containment. Without this, askedQuestion or a misclassified theme would intercept
    // and return a factual/curiosity answer instead of urge support.
    if (theme == EmotionalTheme.practicalPlanning) {
      return _pickAvoidingLast(
        const [
          'Let us keep this simple and clear for your mind.',
          'A gentle structure can lower pressure right now.',
          'It is okay to hold this one piece at a time.',
        ],
        '$seed:plan',
        'deescalate:plan',
      );
    }
    if (theme == EmotionalTheme.meaningMaking) {
      return _pickAvoidingLast(
        const [
          'Your values still matter, even in a hard moment.',
          'You can hold this with self-respect and perspective.',
          'Meaning can come slowly; you do not need all answers right now.',
        ],
        '$seed:meaning',
        'deescalate:meaning',
      );
    }
    if (theme == EmotionalTheme.neutralFactual) {
      return _pickAvoidingLast(
        const [
          'I can keep the answer concise and factual.',
          'If helpful, I can clarify one specific detail.',
          'I can provide one short example if you want it.',
        ],
        '$seed:factual',
        'deescalate:factual',
      );
    }
    if (theme == EmotionalTheme.drinkAlternatives) {
      return _pickAvoidingLast(
        const [
          'Alcohol-free options can make social moments feel steadier.',
          'Having a non-alcoholic drink in hand can reduce pressure.',
          'These alternatives support safety without isolation.',
        ],
        '$seed:drink-alt',
        'deescalate:drink-alt',
      );
    }
    if (theme == EmotionalTheme.urges) {
      if (level == EscalationLevel.high) {
        return _pickAvoidingLast(
          const [
            'You are not alone in this moment. Feel your feet on the floor and take one slow breath with me.',
            'This is intense, and you are still here. Drop your shoulders and notice one steady thing in the room.',
            'I am here with you. Take one sip of water and let your breath slow down.',
          ],
          '$seed:urge-high',
          'deescalate:urge-high',
        );
      }
      return _pickAvoidingLast(
        const [
          'Urges can feel sharp. Let us take one slow breath together and stay with this moment.',
          'You are safe to pause. Notice one steady object and feel your feet on the floor.',
          'This wave can pass. Take a sip of water and allow your body to settle a little.',
        ],
        '$seed:urge',
        'deescalate:urge',
      );
    }

    switch (level) {
      case EscalationLevel.high:
        return _pickAvoidingLast(
          const [
            'Of course this feels heavy; you have been carrying a lot. I am here with you.',
            'Let us slow this down together: one long exhale, shoulders soft, feet on the floor.',
          ],
          '$seed:high',
          'deescalate:high',
        );
      case EscalationLevel.elevated:
        return _pickAvoidingLast(
          const [
            'You are not alone in this moment. Let us take one slow breath together.',
            'Drop your shoulders for a moment and notice one steady thing around you.',
          ],
          '$seed:elevated',
          'deescalate:elevated',
        );
      case EscalationLevel.mild:
        return _pickAvoidingLast(
          const [
            'I hear you. A soft breath and a quieter posture can help your body settle.',
            'This makes sense. Feel your feet on the floor and let your jaw unclench.',
          ],
          '$seed:mild',
          'deescalate:mild',
        );
      case EscalationLevel.none:
        return _pickAvoidingLast(
          const [
            'I am here with you, and we can stay gentle with this.',
            'Thank you for sharing this. You are not alone right now.',
            'We can hold this with calm and clarity together.',
          ],
          '$seed:none',
          'deescalate:none',
        );
    }
  }

  /// Prevent back-to-back repeated phrasing so grounding feels less robotic.
  ///
  /// The logic is deterministic: if we detect near-duplicate starts, we replace
  /// common repeated prompts with a stable alternative variant.
  String avoidRepetition(List<String> previousResponses, String newResponse) {
    if (previousResponses.isEmpty) {
      return newResponse;
    }

    final normalizedNew = _normalizeForComparison(newResponse);
    final latest = _normalizeForComparison(previousResponses.last);

    if (normalizedNew == latest) {
      final adjusted = newResponse
          .replaceFirst('Take one calm breath', 'Take a brief pause')
          .replaceFirst('one breath in, one breath out', 'a slower exhale');
      if (_normalizeForComparison(adjusted) != normalizedNew) {
        return adjusted;
      }
      // Fallback ensures deterministic variation even when no target phrase
      // was present in the repeated response.
      return newResponse.replaceFirst(
        '.',
        '. We can keep this gentle and steady.',
      );
    }

    final repeatedGrounding =
        normalizedNew.contains('take one calm breath') &&
        latest.contains('take one calm breath');
    if (repeatedGrounding) {
      return newResponse.replaceFirst(
        'Take one calm breath and let your shoulders soften.',
        'Try a 10-second pause and let your shoulders soften.',
      );
    }
    return newResponse;
  }

  MoodCategory _moodFromSignals(int moodScore, double compound) {
    if (compound <= -0.4 || moodScore <= 2) return MoodCategory.negative;
    if (compound >= 0.4 || moodScore >= 4) return MoodCategory.positive;
    return MoodCategory.neutral;
  }

  ToneProfile _toneFromSentiment(double compound) {
    if (compound < -0.4) return ToneProfile.soft;
    if (compound > 0.4) return ToneProfile.light;
    return ToneProfile.neutral;
  }

  TimeOfDaySegment _timeOfDaySegment(DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return TimeOfDaySegment.morning;
    if (hour >= 12 && hour < 17) return TimeOfDaySegment.afternoon;
    if (hour >= 17 && hour < 22) return TimeOfDaySegment.evening;
    return TimeOfDaySegment.night;
  }

  String _previousUserMessage(UserSession session, String current) {
    for (var i = session.pastMessages.length - 1; i >= 0; i--) {
      final candidate = session.pastMessages[i].trim();
      if (candidate.isNotEmpty && candidate != current) {
        return candidate;
      }
    }
    return '';
  }

  bool _containsAny(String text, List<String> needles) {
    for (final needle in needles) {
      if (text.contains(needle)) {
        return true;
      }
    }
    return false;
  }

  bool _containsWholeWordAny(String text, List<String> needles) {
    for (final needle in needles) {
      final escaped = RegExp.escape(needle);
      if (RegExp('\\b$escaped\\b', caseSensitive: false).hasMatch(text)) {
        return true;
      }
    }
    return false;
  }

  bool _isSimpleGreeting(String message) {
    final text = message.trim().toLowerCase();
    // Keep greeting detection strict so emotionally loaded messages do not get downgraded.
    return RegExp(r'^(hi|hello|hey|hey there)\b[!.?]*$').hasMatch(text) ||
        text == 'how are you' ||
        text == 'how are you?';
  }

  bool _looksLikeQuestion(String message) {
    final lower = message.toLowerCase();
    return lower.contains('?') ||
        RegExp(
          r'^\s*(how|what|why|when|where|can|could|should|would|is|are)\b',
        ).hasMatch(lower) ||
        lower.contains('what should i do') ||
        lower.contains('how do i');
  }

  String _buildQuestionAnswer({
    required EmotionalTheme theme,
    required EscalationLevel escalation,
    required String userMessage,
    required String seed,
  }) {
    // Use slot-based deterministic anti-repetition so informational answers do
    // not reuse the exact same template on consecutive turns.
    switch (theme) {
      case EmotionalTheme.practicalPlanning:
        // Replaced vague meta-advice with actual concrete activity suggestions.
        return _pickAvoidingLast(
          const [
            'Here are three gentle options: 1) Take a 10-minute walk, 2) Drink a full glass of water, 3) Write one thing you appreciate today.',
            'Suggested steps: 1) A short walk or stretch, 2) Text one supportive person, 3) Make a calming drink and rest 10 minutes.',
            'Simple activities: 1) Five slow breaths, 2) Tidy one small space, 3) Write what you need most right now.',
          ],
          seed,
          'qa:practicalPlanning',
        );
      case EmotionalTheme.socialPressure:
        return _pickAvoidingLast(
          const [
            'Direct answer: a short boundary script works better than long explanations.',
            'You can answer pressure with one calm line and a repeat if needed.',
            'A confident "no" plus topic change is often effective.',
          ],
          seed,
          'qa:socialPressure',
        );
      case EmotionalTheme.meaningMaking:
        return _pickAvoidingLast(
          const [
            'Direct answer: meaning usually comes from the value you hold now, not from perfect certainty.',
            'A helpful lens is to ask, "What kind of person do I want to be in this moment?"',
            'You can treat this as data and growth, not proof of failure.',
          ],
          seed,
          'qa:meaningMaking',
        );
      case EmotionalTheme.curiosity:
        return _pickAvoidingLast(
          const [
            'Direct answer: keep it simple and focus on the clearest explanation.',
            'A supportive explanation is clear, brief, and easy to remember.',
            'Start with the simplest interpretation and refine if needed.',
          ],
          seed,
          'qa:curiosity',
        );
      case EmotionalTheme.neutralFactual:
        return generateFactualAnswer(userMessage, seed: '$seed:neutral');
      case EmotionalTheme.drinkAlternatives:
        return generateDrinkAlternatives(seed: '$seed:drink-alts');
      case EmotionalTheme.urges:
        if (escalation == EscalationLevel.high) {
          return 'Direct answer: prioritize immediate safety steps before any analysis.';
        }
        return _pickAvoidingLast(
          const [
            'Direct answer: urges peak and pass, so delay and distance are effective first moves.',
            'The most useful first answer is to interrupt the urge cycle for 10 minutes.',
            'Start by reducing access and adding support in the next few minutes.',
          ],
          seed,
          'qa:urges',
        );
      case EmotionalTheme.loneliness:
      case EmotionalTheme.shameGuilt:
      case EmotionalTheme.overwhelm:
      case EmotionalTheme.general:
        return _pickAvoidingLast(
          const [
            'Direct answer: you do not need to solve everything at once.',
            'It can help to keep this gentle and contained for now.',
            'Start by letting this moment settle before deciding anything else.',
          ],
          seed,
          'qa:general',
        );
    }
  }

  void _rememberResponse(String response) {
    _recentResponses.add(response);
    if (_recentResponses.length > 6) {
      _recentResponses.removeAt(0);
    }
  }

  String _normalizeForComparison(String text) {
    return text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Deterministic list of 3-5 alcohol-free options for direct substitution.
  ///
  /// Returning concrete options improves practical alignment and reduces vague
  /// advice when users ask what to drink instead.
  String generateDrinkAlternatives({String seed = 'drink-alternatives'}) {
    return _pickAvoidingLast(
      const [
        'Try these alcohol-free options: 1) Sparkling water with lime, 2) Iced tea, 3) Ginger beer (non-alcoholic), 4) Zero-proof mojito.',
        'Non-alcoholic ideas: 1) Club soda + citrus, 2) Kombucha, 3) Virgin mule, 4) Tonic with orange slice, 5) Herbal iced tea.',
        'You could use: 1) Lemon soda water, 2) Alcohol-free beer 0.0%, 3) Virgin pina colada, 4) Coconut water with lime.',
      ],
      seed,
      'factual:drink-alternatives',
    );
  }

  /// Provides concise, non-judgmental factual responses with no grounding.
  ///
  /// This keeps neutral questions clear and explainable while avoiding
  /// emotional mismatch.
  String generateFactualAnswer(String message, {String seed = 'factual'}) {
    final text = message.toLowerCase();

    // Keep factual mode transparent: this assistant is offline and answers
    // from deterministic local rules/snapshots, not live web browsing.
    if (_containsAny(text, const [
      'google',
      'chrome',
      'wikipedia',
      'encyclopedia',
      'reddit',
      'x ',
      'twitter',
      'social media',
    ])) {
      return _pickAvoidingLast(
        const [
          'Direct answer: this offline chatbot cannot browse live Google, Chrome, or social media. It uses local curated knowledge snapshots and deterministic rules.',
          'Direct answer: no live web access is used here. Answers come from local explainable knowledge entries and fixed response logic.',
          'Direct answer: this assistant is offline-first, so it does not fetch live encyclopedia or social feeds during chat; it uses local stored references.',
        ],
        '$seed:offline-sources',
        'factual:offline-sources',
      );
    }

    if (_containsAny(text, const [
      'how many',
      'how much',
      'number',
      'numeric',
      'statistics',
      'percentage',
    ])) {
      return _pickAvoidingLast(
        const [
          'Direct numeric answer: local guidance uses a 10-minute settling window, about 2 glasses of water, and one support check-in.',
          'Direct numeric answer: a common local baseline is 5 minutes of calming plus 15 minutes of low-stimulation time.',
          'Direct numeric answer: a simple measurable frame is 1 focus point, 3 calming cues, and a 20-minute stabilization window.',
        ],
        '$seed:numeric-guidance',
        'factual:numeric-guidance',
      );
    }

    if (_containsAny(text, const [
      'urge',
      'craving',
      'how long',
      'how long does',
    ])) {
      return _pickAvoidingLast(
        const [
          'Direct answer: urges usually rise, peak, and pass within minutes when you do not feed them.',
          'Direct answer: craving waves are often short; delaying and changing context can reduce intensity.',
          'Direct answer: most urge spikes are temporary, so short delay strategies are useful.',
        ],
        '$seed:urge-fact',
        'factual:urge-fact',
      );
    }

    if (_containsAny(text, const [
      'what is',
      'difference',
      'define',
      'explain',
      'how does',
      'why does',
    ])) {
      return _pickAvoidingLast(
        const [
          'Direct answer: this is best understood through one clear principle.',
          'Direct answer: focus on the simplest explanation first.',
          'Direct answer: useful clarity matters more than perfect detail.',
        ],
        '$seed:general-fact',
        'factual:general-fact',
      );
    }

    return _pickAvoidingLast(
      const [
        'Direct answer: here is the short version in plain language.',
        'Direct answer: start with the most practical interpretation and refine if needed.',
        'Direct answer: keep it simple and clear, then revisit if needed.',
      ],
      '$seed:fallback-fact',
      'factual:fallback',
    );
  }

  bool _isNeutralFactualQuestion(String lower) {
    final hasFactualCue = _containsAny(lower, const [
      'what is',
      'how does',
      'how long',
      'when does',
      'difference',
      'define',
      'explain',
      'example',
      'why does',
      'is it true',
    ]);

    final hasEmotionalCue = _containsAny(lower, const [
      'feel',
      'lonely',
      'ashamed',
      'guilt',
      'overwhelmed',
      'panic',
      'anxious',
      'urge',
      'craving',
      'pressure',
      'hopeless',
    ]);

    return hasFactualCue && !hasEmotionalCue;
  }

  List<String> _tokenize(String text) {
    return RegExp(
      r"[a-z']+",
      caseSensitive: false,
    ).allMatches(text.toLowerCase()).map((m) => m.group(0)!).toList();
  }

  Map<String, double> _idfMap(List<List<String>> docs) {
    final docCount = docs.length.toDouble();
    final frequencies = <String, int>{};

    for (final doc in docs) {
      final unique = doc.toSet();
      for (final token in unique) {
        frequencies[token] = (frequencies[token] ?? 0) + 1;
      }
    }

    final idf = <String, double>{};
    frequencies.forEach((token, freq) {
      idf[token] = (docCount / (1 + freq));
    });
    return idf;
  }

  Map<String, double> _tfidfVector(
    List<String> tokens,
    Map<String, double> idf,
  ) {
    final counts = <String, int>{};
    for (final token in tokens) {
      counts[token] = (counts[token] ?? 0) + 1;
    }

    final total = tokens.isEmpty ? 1.0 : tokens.length.toDouble();
    final vector = <String, double>{};
    counts.forEach((token, count) {
      final tf = count / total;
      final weight = idf[token] ?? 0.0;
      vector[token] = tf * weight;
    });
    return vector;
  }

  double _cosineSimilarity(Map<String, double> a, Map<String, double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;

    var dot = 0.0;
    var magA = 0.0;
    var magB = 0.0;

    a.forEach((key, value) {
      magA += value * value;
      final other = b[key];
      if (other != null) {
        dot += value * other;
      }
    });

    b.forEach((_, value) {
      magB += value * value;
    });

    if (magA == 0.0 || magB == 0.0) return 0.0;
    return dot / (sqrt(magA) * sqrt(magB));
  }

  String _toneKey(ToneProfile tone) {
    switch (tone) {
      case ToneProfile.soft:
        return 'soft';
      case ToneProfile.neutral:
        return 'neutral';
      case ToneProfile.light:
        return 'light';
    }
  }

  /// Deterministic anti-repetition selector.
  ///
  /// If the current deterministic pick matches the previous sentence selected
  /// for the same slot, we shift to the next template in the list.
  /// This keeps phrasing varied without introducing randomness.
  String _pickAvoidingLast(List<String> options, String seed, String slotKey) {
    if (options.isEmpty) {
      return '';
    }
    final baseIndex = _stableHash(seed) % options.length;
    final candidate = options[baseIndex];
    final previous = _lastTemplateBySlot[slotKey];

    if (previous != null && previous == candidate && options.length > 1) {
      final rotated = options[(baseIndex + 1) % options.length];
      _lastTemplateBySlot[slotKey] = rotated;
      return rotated;
    }

    _lastTemplateBySlot[slotKey] = candidate;
    return candidate;
  }

  int _stableHash(String input) {
    var hash = 17;
    for (final code in input.codeUnits) {
      hash = 37 * hash + code;
      hash &= 0x7fffffff;
    }
    return hash;
  }
}
