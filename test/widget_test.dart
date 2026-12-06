import 'package:drift/native.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queueless/core/database/app_database.dart';
import 'package:queueless/main.dart';
import 'package:queueless/providers/app_providers.dart';
import 'package:queueless/screens/create_request_screen.dart';
import 'package:queueless/screens/request_details_screen.dart';
import 'package:queueless/services/request_repository.dart';

void main() {
  testWidgets('QueueLess displays an empty queues state', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          connectivityProvider.overrideWith(
            (ref) => Stream.value([ConnectivityResult.none]),
          ),
          requestsProvider.overrideWith(
            (ref) => Stream.value(<QueueRequest>[]),
          ),
        ],
        child: const QueueLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('QueueLess'), findsOneWidget);
    expect(find.text('My queues'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('offline request details show no official token', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final id = await RequestRepository(database).create(
      serviceCategory: 'Hospital',
      location: 'City Care',
      customerName: 'Maya',
    );
    final request = await RequestRepository(database).getById(id);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          requestProvider.overrideWith(
            (ref, requestId) => Stream.value(requestId == id ? request : null),
          ),
        ],
        child: MaterialApp(home: RequestDetailsScreen(requestId: id)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not confirmed yet'), findsOneWidget);
    expect(
      find.text('Not confirmed yet — waiting for server acceptance.'),
      findsOneWidget,
    );
    expect(find.textContaining('Q-'), findsNothing);
  });

  testWidgets('create request displays the offline confirmation warning', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(home: CreateRequestScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('It is not a confirmed booking.'),
      findsOneWidget,
    );
  });

  testWidgets('form values survive restoration after an activity restart', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          restorationScopeId: 'queueless_test',
          home: CreateRequestScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Hospital');
    await tester.enterText(find.byType(TextFormField).at(1), 'City Care');
    await tester.enterText(find.byType(TextFormField).at(2), 'Demo Customer');
    await tester.pump();
    await tester.restartAndRestore();

    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller!
          .text,
      'Hospital',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!
          .text,
      'City Care',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(2))
          .controller!
          .text,
      'Demo Customer',
    );
  });

  testWidgets('back asks before discarding entered request fields', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CreateRequestScreen(),
                  ),
                ),
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Hospital');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Discard this request?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this request?'), findsNothing);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      'Hospital',
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open form'), findsOneWidget);
  });

  testWidgets('create form lays out on a narrow screen with keyboard inset', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          restorationScopeId: 'queueless_narrow_test',
          home: CreateRequestScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, -420));
    await tester.pumpAndSettle();
    final notesField = find.byKey(const Key('notes-field'));
    await tester.ensureVisible(notesField);
    await tester.tap(notesField);
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Save request'), findsOneWidget);
  });

  test('queue filter provider updates saved state selection', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(queueFilterProvider), QueueFilter.active);
    container.read(queueFilterProvider.notifier).select(QueueFilter.saved);
    expect(container.read(queueFilterProvider), QueueFilter.saved);
  });

  test('request search and sort providers update selectively', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(requestSearchProvider.notifier).setQuery('Hospital');
    container.read(requestSortProvider.notifier).select(RequestSort.location);

    expect(container.read(requestSearchProvider), 'Hospital');
    expect(container.read(requestSortProvider), RequestSort.location);
  });
}
