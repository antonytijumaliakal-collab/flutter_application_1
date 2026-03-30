import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class SentimentScore {
  final double positive;
  final double negative;
  final double neutral;
  final double compound;

  const SentimentScore({
    required this.positive,
    required this.negative,
    required this.neutral,
    required this.compound,
  });
}

/// Hybrid VADER sentiment engine with inline core lexicon + full asset lexicon.
class SentimentService {
  static const String _lexiconAssetPath = 'assets/vader_lexicon.json';
  static const double _cIncr = 0.733;
  static const double _nScalar = -0.74;

  static const Map<String, double> _coreLexicon = {
    'happy': 2.7,
    'glad': 2.1,
    'great': 3.1,
    'good': 1.9,
    'hopeful': 2.4,
    'proud': 2.2,
    'calm': 1.8,
    'better': 1.5,
    'sad': -2.6,
    'anxious': -2.1,
    'anxiety': -2.0,
    'depressed': -3.0,
    'angry': -2.7,
    'stressed': -2.2,
    'stress': -2.0,
    'tired': -1.2,
    'hopeless': -3.2,
    'craving': -1.1,
    'relapse': -2.8,
    'drink': -1.5,
    'alcohol': -1.4,
  };

  static const Map<String, double> _booster = {
    'very': 0.293,
    'really': 0.293,
    'extremely': 0.293,
    'super': 0.293,
    'incredibly': 0.293,
    'amazingly': 0.293,
    'slightly': -0.293,
    'kind of': -0.293,
    'sort of': -0.293,
  };

  static const Set<String> _negations = {
    'not',
    'never',
    'no',
    'hardly',
    'rarely',
    'dont',
    "don't",
    'isnt',
    "isn't",
    'wont',
    "won't",
    'cant',
    "can't",
  };

  static const Map<String, double> _idioms = {
    'the bomb': 3.0,
    'bad ass': 1.5,
    'the shit': 3.0,
    'kind of': -0.293,
    'sort of': -0.293,
    'piece of shit': -3.0,
  };

  static const Map<String, double> _emoji = {
    '😀': 2.0,
    '😃': 2.0,
    '😄': 2.0,
    '😁': 2.0,
    '🙂': 1.5,
    '😊': 1.5,
    '😢': -2.0,
    '😭': -2.5,
    '😡': -2.5,
    '😠': -2.0,
    '❤️': 2.5,
    '💔': -2.5,
    ':)': 1.5,
    ':-)': 1.5,
    ':(': -1.5,
    ':-(': -1.5,
  };

  final Map<String, double> _lexicon = Map<String, double>.from(_coreLexicon);
  bool _initialized = false;
  Future<void>? _initFuture;

  Future<void> init() {
    return _initFuture ??= _loadLexiconAsset();
  }

  Future<void> _loadLexiconAsset() async {
    if (_initialized) {
      return;
    }

    try {
      final raw = await rootBundle.loadString(_lexiconAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          final key = entry.key.trim().toLowerCase();
          final value = entry.value;
          if (key.isEmpty) {
            continue;
          }
          if (value is num) {
            _lexicon[key] = value.toDouble();
          }
        }
      } else if (decoded is Map) {
        for (final entry in decoded.entries) {
          final key = entry.key.toString().trim().toLowerCase();
          final value = entry.value;
          if (key.isEmpty) {
            continue;
          }
          if (value is num) {
            _lexicon[key] = value.toDouble();
          }
        }
      }
    } catch (_) {
      // Fall back to inline lexicon if asset loading fails.
    } finally {
      _initialized = true;
    }
  }

  SentimentScore analyze(String text) {
    if (!_initialized && _initFuture == null) {
      unawaited(init());
    }

    final words = _tokenizeWords(text);
    final emojiValences = _extractEmojiValences(text);
    if (words.isEmpty && emojiValences.isEmpty) {
      return const SentimentScore(
        positive: 0,
        negative: 0,
        neutral: 1,
        compound: 0,
      );
    }

    final isCapDiff = _hasCapDifferential(words);
    final units = <_SentimentUnit>[];

    var i = 0;
    while (i < words.length) {
      final idiomMatch = _matchIdiom(words, i);
      if (idiomMatch != null) {
        units.add(_SentimentUnit(index: i, valence: idiomMatch.valence));
        i += idiomMatch.length;
        continue;
      }

      final token = words[i];
      final lowered = token.toLowerCase();
      var valence = _lexicon[lowered] ?? 0.0;

      if (valence != 0) {
        if (isCapDiff && _isAllCaps(token)) {
          valence += valence > 0 ? _cIncr : -_cIncr;
        }

        valence += _scalarIncDec(words, i, valence, isCapDiff);
        valence = _applyNegation(words, i, valence);
      }

      units.add(_SentimentUnit(index: i, valence: valence));
      i++;
    }

    _applyButRule(units, words);

    final sentiments = <double>[
      ...units.map((u) => u.valence),
      ...emojiValences,
    ];

    if (sentiments.isEmpty) {
      return const SentimentScore(
        positive: 0,
        negative: 0,
        neutral: 1,
        compound: 0,
      );
    }

    final punctEmphasis = _punctuationEmphasis(text);
    var sumSentiment = sentiments.fold<double>(0.0, (a, b) => a + b);
    if (sumSentiment > 0) {
      sumSentiment += punctEmphasis;
    } else if (sumSentiment < 0) {
      sumSentiment -= punctEmphasis;
    }

    final compound = _normalize(sumSentiment);

    var posSum = 0.0;
    var negSum = 0.0;
    var neutralCount = 0;

    for (final score in sentiments) {
      if (score > 0) {
        posSum += score + 1;
      } else if (score < 0) {
        negSum += score - 1;
      } else {
        neutralCount++;
      }
    }

    if (posSum > negSum.abs()) {
      posSum += punctEmphasis;
    } else if (posSum < negSum.abs()) {
      negSum -= punctEmphasis;
    }

    final total = posSum + negSum.abs() + neutralCount;
    if (total <= 0) {
      return SentimentScore(
        positive: 0,
        negative: 0,
        neutral: 1,
        compound: compound.clamp(-1.0, 1.0),
      );
    }

    final positive = _clamp01((posSum / total).abs());
    final negative = _clamp01((negSum / total).abs());
    final neutral = _clamp01((neutralCount / total).abs());

    return SentimentScore(
      positive: positive,
      negative: negative,
      neutral: neutral,
      compound: compound.clamp(-1.0, 1.0),
    );
  }

  List<String> _tokenizeWords(String text) {
    final matches = RegExp(
      r"[A-Za-z0-9]+(?:'[A-Za-z0-9]+)?",
    ).allMatches(text).map((m) => m.group(0)!).toList();
    return matches;
  }

  _IdiomMatch? _matchIdiom(List<String> words, int start) {
    for (final length in const [3, 2]) {
      if (start + length > words.length) {
        continue;
      }
      final phrase = words
          .sublist(start, start + length)
          .map((w) => w.toLowerCase())
          .join(' ');
      final value = _idioms[phrase];
      if (value != null) {
        return _IdiomMatch(length: length, valence: value);
      }
    }
    return null;
  }

  double _scalarIncDec(
    List<String> words,
    int index,
    double valence,
    bool isCapDiff,
  ) {
    var scalar = 0.0;

    for (var distance = 1; distance <= 3; distance++) {
      final j = index - distance;
      if (j < 0) {
        break;
      }

      var s = 0.0;
      final prev = words[j].toLowerCase();

      if (_booster.containsKey(prev)) {
        s = _booster[prev] ?? 0.0;
      }

      if (distance >= 2 && j - 1 >= 0) {
        final bigram = '${words[j - 1].toLowerCase()} $prev';
        if (_booster.containsKey(bigram)) {
          s = _booster[bigram] ?? s;
        }
      }

      if (s == 0) {
        continue;
      }

      if (valence < 0) {
        s *= -1;
      }

      if (isCapDiff && _isAllCaps(words[j])) {
        s += valence > 0 ? _cIncr : -_cIncr;
      }

      if (distance == 2) {
        s *= 0.95;
      } else if (distance == 3) {
        s *= 0.9;
      }

      scalar += s;
    }

    return scalar;
  }

  double _applyNegation(List<String> words, int index, double valence) {
    for (var distance = 1; distance <= 3; distance++) {
      final j = index - distance;
      if (j < 0) {
        break;
      }

      final token = words[j].toLowerCase();
      if (_isNegated(token)) {
        return valence * _nScalar;
      }
    }

    return valence;
  }

  bool _isNegated(String token) {
    return _negations.contains(token) || token.endsWith("n't");
  }

  void _applyButRule(List<_SentimentUnit> units, List<String> words) {
    final butIndex = words.indexWhere((w) => w.toLowerCase() == 'but');
    if (butIndex == -1) {
      return;
    }

    for (final unit in units) {
      if (unit.index < butIndex) {
        unit.valence *= 0.5;
      } else if (unit.index > butIndex) {
        unit.valence *= 1.5;
      }
    }
  }

  List<double> _extractEmojiValences(String text) {
    final values = <double>[];
    for (final entry in _emoji.entries) {
      final count = _countOccurrences(text, entry.key);
      for (var i = 0; i < count; i++) {
        values.add(entry.value);
      }
    }
    return values;
  }

  int _countOccurrences(String text, String pattern) {
    if (pattern.isEmpty) {
      return 0;
    }

    var count = 0;
    var index = 0;
    while (true) {
      final found = text.indexOf(pattern, index);
      if (found == -1) {
        break;
      }
      count++;
      index = found + pattern.length;
    }
    return count;
  }

  double _punctuationEmphasis(String text) {
    final exclamCount = RegExp(r'!').allMatches(text).length;
    final qmCount = RegExp(r'\?').allMatches(text).length;

    final epAmplifier = min(exclamCount, 4) * 0.292;

    var qmAmplifier = 0.0;
    if (qmCount > 1) {
      if (qmCount <= 3) {
        qmAmplifier = qmCount * 0.18;
      } else {
        qmAmplifier = 0.96;
      }
    }

    return epAmplifier + qmAmplifier;
  }

  bool _hasCapDifferential(List<String> words) {
    if (words.isEmpty) {
      return false;
    }

    var allCapsCount = 0;
    for (final word in words) {
      if (_isAllCaps(word)) {
        allCapsCount++;
      }
    }
    return allCapsCount > 0 && allCapsCount < words.length;
  }

  bool _isAllCaps(String token) {
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(token);
    if (!hasLetter) {
      return false;
    }
    return token == token.toUpperCase();
  }

  double _normalize(double score, {double alpha = 15}) {
    return score / sqrt((score * score) + alpha);
  }

  double _clamp01(double value) {
    if (value < 0) {
      return 0;
    }
    if (value > 1) {
      return 1;
    }
    return value;
  }
}

class _IdiomMatch {
  final int length;
  final double valence;

  const _IdiomMatch({required this.length, required this.valence});
}

class _SentimentUnit {
  final int index;
  double valence;

  _SentimentUnit({required this.index, required this.valence});
}
