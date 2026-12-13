import 'package:flutter/material.dart';
import 'package:its_time/l10n/app_localizations.dart';

/// Wake-up buddies, in design order. Emoji are images
/// (`assets/avatars/{id}.png`, Noto Color Emoji, Apache 2.0) so they look
/// the same on every phone.
class Buddy {
  const Buddy(this.id, this.light, this.dark);

  final String id;
  final Color light;
  final Color dark;

  Color background(bool isDark) => isDark ? dark : light;

  /// Name for screen readers.
  String label(AppLocalizations l) => switch (id) {
    'owl' => l.buddyOwl,
    'rooster' => l.buddyRooster,
    'cat' => l.buddyCat,
    'dog' => l.buddyDog,
    'fox' => l.buddyFox,
    'panda' => l.buddyPanda,
    'bunny' => l.buddyBunny,
    'penguin' => l.buddyPenguin,
    'lion' => l.buddyLion,
    'frog' => l.buddyFrog,
    'koala' => l.buddyKoala,
    _ => id,
  };

  static Buddy? byId(String? id) {
    for (final b in buddies) {
      if (b.id == id) return b;
    }
    return null;
  }
}

const buddies = <Buddy>[
  Buddy('owl', Color(0xFFE9D5FF), Color(0xFF3B2A5A)),
  Buddy('rooster', Color(0xFFFED7AA), Color(0xFF4A2A12)),
  Buddy('cat', Color(0xFFFEF08A), Color(0xFF4A3A0A)),
  Buddy('dog', Color(0xFFE7D8CF), Color(0xFF3E2C22)),
  Buddy('fox', Color(0xFFFDBA74), Color(0xFF4A2208)),
  Buddy('panda', Color(0xFFE2E8F0), Color(0xFF1F2937)),
  Buddy('bunny', Color(0xFFFBCFE8), Color(0xFF4A1F35)),
  Buddy('penguin', Color(0xFFBFDBFE), Color(0xFF14284A)),
  Buddy('lion', Color(0xFFFDE68A), Color(0xFF4A3A0A)),
  Buddy('frog', Color(0xFFBBF7D0), Color(0xFF123A22)),
  Buddy('koala', Color(0xFFCBD5E1), Color(0xFF1F2937)),
];
