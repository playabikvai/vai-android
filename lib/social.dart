part of 'main.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.api,
    required this.user,
    required this.appearance,
    required this.setAppearance,
    required this.playerAccent,
    required this.setPlayerAccent,
    required this.setReducedTransparency,
    required this.onLogout,
    required this.onLogin,
  });
  final VaiApi api;
  final Json? user;
  final String appearance;
  final ValueChanged<String> setAppearance;
  final Color? playerAccent;
  final ValueChanged<Color?> setPlayerAccent;
  final ValueChanged<bool> setReducedTransparency;
  final VoidCallback onLogout;
  final VoidCallback onLogin;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late String appearance = widget.appearance;
  late Color? playerAccent = widget.playerAccent;
  bool reduceTransparency = AdaptiveLiquidGlass.reduceTransparency == true;
  static const modes = ['Dark', 'Light', 'System'];

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('Settings')),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionTitle('Appearance'),
          const SizedBox(height: 12),
          CNSegmentedControl(
            labels: modes,
            selectedIndex: modes.indexOf(appearance).clamp(0, 2),
            onValueChanged: (index) {
              setState(() => appearance = modes[index]);
              widget.setAppearance(appearance);
            },
          ),
          const SizedBox(height: 12),
          CupertinoListTile(
            title: const Text('Reduce transparency'),
            trailing: CNSwitch(
              value: reduceTransparency,
              color: accent(context),
              semanticLabel: 'Reduce transparency',
              onChanged: (value) {
                setState(() => reduceTransparency = value);
                widget.setReducedTransparency(value);
              },
            ),
          ),
          CupertinoListTile(
            title: const Text('Player accent'),
            trailing: CNColorWell(
              color: playerAccent ?? mint,
              semanticLabel: 'Player accent',
              title: 'Player accent',
              supportsAlpha: false,
              onChanged: (value) {
                setState(() => playerAccent = value);
                widget.setPlayerAccent(value);
              },
            ),
          ),
          if (playerAccent != null)
            CupertinoButton(
              onPressed: () {
                setState(() => playerAccent = null);
                widget.setPlayerAccent(null);
              },
              child: const Text('Reset player accent'),
            ),
          const SizedBox(height: 25),
          const SectionTitle('Account'),
          const SizedBox(height: 12),
          if (widget.user == null)
            CNButton(label: 'Sign in', onPressed: widget.onLogin)
          else ...[
            Text(
              '@${label(widget.user!['username'], 'vai')}',
              style: title(context, 21),
            ),
            const SizedBox(height: 6),
            Text(label(widget.user!['email']), style: caption(context)),
            if (widget.user!['musicOnboardingRequired'] == true)
              CupertinoButton(
                onPressed: () => launchUrl(
                  Uri.parse(VaiApi.origin),
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Complete music onboarding on VAI'),
              ),
            const SizedBox(height: 12),
            CNButton(
              label: 'Friends and profiles',
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (_) => FriendsPage(api: widget.api),
                ),
              ),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              onPressed: widget.onLogout,
              child: const Text('Sign out'),
            ),
          ],
        ],
      ),
    ),
  );
}

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, required this.api});
  final VaiApi api;
  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  List<Json> friends = [];
  List<Json> requests = [];
  List<Json> results = [];
  bool loading = true;
  String? error;
  int queryId = 0;
  Json? me;
  Timer? debounce;

  VaiApi get api => widget.api;

  @override
  void initState() {
    super.initState();
    unawaited(refresh());
  }

  Future<void> refresh() async {
    try {
      final result = await Future.wait([
        api.get('${VaiApi.social}/friends'),
        api.get('${VaiApi.social}/requests'),
        api.get('${VaiApi.social}/me'),
      ]);
      if (mounted) {
        setState(() {
          friends = rows(result[0]['friends']);
          requests = rows(result[1]['requests']);
          me = object(result[2]['user']);
          error = null;
          loading = false;
        });
      }
    } catch (issue) {
      if (mounted) {
        setState(() {
          error = issue.toString();
          loading = false;
        });
      }
    }
  }

  void search(String value) {
    final query = value.trim();
    final selected = ++queryId;
    debounce?.cancel();
    if (query.length < 2) {
      setState(() => results = []);
      return;
    }
    debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final response = await api.get('${VaiApi.social}/users', {'q': query});
        if (mounted && selected == queryId) {
          setState(() => results = rows(response['users']));
        }
      } catch (issue) {
        if (mounted && selected == queryId) {
          setState(() => error = issue.toString());
        }
      }
    });
  }

  Future<void> action(String path, [Json data = const {}]) async {
    try {
      await api.request('POST', '${VaiApi.social}/requests$path', data: data);
      await refresh();
    } catch (issue) {
      if (mounted) setState(() => error = issue.toString());
    }
  }

  Future<void> openProfile(Json item) async {
    final future = api.get(
      '${VaiApi.social}/profiles/${Uri.encodeComponent(label(item['id']))}',
    );
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (context) => CupertinoPageScaffold(
          navigationBar: const CupertinoNavigationBar(middle: Text('Profile')),
          child: SafeArea(
            child: FutureBuilder<Json>(
              future: future,
              builder: (context, snapshot) {
                final data = snapshot.data ?? {};
                final profile = object(data['profile']);
                final account = data['user'] == null
                    ? item
                    : object(data['user']);
                final genres = profile['genres'];
                return ListView(
                  padding: const EdgeInsets.all(21),
                  children: [
                    Text(
                      '@${label(account['username'])}',
                      style: title(context, 36),
                    ),
                    const SizedBox(height: 14),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const CupertinoActivityIndicator()
                    else if (snapshot.hasError)
                      Text(snapshot.error.toString(), style: caption(context))
                    else if (genres is List && genres.isNotEmpty)
                      Text(genres.join(' · '), style: caption(context))
                    else
                      Text(
                        'No shared music preferences.',
                        style: caption(context),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('Social')),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Friends', style: title(context, 36)),
          const SizedBox(height: 12),
          CupertinoSearchTextField(
            placeholder: 'Find a username',
            onChanged: search,
          ),
          if (loading) const CupertinoActivityIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(error!, style: caption(context)),
            ),
          for (final item in results)
            CupertinoListTile(
              title: Text('@${label(item['username'])}'),
              trailing: IconAction(
                CupertinoIcons.person_add,
                'Send friend request',
                () => action('', {'toUserId': item['id']}),
              ),
            ),
          if (requests.isNotEmpty) ...[
            const SizedBox(height: 17),
            const SectionTitle('Friend requests'),
            for (final item in requests)
              CupertinoListTile(
                title: Text('@${label(object(item['other'])['username'])}'),
                trailing: item['receiver_id'] == me?['id']
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconAction(
                            CupertinoIcons.check_mark,
                            'Accept',
                            () => action('/${item['id']}/accept'),
                          ),
                          IconAction(
                            CupertinoIcons.xmark,
                            'Decline',
                            () => action('/${item['id']}/decline'),
                          ),
                        ],
                      )
                    : Text('Pending', style: caption(context)),
              ),
          ],
          const SizedBox(height: 17),
          const SectionTitle('Your friends'),
          if (!loading && friends.isEmpty)
            Text('Accepted requests appear here.', style: caption(context)),
          for (final item in friends)
            CupertinoListTile(
              title: Text('@${label(item['username'])}'),
              trailing: const CupertinoListTileChevron(),
              onTap: () => openProfile(item),
            ),
        ],
      ),
    ),
  );

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }
}

class PartyPage extends StatefulWidget {
  const PartyPage({
    super.key,
    required this.api,
    required this.user,
    required this.signIn,
    required this.player,
  });
  final VaiApi api;
  final Json? user;
  final VoidCallback signIn;
  final VaiPlayer player;
  @override
  State<PartyPage> createState() => _PartyPageState();
}

class _PartyPageState extends State<PartyPage> {
  static const base = '${VaiApi.social}/party';
  Json? room;
  List<Json> rooms = [];
  List<Json> messages = [];
  IOWebSocketChannel? channel;
  Timer? retry;
  Timer? fallback;
  Timer? updates;
  bool loading = true;
  bool pending = false;
  String? error;
  String? inviteCode;
  String? reaction;
  Object? playbackVersion;
  final chat = TextEditingController();
  VaiApi get api => widget.api;
  String get roomId => label(room?['id']);
  bool get canLead => const {'host', 'moderator'}.contains(room?['yourRole']);

  @override
  void initState() {
    super.initState();
    if (widget.user != null) unawaited(load());
  }

  Future<void> load() async {
    try {
      final data = await Future.wait([
        api.get('$base/active'),
        api.get('$base/rooms'),
      ]);
      if (!mounted) return;
      setState(() {
        rooms = rows(data[1]['rooms']);
        loading = false;
        error = null;
      });
      final active = object(data[0]['room']);
      if (active.isNotEmpty) await enter(active);
    } catch (issue) {
      if (mounted) {
        setState(() {
          error = issue.toString();
          loading = false;
        });
      }
    }
  }

  Future<void> enter(Json next) async {
    if (!mounted) return;
    final id = label(next['id']);
    if (id.isEmpty) return;
    if (id != roomId || channel == null) {
      setState(() {
        room = next;
        messages = [];
      });
      playbackVersion = null;
      connect(id);
    }
    await sync(next);
    await refreshChat(id);
  }

  Future<void> refreshChat(String id) async {
    try {
      final response = await api.get('$base/$id/chat');
      if (mounted && roomId == id) {
        setState(() => messages = rows(response['messages']));
      }
    } catch (issue) {
      if (mounted && roomId == id) setState(() => error = issue.toString());
    }
  }

  Future<void> refreshRoom(String id) async {
    try {
      final result = await api.get('$base/$id');
      if (mounted && roomId == id) await sync(object(result['room']));
    } on VaiFailure catch (issue) {
      if (mounted && roomId == id && issue.status == 404) {
        await leaveRoom();
      } else if (mounted && roomId == id) {
        setState(() => error = issue.message);
      }
    } catch (_) {
      if (mounted && roomId == id) {
        setState(() => error = 'Room connection interrupted.');
      }
    }
  }

  Future<void> sync(Json next) async {
    if (!mounted || label(next['id']) != roomId) return;
    final playback = object(next['playback']);
    setState(() => room = next);
    final trackId = label(playback['track_id']);
    final version = playback['version'];
    if (trackId.isEmpty || version == playbackVersion) return;
    playbackVersion = version;
    final position = Duration(
      milliseconds: (playback['position_ms'] as num?)?.round() ?? 0,
    );
    final playing = playback['playing'] == true || playback['playing'] == 1;
    final audio = widget.player;
    try {
      if (audio.partyPlayback && audio.current?.id == trackId) {
        if (!playing) await audio.audio.pause();
        await audio.audio.seek(position);
        if (playing && !audio.audio.playing) await audio.toggle();
      } else {
        final track = Track({...object(playback['track']), 'id': trackId});
        await audio.start(
          [track],
          0,
          position: position,
          autoplay: playing,
          party: true,
        );
      }
    } catch (issue) {
      playbackVersion = null;
      if (mounted) setState(() => error = issue.toString());
    }
  }

  void connect(String id) {
    if (kIsWeb) return;
    retry?.cancel();
    unawaited(channel?.sink.close() ?? Future<void>.value());
    final socket = IOWebSocketChannel.connect(
      api.uri('${VaiApi.social}/live').replace(scheme: 'wss'),
      headers: {...api.mediaHeaders, 'Origin': VaiApi.origin},
      connectTimeout: const Duration(seconds: 10),
    );
    channel = socket;
    // Keep room and chat usable if a proxy drops the realtime connection.
    fallback?.cancel();
    fallback = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || id != roomId) return;
      unawaited(refreshRoom(id));
      unawaited(refreshChat(id));
    });
    void reconnect() {
      if (!mounted || id != roomId || channel != socket) return;
      retry?.cancel();
      retry = Timer(const Duration(seconds: 4), () {
        if (mounted && id == roomId) connect(id);
      });
    }

    socket.stream.listen(
      (message) {
        if (!mounted ||
            id != roomId ||
            socket != channel ||
            message is! String) {
          return;
        }
        final Json event;
        try {
          event = object(jsonDecode(message));
        } on FormatException {
          return;
        }
        switch (event['type']) {
          case 'party.snapshot':
            unawaited(sync(object(event['room'])));
          case 'party.chat':
            unawaited(refreshChat(id));
          case 'party.reaction':
            setState(() => reaction = label(event['reaction']));
          case 'party.ended':
            unawaited(leaveRoom());
          default:
            if (label(event['type']).startsWith('party.')) {
              updates?.cancel();
              updates = Timer(
                const Duration(milliseconds: 150),
                () => refreshRoom(id),
              );
            }
        }
      },
      onError: (Object _) => reconnect(),
      onDone: reconnect,
    );
    unawaited(
      socket.ready.then((_) {
        if (mounted && channel == socket && roomId == id) {
          socket.sink.add(
            jsonEncode({'type': 'party.subscribe', 'roomId': id}),
          );
        }
      }, onError: (Object _) => reconnect()),
    );
  }

  Future<void> leaveRoom() async {
    if (!mounted) return;
    setState(() {
      room = null;
      inviteCode = null;
      messages = [];
      reaction = null;
    });
    fallback?.cancel();
    retry?.cancel();
    final socket = channel;
    channel = null;
    await socket?.sink.close();
    if (widget.player.partyPlayback) await widget.player.reset();
    if (mounted) await load();
  }

  Future<void> action(Future<void> Function() task) async {
    if (pending) return;
    setState(() {
      pending = true;
      error = null;
    });
    try {
      await task();
    } catch (issue) {
      if (mounted) setState(() => error = issue.toString());
    } finally {
      if (mounted) setState(() => pending = false);
    }
  }

  Future<void> create() => action(() async {
    final name = await prompt(context, 'Create a room', 'Room name');
    if (name == null || !mounted) return;
    final result = await api.request(
      'POST',
      '$base/create',
      data: {'name': name, 'visibility': 'private'},
    );
    final id = label(result['roomId']);
    final found = await api.get('$base/$id');
    if (!mounted) return;
    setState(() => inviteCode = label(result['inviteCode']));
    await enter(object(found['room']));
  });

  Future<void> join([Json? entry]) => action(() async {
    String? code;
    String? password;
    if (entry == null) {
      code = await prompt(context, 'Join a room', 'Invite code');
      if (!mounted || code == null) return;
    }
    if (entry != null &&
        (entry['requires_password'] == 1 ||
            entry['requires_password'] == true)) {
      password = await prompt(
        context,
        'Room password',
        'Password',
        secret: true,
      );
      if (!mounted || password == null) return;
    }
    Future<Json> send() => api.request(
      'POST',
      '$base/join',
      data: {
        'code': ?code,
        if (entry != null) 'roomId': entry['id'],
        'password': ?password,
      },
    );
    Json joined;
    try {
      joined = await send();
    } on VaiFailure catch (issue) {
      if (!mounted ||
          password != null ||
          issue.status != 403 ||
          !issue.message.toLowerCase().contains('password')) {
        rethrow;
      }
      password = await prompt(
        context,
        'Room password',
        'Password',
        secret: true,
      );
      if (!mounted || password == null) return;
      joined = await send();
    }
    if (mounted) await enter(object(joined['room']));
  });

  Future<void> command(String name, [Json payload = const {}]) =>
      action(() async {
        final id = roomId;
        await api.request('POST', '$base/$id/$name', data: payload);
        if (!mounted || roomId != id) return;
        if (name == 'end' || name == 'leave') {
          await leaveRoom();
        } else if (name == 'chat') {
          chat.clear();
          await refreshChat(id);
        } else {
          await refreshRoom(id);
        }
      });

  Future<void> addTrack() async {
    final id = roomId;
    final selection = await Navigator.of(context).push<Json>(
      CupertinoPageRoute(builder: (_) => PartyTrackPicker(api: api)),
    );
    if (mounted && id == roomId && selection != null) {
      await command('queue', {'trackId': selection['id']});
    }
  }

  @override
  Widget build(BuildContext context) {
    final queue = rows(room?['queue'])
        .where((item) => item['played_at'] == null);
    final settings = object(room?['settings']);
    final isHost = room?['yourRole'] == 'host';
    return [
      Text('V Party', style: title(context, 42)),
      const SizedBox(height: 9),
      if (widget.user == null)
        EmptyState(
          CupertinoIcons.person_2_fill,
          'Listen together',
          'Sign in to join a room and share the queue in real time.',
          action: CupertinoButton(
            onPressed: widget.signIn,
            child: const Text('Sign in'),
          ),
        )
      else if (loading)
        const CupertinoActivityIndicator()
      else if (room == null) ...[
        Text(
          'Listen together with a shared queue and live chat.',
          style: caption(context),
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            Expanded(
              child: CNButton(
                label: 'Create room',
                onPressed: pending ? null : create,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CNButton(
                label: 'Join by code',
                onPressed: pending ? null : () => join(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 23),
        SectionTitle(
          'Available rooms',
          action: IconAction(CupertinoIcons.refresh, 'Refresh rooms', load),
        ),
        if (rooms.isEmpty)
          Text('No rooms available right now.', style: caption(context)),
        for (final entry in rooms)
          CupertinoListTile(
            title: Text(label(entry['name'])),
            subtitle: Text('@${label(entry['host_name'])}'),
            trailing: const CupertinoListTileChevron(),
            onTap: pending ? null : () => join(entry),
          ),
      ] else ...[
        SectionTitle(
          label(room!['name']),
          action: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: pending ? null : () => command(isHost ? 'end' : 'leave'),
            child: Text(isHost ? 'End room' : 'Leave'),
          ),
        ),
        Text(
          '${rows(room!['members']).length} listeners · ${label(room!['visibility'])}',
          style: caption(context),
        ),
        if (inviteCode != null)
          Text('Invite code: $inviteCode', style: title(context, 17)),
        const SizedBox(height: 20),
        SectionTitle(
          'Shared queue',
          action: canLead || settings['membersCanQueue'] == true
              ? IconAction(
                  CupertinoIcons.add,
                  'Add a track to the shared queue',
                  addTrack,
                )
              : null,
        ),
        if (queue.isEmpty) Text('No upcoming tracks.', style: caption(context)),
        for (final item in queue)
          CupertinoListTile(
            title: Text(label(item['title'], 'Track')),
            onTap: canLead && !pending
                ? () => command('control', {
                    'action': 'select',
                    'queueId': item['id'],
                  })
                : null,
            trailing: const Icon(CupertinoIcons.music_note),
          ),
        if (canLead)
          Row(
            children: [
              CupertinoButton(
                onPressed: pending
                    ? null
                    : () => command('control', {'action': 'play'}),
                child: const Text('Play'),
              ),
              CupertinoButton(
                onPressed: pending
                    ? null
                    : () => command('control', {'action': 'pause'}),
                child: const Text('Pause'),
              ),
              CupertinoButton(
                onPressed: pending
                    ? null
                    : () => command('control', {'action': 'next'}),
                child: const Text('Next'),
              ),
            ],
          ),
        const SizedBox(height: 13),
        const SectionTitle('Chat'),
        if (reaction != null)
          Text('Latest reaction: $reaction', style: caption(context)),
        Wrap(
          spacing: 4,
          children: [
            for (final (name, symbol) in [
              ('heart', '♥'),
              ('fire', '🔥'),
              ('clap', '👏'),
              ('wow', '😮'),
              ('dance', '♪'),
            ])
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                onPressed: pending
                    ? null
                    : () => command('reaction', {'reaction': name}),
                child: Semantics(label: name, child: Text(symbol)),
              ),
          ],
        ),
        for (final item in messages)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(
              '@${label(item['username'])}  ${label(item['body'])}',
              style: caption(context),
            ),
          ),
        if (canLead || settings['membersCanChat'] == true)
          Row(
            children: [
              Expanded(
                child: CupertinoTextField(
                  controller: chat,
                  placeholder: 'Message',
                  maxLength: 800,
                  onSubmitted: sendChat,
                ),
              ),
              IconAction(
                CupertinoIcons.arrow_up_circle_fill,
                'Send message',
                pending ? null : () => sendChat(chat.text),
              ),
            ],
          ),
      ],
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(error!, style: caption(context)),
        ),
    ].asSliverScreen();
  }

  void sendChat(String value) {
    if (value.trim().isNotEmpty) {
      unawaited(command('chat', {'body': value.trim()}));
    }
  }

  @override
  void dispose() {
    retry?.cancel();
    fallback?.cancel();
    updates?.cancel();
    unawaited(channel?.sink.close() ?? Future<void>.value());
    chat.dispose();
    super.dispose();
  }
}

class PartyTrackPicker extends StatefulWidget {
  const PartyTrackPicker({super.key, required this.api});
  final VaiApi api;
  @override
  State<PartyTrackPicker> createState() => _PartyTrackPickerState();
}

class _PartyTrackPickerState extends State<PartyTrackPicker> {
  Future<List<Json>>? results;
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('Add a track')),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CupertinoSearchTextField(
            autofocus: true,
            placeholder: 'Search tracks, then submit',
            onSubmitted: (query) {
              if (query.trim().length >= 2) {
                setState(
                  () => results = widget.api.search(query.trim(), 'songs'),
                );
              }
            },
          ),
          if (results != null)
            FutureBuilder<List<Json>>(
              future: results,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CupertinoActivityIndicator();
                }
                if (snapshot.hasError) {
                  return Text(
                    snapshot.error.toString(),
                    style: caption(context),
                  );
                }
                return Column(
                  children: [
                    for (final item in snapshot.data ?? <Json>[])
                      TrackRow(
                        api: widget.api,
                        track: Track(item),
                        index: 0,
                        onTap: () => Navigator.pop(context, item),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    ),
  );
}
