import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:smart_student_planner_app/core/database/app_database.dart';
import 'package:smart_student_planner_app/core/database/planner_repository.dart';

void main() {
  late Directory directory;
  final repository = PlannerRepository.instance;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('student_planner_test_');
    await AppDatabase.instance.setDatabasePathForTesting(
      path.join(directory.path, 'planner.sqlite'),
    );
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    await directory.delete(recursive: true);
  });

  test('local auth, per-user records and database persistence work', () async {
    final userId = await repository.register(
      fullName: 'Taylor Student',
      email: 'taylor@example.test',
      password: 'a-strong-password',
    );
    final otherUserId = await repository.register(
      fullName: 'Jordan Student',
      email: 'jordan@example.test',
      password: 'another-strong-password',
    );

    expect(
      await repository.login('TAYLOR@example.test', 'a-strong-password'),
      isNotNull,
    );
    expect(
      await repository.login('taylor@example.test', 'wrong-password'),
      isNull,
    );

    final subjectId = await repository.save('subjects', userId, {
      'name': 'Biology',
      'created_at': DateTime.now().toIso8601String(),
    });
    final taskId = await repository.save('tasks', userId, {
      'title': 'Review cell structure',
      'subject_id': subjectId,
      'created_at': DateTime.now().toIso8601String(),
    });

    expect(await repository.count('tasks', otherUserId), 0);
    expect((await repository.list('tasks', userId)).single['id'], taskId);

    await repository.delete('subjects', userId, subjectId);
    expect(
      (await repository.list('tasks', userId)).single['subject_id'],
      isNull,
    );

    await AppDatabase.instance.close();
    expect(
      await repository.login('taylor@example.test', 'a-strong-password'),
      isNotNull,
    );
    expect(await repository.count('tasks', userId), 1);
  });

  test(
    'password changes and backup restore keep subject links intact',
    () async {
      final userId = await repository.register(
        fullName: 'Alex Planner',
        email: 'alex@example.test',
        password: 'a-strong-password',
      );
      final sourceSubjectId = await repository.save('subjects', userId, {
        'name': 'Chemistry',
        'created_at': DateTime.now().toIso8601String(),
      });
      await repository.save('tasks', userId, {
        'title': 'Prepare lab notes',
        'subject_id': sourceSubjectId,
        'created_at': DateTime.now().toIso8601String(),
      });
      final backup = await repository.exportData(userId);

      expect(
        await repository.changePassword(
          userId: userId,
          currentPassword: 'a-strong-password',
          newPassword: 'a-different-password',
        ),
        isTrue,
      );
      expect(
        await repository.login('alex@example.test', 'a-strong-password'),
        isNull,
      );
      expect(
        await repository.login('alex@example.test', 'a-different-password'),
        isNotNull,
      );

      await repository.importData(userId, backup);
      final subjects = await repository.list('subjects', userId);
      final tasks = await repository.list('tasks', userId);
      expect(subjects.single['name'], 'Chemistry');
      expect(tasks.single['subject_id'], subjects.single['id']);
    },
  );
}
