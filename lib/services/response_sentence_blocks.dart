/// Reusable response blocks for deterministic, rule-based chatbot composition.
///
/// The response engine selects from these predefined blocks only. No generative
/// model output is used, which keeps the pipeline offline, auditable, and safe.
class ResponseSentenceBlocks {
  static const Map<String, List<String>> emotionalValidation = {
    'soft': [
      'Thanks for sharing. This sounds hard.',
      'It makes sense this feels heavy right now.',
      'You are not overreacting. This is difficult.',
    ],
    'neutral': [
      'I hear you and I am with you.',
      'Thanks for saying this out loud.',
      'Your feelings are valid.',
    ],
    'light': [
      'I can hear your steady effort.',
      'You are showing strong awareness.',
      'Thanks for checking in. Strong step.',
    ],
  };

  static const Map<String, List<String>> groundingStatements = {
    'soft': [
      'Let us slow down: one breath in, one breath out.',
      'For one minute, focus on your breathing.',
      'Pick one anchor in the room and stay with it.',
    ],
    'neutral': [
      'Try a short reset: relax shoulders, take two breaths.',
      'Name one thing you can see, hear, and feel.',
      'Pause for a moment and let your body settle.',
    ],
    'light': [
      'Take one calm breath before your next step.',
      'A quick grounding pause can keep you steady.',
      'Do a quick body check-in to stay grounded.',
    ],
  };

  static const Map<String, List<String>> supportiveCheckIns = {
    'morning': [
      'What is one small step for this morning?',
      'How do you want to care for yourself this morning?',
    ],
    'afternoon': [
      'What feels manageable for this afternoon?',
      'What would help you feel steadier this afternoon?',
    ],
    'evening': [
      'What could make this evening feel calmer?',
      'Would a gentle evening routine help now?',
    ],
    'night': [
      'Since it is night, would a slow wind-down help?',
      'What is one calming step you can do now?',
    ],
  };

  static const Map<String, List<String>> cravingGuidance = {
    'low': [
      'If the urge is mild, delay 10 minutes and sip water.',
      'Low urges often pass. Use a short distraction.',
      'For a lighter craving, change location for a few minutes.',
    ],
    'medium': [
      'For this urge level, try urge surfing: notice, breathe, let it pass.',
      'Use structure: breathe, hydrate, and message a trusted person.',
      'Try a 15-minute plan: step away, breathe, do one absorbing task.',
    ],
    'high': [
      'This sounds like a strong urge. Put safety first now.',
      'Use immediate supports: water, movement, contact someone you trust.',
      'Leave trigger spaces, breathe slowly, and ask for support.',
    ],
  };

  static const List<String> celebrationReinforcement = [
    'That is meaningful progress.',
    'Strong recovery-aligned step. Keep building on it.',
    'You are reinforcing a healthy pattern.',
  ];

  static const List<String> triggerSupport = [
    'Triggers are powerful, and noticing them early is a strength.',
    'Naming this trigger gives you more control over your next choice.',
    'Recognizing this trigger is a protective step.',
  ];

  static const Map<String, List<String>> gentleFollowUps = {
    'soft': [
      'What feels hardest right now?',
      'Can we pick one very small next step?',
      'Do you want one more minute of grounding?',
    ],
    'neutral': [
      'What is the most doable next step?',
      'Would one action for the next 10 minutes help?',
      'What support is available right now?',
    ],
    'light': [
      'What can you repeat to keep this progress going?',
      'What is your next small win?',
      'How will you build on this in the next hour?',
    ],
  };
}
