import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/station_search.dart';
import 'station_search_worker.dart';

const assetRoot = 'source-android/app/src/main/assets';

class InTrainStationClip {
  const InTrainStationClip({
    required this.station,
    required this.raw,
    required this.filepath,
    required this.clip,
  });

  factory InTrainStationClip.fromJson(Map<String, dynamic> json) =>
      InTrainStationClip(
        station: (json['station'] ?? '').toString(),
        raw: (json['raw'] ?? '').toString(),
        filepath: (json['filepath'] ?? '').toString(),
        clip: (json['clip'] ?? '').toString(),
      );

  final String station;
  final String raw;
  final String filepath;
  final String clip;
}

class GeneratorData {
  const GeneratorData({
    required this.index,
    required this.searchPayload,
    required this.trainTypes,
    required this.inTrainByFile,
    required this.stationCount,
    required this.oebbStationCount,
    required this.sbbStationCount,
    required this.rilCount,
  });

  final StationSearchIndex index;
  final StationSearchPayload searchPayload;
  final List<String> trainTypes;
  final Map<String, InTrainStationClip> inTrainByFile;
  final int stationCount;
  final int oebbStationCount;
  final int sbbStationCount;
  final int rilCount;

  InTrainStationClip? inTrainClipForFile(String filepath) =>
      inTrainByFile[filepath];

  int stationCountFor(StationNetwork network) => switch (network) {
    StationNetwork.db => stationCount,
    StationNetwork.oebb => oebbStationCount,
    StationNetwork.sbb => sbbStationCount,
  };

  int inTrainClipCountFor(StationNetwork network) => switch (network) {
    StationNetwork.db =>
      inTrainByFile.values
          .where((clip) => !clip.clip.startsWith('station_name_oebb_'))
          .length,
    StationNetwork.oebb =>
      inTrainByFile.values
          .where((clip) => clip.clip.startsWith('station_name_oebb_'))
          .length,
    StationNetwork.sbb => 0,
  };

  int rilCountFor(StationNetwork network) => index.rilCountFor(network);

  static Future<GeneratorData> load() async {
    Future<String> readText(String asset) =>
        rootBundle.loadString('$assetRoot/$asset');

    List<dynamic> decodeArray(String asset, String raw) {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw FormatException('$asset enthält kein JSON-Array.');
      }
      return decoded;
    }

    final raw = await Future.wait(<Future<String>>[
      readText('stations.json'),
      readText('ril100.json'),
      readText('oebb_stations.json'),
      readText('sbb_stations.json'),
      readText('train_types.json'),
      readText('inzug/inzug_station_mapping.json'),
    ]);
    final arrays = <List<dynamic>>[
      decodeArray('stations.json', raw[0]),
      decodeArray('ril100.json', raw[1]),
      decodeArray('oebb_stations.json', raw[2]),
      decodeArray('sbb_stations.json', raw[3]),
      decodeArray('train_types.json', raw[4]),
      decodeArray('inzug/inzug_station_mapping.json', raw[5]),
    ];
    List<StationEntry> parseStations(List<dynamic> values) => values
        .whereType<Map>()
        .map((value) => StationEntry.fromJson(Map<String, dynamic>.from(value)))
        .toList(growable: false);
    final stations = parseStations(arrays[0]);
    final oebbStations = parseStations(arrays[2]);
    final sbbStations = parseStations(arrays[3]);
    final ril = arrays[1]
        .whereType<Map>()
        .map((value) => RilEntry.fromJson(Map<String, dynamic>.from(value)))
        .toList(growable: false);
    final trainTypes = arrays[4]
        .map((value) => value.toString())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    final inTrain = <String, InTrainStationClip>{};
    for (final value in arrays[5].whereType<Map>()) {
      final clip = InTrainStationClip.fromJson(
        Map<String, dynamic>.from(value),
      );
      if (clip.filepath.isNotEmpty && clip.clip.isNotEmpty) {
        inTrain.putIfAbsent(clip.filepath, () => clip);
      }
    }
    return GeneratorData(
      index: StationSearchIndex(
        stations: <StationEntry>[...stations, ...oebbStations, ...sbbStations],
        rilEntries: ril,
      ),
      searchPayload: StationSearchPayload(
        stationsJson: raw[0],
        rilJson: raw[1],
        oebbStationsJson: raw[2],
        sbbStationsJson: raw[3],
      ),
      trainTypes: trainTypes.isEmpty
          ? const <String>['ICE', 'IC', 'RE', 'RB', 'S']
          : trainTypes,
      inTrainByFile: Map.unmodifiable(inTrain),
      stationCount: stations.length,
      oebbStationCount: oebbStations.length,
      sbbStationCount: sbbStations.length,
      rilCount: ril.length,
    );
  }
}
