/// The day or month a chart groups [date] into.
DateTime chartBucketOf(DateTime date, {required bool monthly}) => monthly
    ? DateTime(date.year, date.month)
    : DateTime(date.year, date.month, date.day);

/// Every day or month touched by [start, end), including a partial last one.
///
/// Moves by calendar date: a day lasts 23 or 25 hours when clocks change.
List<DateTime> chartBuckets({
  required DateTime start,
  required DateTime end,
  required bool monthly,
}) {
  final buckets = <DateTime>[];
  var bucket = chartBucketOf(start, monthly: monthly);
  while (bucket.isBefore(end)) {
    buckets.add(bucket);
    bucket = monthly
        ? DateTime(bucket.year, bucket.month + 1)
        : DateTime(bucket.year, bucket.month, bucket.day + 1);
  }
  return buckets;
}
