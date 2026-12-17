import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/database/planner_repository.dart';
import '../core/services/reminder_service.dart';
import 'entity_catalog.dart';
import 'entity_page.dart';

typedef PlannerEntityOpener = void Function(
  String table, {
  DateTime? initialDate,
});

class PlannerShell extends StatefulWidget {
  const PlannerShell({
    required this.userId,
    required this.userName,
    required this.darkMode,
    required this.onThemeChanged,
    required this.onLogout,
    super.key,
  });

  final int userId;
  final String userName;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onLogout;

  @override
  State<PlannerShell> createState() => _PlannerShellState();
}

class _PlannerShellState extends State<PlannerShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  late String _userName = widget.userName;
  int _refreshToken = 0;

  void _changed() => setState(() => _refreshToken++);

  void _openEntity(String table, {DateTime? initialDate}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          userId: widget.userId,
          table: table,
          onChanged: _changed,
          initialDate: initialDate,
        ),
      ),
    );
  }

  void _openTool(String tool) {
    Widget page;
    switch (tool) {
      case 'timer':
        page = StudyTimerPage(userId: widget.userId);
        break;
      case 'analytics':
        page = AnalyticsPage(
          userId: widget.userId,
          refreshToken: _refreshToken,
        );
        break;
      case 'settings':
        page = SettingsPage(
          userId: widget.userId,
          darkMode: widget.darkMode,
          onThemeChanged: widget.onThemeChanged,
          onLogout: _logoutFromSettings,
          onDataChanged: _changed,
        );
        break;
      default:
        page = EntityPage(
          userId: widget.userId,
          table: 'study_sessions',
          onChanged: _changed,
        );
        break;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _logoutFromSettings() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        userId: widget.userId,
        userName: _userName,
        refreshToken: _refreshToken,
        onOpenEntity: _openEntity,
        onOpenTool: _openTool,
        openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      EntityPage(
        key: ValueKey('tasks-$_refreshToken'),
        userId: widget.userId,
        table: 'tasks',
        onChanged: _changed,
      ),
      CalendarPage(
        key: ValueKey('calendar-$_refreshToken'),
        userId: widget.userId,
        onOpenEntity: _openEntity,
        openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      EntityPage(
        key: ValueKey('notes-$_refreshToken'),
        userId: widget.userId,
        table: 'notes',
        onChanged: _changed,
      ),
      ProfilePage(
        userId: widget.userId,
        darkMode: widget.darkMode,
        onThemeChanged: widget.onThemeChanged,
        onLogout: widget.onLogout,
        onNameChanged: (value) => setState(() => _userName = value),
        onOpenSettings: () => _openTool('settings'),
        openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      ),
    ];
    return Scaffold(
      key: _scaffoldKey,
      body: IndexedStack(index: _selectedIndex, children: pages),
      drawer: _PlannerDrawer(
        userName: _userName,
        onOpenEntity: _openEntity,
        onOpenTool: _openTool,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.sticky_note_2_outlined),
            selectedIcon: Icon(Icons.sticky_note_2_rounded),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _PlannerDrawer extends StatelessWidget {
  const _PlannerDrawer({
    required this.userName,
    required this.onOpenEntity,
    required this.onOpenTool,
  });

  final String userName;
  final ValueChanged<String> onOpenEntity;
  final ValueChanged<String> onOpenTool;

  @override
  Widget build(BuildContext context) => NavigationDrawer(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 38, 20, 22),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 25,
              backgroundColor: Color(0xFFFCE7F3),
              child: Icon(Icons.auto_awesome, color: Color(0xFFBE185D)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Study planner',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(userName, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(28, 8, 16, 8),
        child: Text(
          'PLAN',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      _DrawerTile(
        icon: Icons.menu_book_outlined,
        label: 'Subjects',
        onTap: () => onOpenEntity('subjects'),
      ),
      _DrawerTile(
        icon: Icons.assignment_outlined,
        label: 'Assignments',
        onTap: () => onOpenEntity('assignments'),
      ),
      _DrawerTile(
        icon: Icons.school_outlined,
        label: 'Exams',
        onTap: () => onOpenEntity('exams'),
      ),
      _DrawerTile(
        icon: Icons.view_week_outlined,
        label: 'Study schedule',
        onTap: () => onOpenEntity('study_sessions'),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(28, 20, 16, 8),
        child: Text(
          'GROW',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      _DrawerTile(
        icon: Icons.timer_outlined,
        label: 'Study timer',
        onTap: () => onOpenTool('timer'),
      ),
      _DrawerTile(
        icon: Icons.insights_outlined,
        label: 'Progress & stats',
        onTap: () => onOpenTool('analytics'),
      ),
      _DrawerTile(
        icon: Icons.settings_outlined,
        label: 'Settings',
        onTap: () => onOpenTool('settings'),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(28, 20, 16, 8),
        child: Text(
          'All data is stored on this device',
          style: TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) => ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    ),
  );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    required this.userId,
    required this.userName,
    required this.refreshToken,
    required this.onOpenEntity,
    required this.onOpenTool,
    required this.openDrawer,
    super.key,
  });

  final int userId;
  final String userName;
  final int refreshToken;
  final PlannerEntityOpener onOpenEntity;
  final ValueChanged<String> onOpenTool;
  final VoidCallback openDrawer;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashboardData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _data = _load();
    }
  }

  Future<_DashboardData> _load() async {
    final repo = PlannerRepository.instance;
    final id = widget.userId;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final tasks = await repo.list('tasks', id, orderBy: 'due_at ASC');
    final subjects = await repo.count('subjects', id);
    final assignments = await repo.count(
      'assignments',
      id,
      where: "status != 'Completed'",
    );
    final exams = await repo.count(
      'exams',
      id,
      where: 'exam_at >= ?',
      args: [todayStart.toIso8601String()],
    );
    final todayTasks = tasks.where((row) {
      final due = DateTime.tryParse('${row['due_at']}');
      return due != null &&
          due.year == today.year &&
          due.month == today.month &&
          due.day == today.day;
    }).toList();
    final todayCompleted = todayTasks
        .where((row) => row['is_completed'] == 1)
        .length;
    final todayPending = todayTasks.length - todayCompleted;
    final studyMinutes = await repo.totalStudyMinutes(id, since: todayStart);
    final weekRows = await repo.list(
      'study_history',
      id,
      orderBy: 'completed_at ASC',
    );
    return _DashboardData(
      subjects: subjects,
      assignments: assignments,
      exams: exams,
      completed: todayCompleted,
      pending: todayPending,
      studyMinutes: studyMinutes,
      todayTasks: todayTasks.where((row) => row['is_completed'] == 0).toList(),
      weekRows: weekRows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: widget.openDrawer,
        ),
        title: const Text('My planner'),
        actions: [
          IconButton(
            tooltip: 'Study timer',
            onPressed: () => widget.onOpenTool('timer'),
            icon: const Icon(Icons.timer_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<_DashboardData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load planner: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => setState(() => _data = _load()),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 30),
              children: [
                _WelcomeCard(
                  name: widget.userName,
                  date:
                      '${_weekday(now.weekday)}, ${_month(now.month)} ${now.day}',
                  onTap: () => widget.onOpenTool('analytics'),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Subjects',
                        value: '${data.subjects}',
                        icon: Icons.menu_book_outlined,
                        tint: const Color(0xFFFCE7F3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        label: 'Assignments',
                        value: '${data.assignments}',
                        icon: Icons.assignment_outlined,
                        tint: const Color(0xFFEDE9FE),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        label: 'Upcoming exams',
                        value: '${data.exams}',
                        icon: Icons.school_outlined,
                        tint: const Color(0xFFDBEAFE),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Today’s focus',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${data.completed} done',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: const Color(0xFF16A34A)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: LinearProgressIndicator(
                                  minHeight: 9,
                                  value: data.completed + data.pending == 0
                                      ? 0
                                      : data.completed /
                                            (data.completed + data.pending),
                                  backgroundColor: const Color(0xFFFCE7F3),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${data.studyMinutes ~/ 60}h ${data.studyMinutes % 60}m studied',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${data.pending} tasks to go · keep your momentum',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionHeading(
                  title: 'Quick actions',
                  trailing: 'See progress',
                  onTap: () => widget.onOpenTool('analytics'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _QuickAction(
                      icon: Icons.add_task_rounded,
                      label: 'Add task',
                      onTap: () => widget.onOpenEntity('tasks'),
                    ),
                    _QuickAction(
                      icon: Icons.menu_book_outlined,
                      label: 'Subject',
                      onTap: () => widget.onOpenEntity('subjects'),
                    ),
                    _QuickAction(
                      icon: Icons.assignment_outlined,
                      label: 'Assignment',
                      onTap: () => widget.onOpenEntity('assignments'),
                    ),
                    _QuickAction(
                      icon: Icons.timer_outlined,
                      label: 'Study timer',
                      onTap: () => widget.onOpenTool('timer'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SectionHeading(
                  title: 'Today’s tasks',
                  trailing: 'View all',
                  onTap: () => widget.onOpenEntity('tasks'),
                ),
                const SizedBox(height: 8),
                if (data.todayTasks.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.celebration_outlined,
                            color: Color(0xFFEC4899),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'A clear day ahead. Add a task or take a well-earned break.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          IconButton(
                            onPressed: () => widget.onOpenEntity('tasks'),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...data.todayTasks
                      .take(4)
                      .map(
                        (task) => Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.radio_button_unchecked,
                              color: Color(0xFFEC4899),
                            ),
                            title: Text('${task['title']}'),
                            subtitle: Text('${task['priority']} priority'),
                            onTap: () => widget.onOpenEntity('tasks'),
                          ),
                        ),
                      ),
                const SizedBox(height: 20),
                _SectionHeading(
                  title: 'Your week',
                  trailing: 'Full stats',
                  onTap: () => widget.onOpenTool('analytics'),
                ),
                const SizedBox(height: 8),
                _WeeklyMiniChart(rows: data.weekRows),
                const SizedBox(height: 16),
                Card(
                  color: const Color(0xFFFFEEF7),
                  child: const Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          color: Color(0xFFBE185D),
                          size: 30,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Small steps every day add up to big achievements.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF831843),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.subjects,
    required this.assignments,
    required this.exams,
    required this.completed,
    required this.pending,
    required this.studyMinutes,
    required this.todayTasks,
    required this.weekRows,
  });
  final int subjects;
  final int assignments;
  final int exams;
  final int completed;
  final int pending;
  final int studyMinutes;
  final List<Map<String, Object?>> todayTasks;
  final List<Map<String, Object?>> weekRows;
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.name,
    required this.date,
    required this.onTap,
  });
  final String name;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(25),
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEC4899), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEC4899).withValues(alpha: .22),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(date, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text(
                  'Hey, ${name.split(' ').first}!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Ready to make today count?',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text(
                  'View your progress  →',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white70,
            size: 50,
          ),
        ],
      ),
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: tint,
            child: Icon(icon, size: 18, color: const Color(0xFFBE185D)),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.trailing,
    required this.onTap,
  });
  final String title;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      TextButton(onPressed: onTap, child: Text(trailing)),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 18, color: const Color(0xFFBE185D)),
    label: Text(label),
    onPressed: onTap,
    side: BorderSide.none,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
  );
}

class _WeeklyMiniChart extends StatelessWidget {
  const _WeeklyMiniChart({required this.rows});
  final List<Map<String, Object?>> rows;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final values = List<int>.filled(7, 0);
    for (final row in rows) {
      final date = DateTime.tryParse('${row['completed_at']}');
      if (date == null) continue;
      final day = DateTime(
        date.year,
        date.month,
        date.day,
      ).difference(start).inDays;
      if (day >= 0 && day < 7) values[day] += row['duration_minutes']! as int;
    }
    final maxMinutes = values.fold<int>(
      30,
      (max, value) => value > max ? value : max,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (index) {
            final today = DateTime.now().weekday - 1 == index;
            final height = (values[index] / maxMinutes * 78).clamp(6.0, 78.0);
            return Expanded(
              child: Column(
                children: [
                  Text(
                    values[index] == 0 ? '—' : '${values[index]}m',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: height,
                    width: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: today
                          ? const Color(0xFFEC4899)
                          : const Color(0xFFFBCFE8),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index],
                    style: TextStyle(
                      fontWeight: today ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({
    required this.userId,
    required this.onOpenEntity,
    required this.openDrawer,
    super.key,
  });
  final int userId;
  final PlannerEntityOpener onOpenEntity;
  final VoidCallback openDrawer;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _selected = DateTime.now();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Map<String, Object?>> _activities = [];
  bool _loading = true;
  String _view = 'Month';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final all = <Map<String, Object?>>[];
      for (final table in ['tasks', 'assignments', 'exams', 'study_sessions']) {
        all.addAll(
          (await PlannerRepository.instance.list(
            table,
            widget.userId,
          )).map((row) => {...row, '_table': table}),
        );
      }
      if (mounted) {
        setState(() {
          _activities = all;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load calendar: $error')),
        );
      }
    }
  }

  List<Map<String, Object?>> get _selectedActivities =>
      _activities.where((row) {
        if (row['_table'] == 'study_sessions') {
          return row['weekday'] == _selected.weekday;
        }
        final dateKey = switch (row['_table']) {
          'tasks' => 'due_at',
          'assignments' => 'deadline',
          _ => 'exam_at',
        };
        final date = DateTime.tryParse('${row[dateKey]}');
        return date != null &&
            date.year == _selected.year &&
            date.month == _selected.month &&
            date.day == _selected.day;
      }).toList();

  bool _hasActivity(DateTime day) => _activities.any((row) {
    if (row['_table'] == 'study_sessions') {
      return row['weekday'] == day.weekday;
    }
    final key = row['_table'] == 'tasks'
        ? 'due_at'
        : row['_table'] == 'assignments'
        ? 'deadline'
        : 'exam_at';
    final date = DateTime.tryParse('${row[key]}');
    return date != null &&
        date.year == day.year &&
        date.month == day.month &&
        date.day == day.day;
  });

  void _shiftSelection(int days) {
    setState(() {
      _selected = _selected.add(Duration(days: days));
      _month = DateTime(_selected.year, _selected.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday;
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final cells = ((firstWeekday - 1 + daysInMonth + 6) ~/ 7) * 7;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: widget.openDrawer,
        ),
        title: const Text('Calendar'),
        actions: [
          IconButton(
            tooltip: 'Add task',
            onPressed: () =>
                widget.onOpenEntity('tasks', initialDate: _selected),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Month', label: Text('Month')),
                ButtonSegment(value: 'Week', label: Text('Week')),
                ButtonSegment(value: 'Day', label: Text('Day')),
              ],
              selected: {_view},
              onSelectionChanged: (value) =>
                  setState(() => _view = value.first),
            ),
          ),
          if (_view != 'Month')
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () =>
                                _shiftSelection(_view == 'Week' ? -7 : -1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Text(
                              _view == 'Week'
                                  ? 'Week of ${_monthName(_selected.subtract(Duration(days: _selected.weekday - 1)).month)} ${_selected.subtract(Duration(days: _selected.weekday - 1)).day}'
                                  : '${_weekday(_selected.weekday)}, ${_monthName(_selected.month)} ${_selected.day}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                _shiftSelection(_view == 'Week' ? 7 : 1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      if (_view == 'Week')
                        Row(
                          children: List.generate(7, (index) {
                            final monday = _selected.subtract(
                              Duration(days: _selected.weekday - 1),
                            );
                            final day = monday.add(Duration(days: index));
                            final selected = DateUtils.isSameDay(
                              day,
                              _selected,
                            );
                            return Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _selected = day),
                                child: Column(
                                  children: [
                                    Text(
                                      const [
                                        'M',
                                        'T',
                                        'W',
                                        'T',
                                        'F',
                                        'S',
                                        'S',
                                      ][index],
                                    ),
                                    const SizedBox(height: 5),
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundColor: selected
                                          ? const Color(0xFFEC4899)
                                          : Colors.transparent,
                                      child: Text(
                                        '${day.day}',
                                        style: TextStyle(
                                          color: selected ? Colors.white : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (_view == 'Month')
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              _month = DateTime(_month.year, _month.month - 1);
                              if (_selected.month != _month.month ||
                                  _selected.year != _month.year) {
                                _selected = DateTime(
                                  _month.year,
                                  _month.month,
                                  1,
                                );
                              }
                            }),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Text(
                              '${_monthName(_month.month)} ${_month.year}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              _month = DateTime(_month.year, _month.month + 1);
                              _selected = DateTime(
                                _month.year,
                                _month.month,
                                1,
                              );
                            }),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      Row(
                        children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                            .map(
                              (label) => Expanded(
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Text(label),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisExtent: 42,
                            ),
                        itemCount: cells,
                        itemBuilder: (context, index) {
                          final dayNumber = index - firstWeekday + 2;
                          if (dayNumber < 1 || dayNumber > daysInMonth) {
                            return const SizedBox.shrink();
                          }
                          final date = DateTime(
                            _month.year,
                            _month.month,
                            dayNumber,
                          );
                          final selected = DateUtils.isSameDay(date, _selected);
                          final today = DateUtils.isSameDay(
                            date,
                            DateTime.now(),
                          );
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _selected = date),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFFEC4899)
                                        : null,
                                    shape: BoxShape.circle,
                                    border: today && !selected
                                        ? Border.all(
                                            color: const Color(0xFFEC4899),
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    '$dayNumber',
                                    style: TextStyle(
                                      color: selected ? Colors.white : null,
                                      fontWeight: selected || today
                                          ? FontWeight.bold
                                          : null,
                                    ),
                                  ),
                                ),
                                if (_hasActivity(date))
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEC4899),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 13, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_weekday(_selected.weekday)}, ${_monthName(_selected.month)} ${_selected.day}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Add event',
                  onSelected: (table) =>
                      widget.onOpenEntity(table, initialDate: _selected),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'tasks', child: Text('Add task')),
                    PopupMenuItem(
                      value: 'assignments',
                      child: Text('Add assignment'),
                    ),
                    PopupMenuItem(value: 'exams', child: Text('Add exam')),
                    PopupMenuItem(
                      value: 'study_sessions',
                      child: Text('Add study session'),
                    ),
                  ],
                  child: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _selectedActivities.isEmpty
                ? const _CalendarEmpty()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    children: _selectedActivities.map((row) {
                      final table = row['_table']! as String;
                      final subtitle = switch (table) {
                        'tasks' => 'Task',
                        'assignments' => 'Assignment',
                        'exams' => 'Exam',
                        'study_sessions' =>
                          '${row['start_time']}–${row['end_time']}'
                              '${row['location'] == null || row['location'] == '' ? '' : ' · ${row['location']}'}',
                        _ => table,
                      };
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            iconForEntity(table),
                            color: const Color(0xFFEC4899),
                          ),
                          title: Text('${row['title']}'),
                          subtitle: Text(subtitle),
                          onTap: () => widget.onOpenEntity(table),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CalendarEmpty extends StatelessWidget {
  const _CalendarEmpty();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.event_available_outlined,
          size: 40,
          color: Color(0xFFEC4899),
        ),
        const SizedBox(height: 8),
        const Text('Nothing scheduled for this day'),
        const Text('Use the + menu above to add an event'),
      ],
    ),
  );
}

class StudyTimerPage extends StatefulWidget {
  const StudyTimerPage({required this.userId, super.key});
  final int userId;

  @override
  State<StudyTimerPage> createState() => _StudyTimerPageState();
}

class _StudyTimerPageState extends State<StudyTimerPage> {
  Timer? _timer;
  int _studyMinutes = 25;
  int _shortBreak = 5;
  int _longBreak = 15;
  int _secondsRemaining = 25 * 60;
  int _completedSessions = 0;
  bool _running = false;
  String _mode = 'Study';
  int _todayMinutes = 0;
  List<Map<String, Object?>> _recentHistory = [];

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    try {
      final repo = PlannerRepository.instance;
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final minutes = await repo.totalStudyMinutes(
        widget.userId,
        since: startOfDay,
      );
      final settings = await Future.wait([
        repo.getSetting(widget.userId, 'timer_study_minutes'),
        repo.getSetting(widget.userId, 'timer_short_break_minutes'),
        repo.getSetting(widget.userId, 'timer_long_break_minutes'),
      ]);
      final history = await repo.list(
        'study_history',
        widget.userId,
        orderBy: 'completed_at ASC',
      );
      final sessionsToday = history.where((row) {
        final date = DateTime.tryParse('${row['completed_at']}');
        return row['session_type'] == 'Study' &&
            date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).length;
      final recent = history
          .where((row) => row['session_type'] == 'Study')
          .toList()
          .reversed
          .take(5)
          .toList();
      if (mounted) {
        setState(() {
          _todayMinutes = minutes;
          _completedSessions = sessionsToday;
          _recentHistory = recent;
          _studyMinutes = _validDuration(settings[0], 25);
          _shortBreak = _validDuration(settings[1], 5);
          _longBreak = _validDuration(settings[2], 15);
          if (!_running && _mode == 'Study') {
            _secondsRemaining = _studyMinutes * 60;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load study history: $error')),
        );
      }
    }
  }

  int _validDuration(String? value, int fallback) {
    final duration = int.tryParse(value ?? '');
    return duration == null || duration < 1 || duration > 180
        ? fallback
        : duration;
  }

  void _start() {
    if (_running) return;
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsRemaining <= 1) {
        _finishMode();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _finishMode() async {
    _timer?.cancel();
    final finished = _mode;
    if (finished == 'Study') {
      try {
        await PlannerRepository.instance.addStudyHistory(
          widget.userId,
          _studyMinutes,
        );
        _completedSessions++;
        await _loadToday();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Focus session complete. Lovely work!')),
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not save your completed session: $error'),
            ),
          );
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _mode = finished == 'Study'
          ? (_completedSessions % 4 == 0 ? 'Long break' : 'Short break')
          : 'Study';
      _secondsRemaining = _mode == 'Study'
          ? _studyMinutes * 60
          : _mode == 'Long break'
          ? _longBreak * 60
          : _shortBreak * 60;
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _secondsRemaining =
          (_mode == 'Study'
              ? _studyMinutes
              : _mode == 'Long break'
              ? _longBreak
              : _shortBreak) *
          60;
    });
  }

  Future<void> _customize() async {
    final study = TextEditingController(text: '$_studyMinutes');
    final short = TextEditingController(text: '$_shortBreak');
    final long = TextEditingController(text: '$_longBreak');
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<List<int>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Timer lengths'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DurationInput(label: 'Study minutes', controller: study),
              _DurationInput(label: 'Short break', controller: short),
              _DurationInput(label: 'Long break', controller: long),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final values = [
                study,
                short,
                long,
              ].map((c) => int.tryParse(c.text) ?? 0).toList();
              Navigator.pop(context, values);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    study.dispose();
    short.dispose();
    long.dispose();
    if (result != null && mounted) {
      _timer?.cancel();
      try {
        final repo = PlannerRepository.instance;
        await repo.setSetting(
          widget.userId,
          'timer_study_minutes',
          '${result[0]}',
        );
        await repo.setSetting(
          widget.userId,
          'timer_short_break_minutes',
          '${result[1]}',
        );
        await repo.setSetting(
          widget.userId,
          'timer_long_break_minutes',
          '${result[2]}',
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save timer settings: $error')),
          );
        }
        return;
      }
      setState(() {
        _studyMinutes = result[0];
        _shortBreak = result[1];
        _longBreak = result[2];
        _running = false;
        _secondsRemaining =
            (_mode == 'Study'
                ? _studyMinutes
                : _mode == 'Short break'
                ? _shortBreak
                : _longBreak) *
            60;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total =
        (_mode == 'Study'
            ? _studyMinutes
            : _mode == 'Long break'
            ? _longBreak
            : _shortBreak) *
        60;
    final progress = total == 0 ? 0.0 : 1 - _secondsRemaining / total;
    final time =
        '${(_secondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_secondsRemaining % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus timer'),
        actions: [
          IconButton(
            onPressed: _customize,
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Customize timer',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Study',
                label: Text('Focus'),
                icon: Icon(Icons.auto_awesome),
              ),
              ButtonSegment(
                value: 'Short break',
                label: Text('Short break'),
                icon: Icon(Icons.coffee_outlined),
              ),
              ButtonSegment(
                value: 'Long break',
                label: Text('Long break'),
                icon: Icon(Icons.self_improvement_outlined),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (values) {
              _timer?.cancel();
              setState(() {
                _running = false;
                _mode = values.first;
                _secondsRemaining =
                    (_mode == 'Study'
                        ? _studyMinutes
                        : _mode == 'Short break'
                        ? _shortBreak
                        : _longBreak) *
                    60;
              });
            },
          ),
          const SizedBox(height: 36),
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 13,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFFCE7F3),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _mode.toUpperCase(),
                        style: const TextStyle(
                          letterSpacing: 2,
                          color: Color(0xFFBE185D),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        time,
                        style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text('$_completedSessions sessions completed'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _running
                      ? () {
                          _timer?.cancel();
                          setState(() => _running = false);
                        }
                      : _start,
                  icon: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(_running ? 'Pause' : 'Start focus'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(58, 54),
                ),
                child: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFCE7F3),
                child: Icon(Icons.bolt_rounded, color: Color(0xFFBE185D)),
              ),
              title: const Text(
                'Study time today',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: Text(
                '${_todayMinutes ~/ 60}h ${_todayMinutes % 60}m',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (_recentHistory.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recent focus sessions',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    ..._recentHistory.map((row) {
                      final date = DateTime.tryParse('${row['completed_at']}');
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFFEC4899),
                        ),
                        title: Text('${row['duration_minutes']} min focus'),
                        trailing: Text(
                          date == null
                              ? ''
                              : '${date.month}/${date.day} ${TimeOfDay.fromDateTime(date).format(context)}',
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Stay focused for one small block at a time. Your completed focus sessions are saved to your study history.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DurationInput extends StatelessWidget {
  const _DurationInput({required this.label, required this.controller});
  final String label;
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        helperText: '1–180 minutes',
      ),
      validator: (value) {
        final minutes = int.tryParse(value ?? '');
        return minutes == null || minutes < 1 || minutes > 180
            ? 'Enter a value from 1 to 180'
            : null;
      },
    ),
  );
}

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({
    required this.userId,
    required this.refreshToken,
    super.key,
  });
  final int userId;
  final int refreshToken;
  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  late Future<_AnalyticsData> _data;
  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_AnalyticsData> _load() async {
    final repo = PlannerRepository.instance;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final rows = await repo.list(
      'study_history',
      widget.userId,
      orderBy: 'completed_at ASC',
    );
    final allTasks = await repo.count('tasks', widget.userId);
    final doneTasks = await repo.count(
      'tasks',
      widget.userId,
      where: 'is_completed = 1',
    );
    final allAssignments = await repo.count('assignments', widget.userId);
    final doneAssignments = await repo.count(
      'assignments',
      widget.userId,
      where: "status = 'Completed'",
    );
    final subjects = await repo.list(
      'subjects',
      widget.userId,
      orderBy: 'name',
    );
    final totalMinutes = rows.fold<int>(
      0,
      (sum, row) => sum + (row['duration_minutes']! as int),
    );
    final todayMinutes = await repo.totalStudyMinutes(
      widget.userId,
      since: start,
    );
    final weekMinutes = await repo.totalStudyMinutes(
      widget.userId,
      since: start.subtract(Duration(days: today.weekday - 1)),
    );
    final days = List<int>.filled(7, 0);
    final monday = start.subtract(Duration(days: today.weekday - 1));
    for (final row in rows) {
      final date = DateTime.tryParse('${row['completed_at']}');
      if (date == null) continue;
      final offset = DateTime(
        date.year,
        date.month,
        date.day,
      ).difference(monday).inDays;
      if (offset >= 0 && offset < 7) {
        days[offset] += row['duration_minutes']! as int;
      }
    }
    return _AnalyticsData(
      totalMinutes: totalMinutes,
      todayMinutes: todayMinutes,
      weekMinutes: weekMinutes,
      completedTasks: doneTasks,
      pendingTasks: allTasks - doneTasks,
      assignmentRate: allAssignments == 0
          ? 0
          : doneAssignments / allAssignments,
      subjects: subjects,
      week: days,
      productivity: allTasks == 0 ? 0 : doneTasks / allTasks,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your progress')),
    body: FutureBuilder<_AnalyticsData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not calculate progress: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Total study',
                    value: _hours(data.totalMinutes),
                    icon: Icons.timer_outlined,
                    tint: const Color(0xFFFCE7F3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    label: 'This week',
                    value: _hours(data.weekMinutes),
                    icon: Icons.date_range_outlined,
                    tint: const Color(0xFFEDE9FE),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    label: 'Today',
                    value: _hours(data.todayMinutes),
                    icon: Icons.today_outlined,
                    tint: const Color(0xFFDBEAFE),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Study activity this week',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _WeeklyMiniChart(
                      rows: List.generate(
                        7,
                        (index) => {
                          'completed_at': DateTime.now()
                              .subtract(
                                Duration(
                                  days: DateTime.now().weekday - 1 - index,
                                ),
                              )
                              .toIso8601String(),
                          'duration_minutes': data.week[index],
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Task completion',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: data.productivity,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(data.productivity * 100).round()}% complete · ${data.completedTasks} done · ${data.pendingTasks} remaining',
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Assignment completion',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: data.assignmentRate,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFF8B5CF6),
                    ),
                    const SizedBox(height: 8),
                    Text('${(data.assignmentRate * 100).round()}% completed'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Subject progress',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (data.subjects.isEmpty)
                      const Text(
                        'Add subjects and set their progress to see them here.',
                      )
                    else
                      ...data.subjects.map(
                        (subject) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text('${subject['name']}')),
                                  Text('${subject['progress']}%'),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: (subject['progress']! as int) / 100,
                                minHeight: 7,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _AnalyticsData {
  const _AnalyticsData({
    required this.totalMinutes,
    required this.todayMinutes,
    required this.weekMinutes,
    required this.completedTasks,
    required this.pendingTasks,
    required this.assignmentRate,
    required this.subjects,
    required this.week,
    required this.productivity,
  });
  final int totalMinutes;
  final int todayMinutes;
  final int weekMinutes;
  final int completedTasks;
  final int pendingTasks;
  final double assignmentRate;
  final List<Map<String, Object?>> subjects;
  final List<int> week;
  final double productivity;
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.userId,
    required this.darkMode,
    required this.onThemeChanged,
    required this.onLogout,
    required this.onDataChanged,
    super.key,
  });
  final int userId;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onLogout;
  final VoidCallback onDataChanged;

  Future<void> _export(BuildContext context) async {
    try {
      final data = await PlannerRepository.instance.exportData(userId);
      final json = const JsonEncoder.withIndent('  ').convert(data);
      if (context.mounted) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                utf8.encode(json),
                name: 'smart_student_planner_export.json',
                mimeType: 'application/json',
              ),
            ],
            text: 'Smart Student Planner backup',
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $error')));
      }
    }
  }

  Future<void> _import(BuildContext context) async {
    final input = TextEditingController();
    final json = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import planner backup'),
        content: TextField(
          controller: input,
          minLines: 5,
          maxLines: 9,
          decoration: const InputDecoration(
            hintText: 'Paste the contents of your planner JSON backup',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    input.dispose();
    if (!context.mounted || json == null || json.trim().isEmpty) {
      return;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace planner data?'),
        content: const Text(
          'Import replaces your current subjects, tasks, assignments, exams, notes and study history with the backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace and import'),
          ),
        ],
      ),
    );
    if (!context.mounted || replace != true) {
      return;
    }
    try {
      final decoded = jsonDecode(json);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Backup must be a JSON object.');
      }
      try {
        await ReminderService.syncUser(userId, enabled: false);
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Import canceled because existing reminders could not be cleared: $error',
              ),
            ),
          );
        }
        return;
      }
      await PlannerRepository.instance.importData(userId, decoded);
      onDataChanged();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Backup data imported.')));
      }
      final notificationsEnabled =
          await PlannerRepository.instance.getSetting(
            userId,
            'notifications_enabled',
          ) !=
          'false';
      try {
        await ReminderService.syncUser(userId, enabled: notificationsEnabled);
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Data imported, but reminders could not sync: $error',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Import failed: $error')));
      }
    }
  }

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all planner data?'),
        content: const Text(
          'All subjects, tasks, notes, schedules and study history on this account will be permanently removed. Your login remains.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear data'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ReminderService.syncUser(userId, enabled: false);
        await PlannerRepository.instance.clearUserData(userId);
        onDataChanged();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your planner data has been cleared.'),
            ),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not clear planner data: $error')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _NotificationPreferenceTile(userId: userId),
        const SizedBox(height: 12),
        _ThemePreferenceTile(
          darkMode: darkMode,
          onThemeChanged: onThemeChanged,
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: const Text('Export local data'),
                subtitle: const Text('Save a JSON backup on this device'),
                onTap: () => _export(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Import local data'),
                subtitle: const Text('Paste a planner JSON backup'),
                onTap: () => _import(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.delete_sweep_outlined,
                  color: Colors.red,
                ),
                title: const Text('Clear all local data'),
                onTap: () => _clear(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('About Smart Student Planner'),
                subtitle: Text(
                  'Version 1.0 · Offline-first student productivity',
                ),
              ),
              const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Your account and academic data are stored locally on this device. Local sign-in does not provide cloud account security.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: const Text('Log out'),
                onTap: onLogout,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ThemePreferenceTile extends StatefulWidget {
  const _ThemePreferenceTile({
    required this.darkMode,
    required this.onThemeChanged,
  });
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<_ThemePreferenceTile> createState() => _ThemePreferenceTileState();
}

class _ThemePreferenceTileState extends State<_ThemePreferenceTile> {
  late bool _darkMode = widget.darkMode;

  @override
  void didUpdateWidget(covariant _ThemePreferenceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _darkMode = widget.darkMode;
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: SwitchListTile(
      secondary: const Icon(Icons.dark_mode_outlined),
      title: const Text('Dark mode'),
      subtitle: const Text('Choose a comfortable look for your planner'),
      value: _darkMode,
      onChanged: (value) {
        setState(() => _darkMode = value);
        widget.onThemeChanged(value);
      },
    ),
  );
}

class _NotificationPreferenceTile extends StatefulWidget {
  const _NotificationPreferenceTile({required this.userId});
  final int userId;

  @override
  State<_NotificationPreferenceTile> createState() =>
      _NotificationPreferenceTileState();
}

class _NotificationPreferenceTileState
    extends State<_NotificationPreferenceTile> {
  bool _enabled = true;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await PlannerRepository.instance.getSetting(
        widget.userId,
        'notifications_enabled',
      );
      if (mounted) {
        setState(() {
          _enabled = value != 'false';
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _change(bool enabled) async {
    setState(() => _saving = true);
    try {
      if (enabled && !await ReminderService.requestPermission()) {
        throw StateError('Notification permission was not granted.');
      }
      await ReminderService.syncUser(widget.userId, enabled: enabled);
      await PlannerRepository.instance.setSetting(
        widget.userId,
        'notifications_enabled',
        enabled.toString(),
      );
      if (mounted) {
        setState(() => _enabled = enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? 'Reminders are enabled on this device.'
                  : 'Reminders have been disabled.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update reminders: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: SwitchListTile(
      title: const Text('Local reminders'),
      subtitle: Text(
        _error ?? 'Task, assignment, exam and weekly study-session alerts',
      ),
      value: _enabled,
      onChanged: _loading || _saving || _error != null ? null : _change,
      secondary: _saving
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.notifications_active_outlined),
    ),
  );
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.userId,
    required this.darkMode,
    required this.onThemeChanged,
    required this.onLogout,
    required this.onNameChanged,
    required this.onOpenSettings,
    required this.openDrawer,
    super.key,
  });
  final int userId;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onLogout;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onOpenSettings;
  final VoidCallback openDrawer;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, Object?>?> _user;
  @override
  void initState() {
    super.initState();
    _user = PlannerRepository.instance.user(widget.userId);
  }

  Future<void> _editProfile(Map<String, Object?> user) async {
    final name = TextEditingController(text: '${user['full_name']}');
    final email = TextEditingController(text: '${user['email']}');
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your name'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) =>
                    value == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())
                    ? 'Enter a valid email address'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, [name.text.trim(), email.text.trim()]);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    name.dispose();
    email.dispose();
    if (result == null) return;
    try {
      await PlannerRepository.instance.updateProfile(
        userId: widget.userId,
        fullName: result[0],
        email: result[1],
      );
      if (!mounted) return;
      widget.onNameChanged(result[0]);
      setState(() => _user = PlannerRepository.instance.user(widget.userId));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $error')),
        );
      }
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your current password'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: next,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (8+ characters)',
                ),
                validator: (value) => value == null || value.length < 8
                    ? 'Use at least 8 characters'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: (value) =>
                    value != next.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, [current.text, next.text]);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    current.dispose();
    next.dispose();
    confirm.dispose();
    if (result == null) return;
    final changed = await PlannerRepository.instance.changePassword(
      userId: widget.userId,
      currentPassword: result[0],
      newPassword: result[1],
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            changed ? 'Password updated.' : 'Current password is incorrect.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: widget.openDrawer,
      ),
      title: const Text('Your profile'),
    ),
    body: FutureBuilder<Map<String, Object?>?>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load your profile: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = snapshot.data;
        if (user == null) {
          return const Center(child: Text('Profile is unavailable.'));
        }
        final name = '${user['full_name']}';
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: const Color(0xFFFCE7F3),
                      child: Text(
                        name.isEmpty ? '?' : name.trim()[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 30,
                          color: Color(0xFFBE185D),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${user['email']}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Edit profile'),
                    onTap: () => _editProfile(user),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Change password'),
                    onTap: _changePassword,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Dark mode'),
                    value: widget.darkMode,
                    onChanged: widget.onThemeChanged,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('More settings'),
                    onTap: widget.onOpenSettings,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded),
                    title: const Text('Log out'),
                    onTap: widget.onLogout,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Accounts are device-local. Your login is not synced or secured by a cloud service.',
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    ),
  );
}

String _weekday(int day) => const [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][day - 1];
String _month(int month) => _monthName(month);
String _monthName(int month) => const [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
][month - 1];
String _hours(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';
