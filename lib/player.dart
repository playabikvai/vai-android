import 'dart:async';
import 'dart:math';

import 'package:just_audio/just_audio.dart';

import 'api.dart';

class VaiPlayer {
  VaiPlayer(this.api) {
    _state = audio.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (partyPlayback ||
            (index + 1 >= queue.length && repeat != VaiRepeat.all)) {
          unawaited(audio.pause().then((_) => audio.seek(Duration.zero)));
        } else {
          unawaited(move(1).catchError((Object error) => onError?.call(error)));
        }
      }
    });
  }

  final VaiApi api;
  final audio = AudioPlayer();
  final _clientId = 'flutter-${Random.secure().nextInt(1 << 31)}';
  late final StreamSubscription<PlayerState> _state;
  List<Track> queue = [];
  int index = -1;
  int _loadId = 0;
  bool loading = false;
  VoidCallback? onChange;
  void Function(Object)? onError;
  Track? get current =>
      index < 0 || index >= queue.length ? null : queue[index];
  bool partyPlayback = false;
  bool shuffle = false;
  Timer? _sleepTimer;
  DateTime? sleepUntil;

  void setSleepTimer(DateTime? stopAt) {
    _sleepTimer?.cancel();
    sleepUntil = stopAt;
    if (stopAt != null) {
      _sleepTimer = Timer(stopAt.difference(DateTime.now()), () {
        sleepUntil = null;
        unawaited(
          audio.pause().catchError((Object error) => onError?.call(error)),
        );
        onChange?.call();
      });
    }
    onChange?.call();
  }

  VaiRepeat repeat = VaiRepeat.off;

  void toggleShuffle() {
    shuffle = !shuffle;
    onChange?.call();
  }

  Future<void> cycleRepeat() async {
    repeat = VaiRepeat.values[(repeat.index + 1) % VaiRepeat.values.length];
    await audio.setLoopMode(
      repeat == VaiRepeat.one ? LoopMode.one : LoopMode.off,
    );
    onChange?.call();
  }

  Future<void> start(
    List<Track> tracks,
    int selected, {
    Duration position = Duration.zero,
    bool autoplay = true,
    bool party = false,
  }) async {
    if (selected < 0 ||
        selected >= tracks.length ||
        tracks[selected].id.isEmpty) {
      return;
    }
    final load = ++_loadId;
    queue = List.of(tracks);
    index = selected;
    partyPlayback = party;
    loading = true;
    final track = tracks[selected];
    onChange?.call();
    try {
      await audio.stop();
      if (load != _loadId) return;
      await audio.setLoopMode(
        !party && repeat == VaiRepeat.one ? LoopMode.one : LoopMode.off,
      );
      if (load != _loadId) return;
      if (track.sample) {
        await audio.setAsset(
          'assets/${track.id}.mp3',
          initialPosition: position,
        );
      } else {
        final query = {'id': track.id, 'player': _clientId};
        try {
          await api.request('POST', '${VaiApi.music}/select', query: query);
        } on VaiFailure catch (error) {
          if (error.status == 401 || error.status == 409) rethrow;
        }
        if (load != _loadId) return;
        await audio.setAudioSource(
          AudioSource.uri(
            api.uri('${VaiApi.music}/audio', query),
            headers: api.mediaHeaders,
          ),
          initialPosition: position,
        );
      }
      if (load == _loadId && autoplay) {
        unawaited(
          audio.play().catchError((Object error) => onError?.call(error)),
        );
      }
    } on PlayerInterruptedException {
      if (load == _loadId) rethrow;
    } finally {
      if (load == _loadId) {
        loading = false;
        onChange?.call();
      }
    }
  }

  Future<void> move(int delta) async {
    if (delta < 0 && audio.position > const Duration(seconds: 4)) {
      await audio.seek(Duration.zero);
      return;
    }
    if (queue.isEmpty || partyPlayback) return;
    var target = index + delta;
    if (target >= queue.length && repeat == VaiRepeat.all) target = 0;
    if (delta > 0 && shuffle && target > index && target < queue.length) {
      final random = index + 1 + Random().nextInt(queue.length - index - 1);
      final order = List.of(queue);
      final next = order[random];
      order[random] = order[target];
      order[target] = next;
      await start(order, target);
      return;
    }
    await start(queue, target);
  }

  Future<void> toggle() async {
    if (current == null || loading) return;
    if (audio.playing) {
      await audio.pause();
    } else if (audio.processingState == ProcessingState.idle) {
      await start(queue, index);
    } else {
      unawaited(
        audio.play().catchError((Object error) => onError?.call(error)),
      );
    }
  }

  void enqueue(Track track) {
    queue = [...queue, track];
    onChange?.call();
  }

  void reorder(int from, int to) {
    if (from <= index ||
        from >= queue.length ||
        to <= index ||
        to > queue.length) {
      return;
    }
    final item = queue.removeAt(from);
    queue.insert(to.clamp(0, queue.length), item);
    onChange?.call();
  }

  Future<void> reset() async {
    ++_loadId;
    _sleepTimer?.cancel();
    sleepUntil = null;
    queue = [];
    index = -1;
    loading = false;
    partyPlayback = false;
    await audio.stop();
    onChange?.call();
  }

  Future<void> dispose() async {
    _sleepTimer?.cancel();
    await _state.cancel();
    await audio.dispose();
  }
}

typedef VoidCallback = void Function();

enum VaiRepeat { off, all, one }
