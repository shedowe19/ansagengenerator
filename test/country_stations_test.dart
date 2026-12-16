import 'dart:convert';
import 'dart:io';

import 'package:ansagengenerator/core/station_search.dart';
import 'package:ansagengenerator/data/station_search_worker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const assets = 'source-android/app/src/main/assets';

  Future<StationSearchIndex> loadIndex() async {
    Future<List<dynamic>> readList(String name) async =>
        jsonDecode(await File('$assets/$name').readAsString()) as List<dynamic>;

    List<StationEntry> entries(List<dynamic> rows) => rows
        .whereType<Map>()
        .map((row) => StationEntry.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);

    final db = entries(await readList('stations.json'));
    final oebb = entries(await readList('oebb_stations.json'));
    final sbb = entries(await readList('sbb_stations.json'));
    final ril = (await readList('ril100.json'))
        .whereType<Map>()
        .map((row) => RilEntry.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);

    expect(db, hasLength(7178));
    expect(oebb, hasLength(1055));
    expect(sbb, hasLength(5164));
    expect(
      ril.where((entry) => entry.network == StationNetwork.oebb),
      hasLength(431),
    );
    expect(
      ril.where((entry) => entry.network == StationNetwork.sbb),
      hasLength(352),
    );
    expect(
      ril.where((entry) => entry.network == StationNetwork.db),
      hasLength(24223 - 431 - 352),
    );

    return StationSearchIndex(
      stations: <StationEntry>[...db, ...oebb, ...sbb],
      rilEntries: ril,
    );
  }

  test(
    'ÖBB station search is isolated and resolves BST codes plus clips',
    () async {
      final index = await loadIndex();

      final salzburg = index.search(
        'Salzburg Hbf',
        network: StationNetwork.oebb,
      );
      expect(salzburg, isNotEmpty);
      expect(salzburg.first.title, 'Salzburg Hbf');
      expect(salzburg.first.subtitle, contains('ÖBB'));
      expect(salzburg.first.subtitle, contains('BST Sb'));
      expect(salzburg.first.filepath, '8100002.wav');
      expect(salzburg.first.hasAudio, isTrue);

      final byCode = index.search('Abf H1', network: StationNetwork.oebb);
      expect(byCode.first.title, 'Abfaltersbach');
      expect(byCode.first.filepath, isEmpty);
      expect(byCode.first.detail, contains('BST-ID 5517155'));

      final ril = index.search('XASB', network: StationNetwork.oebb);
      expect(ril.first.title, 'Salzburg Hbf');
      expect(ril.first.subtitle, 'RIL-100 XASB · ÖBB');
      expect(ril.first.filepath, '8100002.wav');

      expect(
        index.search('Abfaltersbach', network: StationNetwork.db),
        isEmpty,
      );
      expect(index.search('XASB', network: StationNetwork.db), isEmpty);
      expect(
        index.resolveFile('Salzburg Hbf', '', network: StationNetwork.oebb),
        '8100002.wav',
      );
      expect(
        index.resolveFile('Abfaltersbach', '', network: StationNetwork.oebb),
        isEmpty,
      );
    },
  );

  test(
    'SBB DIDOK search includes abbreviations, numbers and mapped clips',
    () async {
      final index = await loadIndex();

      final aarau = index.search('Aarau', network: StationNetwork.sbb);
      expect(aarau, isNotEmpty);
      expect(aarau.first.title, 'Aarau');
      expect(aarau.first.subtitle, 'SBB · DIDOK AA · AG');
      expect(aarau.first.filepath, isEmpty);

      final byAbbreviation = index.search('AA', network: StationNetwork.sbb);
      expect(byAbbreviation.first.title, 'Aarau');
      expect(byAbbreviation.first.stationId, 'sbb:8502113');

      final zurich = index.search('ZUE', network: StationNetwork.sbb);
      expect(zurich.first.title, 'Zürich HB');
      expect(zurich.first.filepath, '8503000.wav');

      final ril = index.search('XSLQ', network: StationNetwork.sbb);
      expect(ril.first.title, 'Landquart');
      expect(ril.first.subtitle, 'RIL-100 XSLQ · SBB');
      expect(ril.first.filepath, '8509002.wav');

      expect(index.search('Aarau', network: StationNetwork.db), isEmpty);
    },
  );

  test(
    'search worker forwards the selected network in-process and natively',
    () async {
      Future<String> read(String name) => File('$assets/$name').readAsString();
      final payload = StationSearchPayload(
        stationsJson: await read('stations.json'),
        rilJson: await read('ril100.json'),
        oebbStationsJson: await read('oebb_stations.json'),
        sbbStationsJson: await read('sbb_stations.json'),
      );
      final worker = await StationSearchWorker.startInProcess(payload);
      addTearDown(worker.dispose);

      final oebb = await worker.search(
        'Salzburg Hbf',
        network: StationNetwork.oebb,
      );
      expect(oebb.first.title, 'Salzburg Hbf');
      final sbb = await worker.search('Zürich HB', network: StationNetwork.sbb);
      expect(sbb.first.filepath, '8503000.wav');
      final db = await worker.search('Salzburg', network: StationNetwork.db);
      expect(db.first.title, 'Salzburg Hbf');
    },
  );
}
