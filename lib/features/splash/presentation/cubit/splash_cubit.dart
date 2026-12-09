import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'splash_state.dart';

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({this.duration = const Duration(seconds: 2)})
    : super(const SplashInitial());

  final Duration duration;
  Timer? _timer;

  /// Starts the splash timer. Later this is where app initialization
  /// (auth check, cached session, remote config) will run.
  void start() {
    _timer?.cancel();
    _timer = Timer(duration, () {
      if (!isClosed) emit(const SplashCompleted());
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
