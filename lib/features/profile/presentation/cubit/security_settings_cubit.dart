import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Toggles on the Security tab (Figma 1:9967 / 1:10011).
class SecuritySettings extends Equatable {
  const SecuritySettings({
    this.faceId = true,
    this.rememberPassword = true,
    this.touchId = true,
  });

  final bool faceId;
  final bool rememberPassword;
  final bool touchId;

  SecuritySettings copyWith({
    bool? faceId,
    bool? rememberPassword,
    bool? touchId,
  }) => SecuritySettings(
    faceId: faceId ?? this.faceId,
    rememberPassword: rememberPassword ?? this.rememberPassword,
    touchId: touchId ?? this.touchId,
  );

  @override
  List<Object?> get props => [faceId, rememberPassword, touchId];
}

/// App-scoped so toggles survive leaving the screen. In-memory for now;
/// wire to platform biometrics / secure storage when auth is real.
class SecuritySettingsCubit extends Cubit<SecuritySettings> {
  SecuritySettingsCubit([super.initial = const SecuritySettings()]);

  void setFaceId(bool value) => emit(state.copyWith(faceId: value));
  void setRememberPassword(bool value) =>
      emit(state.copyWith(rememberPassword: value));
  void setTouchId(bool value) => emit(state.copyWith(touchId: value));
}
