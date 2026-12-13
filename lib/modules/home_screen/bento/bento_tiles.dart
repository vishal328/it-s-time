export 'clock_tile.dart';
export 'features_tile.dart';
export 'location_tile.dart';
export 'next_alarm_tile.dart';
export 'streak_reminder_tiles.dart';
export 'weather_tile.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/services/weather_service.dart';

/// Pull to refresh on Home: fetches the weather again (the other tiles
/// are live already).
Future<void> refreshHome(WidgetRef ref) =>
    ref.read(weatherProvider.notifier).refresh();
