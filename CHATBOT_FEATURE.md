/// SOBHER - AI-POWERED CHATBOT FEATURE (CORE IMPLEMENTATION)
///
/// This document outlines the chatbot system added to the SobHer recovery app.
///
/// ================================================================
/// ARCHITECTURE OVERVIEW
/// ================================================================
///
/// /lib
/// ├── /models
/// │   ├── message.dart              [ChatMessage, Sender enum]
/// │   ├── daily_log.dart            [DailyLog for mood/craving tracking]
/// │   ├── user_mood.dart            (existing)
/// │   ├── craving_entry.dart        (existing)
/// │   └── ...
/// │
/// ├── /services
/// │   ├── ai_chat_service.dart      [Rule-based AI responses]
/// │   ├── log_service.dart          [SharedPreferences storage]
/// │   └── ...
/// │
/// ├── /providers
/// │   ├── chat_provider.dart        [Riverpod state for chat messages]
/// │   ├── forum_provider.dart       [Riverpod state for forum posts]
/// │   ├── settings_provider.dart    (UPDATED: AI + logging toggles)
/// │   └── ...
/// │
/// ├── /screens/chatbot
/// │   └── chatbot_screen.dart       [Main chat UI - messaging app style]
/// │
/// ├── /screens
/// │   ├── forum_screen.dart         (UPDATED: displays forum posts)
/// │   ├── dashboard_screen.dart     [Home dashboard]
/// │   └── home_screen.dart          (UPDATED: drawer with chatbot link)
/// │
/// ├── /widgets
/// │   ├── message_bubble.dart       [Styled message bubbles]
/// │   └── ...
/// │
/// └── /utils
///     └── design_constants.dart     (styling + theme)
///
/// ================================================================
/// CORE COMPONENTS
/// ================================================================
///
/// 1. MODELS
///
///    message.dart:
///    - ChatMessage { text, sender, timestamp }
///    - Sender enum { user, ai }
///
///    daily_log.dart:
///    - DailyLog { mood (0-5), cravings (0-5), triggers, timestamp }
///    - JSON serialization for storage
///
/// 2. SERVICES
///
///    ai_chat_service.dart:
///    - Mock implementation using rule-based patterns
///    - generateResponse(String userMessage) -> Future<String>
///    - Currently scans for keywords (sad, drink, craving, happy, etc.)
///    - Returns empathetic, supportive responses
///    - TODO: Connect to OpenAI API or Azure bot service
///
///    log_service.dart:
///    - Uses SharedPreferences for local storage
///    - saveLog(DailyLog) -> stores JSON
///    - fetchLogs() -> retrieves stored logs
///
/// 3. PROVIDERS (Riverpod)
///
///    chat_provider.dart:
///    - ChatNotifier extends StateNotifier<List<ChatMessage>>
///    - Orchestrates message flow, AI response, and logging
///    - sendUserMessage(text):
///      • Adds user message to state
///      • Extracts mood/craving/triggers via _extractLogFromText()
///      • Saves DailyLog via LogService
///      • Gets AI response from AiChatService
///      • Adds AI message to state
///
///    forum_provider.dart:
///    - ForumNotifier extends StateNotifier<List<String>>
///    - Simple list of forum posts
///    - addPost(content) -> stores new community post
///
/// 4. UI SCREENS
///
///    chatbot_screen.dart:
///    - Messaging app-style interface
///    - ListView of MessageBubbles with timestamps
///    - Bottom text input + send button
///    - Share button -> adds user's last message to forum
///    - Auto-scroll to latest message
///
///    forum_screen.dart:
///    - Displays all posts from forumProvider
///    - FAB button to open ChatbotScreen
///    - Clean card-based layout
///
///    home_screen.dart:
///    - Drawer menu now includes "Chat with Bot" option
///
/// 5. WIDGETS
///
///    message_bubble.dart:
///    - Displays individual chat messages
///    - User messages: right-aligned, primary color
///    - AI messages: left-aligned, grey background
///    - Timestamps below each bubble
///
/// ================================================================
/// FEATURES IMPLEMENTED
/// ================================================================
///
/// ✓ Chat UI (modern messaging app design)
/// ✓ Message history scrolling
/// ✓ User + AI message bubbles with timestamps
/// ✓ Send button with text validation
/// ✓ Rule-based AI responses (mock)
/// ✓ Automatic mood/craving extraction from messages
/// ✓ Daily logging to SharedPreferences
/// ✓ Community forum integration
/// ✓ Share-to-forum functionality
/// ✓ Privacy/consent toggles in settings (enableAiSuggestions, allowDailyLogging)
/// ✓ Integration into navigation (drawer + forum FAB)
///
/// ================================================================
/// FUTURE ENHANCEMENTS
/// ================================================================
///
/// 1. AI Engine
///    - Replace rule-based logic with OpenAI API
///    - Use GPT models for natural language understanding
///    - Implement sentiment analysis and intent classification
///
/// 2. Advanced Logging
///    - Parse exact mood/craving scores from messages
///    - Extract emotional keywords and triggers
///    - Correlate with daily patterns
///
/// 3. Personalization
///    - Remember user context across conversations
///    - Deliver personalized suggestions based on history
///    - Adaptive response tone (empathetic vs. motivational)
///
/// 4. Community
///    - User profiles and post attribution
///    - Like/comment on community posts
///    - Moderation tools for safety
///
/// 5. Privacy & Security
///    - Encrypt stored logs
///    - GDPR compliance for data deletion
///    - Option to anonymize community posts
///
/// 6. Analytics
///    - Visual charts of mood/craving trends
///    - Export daily logs as PDF
///    - Share progress reports with therapists (if applicable)
///
/// ================================================================
/// PRIVACY & SAFETY NOTES
/// ================================================================
///
/// - Settings provider includes toggles for AI suggestions and daily logging
/// - Daily logs stored locally via SharedPreferences (not cloud)
/// - All responses designed to be supportive, non-clinical
/// - No medical or diagnostic advice given
/// - Community posts are user-generated; moderate as needed
/// - Sensitive data should be encrypted in production
///
/// ================================================================
/// USAGE QUICKSTART
/// ================================================================
///
/// 1. Navigate via drawer "Chat with Bot" or forum FAB
/// 2. Type a message and press send (or tap send button)
/// 3. AI responds with empathetic support
/// 4. Mood/craving data automatically logged
/// 5. Share reflections to community forum
/// 6. View all community posts in the forum screen
/// 7. Toggle AI + logging in profile settings
///
/// ================================================================
