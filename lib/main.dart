import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'design.dart';
import 'player.dart';

import 'package:web_socket_channel/io.dart';

part 'views.dart';
part 'auth_views.dart';
part 'social.dart';

Future<void> main() async {
  await AdaptiveLiquidGlass.initialize(supportLiquidGlassOnAndroid: true);
  final prefs = SharedPreferencesAsync();
  final mode = await prefs.getString('appearance');
  AdaptiveLiquidGlass.reduceTransparency =
      await prefs.getBool('reduce-transparency') == true ? true : null;
  final playerAccent = await prefs.getInt('player-accent');
  runApp(VaiApp(prefs: prefs, mode: mode, playerAccent: playerAccent));
}

class VaiApp extends StatefulWidget {
  const VaiApp({super.key, required this.prefs, this.mode, this.playerAccent});
  final SharedPreferencesAsync prefs;
  final String? mode;
  final int? playerAccent;
  @override
  State<VaiApp> createState() => _VaiAppState();
}

class _VaiAppState extends State<VaiApp> {
  final tabObserver = CNTabBarRouteObserver();
  late String appearance = widget.mode ?? 'Dark';
  late Color? playerAccent = widget.playerAccent == null
      ? null
      : Color(widget.playerAccent!);

  @override
  Widget build(BuildContext context) {
    final brightness = switch (appearance) {
      'Light' => Brightness.light,
      'System' => WidgetsBinding.instance.platformDispatcher.platformBrightness,
      _ => Brightness.dark,
    };
    return CupertinoApp(
      title: 'VAI Music',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [tabObserver],
      theme: CupertinoThemeData(
        brightness: appearance == 'System' ? null : brightness,
        primaryColor: const CupertinoDynamicColor.withBrightness(
          color: Color(0xff067d6a),
          darkColor: mint,
        ),
        textTheme: const CupertinoTextThemeData(
          textStyle: TextStyle(
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
            fontSize: 16,
            color: CupertinoColors.label,
          ),
          actionTextStyle: TextStyle(
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
            fontSize: 16,
            color: CupertinoDynamicColor.withBrightness(
              color: Color(0xff067d6a),
              darkColor: mint,
            ),
          ),
          navTitleTextStyle: TextStyle(
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
            fontSize: 17,
            color: CupertinoColors.label,
            fontWeight: FontWeight.w600,
          ),
          navActionTextStyle: TextStyle(
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
            fontSize: 16,
            color: CupertinoDynamicColor.withBrightness(
              color: Color(0xff067d6a),
              darkColor: mint,
            ),
          ),
          tabLabelTextStyle: TextStyle(
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
            fontSize: 10,
          ),
        ),

        scaffoldBackgroundColor: appearance == 'System'
            ? const CupertinoDynamicColor.withBrightness(
                color: Color(0xfff4f4f2),
                darkColor: Color(0xff050505),
              )
            : paper(brightness == Brightness.dark),
      ),
      // The native controls still read the framework Cupertino theme.
      // ignore: deprecated_member_use
      builder: (context, child) => CupertinoUiCompatibilityBridge(
        child: material.Theme(
          data: material.ThemeData(
            brightness: brightness,
            fontFamily: vaiFont,
            fontFamilyFallback: vaiFontFallback,
          ),
          child: LiquidGlassTheme(
            data: const LiquidGlassThemeData(
              defaultMode: kIsWeb
                  ? GlassRenderMode.shader
                  : GlassRenderMode.auto,
              supportLiquidGlassOnAndroid: true,
              androidShaderBudget: 2,
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                fontFamily: vaiFont,
                fontFamilyFallback: vaiFontFallback,
              ),
              child: child!,
            ),
          ),
        ),
      ),
      home: VaiShell(
        appearance: appearance,
        playerAccent: playerAccent,
        setPlayerAccent: (value) {
          setState(() => playerAccent = value);
          unawaited(
            value == null
                ? widget.prefs.remove('player-accent')
                : widget.prefs.setInt('player-accent', value.toARGB32()),
          );
        },
        setReducedTransparency: (value) {
          AdaptiveLiquidGlass.reduceTransparency = value ? true : null;
          unawaited(widget.prefs.setBool('reduce-transparency', value));
        },
        setAppearance: (value) {
          setState(() => appearance = value);
          unawaited(widget.prefs.setString('appearance', value));
        },
      ),
    );
  }
}

final sampleTracks = <Track>[
  for (final (index, name, artist) in [
    (1, 'After Hours', 'VAI Sessions'),
    (2, 'Soft Static', 'VAI Sessions'),
    (3, 'Night Signal', 'VAI Sessions'),
    (4, 'Blue Current', 'VAI Sessions'),
  ])
    Track({
      'id': 'sample-$index',
      'title': name,
      'artist': artist,
      'duration': 18,
    }),
];

class VaiShell extends StatefulWidget {
  const VaiShell({
    super.key,
    required this.appearance,
    required this.setAppearance,
    required this.playerAccent,
    required this.setPlayerAccent,
    required this.setReducedTransparency,
  });
  final String appearance;
  final ValueChanged<String> setAppearance;
  final Color? playerAccent;
  final ValueChanged<Color?> setPlayerAccent;
  final ValueChanged<bool> setReducedTransparency;
  @override
  State<VaiShell> createState() => _VaiShellState();
}

class _VaiShellState extends State<VaiShell>
    with SingleTickerProviderStateMixin {
  final api = VaiApi();
  late final player = VaiPlayer(api);
  Json? user;
  List<Track> home = [];
  List<Track> likes = [];
  List<Json> releases = [];
  Json playlists = {};
  Json recordings = {};
  bool loading = true;
  bool compact = false;
  String? homeError;
  int tab = 0;
  int uniSection = 0;
  late final AnimationController pageVeil = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    player.onChange = () {
      if (mounted) setState(() {});
    };
    player.onError = (error) {
      if (mounted) showError(error);
    };
    unawaited(restore());
  }

  Future<void> restore() async {
    try {
      await api.restore();
      if (api.mediaHeaders.isNotEmpty) {
        final account = await api.session();
        if (!mounted) return;
        setState(() => user = account);
        await Future.wait([refreshHome(), refreshLibrary()]);
      }
    } catch (error) {
      if (error is VaiFailure && error.status == 401) {
        await api.clear();
        if (mounted) setState(() => user = null);
      } else if (mounted) {
        setState(() => homeError = error.toString());
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> refreshHome() async {
    if (user == null) return;
    try {
      final result = await api.home();
      if (mounted) {
        setState(() {
          home = result;
          homeError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => homeError = error.toString());
    }
  }

  Future<void> refreshLibrary() async {
    if (user == null) return;
    final state = await api.get('${VaiApi.auth}/account-state');
    final values = object(state['values']);
    if (!mounted) return;
    setState(() {
      likes = rows(collectionValue(values, VaiApi.likedKey))
          .map(Track.new)
          .toList();
      playlists = object(collectionValue(values, VaiApi.playlistKey));
      recordings = object(collectionValue(values, VaiApi.recordingKey));
      releases = rows(collectionValue(values, VaiApi.savedKey));
    });
  }

  Future<void> run(Future<void> Function() task) async {
    try {
      await task();
    } catch (error) {
      if (mounted) await showError(error);
    }
  }

  Future<void> showError(Object error) async {
    await showGlassAlert(
      context: context,
      title: 'VAI',
      message: error is VaiFailure
          ? error.message
          : 'Something went wrong. Please try again.',
      actions: const [GlassDialogAction(label: 'OK')],
    );
  }

  Future<void> selectTab(int value) async {
    if (value == tab && !pageVeil.isAnimating) return;
    unawaited(HapticFeedback.selectionClick());
    if (MediaQuery.disableAnimationsOf(context)) {
      pageVeil.reset();
      setState(() {
        tab = value;
        compact = false;
      });
      return;
    }
    try {
      await pageVeil
          .animateTo(
            1,
            duration: const Duration(milliseconds: 85),
            curve: Curves.easeIn,
          )
          .orCancel;
      if (!mounted) return;
      setState(() {
        tab = value;
        compact = false;
      });
      await pageVeil
          .animateBack(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
    } on TickerCanceled {
      // A newer selection replaces this transition from its current opacity.
    }
  }

  Future<void> signIn() async {
    if (kIsWeb) {
      await launchUrl(Uri.parse('${VaiApi.origin}/auth'));
      return;
    }
    final account = await Navigator.of(context)
        .push<Json>(CupertinoPageRoute(builder: (_) => SignIn(api: api)));
    if (account == null || !mounted) return;
    await player.reset();
    if (!mounted) return;
    setState(() {
      user = account;
      tab = 0;
      loading = true;
    });
    if (account['musicOnboardingRequired'] == true) {
      setState(() => loading = false);
      await finishMusicSetup();
    } else {
      await run(() => Future.wait([refreshHome(), refreshLibrary()]));
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> finishMusicSetup() async {
    final account = user;
    if (account == null) return;
    final updated = await Navigator.of(context).push<Json>(
      CupertinoPageRoute(
        builder: (_) => MusicOnboarding(api: api, user: account),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      user = updated;
      loading = true;
    });
    try {
      await run(() => Future.wait([refreshHome(), refreshLibrary()]));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() => run(() async {
    await api.request('POST', '${VaiApi.auth}/logout');
    await api.clear();
    await player.reset();
    if (!mounted) return;
    setState(() {
      user = null;
      home = [];
      likes = [];
      releases = [];
      playlists = {};
      recordings = {};
      homeError = null;
      tab = 0;
    });
  });

  bool liked(Track track) => likes.any((item) => item.id == track.id);

  Future<void> toggleLike(Track track) async {
    if (track.sample || user == null) {
      await signIn();
      return;
    }
    final wasLiked = liked(track);
    await run(() async {
      await api.updateCollection((values) {
        final list = rows(collectionValue(values, VaiApi.likedKey))
            .where((item) => Track(item).id != track.id);
        values[VaiApi.likedKey] = jsonEncode([
          if (!wasLiked) track.saved,
          ...list.take(wasLiked ? 400 : 399),
        ]);
      });
      await refreshLibrary();
    });
  }

  Future<void> changePlaylist(String name, [Track? track]) => run(() async {
    if (user == null) return;
    await api.updateCollection((values) {
      final lists = object(collectionValue(values, VaiApi.playlistKey));
      lists.putIfAbsent(name, () => <String>[]);
      if (track != null) {
        final existing = lists[name];
        final ids = existing is List
            ? existing.whereType<String>().toList()
            : <String>[];
        if (!ids.any((id) => id.replaceFirst('music:', '') == track.id)) {
          ids.add('music:${track.id}');
        }
        lists[name] = ids;
        final stored = object(collectionValue(values, VaiApi.recordingKey));
        stored['music:${track.id}'] = track.json;
        values[VaiApi.recordingKey] = jsonEncode(stored);
      }
      values[VaiApi.playlistKey] = jsonEncode(lists);
    });
    await refreshLibrary();
    if (mounted) {
      CNToast.show(
        context: context,
        message: track == null ? 'Playlist created' : 'Added to playlist',
        style: CNToastStyle.success,
      );
    }
  });

  Future<void> showTrackMenu(Track track) async {
    final action = await CNActionSheet.show<String>(
      context: context,
      title: track.title,
      cancelLabel: 'Cancel',
      fontFamily: vaiFont,
      actions: [
        if (player.current != null && !player.partyPlayback)
          const CNActionSheetAction(label: 'Add to queue', value: 'queue'),
        if (!track.sample) ...[
          CNActionSheetAction(
            label: liked(track) ? 'Remove from liked songs' : 'Like song',
            value: 'like',
          ),
          const CNActionSheetAction(
            label: 'Add to playlist',
            value: 'playlist',
          ),
          const CNActionSheetAction(label: 'Go to artist', value: 'artist'),
        ],
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'queue':
        player.enqueue(track);
      case 'like':
        await toggleLike(track);
      case 'artist':
        await openArtist(track.artist);
      case 'playlist':
        await addTrackToPlaylist(track);
    }
  }

  Future<void> addTrackToPlaylist(Track track) async {
    final playlist = await CNActionSheet.show<String>(
      context: context,
      title: 'Add to playlist',
      cancelLabel: 'Cancel',
      fontFamily: vaiFont,
      actions: [
        for (final name in playlists.keys)
          CNActionSheetAction(label: name, value: name),
        const CNActionSheetAction(label: 'New playlist', value: ''),
      ],
    );
    if (!mounted || playlist == null) return;
    final name = playlist.isEmpty
        ? await prompt(context, 'New playlist', 'Name')
        : playlist;
    if (name != null) await changePlaylist(name, track);
  }

  Future<void> play(List<Track> tracks, int index) => run(() async {
    if (player.partyPlayback) {
      throw VaiFailure(
        409,
        'Leave the V Party room to play from your personal queue.',
      );
    }
    await player.start(tracks, index);
  });

  Future<void> toggleRelease(Json release, bool wasSaved) => run(() async {
    final id = label(release['id']);
    if (id.isEmpty) return;
    await api.updateCollection((values) {
      final current = rows(collectionValue(values, VaiApi.savedKey))
          .where((item) => item['id'] != id);
      values[VaiApi.savedKey] = jsonEncode([
        if (!wasSaved)
          {
            for (final key in [
              'id',
              'title',
              'artist',
              'cover',
              'year',
              'type',
            ])
              key: label(release[key]),
          },
        ...current.take(wasSaved ? 300 : 299),
      ]);
    });
    await refreshLibrary();
  });

  Future<void> openArtist(String name) => openDetail({
    'name': name,
    'artwork': api.uri('${VaiApi.music}/artist-artwork', {
      'name': name,
      'v': '3',
    }).toString(),
  }, artist: true);

  Future<void> openDetail(Json item, {required bool artist}) async {
    final name = label(item['name'], label(item['title'], 'Release'));
    final future = artist
        ? api.get('${VaiApi.music}/artist', {'name': name})
        : api.get('${VaiApi.music}/album', {'id': label(item['id'])});
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CatalogDetail(
          name: name,
          image: label(
            item['artwork'],
            label(item['coverHQ'], label(item['cover'])),
          ),
          api: api,
          future: future,
          tracks: trackRows,
          releaseSaved: artist
              ? null
              : releases.any((release) => release['id'] == item['id']),
          onSaveRelease: artist
              ? null
              : (release, saved) => toggleRelease({...item, ...release}, saved),
        ),
      ),
    );
  }

  Future<void> openPlaylist(String name) async {
    final value = playlists[name];
    final ids = value is List ? value.whereType<String>().toList() : <String>[];
    final future = Future.wait(
      ids.map((id) async {
        final clean = id.replaceFirst('music:', '');
        final cached = object(
          recordings[id] ?? recordings[clean] ?? recordings['music:$clean'],
        );
        if (cached.isNotEmpty) return cached;
        try {
          final result = await api.get('${VaiApi.music}/track', {'id': clean});
          final track = object(result['track']);
          return track.isEmpty ? result : track;
        } catch (_) {
          return <String, dynamic>{'id': clean, 'title': 'Track $clean'};
        }
      }),
    ).then<Json>((items) => {'tracks': items});
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CatalogDetail(
          name: name,
          api: api,
          future: future,
          tracks: trackRows,
        ),
      ),
    );
  }

  Widget trackRows(List<Track> tracks, {bool ranked = false}) => Column(
    children: [
      for (final (index, track) in tracks.indexed)
        TrackRow(
          api: api,
          track: track,
          index: index,
          ranked: ranked,
          onTap: () => play(tracks, index),
          onMore: !track.sample || player.current != null
              ? () => showTrackMenu(track)
              : null,
        ),
    ],
  );

  Widget homePage(BuildContext context) {
    final demo = user == null;
    final tracks = demo ? sampleTracks : home;
    final featured = tracks.isEmpty ? null : tracks.first;
    final artists = tracks
        .where((item) => !item.sample)
        .map((item) => item.artist)
        .toSet()
        .take(8)
        .toList();
    return [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR WAY THROUGH MUSIC',
                  style: caption(context).copyWith(
                    color: accent(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 9,
                    letterSpacing: 1.15,
                  ),
                ),
                Text(
                  'Home',
                  style:
                      title(
                        context,
                        (MediaQuery.sizeOf(context).width * .088).clamp(
                          27.0,
                          37.0,
                        ),
                      ).copyWith(
                        fontFamily: 'SohneBreit',
                        fontFamilyFallback: const [vaiFont, 'Rokh'],
                        fontWeight: FontWeight.w700,
                        height: 1,
                        letterSpacing:
                            -(MediaQuery.sizeOf(context).width * .088).clamp(
                              27.0,
                              37.0,
                            ) *
                            .06,
                      ),
                ),
              ],
            ),
          ),
          IconAction(
            CupertinoIcons.bell,
            'Friend requests',
            user == null ? signIn : openFriends,
          ),
          const SizedBox(width: 8),
          IconAction(CupertinoIcons.person, 'Profile and settings', settings),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Image.asset(
            'assets/images/vai-logo-dark.png',
            width: 43,
            height: 28,
            fit: BoxFit.contain,
            semanticLabel: 'VAI',
            color: dark(context) ? null : accent(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GlassPanel(
              radius: 20,
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  for (final mode in ['Dark', 'Light', 'System'])
                    Expanded(
                      child: AppearanceChoice(
                        label: mode,
                        selected: widget.appearance == mode,
                        onPressed: () => widget.setAppearance(mode),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 15),
      HeroCard(
        api: api,
        track: featured,
        onTap: featured != null
            ? () => play(tracks, 0)
            : user == null
            ? signIn
            : user?['musicOnboardingRequired'] == true
            ? finishMusicSetup
            : refreshHome,
      ),
      if (demo)
        Row(
          children: [
            Expanded(child: Text('Preview catalog', style: caption(context))),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: signIn,
              child: const Text('Sign in to VAI'),
            ),
          ],
        )
      else
        const SizedBox(height: 19),
      if (loading && !demo)
        const Center(
          child: CNProgressIndicator(
            style: CNProgressStyle.spinner,
            autoHideOnModal: false,
          ),
        ),
      if (user?['musicOnboardingRequired'] == true)
        VaiGlassButton(
          label: 'Finish music setup',
          onPressed: finishMusicSetup,
        ),
      if (homeError != null)
        EmptyState(
          CupertinoIcons.exclamationmark_circle,
          'Catalog unavailable',
          homeError!,
          action: CupertinoButton(
            onPressed: demo ? restore : refreshHome,
            child: const Text('Try again'),
          ),
        ),
      if (tracks.isNotEmpty) ...[
        HomeSectionHeading(
          'Pick up where you left off',
          'Your recent frequencies',
          actionLabel: 'See all',
          action: () =>
              openTrackCollection('Pick up where you left off', tracks),
        ),
        const SizedBox(height: 9),
        TrackRail(
          api: api,
          tracks: tracks.take(12).toList(),
          onPlay: (index) => play(tracks, index),
        ),
        const SizedBox(height: 19),
        HomeSectionHeading(
          'New frequencies',
          'Fresh sounds entering your orbit',
          actionLabel: 'Explore',
          action: () => openTrackCollection('New frequencies', tracks),
        ),
        const SizedBox(height: 9),
        TrackRail(
          api: api,
          key: const PageStorageKey('new-frequencies'),
          tracks: tracks.take(8).toList(),
          columns: 2,
          onPlay: (index) => play(tracks, index),
        ),
        const SizedBox(height: 19),
        HomeSectionHeading(
          'Moving right now',
          'What the VAI community is listening to',
          actionLabel: 'Charts',
          action: () => openTrackCollection('Moving right now', tracks),
        ),
        const SizedBox(height: 6),
        trackRows(tracks.take(5).toList(), ranked: true),
      ],
      if (artists.isNotEmpty) ...[
        const SizedBox(height: 20),
        HomeSectionHeading(
          'Artists in your orbit',
          'Voices worth discovering',
          actionLabel: 'All artists',
          action: () => selectTab(1),
        ),
        const SizedBox(height: 9),
        SizedBox(
          height: 105,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: artists.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final name = artists[index];
              return SizedBox(
                width: 76,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => openArtist(name),
                  child: Column(
                    children: [
                      Artwork(
                        api: api,
                        source: api.uri('${VaiApi.music}/artist-artwork', {
                          'name': name,
                          'v': '3',
                        }).toString(),
                        size: 70,
                        radius: 35,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: caption(context),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
      if (playlists.isNotEmpty) ...[
        const SizedBox(height: 21),
        const HomeSectionHeading('Playlists', 'Your music'),
        ...playlists.keys.map(playlistRow),
      ],
    ].asSliverScreen(scrollKey: const PageStorageKey('home-feed'));
  }

  Future<void> openTrackCollection(String name, List<Track> items) =>
      Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => CatalogDetail(
            name: name,
            api: api,
            future: Future.value({
              'tracks': items.map((item) => item.json).toList(),
            }),
            tracks: trackRows,
          ),
        ),
      );

  Future<void> openFriends() => Navigator.of(context)
      .push(CupertinoPageRoute<void>(builder: (_) => FriendsPage(api: api)));

  Widget uniPage() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(19, 13, 19, 0),
        child: Row(
          children: [
            Expanded(
              child: CupertinoSlidingSegmentedControl<int>(
                children: const {0: Text('Saved'), 1: Text('V Party')},
                groupValue: uniSection,
                onValueChanged: (value) {
                  if (value != null) setState(() => uniSection = value);
                },
              ),
            ),
            const SizedBox(width: 8),
            IconAction(
              CupertinoIcons.person_2,
              'Friends',
              user == null ? signIn : openFriends,
            ),
          ],
        ),
      ),
      Expanded(
        child: IndexedStack(
          sizing: StackFit.expand,
          index: uniSection,
          children: [
            savedPage(),
            PartyPage(
              key: ValueKey(('party', user?['id'])),
              api: api,
              user: user,
              signIn: signIn,
              player: player,
            ),
          ],
        ),
      ),
    ],
  );

  Widget playlistRow(String name) => CupertinoButton(
    padding: const EdgeInsets.symmetric(vertical: 7),
    onPressed: () => openPlaylist(name),
    child: Row(
      children: [
        const Icon(CupertinoIcons.music_note_list, color: violet),
        const SizedBox(width: 12),
        Expanded(child: Text(name, style: title(context, 17))),
        Icon(CupertinoIcons.chevron_right, size: 15, color: muted(context)),
      ],
    ),
  );

  Widget savedPage() => [
    Text('Library', style: title(context, 42)),
    if (user == null)
      EmptyState(
        CupertinoIcons.collections,
        'Your music lives here',
        'Sign in to see saved music and playlists.',
        action: CupertinoButton(
          onPressed: signIn,
          child: const Text('Sign in'),
        ),
      ),
    if (user != null) ...[
      const SizedBox(height: 16),
      const SectionTitle('Liked songs'),
      if (likes.isEmpty)
        Text('Songs you like will appear here.', style: caption(context)),
      trackRows(likes),
      const SizedBox(height: 20),
      SectionTitle(
        'Playlists',
        action: IconAction(CupertinoIcons.add, 'New playlist', () async {
          final name = await prompt(context, 'New playlist', 'Name');
          if (name != null) await changePlaylist(name);
        }),
      ),
      if (playlists.isEmpty)
        Text(
          'Create a playlist to collect your tracks.',
          style: caption(context),
        ),
      ...playlists.keys.map(playlistRow),
      if (releases.isNotEmpty) ...[
        const SizedBox(height: 20),
        const SectionTitle('Saved releases'),
        for (final release in releases)
          CupertinoButton(
            alignment: Alignment.centerLeft,
            onPressed: () => openDetail(release, artist: false),
            child: Text(
              label(release['title'], label(release['name'], 'Release')),
            ),
          ),
      ],
    ],
  ].asSliverScreen();

  Future<void> settings() => Navigator.of(context).push(
    CupertinoPageRoute<void>(
      builder: (context) => SettingsPage(
        api: api,
        user: user,
        appearance: widget.appearance,
        setAppearance: widget.setAppearance,
        playerAccent: widget.playerAccent,
        setPlayerAccent: widget.setPlayerAccent,
        setReducedTransparency: widget.setReducedTransparency,
        onLogout: () {
          Navigator.pop(context);
          unawaited(logout());
        },
        onLogin: () {
          Navigator.pop(context);
          unawaited(signIn());
        },
      ),
    ),
  );

  Future<void> fullPlayer() async {
    await showGlassFullScreenCover<void>(
      context: context,
      semanticLabel: 'Now Playing',
      backgroundColor: dark(context)
          ? const Color(0xff0a1011)
          : CupertinoColors.white,
      builder: (context) => NowPlaying(
        player: player,
        api: api,
        toggleLike: toggleLike,
        liked: liked,
        run: run,
        menu: showTrackMenu,
        artist: openArtist,
        playlist: addTrackToPlaylist,
        album: (track) => openDetail({
          'id': track.json['releaseId'],
          'title': track.album,
          'artwork': track.art,
        }, artist: false),
        customAccent: widget.playerAccent,
      ),
    ).result;
  }

  Widget miniPlayer() {
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 7),
      child: GlassPanel(
        radius: 25,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 3),
                onPressed: fullPlayer,
                child: Row(
                  children: [
                    Artwork(api: api, track: track, size: 43, radius: 11),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: title(context, 15),
                          ),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: caption(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (player.partyPlayback)
              IconAction(
                CupertinoIcons.person_2_fill,
                'Shared V Party playback',
                () {
                  setState(() => uniSection = 1);
                  selectTab(2);
                },
              )
            else if (player.loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: CNProgressIndicator(
                  style: CNProgressStyle.spinner,
                  autoHideOnModal: false,
                ),
              )
            else
              StreamBuilder<bool>(
                stream: player.audio.playingStream,
                initialData: player.audio.playing,
                builder: (_, state) => IconAction(
                  state.data == true
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  state.data == true ? 'Pause' : 'Play',
                  () => run(player.toggle),
                ),
              ),
            if (!compact && player.index + 1 < player.queue.length)
              IconAction(
                CupertinoIcons.forward_end_fill,
                'Next song',
                () => run(() => player.move(1)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      homePage(context),
      SearchPage(
        key: ValueKey(('search', user?['id'])),
        api: api,
        signedIn: user != null,
        signIn: signIn,
        tracks: trackRows,
        detail: (item, artist) => openDetail(item, artist: artist),
      ),
      uniPage(),
    ];
    final hideDock = MediaQuery.viewInsetsOf(context).bottom > 120;
    final bottom = hideDock
        ? 16.0
        : player.current == null
        ? 92.0
        : 151.0;
    return CupertinoPageScaffold(
      resizeToAvoidBottomInset: true,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollUpdateNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.axis == Axis.vertical &&
                          notification.depth == 0) {
                        final delta = notification.scrollDelta ?? 0;
                        final next =
                            notification.metrics.pixels > 45 &&
                            (delta > 2 || delta >= -2 && compact);
                        if (next != compact) setState(() => compact = next);
                      }
                      return false;
                    },
                    child: Padding(
                      padding: EdgeInsets.only(bottom: hideDock ? bottom : 0),
                      child: Padding(
                        padding: EdgeInsets.only(bottom: hideDock ? 0 : 10),
                        child: ScreenInset(
                          bottom: hideDock ? 0 : bottom,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              IndexedStack(
                                index: tab,
                                sizing: StackFit.expand,
                                children: pages,
                              ),
                              AnimatedBuilder(
                                animation: pageVeil,
                                builder: (context, _) => IgnorePointer(
                                  child: ColoredBox(
                                    color: paper(dark(context))
                                        .withValues(alpha: pageVeil.value),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!hideDock)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(13, 0, 13, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          miniPlayer(),
                          SizedBox(
                            height: compact ? 48 : 59,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                const GlassPanel(
                                  radius: 32,
                                  child: SizedBox.expand(),
                                ),
                                Row(
                                  children: [
                                    for (final (index, icon, label) in const [
                                      (0, CupertinoIcons.house, 'Home'),
                                      (1, CupertinoIcons.search, 'Search'),
                                      (2, CupertinoIcons.book, 'Uni'),
                                    ])
                                      Expanded(
                                        child: Semantics(
                                          selected: tab == index,
                                          child: CupertinoButton(
                                            padding: EdgeInsets.zero,
                                            pressedOpacity: .8,
                                            onPressed: () => selectTab(index),
                                            child: Container(
                                              margin: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: tab == index
                                                    ? accent(
                                                        context,
                                                      ).withValues(alpha: .16)
                                                    : null,
                                                borderRadius:
                                                    BorderRadius.circular(25),
                                              ),
                                              alignment: Alignment.center,
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    icon,
                                                    size: 19,
                                                    color: ink(context),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      label,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: caption(context)
                                                          .copyWith(
                                                            color: ink(context),
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    pageVeil.dispose();
    player.onChange = null;
    player.onError = null;
    unawaited(player.dispose());
    api.close();
    super.dispose();
  }
}

class ScreenInset extends InheritedWidget {
  const ScreenInset({super.key, required this.bottom, required super.child});
  final double bottom;
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScreenInset>()?.bottom ?? 16;
  @override
  bool updateShouldNotify(ScreenInset oldWidget) => oldWidget.bottom != bottom;
}

extension ScreenList on List<Widget> {
  Widget asSliverScreen({Key? scrollKey}) => Builder(
    builder: (context) => ListView(
      key: scrollKey,
      padding: EdgeInsets.fromLTRB(19, 16, 19, ScreenInset.of(context)),
      children: this,
    ),
  );
}
