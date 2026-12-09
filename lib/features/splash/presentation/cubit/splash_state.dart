part of 'splash_cubit.dart';

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => [];
}

final class SplashInitial extends SplashState {
  const SplashInitial();
}

/// Splash finished; the UI should navigate to the next screen.
final class SplashCompleted extends SplashState {
  const SplashCompleted();
}
