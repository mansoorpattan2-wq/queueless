import 'package:drift/drift.dart';

QueryExecutor openPlatformConnection() {
  throw UnsupportedError(
    'No database connection is available for this platform.',
  );
}
