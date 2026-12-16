import 'announcement_language.dart';
import 'station_search.dart';

/// One selectable Im-Zug announcement block with its bundled Opus asset.
///
/// A block can carry language variants (for example „Nächster Halt“ in German
/// and „Next Stop“ in English). Block IDs stay stable across languages so a
/// sequence item resolves to the matching clip for the selected language.
class _InTrainBlock {
  const _InTrainBlock(
    this.germanLabel,
    this.germanAsset, {
    this.englishLabel,
    this.englishAsset,
  });

  final String germanLabel;
  final String germanAsset;
  final String? englishLabel;
  final String? englishAsset;

  String? labelFor(AnnouncementLanguage language) => switch (language) {
    AnnouncementLanguage.german => germanLabel,
    AnnouncementLanguage.english => englishLabel,
    AnnouncementLanguage.french => null,
  };

  String? assetFor(AnnouncementLanguage language) => switch (language) {
    AnnouncementLanguage.german => germanAsset,
    AnnouncementLanguage.english => englishAsset,
    AnnouncementLanguage.french => null,
  };

  Iterable<AnnouncementLanguage> get languages => <AnnouncementLanguage>[
    AnnouncementLanguage.german,
    if (englishLabel != null && englishAsset != null)
      AnnouncementLanguage.english,
  ];
}

/// Pure mapping for freely ordered, bundled Im-Zug announcement atoms.
abstract final class InTrainSequence {
  static const _stationItemPrefix = 'station:';
  static const _stationAssetPrefix = 'asset:/inzug/station_name_only/';
  static const _combinedEndId = 'train_ends_all_exit';
  static const _combinedEndLabel =
      'Dieser Zug endet dort · Fahrgäste bitte aussteigen';

  static const _dbBlocks = <String, _InTrainBlock>{
    'gong': _InTrainBlock('Gong', 'asset:/inzug/text/gong_start.opus'),
    'next_station': _InTrainBlock(
      'Nächste Station',
      'asset:/inzug/text/naechste_station.opus',
    ),
    _combinedEndId: _InTrainBlock(
      _combinedEndLabel,
      'asset:/inzug/text/zug_endet_fahrgaeste_aussteigen.opus',
    ),
    'exit_left': _InTrainBlock(
      'Ausstieg in Fahrtrichtung links',
      'asset:/inzug/text/ausstieg_fahrtrichtung_links.opus',
    ),
    'exit_right': _InTrainBlock(
      'Ausstieg in Fahrtrichtung rechts',
      'asset:/inzug/text/ausstieg_fahrtrichtung_rechts.opus',
    ),
    'mask_ffp2': _InTrainBlock(
      'Maskenhinweis FFP2',
      'asset:/inzug/text/hinweis_maskenpflicht_ffp2_komplett.opus',
    ),
    'mask_ffp2_en': _InTrainBlock(
      'Maskenhinweis FFP2 Englisch',
      'asset:/inzug/text/hinweis_ffp2_mask_english.opus',
    ),
    'personal_belongings': _InTrainBlock(
      'Hinweis · Persönliche Gegenstände',
      'asset:/inzug/text/hinweis_persoenliche_gegenstaende.opus',
    ),
    'thank_you': _InTrainBlock(
      'Hinweis · Vielen Dank und auf Wiedersehen',
      'asset:/inzug/text/hinweis_vielen_dank_und_auf_wiedersehen.opus',
    ),
    'db_regio_farewell': _InTrainBlock(
      'Hinweis · DB Regio Verabschiedung',
      'asset:/inzug/text/hinweis_db_regio_verabschiedung.opus',
    ),
    'next_time_sbahn_rheinruhr': _InTrainBlock(
      'Hinweis · Bis zum nächsten Mal · S-Bahn Rhein-Ruhr',
      'asset:/inzug/text/hinweis_bis_zum_naechsten_mal_s_bahn_rhein_ruhr.opus',
    ),
    'construction_work_notice': _InTrainBlock(
      'Hinweis · Bauarbeiten und Fahrplanänderungen',
      'asset:/inzug/text/hinweis_bauarbeiten_fahrplanaenderungen.opus',
    ),
    'step_extension_unavailable': _InTrainBlock(
      'Hinweis · Trittstufen fahren nicht aus',
      'asset:/inzug/text/hinweis_trittstufen_fahren_nicht_aus.opus',
    ),
    'signal_repair_delay_notice': _InTrainBlock(
      'Hinweis · Verspätung wegen Signalreparatur',
      'asset:/inzug/text/hinweis_signalreparatur_verzoegerung.opus',
    ),
    'door_area_clear_notice': _InTrainBlock(
      'Hinweis · Türbereich freihalten',
      'asset:/inzug/text/hinweis_tuerbereich_freihalten.opus',
    ),
    'unscheduled_stop_notice': _InTrainBlock(
      'Hinweis · Außerplanmäßiger Halt',
      'asset:/inzug/text/hinweis_ausserplanmaessiger_halt.opus',
    ),
    'platform_edge_gap_notice': _InTrainBlock(
      'Hinweis · Abstand zur Bahnsteigkante',
      'asset:/inzug/text/hinweis_abstand_zur_bahnsteigkante.opus',
    ),
    'stabling_exit_notice': _InTrainBlock(
      'Hinweis · Weiterfahrt in die Abstellung',
      'asset:/inzug/text/hinweis_weiterfahrt_in_die_abstellung.opus',
    ),
    'corona_mask_notice': _InTrainBlock(
      'Hinweis · Corona · Abstand und medizinische Maske',
      'asset:/inzug/text/hinweis_corona_abstand_medizinische_maske.opus',
    ),
  };

  static const _oebbBlocks = <String, _InTrainBlock>{
    'oebb_gong': _InTrainBlock('Gong', 'asset:/oebb_voice/text/oebb_gong.opus'),
    'oebb_begruessung': _InTrainBlock(
      'Begrüßung',
      'asset:/oebb_voice/text/oebb_begruessung.opus',
    ),
    'oebb_next_halt': _InTrainBlock(
      'Nächster Halt',
      'asset:/oebb_voice/text/oebb_naechster_halt.opus',
      englishLabel: 'Next Stop',
      englishAsset: 'asset:/oebb_voice/text/oebb_next_stop.opus',
    ),
    'oebb_anschluesse_bahnsteig': _InTrainBlock(
      'Anschlüsse (Bahnsteig)',
      'asset:/oebb_voice/text/oebb_anschluesse_bahnsteig.opus',
    ),
    'oebb_umsteigemoeglichkeit_stadtverkehr': _InTrainBlock(
      'Umsteigemöglichkeit (Stadtverkehr)',
      'asset:/oebb_voice/text/oebb_umsteigemoeglichkeit_stadtverkehr.opus',
    ),
    'oebb_umsteigemoeglichkeit_stadt_regionalverkehr': _InTrainBlock(
      'Umsteigemöglichkeit (Stadt- und Regionalverkehr)',
      'asset:/oebb_voice/text/oebb_umsteigemoeglichkeit_stadt_regionalverkehr.opus',
    ),
    'oebb_umsteigemoeglichkeit_stadt_regional_fernverkehr': _InTrainBlock(
      'Umsteigemöglichkeit (Stadt-, Regional- und Fernverkehr)',
      'asset:/oebb_voice/text/oebb_umsteigemoeglichkeit_stadt_regional_fernverkehr.opus',
    ),
    'oebb_vorsicht_aus_einsteigen': _InTrainBlock(
      'Vorsicht (Aus- und Einsteigen)',
      'asset:/oebb_voice/text/oebb_vorsicht_aus_einsteigen.opus',
    ),
    'oebb_mind_the_gap': _InTrainBlock(
      'Mind the Gap',
      'asset:/oebb_voice/text/oebb_mind_the_gap.opus',
    ),
  };

  static const _blocksByNetwork = <StationNetwork, Map<String, _InTrainBlock>>{
    StationNetwork.db: _dbBlocks,
    StationNetwork.oebb: _oebbBlocks,
    StationNetwork.sbb: <String, _InTrainBlock>{},
  };

  static const _labelAliases = <String, String>{
    'Stationsname (Auswahl oben)': 'station_name',
    'Stationsname (alte Vorlage / Auswahl oben)': 'station_name',
    'Dieser Zug endet dort': _combinedEndId,
    'Fahrgäste bitte alle aussteigen': _combinedEndId,
    'Hinweis · Höhenunterschied zur Bahnsteigkante': 'platform_edge_gap_notice',
  };

  static final Set<String> _gongAssetPaths = _blocksByNetwork.values
      .expand((blocks) => blocks.values)
      .where((block) => block.germanLabel == 'Gong')
      .map((block) => block.germanAsset)
      .toSet();

  static List<String> get labels => labelsFor(StationNetwork.db);

  static List<AnnouncementLanguage> languagesFor(StationNetwork network) {
    final blocks = _blocksByNetwork[network];
    if (blocks == null || blocks.isEmpty) {
      return const <AnnouncementLanguage>[AnnouncementLanguage.german];
    }
    final supported = <AnnouncementLanguage>{};
    for (final block in blocks.values) {
      supported.addAll(block.languages);
    }
    return <AnnouncementLanguage>[
      for (final language in AnnouncementLanguage.values)
        if (supported.contains(language)) language,
    ];
  }

  static List<String> labelsFor(
    StationNetwork network, {
    AnnouncementLanguage language = AnnouncementLanguage.german,
  }) {
    final blocks = _blocksByNetwork[network];
    if (blocks == null || blocks.isEmpty) return const <String>[];
    if (!languagesFor(network).contains(language)) return const <String>[];
    return <String>[
      for (final block in blocks.values)
        block.labelFor(language) ?? block.germanLabel,
    ];
  }

  static String stationItem(String stationClip) {
    final opus = _toBundledStationClip(stationClip);
    if (opus.isEmpty) {
      throw ArgumentError.value(
        stationClip,
        'stationClip',
        'Ungültiger Im-Zug-Stationsclip.',
      );
    }
    return '$_stationItemPrefix$opus';
  }

  static bool isStationItem(String? id) =>
      id != null &&
      id.startsWith(_stationItemPrefix) &&
      _toBundledStationClip(id.substring(_stationItemPrefix.length)).isNotEmpty;

  static String stationClipForItem(String? id) => isStationItem(id)
      ? _toBundledStationClip(id!.substring(_stationItemPrefix.length))
      : '';

  static bool isStationAssetPath(String? path) =>
      path != null &&
      path.startsWith(_stationAssetPrefix) &&
      _toBundledStationClip(
        path.substring(_stationAssetPrefix.length),
      ).isNotEmpty;

  static bool shouldPauseAfterQueueEntry(
    bool pauseAfterStations,
    String assetPath,
  ) => pauseAfterStations && isStationAssetPath(assetPath);

  /// A later gong begins the next manually assembled station group. The
  /// controller checks this before starting the next queue item, never before
  /// the queue's initial gong.
  static bool shouldPauseBeforeQueueEntry(
    bool pauseAfterStations,
    String assetPath,
  ) => pauseAfterStations && _gongAssetPaths.contains(assetPath);

  static bool requiresStation(Iterable<String> sequence) =>
      sequence.contains('station_name');

  /// Turns historic, split end-stop entries into one supplied announcement.
  /// Adjacent legacy halves belonged to one sentence and must not be replayed
  /// twice after an existing template is restored.
  static List<String> migrateLegacySequence(Iterable<String> sequence) {
    final migrated = <String>[];
    for (final raw in sequence) {
      final id = _canonicalBlockId(raw);
      if (id == _combinedEndId &&
          migrated.isNotEmpty &&
          migrated.last == _combinedEndId) {
        continue;
      }
      migrated.add(id);
    }
    return migrated;
  }

  static bool isKnown(String id, {StationNetwork? network}) {
    if (isStationItem(id)) return true;
    final canonical = _canonicalBlockId(id);
    if (canonical == 'station_name') return true;
    final block = _blockFor(canonical);
    if (block == null) return false;
    if (network != null &&
        !(_blocksByNetwork[network]?.containsKey(canonical) ?? false)) {
      return false;
    }
    return true;
  }

  static String? idForLabel(
    String label, {
    StationNetwork network = StationNetwork.db,
    AnnouncementLanguage language = AnnouncementLanguage.german,
  }) {
    final blocks = _blocksByNetwork[network];
    if (blocks != null) {
      for (final entry in blocks.entries) {
        final blockLabel =
            entry.value.labelFor(language) ?? entry.value.germanLabel;
        if (blockLabel == label) return entry.key;
      }
    }
    return network == StationNetwork.db ? _labelAliases[label] : null;
  }

  static String labelForId(
    String id, {
    AnnouncementLanguage language = AnnouncementLanguage.german,
  }) {
    if (isStationItem(id)) return 'Station in Wiedergabeliste';
    final block = _blockFor(_canonicalBlockId(id));
    if (block == null) return 'Unbekannter Baustein';
    return block.labelFor(language) ??
        block.labelFor(AnnouncementLanguage.german) ??
        'Unbekannter Baustein';
  }

  static List<String> toAssetPlaylist(
    Iterable<String> sequence, {
    required String selectedStationClip,
    AnnouncementLanguage language = AnnouncementLanguage.german,
  }) {
    final output = <String>[];
    for (final raw in migrateLegacySequence(sequence)) {
      final blockId = _canonicalBlockId(raw);
      if (isStationItem(blockId)) {
        output.add('$_stationAssetPrefix${stationClipForItem(blockId)}');
        continue;
      }
      if (blockId == 'station_name') {
        final clip = _toBundledStationClip(selectedStationClip);
        if (clip.isEmpty) {
          throw ArgumentError(
            'Für den Baustein Stationsname fehlt ein Im-Zug-Stationsclip.',
          );
        }
        output.add('$_stationAssetPrefix$clip');
        continue;
      }
      final block = _blockFor(blockId);
      if (block == null) {
        throw ArgumentError('Unbekannter Im-Zug-Baustein: $blockId');
      }
      final asset =
          block.assetFor(language) ??
          block.assetFor(AnnouncementLanguage.german);
      if (asset == null) {
        throw ArgumentError('Unbekannter Im-Zug-Baustein: $blockId');
      }
      output.add(asset);
    }
    return output;
  }

  static _InTrainBlock? _blockFor(String id) {
    for (final blocks in _blocksByNetwork.values) {
      final block = blocks[id];
      if (block != null) return block;
    }
    return null;
  }

  static String _canonicalBlockId(String id) =>
      id == 'train_ends' || id == 'all_exit'
      ? _combinedEndId
      : id == 'platform_gap'
      ? 'platform_edge_gap_notice'
      : id;

  static String _toBundledStationClip(String? clip) {
    final safe = (clip ?? '').trim();
    if (!RegExp(r'^[a-z0-9][a-z0-9_]*\.(?:wav|opus)$').hasMatch(safe)) {
      return '';
    }
    return safe.endsWith('.wav')
        ? '${safe.substring(0, safe.length - 4)}.opus'
        : safe;
  }
}
