enum AnnouncementLanguage { german, english, french }

extension AnnouncementLanguageLabel on AnnouncementLanguage {
  String get label => switch (this) {
    AnnouncementLanguage.german => 'Deutsch',
    AnnouncementLanguage.english => 'Englisch',
    AnnouncementLanguage.french => 'Französisch (nur Sonderansage)',
  };
}
