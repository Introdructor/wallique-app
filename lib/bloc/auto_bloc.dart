import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallique/models/wallpaper_model.dart';

enum AutoSource { saved, categories, all }

/// Settings of the automatic wallpaper. Android does the changing itself, see
/// AutoWallpaper.kt; this fills its queue and shows how it is doing.
class AutoBloc extends ChangeNotifier {
  static const _channel = MethodChannel('wallique/auto');
  static const _tipKey = 'auto_tip_hidden';
  static const _warningKey = 'auto_warning_hidden';

  bool on = false;
  AutoSource source = AutoSource.all;
  List<String> categories = [];
  int hours = 6;
  int which = 3; // 1 = home, 2 = lock, 3 = both
  bool wifi = true;
  bool changing = false;
  DateTime? nextAt;

  List<String> _queue = [];
  int _pos = 0;
  String? _now;
  bool _strict = false; // this phone tends to stop apps in the background
  bool _tipHidden = false;
  bool _resetsLock = false; // Oppo, OnePlus and Realme
  bool _warningHidden = false;
  int _edits = 0; // an answer from before the last one is out of date

  Map<String, Wallpaper> _walls = {};
  Set<String> _saved = {};
  late final Future<void> _loaded = _load();

  AutoBloc() {
    _loaded;
  }

  Wallpaper? get now => _walls[_now];
  Wallpaper? get next => _upcoming(0);
  Wallpaper? get later => _upcoming(1);
  bool get showTip => on && _strict && !_tipHidden;
  bool get showWarning => _resetsLock && !_warningHidden;

  Wallpaper? _upcoming(int i) {
    if (_queue.isEmpty) return null;
    return _walls[_queue[(_pos + i) % _queue.length]];
  }

  Future<void> _load() async {
    if (!Platform.isAndroid) return;
    try {
      final p = await SharedPreferences.getInstance();
      _tipHidden = p.getBool(_tipKey) ?? false;
      _warningHidden = p.getBool(_warningKey) ?? false;
      final edit = _edits;
      final state = await _channel.invokeMapMethod<String, dynamic>('state');
      if (edit == _edits) _read(state);
    } catch (e) {
      if (kDebugMode) print('Could not read auto wallpaper: $e');
    }
    notifyListeners();
  }

  void _read(Map<String, dynamic>? state) {
    if (state == null) return;
    on = state['on'];
    source = AutoSource.values.asNameMap()[state['source']] ?? AutoSource.all;
    categories = List<String>.from(state['categories']);
    hours = state['hours'];
    which = state['which'];
    wifi = state['wifi'];
    _queue = List<String>.from(state['queue']);
    _pos = state['pos'];
    _now = state['now'];
    _resetsLock = state['resetsLock'] == true;
    final at = state['nextAt'] as int;
    nextAt = at == 0 ? null : DateTime.fromMillisecondsSinceEpoch(at);
    const makers = [
      'xiaomi', 'redmi', 'poco', 'oppo', 'realme', 'vivo', 'iqoo', 'oneplus',
      'huawei', 'honor', 'tecno', 'infinix', 'itel', 'meizu', 'asus', //
    ];
    _strict = state['restricted'] == true ||
        (makers.contains(state['maker']) && state['unrestricted'] != true);
  }

  /// The wallpaper may have changed while the app was closed.
  Future<void> reload() async {
    await _loaded;
    await _load();
  }

  Set<String> _pool() => {
        for (final w in _walls.values)
          if (source == AutoSource.all ||
              (source == AutoSource.saved && _saved.contains(w.url)) ||
              (source == AutoSource.categories &&
                  categories.contains(w.collections)))
            w.url
      };

  int countIn(Iterable<String> names) =>
      _walls.values.where((w) => names.contains(w.collections)).length;

  int get savedCount => _walls.keys.where(_saved.contains).length;

  /// Hands over the current wallpapers, so new ones join the queue.
  Future<void> feed(List<Wallpaper> walls, Set<String> saved) async {
    if (walls.isEmpty) return;
    await reload(); // it may have moved on since the last look
    _walls = {for (final w in walls) w.url: w};
    _saved = saved;
    if (_refill()) await _save();
    notifyListeners();
  }

  /// Keeps the order of the queue, drops what is gone and mixes in the rest.
  bool _refill({bool fresh = false}) {
    final pool = _pool();
    if (pool.isEmpty) return false; // keep the old queue going
    final random = Random();
    if (fresh || _queue.isEmpty) {
      _queue = pool.toList()..shuffle(random);
      _pos = 0;
      return true;
    }
    final known = _queue.toSet();
    final added = pool.difference(known).toList()..shuffle(random);
    if (added.isEmpty && pool.length == known.length) return false;
    final shown = _queue.take(_pos).where(pool.contains).toList();
    final coming = _queue.skip(_pos).where(pool.contains).toList();
    for (final url in added) {
      coming.insert(random.nextInt(coming.length + 1), url);
    }
    _queue = [...shown, ...coming];
    _pos = shown.length;
    return true;
  }

  Future<void> _save({bool restart = false}) async {
    if (!Platform.isAndroid) return;
    final edit = ++_edits;
    try {
      final state = await _channel.invokeMapMethod<String, dynamic>('save', {
        'on': on,
        'source': source.name,
        'categories': categories,
        'hours': hours,
        'which': which,
        'wifi': wifi,
        'queue': _queue,
        'pos': _pos,
        'restart': restart,
      });
      if (edit == _edits) _read(state);
    } catch (e) {
      if (kDebugMode) print('Could not save auto wallpaper: $e');
    }
    notifyListeners();
  }

  /// False when there is nothing to choose from yet.
  Future<bool> turn(bool value) async {
    await _loaded;
    if (value && _pool().isEmpty) return false;
    on = value;
    notifyListeners();
    await _save(restart: true);
    return true;
  }

  Future<void> choose(AutoSource from, {List<String>? names}) async {
    source = from;
    if (names != null) categories = names;
    _refill(fresh: true);
    notifyListeners();
    await _save();
  }

  Future<void> setHours(int value) async {
    if (value == hours) return;
    hours = value;
    notifyListeners();
    await _save(restart: true);
  }

  Future<void> setWhich(int value) async {
    which = value;
    notifyListeners();
    await _save();
  }

  Future<void> setWifi(bool value) async {
    wifi = value;
    notifyListeners();
    await _save(restart: true);
  }

  Future<bool> changeNow() async {
    if (changing) return true;
    changing = true;
    notifyListeners();
    var changed = false;
    try {
      changed = await _channel.invokeMethod<bool>('changeNow') ?? false;
    } catch (e) {
      if (kDebugMode) print('Could not change the wallpaper: $e');
    }
    changing = false;
    await _load();
    return changed;
  }

  Future<void> openSettings() => _channel.invokeMethod('settings');

  Future<void> hideTip() async {
    _tipHidden = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_tipKey, true);
  }

  Future<void> hideWarning() async {
    _warningHidden = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_warningKey, true);
  }

  String get everyLabel => hours == 24 ? 'Every day' : 'Every $hours h';

  String get sourceLabel {
    switch (source) {
      case AutoSource.saved:
        return 'Saved';
      case AutoSource.all:
        return 'All wallpapers';
      case AutoSource.categories:
        if (categories.isEmpty) return 'No category';
        final more = categories.length - 1;
        return more == 0 ? categories.first : '${categories.first} +$more';
    }
  }
}
