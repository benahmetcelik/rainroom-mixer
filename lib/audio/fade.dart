import 'dart:math';

/// Equal-power fade-out gain: 1.0 until [fadeSeconds] remain, then cos curve down to 0 at the end.
double fadeGain(double remainingSeconds, double fadeSeconds) {
  if (fadeSeconds <= 0) return remainingSeconds > 0 ? 1.0 : 0.0;
  if (remainingSeconds >= fadeSeconds) return 1.0;
  if (remainingSeconds <= 0) return 0.0;
  return cos((1 - remainingSeconds / fadeSeconds) * pi / 2);
}
