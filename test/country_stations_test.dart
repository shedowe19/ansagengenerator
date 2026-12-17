import 'dart:convert';
import 'dart:io';

import 'package:ansagengenerator/core/announcement_builder.dart';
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
    expect(oebb, hasLength(1060));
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
      expect(salzburg.first.subtitle, contains('ÖBB-Stimme (Im Zug)'));
      expect(
        salzburg.first.filepath,
        'asset:/inzug/station_name_only/station_name_oebb_salzburg_hbf.opus',
      );
      expect(salzburg.first.hasAudio, isTrue);

      final byCode = index.search('Abf H1', network: StationNetwork.oebb);
      expect(byCode.first.title, 'Abfaltersbach');
      expect(byCode.first.filepath, isEmpty);
      expect(byCode.first.detail, contains('BST-ID 5517155'));

      final ril = index.search('XASB', network: StationNetwork.oebb);
      expect(ril.first.title, 'Salzburg Hbf');
      expect(ril.first.subtitle, 'RIL-100 XASB · ÖBB');
      expect(
        ril.first.filepath,
        'asset:/inzug/station_name_only/station_name_oebb_salzburg_hbf.opus',
      );

      expect(
        index.search('Abfaltersbach', network: StationNetwork.db),
        isEmpty,
      );
      expect(index.search('XASB', network: StationNetwork.db), isEmpty);
      expect(
        index.resolveFile('Salzburg Hbf', '', network: StationNetwork.oebb),
        'asset:/inzug/station_name_only/station_name_oebb_salzburg_hbf.opus',
      );
      expect(
        index.resolveFile('Abfaltersbach', '', network: StationNetwork.oebb),
        isEmpty,
      );

      final playlist = AnnouncementBuilder(
        draft: AnnouncementDraft(targetFile: salzburg.first.filepath),
        stationFileResolver: (raw, fallback) =>
            index.resolveFile(raw, fallback, network: StationNetwork.oebb),
      ).build();
      expect(playlist, contains(salzburg.first.filepath));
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

  test('adds 148 ÖBB voice clips and AT entries for the five DB-area stops', () async {
    final index = await loadIndex();
    Future<List<Map<String, dynamic>>> readObjects(String name) async =>
        (jsonDecode(await File('$assets/$name').readAsString()) as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList(growable: false);

    final oebbRows = await readObjects('oebb_stations.json');
    final voiceRows = oebbRows
        .where(
          (row) => '${row['filepath']}'.startsWith(
            'asset:/inzug/station_name_only/station_name_oebb_',
          ),
        )
        .toList();
    expect(voiceRows, hasLength(148));

    for (final row in voiceRows) {
      final path = '${row['filepath']}';
      final clip = path.substring('asset:/inzug/station_name_only/'.length);
      final file = File('$assets/inzug/station_name_only/$clip');
      expect(await file.exists(), isTrue, reason: clip);
      expect(await file.length(), greaterThan(1000), reason: clip);
    }

    final atRows = voiceRows
        .where((row) => row['country'] == 'AT')
        .toList(growable: false);
    expect(atRows.map((row) => row['station']).toSet(), {
      'Piding',
      'Hammerau',
      'Ainring',
      'Freilassing Hofham',
      'Freilassing',
    });
    for (final row in atRows) {
      expect(row['code'], 'AT');
      expect('${row['id']}', startsWith('oebb:AT:'));
      expect('${row['subtitle']}', contains('AT'));
      expect('${row['subtitle']}', contains('ÖBB-Stimme'));
      expect('${row['detail']}', contains('DB-Gebiet'));
    }

    final atResults = index.search('AT', network: StationNetwork.oebb);
    expect(
      atResults.map((result) => result.title),
      containsAll(<String>[
        'Piding',
        'Hammerau',
        'Ainring',
        'Freilassing Hofham',
        'Freilassing',
      ]),
    );
    expect(
      index.search('AT', network: StationNetwork.oebb).first.subtitle,
      contains('AT'),
    );

    final pidingOebb = index.search('Piding', network: StationNetwork.oebb);
    expect(
      pidingOebb.first.filepath,
      'asset:/inzug/station_name_only/station_name_oebb_piding.opus',
    );
    expect(
      index.findResult(StationNetwork.oebb, 'oebb:AT:8004815')?.title,
      'Piding',
    );

    expect(
      index
          .search('Salzburg Kasern', network: StationNetwork.oebb)
          .first
          .filepath,
      'asset:/inzug/station_name_only/station_name_oebb_salzburg_kasern.opus',
    );
    expect(
      index.search('Köstendorf', network: StationNetwork.oebb).first.filepath,
      'asset:/inzug/station_name_only/station_name_oebb_koestendorf_weng.opus',
    );
    expect(
      index.search('Linz Hbf', network: StationNetwork.oebb).first.filepath,
      'asset:/inzug/station_name_only/station_name_oebb_linz_hbf.opus',
    );
    expect(
      index.search('Linz Hbf', network: StationNetwork.db).first.filepath,
      '8100013.wav',
    );
    expect(
      index
          .search('Innsbruck Westbahnhof', network: StationNetwork.oebb)
          .first
          .title,
      'Innsbruck Westbf',
    );
    expect(
      index.resolveFile('Innsbruck Westbf', '', network: StationNetwork.oebb),
      'asset:/inzug/station_name_only/station_name_oebb_innsbruck_westbahnhof.opus',
    );
    expect(
      index.search('Leogang', network: StationNetwork.oebb).first.filepath,
      startsWith('asset:/inzug/station_name_only/station_name_oebb_'),
    );
    expect(
      index
          .search('Niedernfritz-Sankt Martin', network: StationNetwork.oebb)
          .first
          .title,
      'Niedernfritz-St.Martin',
    );
    expect(
      index.resolveFile(
        'Niedernfritz-St.Martin',
        '',
        network: StationNetwork.oebb,
      ),
      'asset:/inzug/station_name_only/station_name_oebb_niedernfritz_sankt_martin.opus',
    );
    expect(
      index
          .search('Straßwalchen West', network: StationNetwork.oebb)
          .first
          .filepath,
      'asset:/inzug/station_name_only/station_name_oebb_strasswalchen_west.opus',
    );
    expect(
      index.search('Nüziders', network: StationNetwork.oebb).first.filepath,
      'asset:/inzug/station_name_only/station_name_oebb_nueziders.opus',
    );
    expect(
      index.search('Schaan-Vaduz', network: StationNetwork.oebb).first.filepath,
      'asset:/inzug/station_name_only/station_name_oebb_schaan_vaduz.opus',
    );

    for (final entry in <String, String>{
      'Piding': '8004815.wav',
      'Hammerau': '8002570.wav',
      'Ainring': '8000459.wav',
      'Freilassing': '8000108.wav',
    }.entries) {
      final results = index.search(entry.key, network: StationNetwork.db);
      expect(results.first.filepath, entry.value, reason: entry.key);
    }
    expect(
      index
          .search('Freilassing Hofham', network: StationNetwork.db)
          .where((result) => result.title == 'Freilassing Hofham'),
      isEmpty,
    );

    for (final entry in <String, String>{
      'St.Johann im Pongau': 'station_name_oebb_st_johann_i_pongau.opus',
      'Gries im Pinzgau': 'station_name_oebb_gries_i_pinzgau.opus',
      'Gerling im Pinzgau': 'station_name_oebb_gerling_i_pinzgau.opus',
    }.entries) {
      expect(
        index.resolveFile(entry.key, '', network: StationNetwork.oebb),
        'asset:/inzug/station_name_only/${entry.value}',
      );
    }

    final mapping = await readObjects('inzug/inzug_station_mapping.json');
    final voiceMapping = mapping
        .where((row) => '${row['clip']}'.startsWith('station_name_oebb_'))
        .toList(growable: false);
    expect(voiceMapping, hasLength(148));
    final voiceFilepaths = voiceRows.map((row) => '${row['filepath']}').toSet();
    expect(
      voiceMapping.every(
        (row) => voiceFilepaths.contains('${row['filepath']}'),
      ),
      isTrue,
    );
  });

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
