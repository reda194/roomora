import 'dart:async';

import 'package:equatable/equatable.dart';

/// What has been heard so far: finished phrases plus the one in progress.
class VoiceTranscript extends Equatable {
  const VoiceTranscript({this.phrases = const [], this.isFinal = false});

  /// Spoken phrases in order; the last one is still being spoken unless
  /// [isFinal].
  final List<String> phrases;
  final bool isFinal;

  /// Earlier phrases (shown faded, in quotes, on the Voice screen).
  List<String> get committed =>
      phrases.isEmpty ? const [] : phrases.sublist(0, phrases.length - 1);

  /// The phrase being spoken (shown bold with a caret).
  String get live => phrases.isEmpty ? '' : phrases.last;

  /// Everything heard, as one prompt.
  String get text => phrases.join(' ').trim();

  @override
  List<Object?> get props => [phrases, isFinal];
}

/// Speech-to-text source for AI Roomora Voice (Figma 1:11216).
abstract interface class VoiceInput {
  /// Starts listening; emits growing transcripts and closes when done.
  Stream<VoiceTranscript> listen();
}

/// Stand-in that "hears" a fixed request word by word — Figma's example
/// ("Stylish Sofas by Roomora", then "Budget-Friendly").
// TODO: back with on-device speech recognition (needs microphone and
// speech-recognition permissions in Info.plist / AndroidManifest).
class ScriptedVoiceInput implements VoiceInput {
  const ScriptedVoiceInput({
    this.phrases = const ['Stylish Sofas by Roomora', 'Budget-Friendly'],
    this.wordInterval = const Duration(milliseconds: 350),
  });

  final List<String> phrases;
  final Duration wordInterval;

  @override
  Stream<VoiceTranscript> listen() async* {
    final heard = <String>[];
    for (final phrase in phrases) {
      final words = phrase.split(' ');
      for (var i = 0; i < words.length; i++) {
        await Future<void>.delayed(wordInterval);
        final partial = words.sublist(0, i + 1).join(' ');
        yield VoiceTranscript(phrases: [...heard, partial]);
      }
      heard.add(phrase);
    }
    yield VoiceTranscript(phrases: heard, isFinal: true);
  }
}
