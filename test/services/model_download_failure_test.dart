import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:diktafon/services/providers/model_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final task = DownloadTask(url: 'https://example.invalid/model');
  test('successful HTTP status does not hide a later transfer error', () {
    final interrupted = TaskStatusUpdate(
      task,
      TaskStatus.failed,
      TaskConnectionException('connection closed'),
      null,
      null,
      200,
    );
    final invalidCheckpoint = TaskStatusUpdate(
      task,
      TaskStatus.failed,
      TaskResumeException('checkpoint could not be opened'),
      null,
      null,
      206,
    );
    expect(ModelDownloadFailure.fromUpdate(interrupted).code, 'NETWORK');
    expect(ModelDownloadFailure.fromUpdate(invalidCheckpoint).code, 'RESUME');
  });

  test(
    'keeps actionable diagnostics for failures before and after transfer',
    () {
      expect(
        ModelDownloadFailure.codeFor(
          const InsufficientModelStorage(requiredBytes: 96, availableBytes: 64),
        ),
        'STORAGE_SPACE',
      );
      expect(
        ModelDownloadFailure.codeFor(const ModelNotificationPermissionDenied()),
        'NOTIFICATIONS_REQUIRED',
      );
      expect(
        ModelDownloadFailure.codeFor(
          const FileSystemException('cannot move file', '/private/model/path'),
        ),
        'STORAGE_IO',
      );
      expect(
        ModelDownloadFailure.fromUpdate(
          TaskStatusUpdate(task, TaskStatus.notFound),
        ).code,
        'HTTP 404',
      );
    },
  );

  test('safe download diagnostics retain HTTP code, never URLs or bodies', () {
    final update = TaskStatusUpdate(
      task,
      TaskStatus.failed,
      TaskHttpException('secret signed URL / sensitive response', 403),
    );
    expect(ModelDownloadFailure.fromUpdate(update).code, 'HTTP 403');
    final network = TaskStatusUpdate(
      task,
      TaskStatus.failed,
      TaskConnectionException('https://secret.invalid/token'),
    );
    expect(ModelDownloadFailure.fromUpdate(network).code, 'NETWORK');
    final disk = TaskStatusUpdate(
      task,
      TaskStatus.failed,
      TaskFileSystemException('/private/model/path'),
    );
    expect(ModelDownloadFailure.fromUpdate(disk).code, 'STORAGE_IO');
  });
}
