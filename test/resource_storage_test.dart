import 'dart:async';
import 'dart:convert';

import 'package:resource_storage/resource_storage.dart';
import 'package:test/test.dart';

class _User {
  const _User(this.id, this.name);

  factory _User.fromJson(dynamic json) =>
      _User(json['id'] as int, json['name'] as String);

  final int id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  @override
  bool operator ==(Object other) =>
      other is _User && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

class _NotEncodable {}

class _RecordingLogger implements ResourceLogger {
  final records = <(LoggerLevel, String, Object?)>[];

  @override
  void trace(
    LoggerLevel level,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    records.add((level, message, error));
  }
}

void main() {
  group('JsonStorageAdapter', () {
    test('encodes and decodes primitives with identity decoder', () async {
      for (final value in <Object?>[1, 1.5, 'text', true, null]) {
        final adapter = JsonStorageAdapter<Object?>(
          decode: (json) => json,
          executor: syncStorageExecutor,
        );
        final json = await adapter.encodeToJson(value);
        expect(await adapter.decodeFromJson(json), value);
      }
    });

    test('encodes model using toJson and decodes using decoder', () async {
      const adapter = JsonStorageAdapter<_User>(
        decode: _User.fromJson,
        executor: syncStorageExecutor,
      );
      final json = await adapter.encodeToJson(const _User(1, 'Jöhn ✓'));
      expect(json, '{"id":1,"name":"Jöhn ✓"}');
      expect(await adapter.decodeFromJson(json), const _User(1, 'Jöhn ✓'));
    });

    test('encodes and decodes list of models', () async {
      final adapter = JsonStorageAdapter<List<_User>>(
        decode: (json) => (json as List).map(_User.fromJson).toList(),
        executor: syncStorageExecutor,
      );
      const users = [_User(1, 'John'), _User(2, 'Jane')];
      final json = await adapter.encodeToJson(users);
      expect(await adapter.decodeFromJson(json), users);
    });

    test('supports asynchronous decoder', () async {
      final adapter = JsonStorageAdapter<_User>(
        decode: (json) async {
          await Future<void>.delayed(Duration.zero);
          return _User.fromJson(json);
        },
        executor: syncStorageExecutor,
      );
      expect(
        await adapter.decodeFromJson('{"id":1,"name":"John"}'),
        const _User(1, 'John'),
      );
    });

    test('runs encoding and decoding using executor', () async {
      var tasks = 0;
      FutureOr<T> executor<T>(FutureOr<T> Function() task) async {
        tasks++;
        await Future<void>.delayed(Duration.zero);
        return task();
      }

      final adapter = JsonStorageAdapter<int>(
        decode: (json) => json,
        executor: executor,
      );
      final json = await adapter.encodeToJson(5);
      expect(tasks, 1);
      expect(await adapter.decodeFromJson(json), 5);
      expect(tasks, 2);
    });

    test('logs and rethrows error of encoding', () async {
      final logger = _RecordingLogger();
      final adapter = JsonStorageAdapter<Object>(
        decode: (json) => json,
        executor: syncStorageExecutor,
        logger: logger,
      );
      await expectLater(
        adapter.encodeToJson(_NotEncodable()),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
      expect(logger.records.single.$1, LoggerLevel.error);
    });

    test('logs and rethrows error of malformed json', () async {
      final logger = _RecordingLogger();
      final adapter = JsonStorageAdapter<int>(
        decode: (json) => json,
        executor: syncStorageExecutor,
        logger: logger,
      );
      await expectLater(
        adapter.decodeFromJson('{not json'),
        throwsFormatException,
      );
      expect(logger.records.single.$1, LoggerLevel.error);
      expect(logger.records.single.$2, contains('jsonDecode'));
    });

    test('logs and rethrows error of decoder', () async {
      final logger = _RecordingLogger();
      final adapter = JsonStorageAdapter<_User>(
        decode: _User.fromJson,
        executor: syncStorageExecutor,
        logger: logger,
      );
      await expectLater(
        adapter.decodeFromJson('{"id":"wrong"}'),
        throwsA(isA<TypeError>()),
      );
      expect(logger.records.single.$2, contains('decoding stored value'));
    });

    test('logs and rethrows error of asynchronous decoder', () async {
      final logger = _RecordingLogger();
      final adapter = JsonStorageAdapter<int>(
        decode: (json) async => throw StateError('async error'),
        executor: syncStorageExecutor,
        logger: logger,
      );
      await expectLater(adapter.decodeFromJson('1'), throwsStateError);
      expect(logger.records.single.$2, contains('decoding stored value'));
      expect(logger.records.single.$3, isStateError);
    });

    test('works without logger', () async {
      final adapter = JsonStorageAdapter<int>(
        decode: (json) => json,
        executor: syncStorageExecutor,
      );
      await expectLater(adapter.decodeFromJson('oops'), throwsFormatException);
    });
  });

  group('TimestampProvider', () {
    test('returns current time in milliseconds by default', () {
      final before = DateTime.now().millisecondsSinceEpoch;
      final timestamp = const TimestampProvider().getTimestamp();
      final after = DateTime.now().millisecondsSinceEpoch;
      expect(timestamp, inInclusiveRange(before, after));
    });

    test('can be created from function', () {
      var now = 100;
      final provider = TimestampProvider.from(() => now);
      expect(provider.getTimestamp(), 100);
      now = 200;
      expect(provider.getTimestamp(), 200);
    });
  });

  test('CacheEntry holds value and store time', () {
    final entry = CacheEntry('value', storeTime: 123);
    expect(entry.value, 'value');
    expect(entry.storeTime, 123);
  });

  test('syncStorageExecutor returns result of the task', () async {
    expect(syncStorageExecutor(() => 1), 1);
    expect(await syncStorageExecutor(() async => 2), 2);
  });

  test('default logger does not throw', () {
    const logger = ResourceLogger();
    for (final level in LoggerLevel.values) {
      logger.trace(level, 'message', StateError('error'), StackTrace.current);
    }
  });
}
