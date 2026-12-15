import '../../../shared/models/infra_models.dart';

/// Expense dates are civil dates, not timestamps. Preserve their written day
/// even for UTC values, and advance by calendar day across DST boundaries.
DateTime expenseDay(DateTime date) => DateTime(date.year, date.month, date.day);

class ExpenseCalendar {
  ExpenseCalendar(
    InfraProject project,
    List<ProjectExpense> expenses,
    DateTime now,
  ) : today = expenseDay(now) {
    for (final expense in expenses) {
      final date = expense.expenseDate;
      if (expense.projectId != project.id ||
          expense.deletedAt != null ||
          date == null) {
        continue;
      }
      final day = expenseDay(date);
      if (day.isAfter(today)) continue;
      (entries[day] ??= []).add(expense);
      if (latest == null || day.isAfter(latest!)) latest = day;
      if (first == null || day.isBefore(first!)) first = day;
    }
    // A first entry must not erase earlier gaps on an undated project.
    // Imported expenses can also predate project creation.
    final created = project.createdAt?.toLocal();
    final fallback =
        first != null && (created == null || first!.isBefore(created))
        ? first
        : created;
    start = expenseDay(project.startDate ?? fallback ?? today);
    final closed = project.actualEndDate;
    end = closed != null && expenseDay(closed).isBefore(today)
        ? expenseDay(closed)
        : today;
    // Keep out-of-period transactions visible without inventing gaps before
    // the project started or after it closed.
    for (
      var day = end;
      !day.isBefore(start);
      day = DateTime(day.year, day.month, day.day - 1)
    ) {
      if (entries.containsKey(day)) {
        recordedDays++;
      } else {
        emptyDays.add(day);
      }
    }
  }

  final DateTime today;
  late final DateTime start;
  late final DateTime end;
  DateTime? first;
  DateTime? latest;
  final entries = <DateTime, List<ProjectExpense>>{};
  final emptyDays = <DateTime>[];
  int recordedDays = 0;

  bool inPeriod(DateTime day) => !day.isBefore(start) && !day.isAfter(end);
  bool selectable(DateTime day) => inPeriod(day) || entries.containsKey(day);
  DateTime get earliest =>
      first != null && first!.isBefore(start) ? first! : start;
  DateTime get last => latest != null && latest!.isAfter(end) ? latest! : end;
}
