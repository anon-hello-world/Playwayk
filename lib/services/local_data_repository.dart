import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../models/wake_session.dart';

const String gameCatalogBoxName = 'game_catalog';
const String wakeHistoryBoxName = 'wake_history';

/// Opens the local catalog and wake-history boxes and seeds only immutable
/// game definitions. User activity is never seeded.
Future<void> initializeLocalDataStorage() async {
  final catalog = await Hive.openBox<dynamic>(gameCatalogBoxName);
  final history = await Hive.openBox<dynamic>(wakeHistoryBoxName);
  final repository = LocalDataRepository(catalog, history);
  await repository.ensureGameCatalog();
}

class LocalDataRepository {
  LocalDataRepository(this._catalog, this._history);

  final Box<dynamic> _catalog;
  final Box<dynamic> _history;

  Future<void> ensureGameCatalog() async {
    for (final entry in _builtInGameCatalog) {
      final id = entry['id']! as String;
      if (!_catalog.containsKey(id)) await _catalog.put(id, entry);
    }
  }

  List<MiniGame> get games {
    final games = _catalog.values
        .whereType<Map<dynamic, dynamic>>()
        .map(_gameFromMap)
        .toList(growable: false);
    games.sort((a, b) {
      final ai = _catalogOrder.indexOf(a.id);
      final bi = _catalogOrder.indexOf(b.id);
      return ai.compareTo(bi);
    });
    return games;
  }

  MiniGame gameById(String id) {
    final stored = _catalog.get(id);
    if (stored is Map<dynamic, dynamic>) return _gameFromMap(stored);
    final fallback = _catalog.get('fruit_slash');
    if (fallback is Map<dynamic, dynamic>) return _gameFromMap(fallback);
    throw StateError('The local game catalog has not been initialized.');
  }

  List<WakeSession> get wakeHistory {
    final sessions = _history.values
        .whereType<Map<dynamic, dynamic>>()
        .map(WakeSession.fromMap)
        .toList(growable: false);
    sessions.sort((a, b) => b.dismissedAt.compareTo(a.dismissedAt));
    return sessions;
  }

  Future<void> recordWakeSession(WakeSession session) {
    return _history.put(session.id, session.toMap());
  }

  Stream<BoxEvent> watchWakeHistory() => _history.watch();

  MiniGame _gameFromMap(Map<dynamic, dynamic> map) {
    final availabilityName = map['availability'] as String?;
    final tierNames = (map['tiers'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .toSet();
    return MiniGame(
      id: map['id'] as String,
      name: map['name'] as String,
      mechanic: map['mechanic'] as String,
      availability: GameAvailability.values.firstWhere(
        (value) => value.name == availabilityName,
        orElse: () => GameAvailability.comingSoon,
      ),
      tiers: Difficulty.values
          .where((value) => tierNames.contains(value.name))
          .toList(growable: false),
      artAsset: map['artAsset'] as String?,
      previewAsset: map['previewAsset'] as String?,
      description: map['description'] as String? ?? '',
      howToPlay: (map['howToPlay'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>()
          .toList(growable: false),
      howToPlayAssets:
          (map['howToPlayAssets'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toList(growable: false),
    );
  }
}

final localDataRepositoryProvider = Provider<LocalDataRepository>((ref) {
  return LocalDataRepository(
    Hive.box<dynamic>(gameCatalogBoxName),
    Hive.box<dynamic>(wakeHistoryBoxName),
  );
});

final gameCatalogProvider = Provider<List<MiniGame>>((ref) {
  return ref.watch(localDataRepositoryProvider).games;
});

final wakeHistoryProvider = StreamProvider<List<WakeSession>>((ref) async* {
  final repository = ref.watch(localDataRepositoryProvider);
  yield repository.wakeHistory;
  await for (final _ in repository.watchWakeHistory()) {
    yield repository.wakeHistory;
  }
});

const _catalogOrder = <String>[
  'fruit_slash',
  'memory_match',
  'math_sprint',
  'shake_it_off',
  'type_sprint',
  'puzzle_slide',
];

const _builtInGameCatalog = <Map<String, Object>>[
  <String, Object>{
    'id': 'fruit_slash',
    'name': 'Fruit Slash',
    'mechanic': 'Swipe to slice, dodge bombs',
    'availability': 'available',
    'tiers': <String>['easy', 'medium', 'hard'],
    'artAsset': 'assets/game_logo/fruit_slash.png',
    'previewAsset': 'assets/animations/fruit_slash_preview.mp4',
    'description':
        'Fruit flies up from the bottom of the screen. Swipe through it to '
        'score. Slice a bomb and you lose 3 points — reflex over thinking, '
        'which is the point at 6am.',
    'howToPlay': <String>[
      'Swipe across fruit',
      'Combo for bonus',
      'Never hit a bomb',
    ],
    'howToPlayAssets': <String>[
      'assets/images/swipe.png',
      'assets/images/combo.png',
      'assets/images/never_hit_bomb.png',
    ],
  },
  <String, Object>{
    'id': 'memory_match',
    'name': 'Memory Match',
    'mechanic': 'Flip pairs against the clock',
    'availability': 'comingSoon',
    'tiers': <String>['easy', 'medium'],
    'artAsset': 'assets/game_logo/memory_match.png',
  },
  <String, Object>{
    'id': 'math_sprint',
    'name': 'Math Sprint',
    'mechanic': 'Ten sums, one wrong allowed',
    'availability': 'comingSoon',
    'tiers': <String>['easy', 'medium', 'hard'],
    'artAsset': 'assets/game_logo/math_sprint.png',
  },
  <String, Object>{
    'id': 'shake_it_off',
    'name': 'Shake It Off',
    'mechanic': 'Shake the phone 40 times',
    'availability': 'comingSoon',
    'tiers': <String>['easy', 'medium'],
    'artAsset': 'assets/game_logo/shakeitoff.png',
  },
  <String, Object>{
    'id': 'type_sprint',
    'name': 'Type Sprint',
    'mechanic': 'Retype the phrase, no typos',
    'availability': 'comingSoon',
    'tiers': <String>['medium', 'hard'],
    'artAsset': 'assets/game_logo/type_sprint.png',
  },
  <String, Object>{
    'id': 'puzzle_slide',
    'name': 'Puzzle Slide',
    'mechanic': 'Slide tiles into the picture',
    'availability': 'comingSoon',
    'tiers': <String>['easy', 'medium', 'hard'],
    'artAsset': 'assets/game_logo/puzzle_slide.png',
  },
];
