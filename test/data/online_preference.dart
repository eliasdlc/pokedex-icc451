import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/error/failures.dart';
import 'package:pokedex/features/pokedex/data/local/pokedex_local_data_source.dart';
import 'package:pokedex/features/pokedex/data/mappers/record_hashes.dart';
import 'package:pokedex/features/pokedex/data/remote/dtos.dart';
import 'package:pokedex/features/pokedex/data/sync/sync_engine.dart';
import 'package:pokedex/features/pokedex/presentation/detail/detail_providers.dart';

import '../support/fakes.dart';
import '../support/test_app.dart';

/// La API dejó de entregar el detalle de algunos ids (forma retirada, dato roto).
class _BrokenDetails extends FakeRemote {
  _BrokenDetails(super.total);
  final broken = <int>{};

  @override
  Future<PokemonDetailDto> fetchDetail(int id) {
    if (broken.contains(id)) {
      calls.add('detail:$id');
      throw InvalidDataFailure('Detalle de $id no disponible');
    }
    return super.fetchDetail(id);
  }
}

void main() {
  late AppDatabase db;
  late PokedexLocalDataSource local;
  late _BrokenDetails remote;
  late FakeConnectivity connectivity;
  late SyncEngine engine;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    local = PokedexLocalDataSource(db);
    remote = _BrokenDetails(40);
    connectivity = FakeConnectivity(ServiceAvailability.online, remote: remote);
    engine = SyncEngine(
      remote: remote,
      local: local,
      connectivity: connectivity,
      images: FakeImages(),
      sleep: (_) async {},
    );
  });

  tearDown(() async {
    await engine.dispose();
    await db.close();
  });

  Future<void> ageDetail(int id, Duration age) =>
      (db.update(
        db.syncMeta,
      )..where((m) => m.resource.equals(detailResource(id)))).write(
        SyncMetaCompanion(lastSyncedAt: Value(DateTime.now().subtract(age))),
      );

  group('preferencia en línea al abrir una ficha', () {
    test('con servicio, una copia de hace dos horas se revalida', () async {
      await engine.refresh();
      await engine.ensureDetail(1);
      await ageDetail(1, const Duration(hours: 2));
      remote.calls.clear();
      await engine.ensureDetail(1);
      expect(remote.calls, contains('detail:1'));
    });

    test('recién bajada no se vuelve a pedir', () async {
      await engine.refresh();
      await engine.ensureDetail(1);
      remote.calls.clear();
      await engine.ensureDetail(1);
      expect(remote.calls, isEmpty);
    });

    test('sin servicio se muestra la copia vieja y no se pide nada', () async {
      await engine.refresh();
      await engine.ensureDetail(1);
      await ageDetail(1, const Duration(days: 30));
      connectivity.availability = ServiceAvailability.offline;
      remote.calls.clear();
      await engine.ensureDetail(1);
      expect(remote.calls, isEmpty);
      expect((await local.pokemonById(1))!.hasDetail, isTrue);
    });
  });

  test(
    'un detalle que la API ya no entrega no tumba la sincronización',
    () async {
      await engine.refresh();
      await engine.ensureDetail(5);
      await local.recordFailure(detailResource(5), 'fallo anterior');
      remote.broken.add(5);
      final before = engine.state.lastSyncedAt;
      await engine.refresh();
      expect(engine.state.lastError, isNull);
      expect(engine.state.lastSyncedAt, isNot(before));
      expect((await local.meta(detailResource(5)))!.status, 'error');
    },
  );

  test(
    'guardar imágenes sin ningún archivo nuevo no rompe la escritura',
    () async {
      await engine.refresh();
      await expectLater(
        local.setImageFiles({1: (sprite: null, artwork: null)}),
        completes,
      );
    },
  );

  test('una ficha abierta sin servicio se descarga sola al volver', () async {
    final app = testOverrides(
      total: 10,
      availability: ServiceAvailability.offline,
    );
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.db.close();
    });
    final sub = container.listen(detailProvider(3), (_, _) {});
    addTearDown(sub.close);
    container.listen(availabilityProvider, (_, _) {});
    await pumpEventQueue();
    expect(app.remote.calls, isNot(contains('detail:3')));

    app.connectivity.availability = ServiceAvailability.online;
    await pumpEventQueue(times: 50);
    expect(app.remote.calls, contains('detail:3'));
  });
}
