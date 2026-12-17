import 'package:ansagengenerator/data/announcement_audio_controller.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads curated Im-Zug assets from their declared Flutter path',
    () async {
      AnnouncementAudioController.configureCuratedAssetCache();

      final data = await AudioCache.instance.loadAsset(
        'source-android/app/src/main/assets/inzug/text/gong_start.opus',
      );

      expect(data.lengthInBytes, greaterThan(0));
    },
  );

  test('loads all fifteen ÖBB Im-Zug text clips', () async {
    AnnouncementAudioController.configureCuratedAssetCache();
    const clips = <String>[
      'oebb_anschluesse_bahnsteig.opus',
      'oebb_ausstieg_links.opus',
      'oebb_ausstieg_rechts.opus',
      'oebb_begruessung.opus',
      'oebb_gong.opus',
      'oebb_kurzfristige_streckensperre_stoerung_bus.opus',
      'oebb_mind_the_gap.opus',
      'oebb_naechster_halt.opus',
      'oebb_next_stop.opus',
      'oebb_niveauunterschied_bahnsteigkante.opus',
      'oebb_schienenersatzverkehr_bauarbeiten.opus',
      'oebb_umsteigemoeglichkeit_stadt_regional_fernverkehr.opus',
      'oebb_umsteigemoeglichkeit_stadt_regionalverkehr.opus',
      'oebb_umsteigemoeglichkeit_stadtverkehr.opus',
      'oebb_vorsicht_aus_einsteigen.opus',
    ];
    for (final clip in clips) {
      final data = await AudioCache.instance.loadAsset(
        'source-android/app/src/main/assets/oebb_voice/text/$clip',
      );
      expect(data.lengthInBytes, greaterThan(1000), reason: clip);
    }
  });
}
