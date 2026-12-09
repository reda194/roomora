import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A selectable app language.
class AppLanguage extends Equatable {
  const AppLanguage(this.code, this.name);

  /// BCP-47 tag, e.g. "en-GB".
  final String code;
  final String name;

  /// Figma "Suggested Languages" (Language 1:9905).
  static const suggested = [
    AppLanguage('en-GB', 'English (UK)'),
    AppLanguage('en', 'English'),
    AppLanguage('id', 'Bahasa Indonesia'),
  ];

  /// Figma "Other Languages". Figma's "Chineses" and "Finland" are shown as
  /// "Chinese" and "Finnish".
  static const others = [
    AppLanguage('zh', 'Chinese'),
    AppLanguage('hr', 'Croatian'),
    AppLanguage('cs', 'Czech'),
    AppLanguage('da', 'Danish'),
    AppLanguage('fil', 'Filipino'),
    AppLanguage('fi', 'Finnish'),
  ];

  /// Selected in Figma.
  static const defaultCode = 'en-GB';

  @override
  List<Object?> get props => [code];
}

/// App-scoped selected language code. The UI isn't localized yet, so this
/// only records the choice (wire to `MaterialApp.locale` once strings are
/// translated).
class LanguageCubit extends Cubit<String> {
  LanguageCubit([super.initial = AppLanguage.defaultCode]);

  void select(String code) => emit(code);
}
