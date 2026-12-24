import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/infra_theme.dart';
import '../../../../core/money/money.dart';
import '../../../../core/refresh/pull_to_refresh.dart';
import '../../../../data/repositories/infra_repository.dart';
import '../../../../shared/components/infra_components.dart';
import '../../../../shared/models/infra_models.dart';
import '../../domain/expense_calendar.dart';
import '../infra_forms.dart';

class ExpenseCalendarTab extends ConsumerStatefulWidget {
  const ExpenseCalendarTab({super.key, required this.project});
  final InfraProject project;

  @override
  ConsumerState<ExpenseCalendarTab> createState() => _ExpenseCalendarTabState();
}

class _ExpenseCalendarTabState extends ConsumerState<ExpenseCalendarTab> {
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), () {
      setState(_scheduleMidnight);
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = projectExpensesProvider(widget.project.id);
    final expenses = ref.watch(provider);
    final canAdd = ref.watch(currentOrgPermissionsProvider).canAddExpense;
    return expenses.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => ErrorStateView(
        message: 'Could not load the expense calendar.',
        onRetry: () => ref.invalidate(provider),
      ),
      data: (rows) => _CalendarView(
        calendar: ExpenseCalendar(widget.project, rows, DateTime.now()),
        onRefresh: () => ref.awaitRefresh(ref.refresh(provider.future)),
        onAdd: canAdd
            ? (day) => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ExpenseFormScreen(
                    project: widget.project,
                    initialDate: day,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

class _CalendarView extends StatefulWidget {
  const _CalendarView({
    required this.calendar,
    required this.onRefresh,
    required this.onAdd,
  });
  final ExpenseCalendar calendar;
  final RefreshCallback onRefresh;
  final ValueChanged<DateTime>? onAdd;

  @override
  State<_CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<_CalendarView> {
  ExpenseCalendar get calendar => widget.calendar;
  DateTime? _selected;
  DateTime get selected => _selected ?? calendar.last;
  static final _date = DateFormat('d MMM yyyy');
  static const _heading = TextStyle(fontWeight: FontWeight.w800, fontSize: 16);
  static const _amber = Color(0xFF974B09);

  @override
  void didUpdateWidget(_CalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (selected.isBefore(calendar.earliest) ||
        selected.isAfter(calendar.last)) {
      _selected = null;
    }
  }

  final _detailsKey = GlobalKey();

  void _select(DateTime date, {bool reveal = false}) {
    setState(() => _selected = date);
    if (!reveal) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _detailsKey.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: calendar.earliest,
      lastDate: calendar.last,
      helpText: 'Go to expense date',
    );
    if (mounted && date != null) _select(date);
  }

  Future<void> _review() async {
    final days = calendar.emptyDays;
    final day = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: [
            Text('Days without entries (${days.length})', style: _heading),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: Text(
                'Select a date to review it. Some days may have had no spending.',
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: days.length,
                itemBuilder: (context, i) {
                  final date = days[i];
                  return ListTile(
                    leading: const Icon(
                      Icons.remove_circle_outline,
                      color: _amber,
                    ),
                    title: Text(DateFormat('EEE, d MMM yyyy').format(date)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).pop(date),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && day != null && calendar.selectable(day)) {
      _select(day, reveal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (calendar.start.isAfter(calendar.end) && calendar.entries.isEmpty) {
      return Center(
        child: Text('Tracking starts on ${_date.format(calendar.start)}'),
      );
    }
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _summary(),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final month = _monthCard();
                    final details = _details();
                    if (constraints.maxWidth < 740) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [month, const SizedBox(height: 12), details],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: month),
                        const SizedBox(width: 16),
                        Expanded(child: details),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary() {
    final latest = calendar.latest;
    final missing = calendar.emptyDays.length;
    final total = calendar.recordedDays + missing;
    return Card(
      color: InfraColors.navy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: latest == null ? null : () => _select(latest),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Latest expense date',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          latest == null
                              ? 'No expenses yet'
                              : _date.format(latest),
                          style: const TextStyle(
                            color: InfraColors.gold,
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh expenses',
                  color: Colors.white,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: widget.onRefresh,
                ),
              ],
            ),
            if (total > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${_date.format(calendar.start)} – ${_date.format(calendar.end)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: calendar.recordedDays / total,
                borderRadius: BorderRadius.circular(4),
                color: InfraColors.green,
                backgroundColor: Colors.white24,
                semanticsLabel: 'Days with expenses',
              ),
              const SizedBox(height: 6),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                spacing: 6,
                children: [
                  Text(
                    '${calendar.recordedDays} of $total days recorded',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (missing > 0)
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFF392F23),
                        foregroundColor: const Color(0xFFFFD48A),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                      ),
                      onPressed: _review,
                      child: Text(
                        'Review $missing empty ${missing == 1 ? "day" : "days"} ›',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _monthCard() {
    final month = DateTime(selected.year, selected.month);
    final next = DateTime(month.year, month.month + 1);
    final offset = month.weekday - 1;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final days = List.generate(
      count,
      (i) => DateTime(month.year, month.month, i + 1),
    );
    final recorded = days.where(calendar.entries.containsKey).length;
    final empty = days
        .where((d) => calendar.inPeriod(d) && !calendar.entries.containsKey(d))
        .length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: calendar.earliest.isBefore(month)
                      ? () => _select(DateTime(month.year, month.month, 0))
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _pickDate,
                    child: Text(
                      DateFormat('MMMM yyyy').format(month),
                      style: _heading,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: next.isAfter(calendar.last)
                      ? null
                      : () => _select(next),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Table(
              children: [
                TableRow(
                  children: [
                    for (final label in const [
                      'Mo',
                      'Tu',
                      'We',
                      'Th',
                      'Fr',
                      'Sa',
                      'Su',
                    ])
                      Center(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: InfraColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                for (var week = -offset; week < count; week += 7)
                  TableRow(
                    children: [
                      for (var i = week; i < week + 7; i++)
                        if (i < 0 || i >= count)
                          const SizedBox.shrink()
                        else
                          _cell(days[i]),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _legend(
                  Icons.check_rounded,
                  InfraColors.green,
                  '$recorded recorded',
                ),
                _legend(Icons.remove_rounded, _amber, '$empty no entries'),
                if (calendar.selectable(calendar.today))
                  InkWell(
                    onTap: () => _select(calendar.today),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Text(
                        'Today',
                        style: TextStyle(
                          color: InfraColors.royalBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(IconData icon, Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ],
  );

  Widget _cell(DateTime day) {
    final enabled = calendar.selectable(day);
    final recorded = calendar.entries.containsKey(day);
    final active = day == selected;
    final accent = recorded ? InfraColors.green : _amber;
    final color = !enabled
        ? Colors.black38
        : active
        ? Colors.white
        : accent;
    final status = !enabled
        ? 'Outside tracking period'
        : recorded
        ? 'Recorded'
        : 'No entries';
    return Semantics(
      label: '${_date.format(day)}, $status',
      selected: active,
      button: true,
      enabled: enabled,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: !enabled
              ? Colors.transparent
              : active
              ? InfraColors.navy
              : recorded
              ? InfraColors.green.withValues(alpha: 0.12)
              : InfraColors.gold.withValues(alpha: 0.16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: day == calendar.today
                ? const BorderSide(color: InfraColors.royalBlue, width: 1.5)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: enabled ? () => _select(day, reveal: true) : null,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (enabled)
                      Icon(
                        recorded ? Icons.check_rounded : Icons.remove_rounded,
                        size: 14,
                        color: color,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _details() {
    final day = selected;
    final entries = calendar.entries[day] ?? const <ProjectExpense>[];
    final total = entries.fold<int>(0, (sum, e) => sum + e.amountPaise);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              DateFormat('EEEE, d MMM yyyy').format(day),
              key: widget.onAdd == null ? _detailsKey : null,
              style: _heading,
            ),
            const SizedBox(height: 4),
            if (!calendar.selectable(day))
              const Text('Outside the tracking period.')
            else ...[
              if (entries.isEmpty)
                const Text(
                  'No expenses recorded for this date.',
                  style: TextStyle(color: _amber),
                )
              else
                Text(
                  '${entries.length} ${entries.length == 1 ? "expense" : "expenses"}  •  ${Money.fromPaise(total).formatInr()}',
                  style: const TextStyle(
                    color: InfraColors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (widget.onAdd != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: _detailsKey,
                  onPressed: () => widget.onAdd!(day),
                  icon: const Icon(Icons.add),
                  label: Text(
                    'Add expense for ${DateFormat('d MMM').format(day)}',
                  ),
                ),
              ],
              for (final entry in entries) ...[
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.categoryLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Money.fromPaise(entry.amountPaise).formatInr(),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: InfraColors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
