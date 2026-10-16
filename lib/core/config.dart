/// Internal recommendation weights, NOT professional/CV points.
class RecommendationConfig {
  final double interest, need, novelty, resume, fatigue, success, rejection;
  final int dismissCooldownDays,
      paidDismissCooldownDays,
      minimumPaidSessions,
      minimumPaidDays,
      maxShowsPerDay;
  const RecommendationConfig({
    this.interest = 14,
    this.need = 48,
    this.novelty = 6,
    this.resume = 24,
    this.fatigue = 5,
    this.success = 6,
    this.rejection = 12,
    this.dismissCooldownDays = 2,
    this.paidDismissCooldownDays = 14,
    this.minimumPaidSessions = 3,
    this.minimumPaidDays = 2,
    this.maxShowsPerDay = 2,
  });
}
