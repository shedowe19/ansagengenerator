import 'search_query.dart';

enum StationNetwork { db, oebb, sbb }

extension StationNetworkLabel on StationNetwork {
  String get label => switch (this) {
    StationNetwork.db => 'DB',
    StationNetwork.oebb => 'ÖBB',
    StationNetwork.sbb => 'SBB',
  };
}

StationNetwork stationNetworkFromName(Object? value) => switch (value) {
  'oebb' => StationNetwork.oebb,
  'sbb' => StationNetwork.sbb,
  _ => StationNetwork.db,
};

StationNetwork stationNetworkForRilCode(String code) {
  final normalized = SearchQuery.code(code);
  if (normalized.startsWith('XA')) return StationNetwork.oebb;
  if (normalized.startsWith('XS')) return StationNetwork.sbb;
  return StationNetwork.db;
}

class StationEntry {
  StationEntry({
    required this.name,
    required this.filepath,
    required this.ibnr,
    this.network = StationNetwork.db,
    this.entryId = '',
    this.code = '',
    this.subtitle = '',
    this.detail = '',
    this.search = '',
  }) : foldedName = SearchQuery.fold(name),
       expandedName = SearchQuery.expand(name),
       foldedSearch = SearchQuery.fold(search),
       expandedSearch = SearchQuery.expand(search),
       normalizedCode = SearchQuery.code(code);

  factory StationEntry.fromJson(Map<String, dynamic> json) => StationEntry(
    name: (json['station'] ?? '').toString(),
    filepath: (json['filepath'] ?? '').toString(),
    ibnr: (json['ibnr'] ?? '').toString(),
    network: stationNetworkFromName(json['network']),
    entryId: (json['id'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    subtitle: (json['subtitle'] ?? '').toString(),
    detail: (json['detail'] ?? '').toString(),
    search: (json['search'] ?? '').toString(),
  );

  final String name;
  final String filepath;
  final String ibnr;
  final StationNetwork network;
  final String entryId;
  final String code;
  final String subtitle;
  final String detail;
  final String search;
  final String foldedName;
  final String expandedName;
  final String foldedSearch;
  final String expandedSearch;
  final String normalizedCode;

  String get stableId => entryId.isNotEmpty
      ? entryId
      : filepath.isNotEmpty
      ? filepath
      : '${network.name}:$ibnr';

  String get subtitleText => subtitle.isNotEmpty
      ? subtitle
      : ibnr.isEmpty
      ? 'Bahnhof'
      : 'IBNR $ibnr';
}

class RilEntry {
  RilEntry({
    required this.code,
    required this.name,
    required this.station,
    required this.filepath,
    required this.ibnr,
  }) : normalizedCode = SearchQuery.code(code),
       network = stationNetworkForRilCode(code),
       foldedName = SearchQuery.fold(name),
       expandedName = SearchQuery.expand(name),
       foldedStation = SearchQuery.fold(station),
       expandedStation = SearchQuery.expand(station);

  factory RilEntry.fromJson(Map<String, dynamic> json) => RilEntry(
    code: (json['code'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    station: (json['station'] ?? '').toString(),
    filepath: (json['filepath'] ?? '').toString(),
    ibnr: (json['ibnr'] ?? '').toString(),
  );

  final String code;
  final String name;
  final String station;
  final String filepath;
  final String ibnr;
  final String normalizedCode;
  final StationNetwork network;
  final String foldedName;
  final String expandedName;
  final String foldedStation;
  final String expandedStation;
  String get displayName => station.isEmpty ? name : station;
}

class StationSearchResult {
  const StationSearchResult({
    required this.title,
    required this.subtitle,
    required this.filepath,
    required this.score,
    this.network = StationNetwork.db,
    this.stationId = '',
    this.detail = '',
  });

  final String title;
  final String subtitle;
  final String filepath;
  final int score;
  final StationNetwork network;
  final String stationId;
  final String detail;

  bool get hasAudio => filepath.isNotEmpty;
}

/// Immutable index used by both the UI and the dedicated search isolate.
class StationSearchIndex {
  StationSearchIndex({
    required List<StationEntry> stations,
    required List<RilEntry> rilEntries,
  }) : _stations = List.unmodifiable(stations),
       _rilEntries = List.unmodifiable(rilEntries) {
    for (final station in _stations) {
      (_stationsByNetwork[station.network] ??= <StationEntry>[]).add(station);
      _byFolded.putIfAbsent(station.foldedName, () => station);
      _byExpanded.putIfAbsent(station.expandedName, () => station);
      final folded = _byFoldedByNetwork[station.network] ??=
          <String, StationEntry>{};
      folded.putIfAbsent(station.foldedName, () => station);
      final expanded = _byExpandedByNetwork[station.network] ??=
          <String, StationEntry>{};
      expanded.putIfAbsent(station.expandedName, () => station);
      if (station.filepath.isNotEmpty) {
        _byFile.putIfAbsent(station.filepath, () => station);
      }
      _byNetworkKey['${station.network.name}|${station.stableId}'] = station;
      if (station.ibnr.isNotEmpty) {
        _byNetworkIbnr['${station.network.name}|${station.ibnr}'] = station;
      }
    }
    for (final entry in _rilEntries) {
      (_rilEntriesByNetwork[entry.network] ??= <RilEntry>[]).add(entry);
      if (entry.normalizedCode.isNotEmpty) {
        _rilByCode.putIfAbsent(entry.normalizedCode, () => entry);
        final byNetwork = _rilByCodeByNetwork[entry.network] ??=
            <String, RilEntry>{};
        byNetwork.putIfAbsent(entry.normalizedCode, () => entry);
        final prefixes =
            _rilCodePrefixesByNetwork[entry.network] ??
            <String, List<RilEntry>>{};
        _rilCodePrefixesByNetwork[entry.network] = prefixes;
        _addPrefixes(prefixes, entry.normalizedCode, entry);
      }
    }
  }

  final List<StationEntry> _stations;
  final List<RilEntry> _rilEntries;
  final Map<StationNetwork, List<StationEntry>> _stationsByNetwork = {};
  final Map<StationNetwork, List<RilEntry>> _rilEntriesByNetwork = {};
  final _byFolded = <String, StationEntry>{};
  final _byExpanded = <String, StationEntry>{};
  final Map<StationNetwork, Map<String, StationEntry>> _byFoldedByNetwork = {};
  final Map<StationNetwork, Map<String, StationEntry>> _byExpandedByNetwork =
      {};
  final _byFile = <String, StationEntry>{};
  final _byNetworkKey = <String, StationEntry>{};
  final _byNetworkIbnr = <String, StationEntry>{};
  final _rilByCode = <String, RilEntry>{};
  final Map<StationNetwork, Map<String, RilEntry>> _rilByCodeByNetwork = {};
  final Map<StationNetwork, Map<String, List<RilEntry>>>
  _rilCodePrefixesByNetwork = {};

  int stationCountFor(StationNetwork network) =>
      _stationsByNetwork[network]?.length ?? 0;

  int rilCountFor(StationNetwork network) =>
      _rilEntriesByNetwork[network]?.length ?? 0;

  List<StationSearchResult> search(
    String rawQuery, {
    int maxResults = 24,
    StationNetwork network = StationNetwork.db,
  }) {
    if (maxResults <= 0) return const <StationSearchResult>[];
    final raw = rawQuery.trim();
    if (raw.isEmpty) return const <StationSearchResult>[];

    final stations = _stationsByNetwork[network] ?? const <StationEntry>[];
    final rilEntries = _rilEntriesByNetwork[network] ?? const <RilEntry>[];
    final folded = SearchQuery.fold(raw);
    final expanded = SearchQuery.expand(raw);
    final code = SearchQuery.code(raw);
    final isCodeQuery = SearchQuery.isCodeQuery(raw);
    // Avoid broad one- and two-character substring scans. Prefix and code
    // matches remain available while the user keeps typing.
    final allowContains = folded.length >= 3;
    final results = _TopResults(maxResults);

    if (isCodeQuery) {
      final rilByCode =
          _rilByCodeByNetwork[network] ?? const <String, RilEntry>{};
      final exact = rilByCode[code];
      if (exact != null) results.add(_rilResult(exact, 1000));
      final prefixes =
          _rilCodePrefixesByNetwork[network] ??
          const <String, List<RilEntry>>{};
      for (final entry in prefixes[code] ?? const <RilEntry>[]) {
        if (entry.normalizedCode.startsWith(code)) {
          results.add(_rilResult(entry, 900));
        }
      }
      if (network != StationNetwork.db) {
        for (final station in stations) {
          final stationCode = SearchQuery.code(station.code);
          final stationNumber = SearchQuery.code(station.ibnr);
          if (stationCode == code || stationNumber == code) {
            results.add(_stationResult(station, 950));
          } else if ((stationCode.isNotEmpty && stationCode.startsWith(code)) ||
              (stationNumber.isNotEmpty && stationNumber.startsWith(code))) {
            results.add(_stationResult(station, 850));
          }
        }
      }
      return results.finish();
    }

    for (final station in stations) {
      final nameScore = _nameScore(
        station.foldedName,
        station.expandedName,
        folded,
        expanded,
        allowContains: allowContains,
      );
      final metadataScore = _metadataScore(
        station,
        folded,
        expanded,
        code,
        allowContains: allowContains,
      );
      final score = nameScore > metadataScore ? nameScore : metadataScore;
      if (score > 0) results.add(_stationResult(station, score));
    }
    for (final entry in rilEntries) {
      final score = _bestNameScore(
        entry,
        folded,
        expanded,
        allowContains: allowContains,
      );
      if (score > 0) results.add(_rilResult(entry, score - 25));
    }
    return results.finish();
  }

  String resolveFile(String raw, String fallback, {StationNetwork? network}) {
    final value = raw.trim();
    if (_isSentinel(value)) return '';
    if (value.startsWith('asset:/inzug/station_name_only/') &&
        !value.contains('..')) {
      final tail = value.substring(value.lastIndexOf('/') + 1);
      if (RegExp(r'^[a-z0-9][a-z0-9_]*\.opus$').hasMatch(tail)) return value;
    }
    final normalizedPath = value.replaceAll('\\', '/');
    final tail = normalizedPath.substring(normalizedPath.lastIndexOf('/') + 1);
    if (tail.endsWith('.wav')) return tail;
    if (RegExp(r'^\d{4,8}$').hasMatch(tail)) return '$tail.wav';

    final ril = network == null
        ? _rilByCode[SearchQuery.code(value)]
        : (_rilByCodeByNetwork[network] ??
              const <String, RilEntry>{})[SearchQuery.code(value)];
    if (ril != null && ril.filepath.isNotEmpty) return ril.filepath;
    final exact = network == null
        ? _byFolded[SearchQuery.fold(value)] ??
              _byExpanded[SearchQuery.expand(value)]
        : (_byFoldedByNetwork[network] ??
                  const <String, StationEntry>{})[SearchQuery.fold(value)] ??
              (_byExpandedByNetwork[network] ??
                  const <String, StationEntry>{})[SearchQuery.expand(value)];
    if (exact != null) return exact.filepath;

    final folded = SearchQuery.fold(value);
    final expanded = SearchQuery.expand(value);
    final stations = network == null
        ? _stations
        : (_stationsByNetwork[network] ?? const <StationEntry>[]);
    for (final station in stations) {
      if (station.foldedName.contains(folded) ||
          station.expandedName.contains(expanded)) {
        return station.filepath;
      }
    }
    return fallback;
  }

  StationSearchResult? findResult(StationNetwork network, String key) {
    final value = key.trim();
    if (value.isEmpty) return null;
    if (value.startsWith('ril:')) {
      final code = SearchQuery.code(value.substring(4));
      final entry =
          (_rilByCodeByNetwork[network] ?? const <String, RilEntry>{})[code];
      return entry == null ? null : _rilResult(entry, 0);
    }
    final station =
        _byNetworkKey['${network.name}|$value'] ??
        _byNetworkIbnr['${network.name}|$value'];
    if (station != null) return _stationResult(station, 0);
    if (network == StationNetwork.db) {
      final legacy = _byFile[value];
      if (legacy != null) return _stationResult(legacy, 0);
    }
    return null;
  }

  StationEntry? findByFile(String filepath) => _byFile[filepath];

  static void _addPrefixes<T>(
    Map<String, List<T>> index,
    String value,
    T item,
  ) {
    for (var length = 1; length <= value.length; length++) {
      final prefix = value.substring(0, length);
      (index[prefix] ??= <T>[]).add(item);
    }
  }

  static StationSearchResult _stationResult(StationEntry station, int score) =>
      StationSearchResult(
        title: station.name,
        subtitle: station.subtitleText,
        filepath: station.filepath,
        score: score,
        network: station.network,
        stationId: station.stableId,
        detail: station.detail,
      );

  static StationSearchResult _rilResult(RilEntry entry, int score) =>
      StationSearchResult(
        title: entry.displayName,
        subtitle: entry.network == StationNetwork.db
            ? 'RIL-100 ${entry.normalizedCode}'
            : 'RIL-100 ${entry.normalizedCode} · ${entry.network.label}',
        filepath: entry.filepath,
        score: score,
        network: entry.network,
        stationId: 'ril:${entry.normalizedCode}',
      );

  static int _metadataScore(
    StationEntry station,
    String foldedQuery,
    String expandedQuery,
    String normalizedQuery, {
    required bool allowContains,
  }) {
    var score = 0;
    if (station.normalizedCode.isNotEmpty) {
      final codeQuery = normalizedQuery;
      if (station.normalizedCode == codeQuery) {
        score = 860;
      } else if (station.normalizedCode.startsWith(codeQuery)) {
        score = 650;
      }
      if (score == 0 &&
          allowContains &&
          station.normalizedCode.contains(codeQuery)) {
        score = 350;
      }
    }
    if (station.foldedSearch.isNotEmpty) {
      final searchScore =
          _nameScore(
            station.foldedSearch,
            station.expandedSearch,
            foldedQuery,
            expandedQuery,
            allowContains: allowContains,
          ) -
          80;
      if (searchScore > score) score = searchScore;
    }
    return score;
  }

  static int _bestNameScore(
    RilEntry entry,
    String foldedQuery,
    String expandedQuery, {
    required bool allowContains,
  }) {
    final nameScore = _nameScore(
      entry.foldedName,
      entry.expandedName,
      foldedQuery,
      expandedQuery,
      allowContains: allowContains,
    );
    final stationScore = _nameScore(
      entry.foldedStation,
      entry.expandedStation,
      foldedQuery,
      expandedQuery,
      allowContains: allowContains,
    );
    return nameScore > stationScore ? nameScore : stationScore;
  }

  static int _nameScore(
    String foldedName,
    String expandedName,
    String foldedQuery,
    String expandedQuery, {
    required bool allowContains,
  }) {
    if (foldedQuery.isEmpty || expandedQuery.isEmpty) return 0;
    if (foldedName == foldedQuery || expandedName == expandedQuery) return 800;
    if (foldedName.startsWith(foldedQuery) ||
        expandedName.startsWith(expandedQuery)) {
      return 600;
    }
    if (allowContains &&
        (foldedName.contains(foldedQuery) ||
            expandedName.contains(expandedQuery))) {
      return 400;
    }
    return 0;
  }

  static bool _isSentinel(String value) =>
      value.isEmpty || value == '0' || value == '-' || value == '9999';
}

class _TopResults {
  _TopResults(this.limit);

  final int limit;
  final Set<String> _seen = <String>{};
  final List<StationSearchResult> _results = <StationSearchResult>[];

  void add(StationSearchResult result) {
    final identity = result.stationId.isNotEmpty
        ? '${result.network.name}|${result.stationId}'
        : result.filepath.isNotEmpty
        ? '${result.network.name}|${result.filepath}'
        : '${result.network.name}|${result.title}';
    if (!_seen.add(identity)) return;
    if (_results.length < limit) {
      _results.add(result);
      return;
    }
    var worstIndex = 0;
    for (var index = 1; index < _results.length; index++) {
      if (_compare(_results[worstIndex], _results[index]) < 0) {
        worstIndex = index;
      }
    }
    if (_compare(result, _results[worstIndex]) < 0) {
      _results[worstIndex] = result;
    }
  }

  List<StationSearchResult> finish() {
    _results.sort(_compare);
    return List<StationSearchResult>.unmodifiable(_results);
  }

  static int _compare(StationSearchResult left, StationSearchResult right) {
    final score = right.score.compareTo(left.score);
    if (score != 0) return score;
    return left.title.compareTo(right.title);
  }
}
