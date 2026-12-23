## Resource Storage
[![pub package](https://img.shields.io/pub/v/resource_storage.svg)](https://pub.dev/packages/resource_storage)

Base classes to implement resource storage for [cached_resource](https://pub.dev/packages/cached_resource) package.

## Usage

Add `resource_storage` as a dependency in your pubspec.yaml file only if you implement
a custom storage. Otherwise use one of the ready storages:
[resource_storage_hive](https://pub.dev/packages/resource_storage_hive) or
[resource_storage_secure](https://pub.dev/packages/resource_storage_secure).

```yaml
dependencies:
  resource_storage: ^1.1.0
```

Requires Dart 3.8 or newer.

See [example](example/lib/example.dart) of a simple in-memory storage.

## Components

1. `ResourceStorage`: base class to implement resource storage.
2. `CacheEntry`: base class that holds cached value and store timestamp.
3. `ResourceStorageProvider`: interface for resource storage factory.
4. `StorageDecoder`: interface for persistent storage decoding.
5. `StorageExecutor`: interface for task executor that can be provided externally and its simple implementation `syncStorageExecutor`.
6. `TimestampProvider`: helper class to use in tests for mocking of timestamp.
7. `ResourceLogger`: base logger interface with default implementation.
8. `JsonStorageAdapter`: helper class for toJson/fromJson conversion using provided executor.

## Tests

Run unit tests of the package:

```shell
dart test
```

To check the package together with [cached_resource](https://pub.dev/packages/cached_resource)
on an emulator or a device, see the
[pre-release check](https://github.com/drstranges/cached_resource#pre-release-check).
