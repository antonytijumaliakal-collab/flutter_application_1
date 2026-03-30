import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple settings state holding user preferences and consent toggles.
class Settings {
  bool allowNotifications;
  bool shareMoodData; // example privacy toggle
  bool remindersEnabled;
  bool enableAiSuggestions;
  bool allowDailyLogging;

  Settings({
    this.allowNotifications = true,
    this.shareMoodData = false,
    this.remindersEnabled = true,
    this.enableAiSuggestions = true,
    this.allowDailyLogging = true,
  });
}

class SettingsNotifier extends StateNotifier<Settings> {
  SettingsNotifier() : super(Settings());

  void toggleNotifications(bool value) {
    state = Settings(
      allowNotifications: value,
      shareMoodData: state.shareMoodData,
      remindersEnabled: state.remindersEnabled,
    );
  }

  void toggleSharing(bool value) {
    state = Settings(
      allowNotifications: state.allowNotifications,
      shareMoodData: value,
      remindersEnabled: state.remindersEnabled,
      enableAiSuggestions: state.enableAiSuggestions,
      allowDailyLogging: state.allowDailyLogging,
    );
  }

  void toggleReminders(bool value) {
    state = Settings(
      allowNotifications: state.allowNotifications,
      shareMoodData: state.shareMoodData,
      remindersEnabled: value,
      enableAiSuggestions: state.enableAiSuggestions,
      allowDailyLogging: state.allowDailyLogging,
    );
  }

  void toggleAiSuggestions(bool value) {
    state = Settings(
      allowNotifications: state.allowNotifications,
      shareMoodData: state.shareMoodData,
      remindersEnabled: state.remindersEnabled,
      enableAiSuggestions: value,
      allowDailyLogging: state.allowDailyLogging,
    );
  }

  void toggleDailyLogging(bool value) {
    state = Settings(
      allowNotifications: state.allowNotifications,
      shareMoodData: state.shareMoodData,
      remindersEnabled: state.remindersEnabled,
      enableAiSuggestions: state.enableAiSuggestions,
      allowDailyLogging: value,
    );
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, Settings>(
  (ref) => SettingsNotifier(),
);
