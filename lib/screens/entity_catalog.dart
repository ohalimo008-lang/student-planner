import 'package:flutter/material.dart';

enum FieldKind {
  text,
  multiline,
  date,
  dateTime,
  reminderDateTime,
  time,
  choice,
  subject,
  toggle,
  number,
}

class FormFieldSpec {
  const FormFieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.required = false,
    this.options = const [],
    this.initial,
  });

  final String key;
  final String label;
  final FieldKind kind;
  final bool required;
  final List<String> options;
  final Object? initial;
}

class EntitySpec {
  const EntitySpec({
    required this.table,
    required this.title,
    required this.icon,
    required this.fields,
    required this.titleKey,
    this.subtitleKeys = const [],
    this.searchKeys = const [],
    this.orderBy = 'created_at DESC',
    this.completionKey,
    this.favoriteKey,
  });

  final String table;
  final String title;
  final IconData icon;
  final List<FormFieldSpec> fields;
  final String titleKey;
  final List<String> subtitleKeys;
  final List<String> searchKeys;
  final String orderBy;
  final String? completionKey;
  final String? favoriteKey;
}

const plannerEntities = <String, EntitySpec>{
  'subjects': EntitySpec(
    table: 'subjects',
    title: 'Subjects',
    icon: Icons.menu_book_rounded,
    titleKey: 'name',
    subtitleKeys: ['teacher', 'description'],
    searchKeys: ['name', 'teacher', 'description'],
    fields: [
      FormFieldSpec('name', 'Subject name', required: true),
      FormFieldSpec('description', 'Description', kind: FieldKind.multiline),
      FormFieldSpec('teacher', 'Teacher'),
      FormFieldSpec(
        'color',
        'Color',
        kind: FieldKind.choice,
        options: ['Pink', 'Purple', 'Blue', 'Green', 'Orange'],
      ),
      FormFieldSpec(
        'icon',
        'Subject icon',
        kind: FieldKind.choice,
        options: ['Book', 'Science', 'Calculator', 'Language', 'Art'],
        initial: 'Book',
      ),
      FormFieldSpec(
        'progress',
        'Progress (0-100)',
        kind: FieldKind.number,
        initial: 0,
      ),
    ],
  ),
  'tasks': EntitySpec(
    table: 'tasks',
    title: 'Tasks',
    icon: Icons.check_circle_outline_rounded,
    titleKey: 'title',
    subtitleKeys: ['due_at', 'priority', 'category'],
    searchKeys: ['title', 'description', 'category'],
    orderBy: 'is_completed ASC, due_at ASC',
    completionKey: 'is_completed',
    fields: [
      FormFieldSpec('title', 'Task title', required: true),
      FormFieldSpec('description', 'Description', kind: FieldKind.multiline),
      FormFieldSpec('due_at', 'Due date & time', kind: FieldKind.dateTime),
      FormFieldSpec(
        'reminder_at',
        'Reminder date & time',
        kind: FieldKind.reminderDateTime,
      ),
      FormFieldSpec(
        'priority',
        'Priority',
        kind: FieldKind.choice,
        options: ['Low', 'Medium', 'High'],
        initial: 'Medium',
      ),
      FormFieldSpec('category', 'Category', initial: 'Study'),
      FormFieldSpec('subject_id', 'Subject', kind: FieldKind.subject),
    ],
  ),
  'assignments': EntitySpec(
    table: 'assignments',
    title: 'Assignments',
    icon: Icons.assignment_outlined,
    titleKey: 'title',
    subtitleKeys: ['deadline', 'priority', 'status'],
    searchKeys: ['title', 'description', 'submission_notes'],
    orderBy: 'deadline ASC',
    fields: [
      FormFieldSpec('title', 'Assignment title', required: true),
      FormFieldSpec('description', 'Description', kind: FieldKind.multiline),
      FormFieldSpec('deadline', 'Deadline', kind: FieldKind.dateTime),
      FormFieldSpec(
        'reminder_at',
        'Reminder date & time',
        kind: FieldKind.reminderDateTime,
      ),
      FormFieldSpec(
        'priority',
        'Priority',
        kind: FieldKind.choice,
        options: ['Low', 'Medium', 'High'],
        initial: 'Medium',
      ),
      FormFieldSpec(
        'status',
        'Status',
        kind: FieldKind.choice,
        options: ['Pending', 'In Progress', 'Completed'],
        initial: 'Pending',
      ),
      FormFieldSpec(
        'submission_notes',
        'Submission notes',
        kind: FieldKind.multiline,
      ),
      FormFieldSpec('subject_id', 'Subject', kind: FieldKind.subject),
    ],
  ),
  'exams': EntitySpec(
    table: 'exams',
    title: 'Exams',
    icon: Icons.school_outlined,
    titleKey: 'title',
    subtitleKeys: ['exam_at', 'location'],
    searchKeys: ['title', 'location', 'preparation_notes'],
    orderBy: 'exam_at ASC',
    fields: [
      FormFieldSpec('title', 'Exam title', required: true),
      FormFieldSpec('exam_at', 'Exam date & time', kind: FieldKind.dateTime),
      FormFieldSpec(
        'reminder_at',
        'Reminder date & time',
        kind: FieldKind.reminderDateTime,
      ),
      FormFieldSpec('location', 'Location'),
      FormFieldSpec(
        'preparation_notes',
        'Preparation notes',
        kind: FieldKind.multiline,
      ),
      FormFieldSpec('subject_id', 'Subject', kind: FieldKind.subject),
    ],
  ),
  'study_sessions': EntitySpec(
    table: 'study_sessions',
    title: 'Study schedule',
    icon: Icons.calendar_month_outlined,
    titleKey: 'title',
    subtitleKeys: ['weekday', 'start_time', 'end_time', 'location'],
    searchKeys: ['title', 'location'],
    orderBy: 'weekday ASC, start_time ASC',
    fields: [
      FormFieldSpec('title', 'Session title', required: true),
      FormFieldSpec(
        'weekday',
        'Day',
        kind: FieldKind.choice,
        options: [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ],
        initial: 'Monday',
      ),
      FormFieldSpec(
        'start_time',
        'Start time',
        kind: FieldKind.time,
        initial: '09:00',
      ),
      FormFieldSpec(
        'end_time',
        'End time',
        kind: FieldKind.time,
        initial: '10:00',
      ),
      FormFieldSpec('location', 'Location'),
      FormFieldSpec('subject_id', 'Subject', kind: FieldKind.subject),
      FormFieldSpec(
        'reminder_enabled',
        'Study reminder',
        kind: FieldKind.toggle,
        initial: false,
      ),
    ],
  ),
  'notes': EntitySpec(
    table: 'notes',
    title: 'Notes',
    icon: Icons.sticky_note_2_outlined,
    titleKey: 'title',
    subtitleKeys: ['category', 'updated_at'],
    searchKeys: ['title', 'content', 'category'],
    orderBy: 'is_favorite DESC, updated_at DESC',
    favoriteKey: 'is_favorite',
    fields: [
      FormFieldSpec('title', 'Note title', required: true),
      FormFieldSpec('content', 'Write your note...', kind: FieldKind.multiline),
      FormFieldSpec(
        'category',
        'Category',
        kind: FieldKind.choice,
        options: ['General', 'Lecture', 'Revision', 'Ideas'],
        initial: 'General',
      ),
    ],
  ),
};

IconData iconForEntity(String table) =>
    plannerEntities[table]?.icon ?? Icons.auto_awesome_outlined;
