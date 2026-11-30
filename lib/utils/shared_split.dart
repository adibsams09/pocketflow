/// Result of splitting a bill equally.
///
/// Money is in sen, so RM100 / 3 people = 3333 sen each with 1 sen left
/// over. [extraCentPeople] people pay one extra sen so the shares always
/// add up to exactly the total.
class SplitResult {
  final int totalCents;
  final int participants;

  /// What most people pay (rounded down to the sen).
  final int baseShareCents;

  /// How many people pay one sen more than [baseShareCents].
  final int extraCentPeople;

  const SplitResult(this.totalCents, this.participants, this.baseShareCents, this.extraCentPeople);

  int get higherShareCents => baseShareCents + 1;
  bool get isEven => extraCentPeople == 0;
}

/// Minimum and maximum number of people, matching the database rule.
const int minParticipants = 2;
const int maxParticipants = 50;

/// Splits [totalCents] between [participants]. Returns null when the
/// input is not valid (fewer than 2 people, or less than 1 sen each).
SplitResult? splitEqually(int totalCents, int participants) {
  if (participants < minParticipants || participants > maxParticipants) return null;
  if (totalCents < participants) return null; // everyone must pay at least 1 sen
  final base = totalCents ~/ participants;
  final remainder = totalCents - base * participants;
  return SplitResult(totalCents, participants, base, remainder);
}
