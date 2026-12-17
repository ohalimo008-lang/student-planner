import 'package:flutter/material.dart';

import '../core/database/planner_repository.dart';
import '../core/services/reminder_service.dart';
import 'entity_catalog.dart';

class EntityPage extends StatefulWidget {
  const EntityPage({
    required this.userId,
    required this.table,
    this.onChanged,
    this.initialDate,
    super.key,
  });

  final int userId;
  final String table;
  final VoidCallback? onChanged;
  final DateTime? initialDate;

  @override
  State<EntityPage> createState() => _EntityPageState();
}

class _EntityPageState extends State<EntityPage> {
  final _repo = PlannerRepository.instance;
  final _search = TextEditingController();
  List<Map<String, Object?>> _rows = [];
  List<Map<String, Object?>> _subjects = [];
  Map<int, int> _assignmentCounts = {};
  bool _loading = true;
  String? _error;
  String _taskFilter = 'All';
  String _taskSort = 'Due date';

  EntitySpec get _spec => plannerEntities[widget.table]!;

  @override
  void initState() {
    super.initState();
    _search.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _search
      ..removeListener(_load)
      ..dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await _repo.list(
        widget.table,
        widget.userId,
        orderBy: widget.table == 'tasks' && _taskSort == 'Priority'
            ? "is_completed ASC, CASE priority WHEN 'High' THEN 0 WHEN 'Medium' THEN 1 ELSE 2 END"
            : _spec.orderBy,
        search: _search.text,
        searchColumns: _spec.searchKeys,
      );
      final subjects = widget.table == 'subjects'
          ? <Map<String, Object?>>[]
          : await _repo.list(
              'subjects',
              widget.userId,
              orderBy: 'name COLLATE NOCASE',
            );
      final assignmentCounts = <int, int>{};
      if (widget.table == 'subjects') {
        final assignments = await _repo.list('assignments', widget.userId);
        for (final assignment in assignments) {
          final subjectId = assignment['subject_id'];
          if (subjectId is int) {
            assignmentCounts.update(
              subjectId,
              (count) => count + 1,
              ifAbsent: () => 1,
            );
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _rows = result;
        _subjects = subjects;
        _assignmentCounts = assignmentCounts;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _edit([Map<String, Object?>? row]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EntityFormDialog(
        spec: _spec,
        userId: widget.userId,
        existing: row,
        subjects: _subjects,
        initialDate: widget.initialDate,
      ),
    );
    if (saved == true) {
      await _load();
      widget.onChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_singular(_spec.title)} saved')),
        );
      }
    }
  }

  Future<void> _delete(Map<String, Object?> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${_spec.title.toLowerCase()}?'),
        content: Text('“${row[_spec.titleKey]}” will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(widget.table, widget.userId, row['id']! as int);
      final hasReminder = widget.table == 'study_sessions'
          ? row['reminder_enabled'] == 1
          : row['reminder_at'] != null;
      String? reminderError;
      if (hasReminder &&
          [
            'tasks',
            'assignments',
            'exams',
            'study_sessions',
          ].contains(widget.table)) {
        try {
          await ReminderService.cancel(
            ReminderService.notificationId(
              widget.userId,
              row['id']! as int,
              widget.table,
            ),
          );
        } catch (error) {
          reminderError = error.toString();
        }
      }
      await _load();
      widget.onChanged?.call();
      if (reminderError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Item deleted, but its reminder could not be canceled: $reminderError',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete item: $error')),
        );
      }
    }
  }

  Future<void> _toggle(Map<String, Object?> row, String key) async {
    try {
      final values = <String, Object?>{key: row[key] == 1 ? 0 : 1};
      if (widget.table == 'notes') {
        values['updated_at'] = DateTime.now().toIso8601String();
      }
      await _repo.save(
        widget.table,
        widget.userId,
        values,
        id: row['id']! as int,
      );
      await _load();
      widget.onChanged?.call();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update item: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleRows = widget.table == 'tasks' && _taskFilter != 'All'
        ? _rows
              .where(
                (row) =>
                    row['is_completed'] == (_taskFilter == 'Completed' ? 1 : 0),
              )
              .toList()
        : _rows;
    return Scaffold(
      appBar: AppBar(
        title: Text(_spec.title),
        actions: [
          if (widget.table == 'tasks')
            PopupMenuButton<String>(
              initialValue: _taskFilter,
              onSelected: (value) => setState(() => _taskFilter = value),
              itemBuilder: (context) => ['All', 'Pending', 'Completed']
                  .map(
                    (value) => PopupMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              icon: const Icon(Icons.filter_list_rounded),
            ),
          if (widget.table == 'tasks')
            PopupMenuButton<String>(
              tooltip: 'Sort tasks',
              onSelected: (value) {
                setState(() => _taskSort = value);
                _load();
              },
              itemBuilder: (context) => ['Due date', 'Priority']
                  .map(
                    (value) => PopupMenuItem(
                      value: value,
                      child: Text(value == _taskSort ? '✓ $value' : value),
                    ),
                  )
                  .toList(),
              icon: const Icon(Icons.sort_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: Text('Add ${_spec.title.substring(0, _spec.title.length - 1)}'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search ${_spec.title.toLowerCase()}',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => _search.clear(),
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _ErrorState(message: _error!, onRetry: _load)
                : visibleRows.isEmpty
                ? _EmptyState(
                    icon: _spec.icon,
                    title: 'Nothing here yet',
                    message:
                        'Add your first ${_singular(_spec.title).toLowerCase()} to get organized.',
                    action: () => _edit(),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      itemCount: visibleRows.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final row = visibleRows[index];
                        return _buildCard(row);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, Object?> row) {
    final completed = row['is_completed'] == 1;
    final favorite = row['is_favorite'] == 1;
    final relatedId = row['subject_id'];
    final subject = relatedId == null
        ? null
        : _subjects.where((item) => item['id'] == relatedId).firstOrNull;
    final subtitles = <String>[];
    for (final key in _spec.subtitleKeys) {
      final value = row[key];
      if (value == null || value.toString().isEmpty) continue;
      if (key == 'weekday' && value is int) {
        subtitles.add(
          const [
            'Mon',
            'Tue',
            'Wed',
            'Thu',
            'Fri',
            'Sat',
            'Sun',
          ][value.clamp(1, 7) - 1],
        );
      } else {
        subtitles.add(_formatValue(key, value));
      }
    }
    if (subject != null) subtitles.insert(0, subject['name']! as String);
    if (widget.table == 'subjects') {
      subtitles.add('${_assignmentCounts[row['id']! as int] ?? 0} assignments');
    }
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: widget.table == 'tasks'
            ? Checkbox(
                value: completed,
                onChanged: (_) => _toggle(row, 'is_completed'),
                shape: const CircleBorder(),
              )
            : CircleAvatar(
                backgroundColor: widget.table == 'subjects'
                    ? _subjectColor(row['color']).withValues(alpha: .16)
                    : const Color(0xFFFCE7F3),
                child: Icon(
                  widget.table == 'subjects'
                      ? _subjectIcon('${row['icon']}')
                      : _spec.icon,
                  color: widget.table == 'subjects'
                      ? _subjectColor(row['color'])
                      : Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
              ),
        title: Text(
          row[_spec.titleKey]?.toString() ?? 'Untitled',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            decoration: completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: subtitles.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(subtitles.join('  ·  '), maxLines: 2),
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_spec.favoriteKey != null)
              IconButton(
                tooltip: favorite ? 'Remove favorite' : 'Add to favorites',
                onPressed: () => _toggle(row, 'is_favorite'),
                icon: Icon(
                  favorite ? Icons.favorite : Icons.favorite_border,
                  color: favorite ? Colors.pink : null,
                ),
              ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') _edit(row);
                if (value == 'delete') _delete(row);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
        onTap: () => _edit(row),
      ),
    );
  }
}

String _formatValue(String key, Object value) {
  final text = value.toString();
  if (key == 'priority') return '$text priority';
  if (key == 'progress') return '$text% complete';
  if (key == 'updated_at') {
    final date = DateTime.tryParse(text);
    return date == null ? text : 'Updated ${date.month}/${date.day}';
  }
  if (key.endsWith('_at') || key == 'deadline') {
    final date = DateTime.tryParse(text);
    if (date != null) {
      final days = DateUtils.dateOnly(date)
          .difference(DateUtils.dateOnly(DateTime.now()))
          .inDays;
      final countdown = days < 0
          ? 'Overdue by ${days.abs()}d'
          : days == 0
          ? 'Today'
          : 'in ${days}d';
      final time = date.hour == 0 && date.minute == 0
          ? ''
          : ' · ${date.hour % 12 == 0 ? 12 : date.hour % 12}:'
                '${date.minute.toString().padLeft(2, '0')} '
                '${date.hour < 12 ? 'AM' : 'PM'}';
      return '${date.month}/${date.day}/${date.year}$time · $countdown';
    }
  }
  return text;
}

class _EntityFormDialog extends StatefulWidget {
  const _EntityFormDialog({
    required this.spec,
    required this.userId,
    required this.subjects,
    this.initialDate,
    this.existing,
  });

  final EntitySpec spec;
  final int userId;
  final List<Map<String, Object?>> subjects;
  final DateTime? initialDate;
  final Map<String, Object?>? existing;

  @override
  State<_EntityFormDialog> createState() => _EntityFormDialogState();
}

class _EntityFormDialogState extends State<_EntityFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, Object?> _values = {};
  bool _saving = false;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    for (final field in widget.spec.fields) {
      final existing = widget.existing?[field.key];
      Object? value = existing ?? field.initial;
      if (existing == null &&
          widget.initialDate != null &&
          ['due_at', 'deadline', 'exam_at'].contains(field.key)) {
        final date = widget.initialDate!;
        value = DateTime(date.year, date.month, date.day, 9).toIso8601String();
      }
      if (field.key == 'color' && existing is String) {
        value = switch (existing) {
          '#8B5CF6' => 'Purple',
          '#3B82F6' => 'Blue',
          '#22C55E' => 'Green',
          '#F59E0B' => 'Orange',
          _ => 'Pink',
        };
      }
      if (field.key == 'icon') {
        value = switch (existing) {
          'science' => 'Science',
          'calculator' => 'Calculator',
          'language' => 'Language',
          'art' => 'Art',
          _ => field.initial,
        };
      }
      if (field.key == 'weekday' && existing is int) {
        value = _days[(existing - 1).clamp(0, 6)];
      }
      if (field.kind == FieldKind.toggle) {
        value = existing == 1 || field.initial == true;
      }
      _values[field.key] = value;
      if (field.kind == FieldKind.text ||
          field.kind == FieldKind.multiline ||
          field.kind == FieldKind.number) {
        _controllers[field.key] = TextEditingController(
          text: value?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.spec.table == 'study_sessions') {
      int minutes(String value) {
        final parts = value.split(':');
        if (parts.length != 2) return -1;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null) return -1;
        return hour * 60 + minute;
      }

      final start = minutes(_controllers['start_time']!.text);
      final end = minutes(_controllers['end_time']!.text);
      if (start < 0 || end <= start) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('End time must be after the start time.'),
          ),
        );
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final data = <String, Object?>{};
      for (final field in widget.spec.fields) {
        var value = _values[field.key];
        if (_controllers.containsKey(field.key) &&
            field.kind != FieldKind.reminderDateTime &&
            field.kind != FieldKind.dateTime) {
          value = _controllers[field.key]!.text.trim();
        }
        if (field.kind == FieldKind.number) value = int.tryParse('$value') ?? 0;
        if (field.kind == FieldKind.toggle) value = value == true ? 1 : 0;
        if (field.kind == FieldKind.subject) {
          value = value == null || value == '' ? null : int.tryParse('$value');
        }
        if (field.key == 'weekday') value = _days.indexOf('$value') + 1;
        if (field.key == 'color') {
          value = switch ('$value') {
            'Purple' => '#8B5CF6',
            'Blue' => '#3B82F6',
            'Green' => '#22C55E',
            'Orange' => '#F59E0B',
            _ => '#EC4899',
          };
        }
        if (field.key == 'icon') {
          value = switch ('$value') {
            'Science' => 'science',
            'Calculator' => 'calculator',
            'Language' => 'language',
            'Art' => 'art',
            _ => 'book',
          };
        }
        data[field.key] = value;
      }
      final now = DateTime.now().toIso8601String();
      if (widget.existing == null) {
        if (widget.spec.table == 'notes') data['created_at'] = now;
        if (widget.spec.table == 'subjects' ||
            widget.spec.table == 'tasks' ||
            widget.spec.table == 'assignments' ||
            widget.spec.table == 'exams' ||
            widget.spec.table == 'study_sessions') {
          data['created_at'] = now;
        }
        if (widget.spec.table == 'notes') data['updated_at'] = now;
      } else if (widget.spec.table == 'notes') {
        data['updated_at'] = now;
      }
      final savedId = await PlannerRepository.instance.save(
        widget.spec.table,
        widget.userId,
        data,
        id: widget.existing?['id'] as int?,
      );
      final recordId = widget.existing?['id'] as int? ?? savedId;
      try {
        final table = widget.spec.table;
        final notificationsEnabled =
            await PlannerRepository.instance.getSetting(
              widget.userId,
              'notifications_enabled',
            ) !=
            'false';
        if (!notificationsEnabled) {
          // Notifications disabled in settings; keep the reminder data for later.
        } else if (table == 'study_sessions') {
          final reminderId = ReminderService.notificationId(
            widget.userId,
            recordId,
            table,
          );
          if (data['reminder_enabled'] == 1) {
            await ReminderService.scheduleWeekly(
              id: reminderId,
              title: '${data['title']}',
              weekday: data['weekday']! as int,
              startTime: '${data['start_time']}',
              location: '${data['location'] ?? ''}',
            );
          } else if (widget.existing?['reminder_enabled'] == 1) {
            await ReminderService.cancel(reminderId);
          }
        } else if (['tasks', 'assignments', 'exams'].contains(table)) {
          final reminderId = ReminderService.notificationId(
            widget.userId,
            recordId,
            table,
          );
          final reminder = DateTime.tryParse('${data['reminder_at']}');
          if (reminder != null) {
            await ReminderService.schedule(
              id: reminderId,
              title: '${data['title']}',
              body:
                  'Your ${table == 'exams'
                      ? 'exam'
                      : table == 'assignments'
                      ? 'assignment'
                      : 'task'} reminder is due.',
              at: reminder,
            );
          } else if (widget.existing?['reminder_at'] != null) {
            await ReminderService.cancel(reminderId);
          }
        }
      } catch (error) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Reminder not scheduled'),
              content: Text(
                'Your item was saved, but its reminder could not be scheduled. Check notification permissions and try again.\n\n$error',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null
          ? 'Add ${widget.spec.title.substring(0, widget.spec.title.length - 1)}'
          : 'Edit ${widget.spec.title.substring(0, widget.spec.title.length - 1)}',
    ),
    content: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 72,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: widget.spec.fields.map(_buildField).toList(),
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save'),
      ),
    ],
  );

  Widget _buildField(FormFieldSpec field) {
    final initial = _values[field.key];
    Widget input;
    switch (field.kind) {
      case FieldKind.choice:
        final options = field.options;
        final selected = options.contains(initial) ? initial as String : null;
        input = DropdownButtonFormField<String>(
          initialValue: selected,
          decoration: InputDecoration(labelText: field.label),
          items: options
              .map(
                (value) => DropdownMenuItem(value: value, child: Text(value)),
              )
              .toList(),
          onChanged: (value) => setState(() => _values[field.key] = value),
          validator: field.required
              ? (value) =>
                    value == null ? 'Choose ${field.label.toLowerCase()}' : null
              : null,
        );
      case FieldKind.subject:
        final selected = _values[field.key] is int
            ? _values[field.key] as int
            : null;
        input = DropdownButtonFormField<int?>(
          initialValue: selected,
          decoration: InputDecoration(labelText: field.label),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('No subject'),
            ),
            ...widget.subjects.map(
              (subject) => DropdownMenuItem<int?>(
                value: subject['id']! as int,
                child: Text(subject['name']! as String),
              ),
            ),
          ],
          onChanged: (value) => setState(() => _values[field.key] = value),
        );
      case FieldKind.date:
        input = TextFormField(
          controller: _controllers.putIfAbsent(
            field.key,
            () => TextEditingController(
              text: initial?.toString().split('T').first ?? '',
            ),
          ),
          readOnly: true,
          decoration: InputDecoration(
            labelText: field.label,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          onTap: () async {
            final start =
                DateTime.tryParse(_controllers[field.key]!.text) ??
                DateTime.now();
            final result = await showDatePicker(
              context: context,
              initialDate: start,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (result != null) {
              _controllers[field.key]!.text =
                  '${result.year.toString().padLeft(4, '0')}-${result.month.toString().padLeft(2, '0')}-${result.day.toString().padLeft(2, '0')}';
            }
          },
        );
      case FieldKind.dateTime:
      case FieldKind.reminderDateTime:
        final dateTime = DateTime.tryParse('$initial');
        input = TextFormField(
          controller: _controllers.putIfAbsent(
            field.key,
            () => TextEditingController(
              text: dateTime == null
                  ? ''
                  : '${dateTime.year.toString().padLeft(4, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}',
            ),
          ),
          readOnly: true,
          decoration: InputDecoration(
            labelText: field.label,
            hintText: 'Optional',
            suffixIcon: IconButton(
              tooltip: 'Clear reminder',
              onPressed: () => setState(() {
                _values[field.key] = null;
                _controllers[field.key]!.clear();
              }),
              icon: const Icon(Icons.clear),
            ),
          ),
          onTap: () async {
            final picked =
                DateTime.tryParse('${_values[field.key]}') ??
                DateTime.now().add(const Duration(hours: 1));
            final minimum = DateTime.now().subtract(const Duration(days: 1));
            final current = picked.isBefore(minimum) ? DateTime.now() : picked;
            final date = await showDatePicker(
              context: context,
              initialDate: current,
              firstDate: DateTime.now().subtract(const Duration(days: 1)),
              lastDate: DateTime(2100),
            );
            if (date == null || !mounted) return;
            final time = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(current),
            );
            if (time == null) return;
            final selected = DateTime(
              date.year,
              date.month,
              date.day,
              time.hour,
              time.minute,
            );
            setState(() {
              _values[field.key] = selected.toIso8601String();
              _controllers[field.key]!.text =
                  '${selected.year.toString().padLeft(4, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')} ${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
            });
          },
        );
      case FieldKind.time:
        input = TextFormField(
          controller: _controllers.putIfAbsent(
            field.key,
            () => TextEditingController(text: initial?.toString() ?? '09:00'),
          ),
          readOnly: true,
          decoration: InputDecoration(
            labelText: field.label,
            suffixIcon: const Icon(Icons.access_time_rounded),
          ),
          onTap: () async {
            final parts = _controllers[field.key]!.text.split(':');
            final selected = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(
                hour: int.tryParse(parts.first) ?? 9,
                minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
              ),
            );
            if (selected != null) {
              _controllers[field.key]!.text =
                  '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
            }
          },
        );
      case FieldKind.toggle:
        input = SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          value: _values[field.key] == true,
          onChanged: (value) => setState(() => _values[field.key] = value),
        );
      case FieldKind.text:
      case FieldKind.multiline:
      case FieldKind.number:
        input = TextFormField(
          controller: _controllers[field.key],
          keyboardType: field.kind == FieldKind.number
              ? TextInputType.number
              : TextInputType.text,
          textCapitalization: TextCapitalization.sentences,
          minLines: field.kind == FieldKind.multiline ? 3 : 1,
          maxLines: field.kind == FieldKind.multiline ? 5 : 1,
          decoration: InputDecoration(labelText: field.label),
          validator: (value) {
            if (field.required && (value == null || value.trim().isEmpty)) {
              return '${field.label} is required';
            }
            if (field.kind == FieldKind.number &&
                value != null &&
                int.tryParse(value) == null) {
              return 'Enter a whole number';
            }
            if (field.key == 'progress' &&
                value != null &&
                (int.tryParse(value) == null ||
                    int.parse(value) < 0 ||
                    int.parse(value) > 100)) {
              return 'Enter a number from 0 to 100';
            }
            return null;
          },
        );
    }
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: input);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFFFCE7F3),
            child: Icon(icon, size: 30, color: const Color(0xFFBE185D)),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: action,
            icon: const Icon(Icons.add),
            label: const Text('Add new'),
          ),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

String _singular(String title) =>
    title.endsWith('s') ? title.substring(0, title.length - 1) : title;

IconData _subjectIcon(String icon) => switch (icon) {
  'science' => Icons.science_outlined,
  'calculator' => Icons.calculate_outlined,
  'language' => Icons.translate_rounded,
  'art' => Icons.palette_outlined,
  _ => Icons.menu_book_rounded,
};

Color _subjectColor(Object? value) {
  final hex = value?.toString().replaceFirst('#', '');
  final parsed = hex == null ? null : int.tryParse('FF$hex', radix: 16);
  return parsed == null ? const Color(0xFFEC4899) : Color(parsed);
}
