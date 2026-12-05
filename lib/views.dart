part of 'main.dart';

class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.api,
    this.track,
    this.source = '',
    this.size = 54,
    this.radius = 14,
    this.index = 0,
  });
  final VaiApi api;
  final Track? track;
  final String source;
  final double size;
  final double radius;
  final int index;

  Widget fallback(int? decodeWidth) {
    final tone = switch ((track?.id.hashCode ?? index) % 4) {
      0 => violet,
      1 => pink,
      2 => const Color(0xff527bff),
      _ => const Color(0xff08c4ac),
    };
    return ColoredBox(
      color: const Color(0xff131818),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            heroArt,
            cacheWidth: decodeWidth,
            fit: BoxFit.cover,
            alignment: Alignment(.65 - index % 4 * .42, .05),
            color: tone.withValues(alpha: .64),
            colorBlendMode: BlendMode.multiply,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tone.withValues(alpha: .18),
                  const Color(0x00120d1c),
                  const Color(0x66120d1c),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final decodeWidth = kIsWeb || !size.isFinite
        ? null
        : (size * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
            64,
            1024,
          );
    final path = track?.art ?? source;
    final target = Uri.tryParse(path);
    final uri = path.isEmpty || target == null
        ? null
        : Uri.parse(VaiApi.origin).resolveUri(target);
    final sameOrigin = uri?.origin == VaiApi.origin;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: uri != null && uri.scheme == 'https' && !kIsWeb
            ? Image.network(
                uri.toString(),
                headers: sameOrigin ? api.mediaHeaders : null,
                fit: BoxFit.cover,
                cacheWidth: decodeWidth,
                errorBuilder: (_, _, _) => fallback(decodeWidth),
                frameBuilder: (_, image, frame, sync) =>
                    sync || frame != null ? image : fallback(decodeWidth),
              )
            : fallback(decodeWidth),
      ),
    );
  }
}

class AppearanceChoice extends StatelessWidget {
  const AppearanceChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(0, 34),
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        width: double.infinity,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? mint : const Color(0x00000000),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: caption(context).copyWith(
            color: selected ? const Color(0xff080d0c) : ink(context),
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    ),
  );
}

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.api,
    required this.track,
    required this.onTap,
  });
  final VaiApi api;
  final Track? track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final night = dark(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final height =
            (constraints.maxWidth * .54).clamp(177.0, 214.0) +
            (textScale - 1).clamp(0, 2) * 70;
        final cover = (constraints.maxWidth * .35).clamp(82.0, 176.0);
        return Container(
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: night ? const Color(0x2dffffff) : const Color(0x18000000),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: night
                  ? const [
                      Color(0xff1a1b1b),
                      Color(0xff111414),
                      Color(0xff0a1d18),
                    ]
                  : const [
                      Color(0xfffefefe),
                      Color(0xffecf4f1),
                      Color(0xffdef2e9),
                    ],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 59,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.circle_fill,
                            color: accent(context),
                            size: 6,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'CURATED FOR YOUR WAY',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: caption(context).copyWith(
                                color: accent(context),
                                fontWeight: FontWeight.w700,
                                letterSpacing: .5,
                                fontSize: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Music should feel',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: title(
                          context,
                          (constraints.maxWidth * .073).clamp(18, 30),
                        ).copyWith(height: 1.03),
                      ),
                      Text(
                        'like you.',
                        style: title(
                          context,
                          (constraints.maxWidth * .073).clamp(18, 30),
                        ).copyWith(height: 1.04, color: accent(context)),
                      ),
                      const SizedBox(height: 9),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 35),
                        borderRadius: BorderRadius.circular(20),
                        color: mint,
                        onPressed: onTap,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.play_fill,
                              color: Color(0xff080d0c),
                              size: 11,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Start listening',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: caption(context).copyWith(
                                  color: const Color(0xff080d0c),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 41,
                child: Center(
                  child: Transform.rotate(
                    angle: .087,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55000000),
                            blurRadius: 16,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Artwork(
                        api: api,
                        track: track,
                        size: cover,
                        radius: 19,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading(
    this.heading,
    this.subtitle, {
    super.key,
    this.actionLabel,
    this.action,
  });
  final String heading;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: title(context, 20)),
            const SizedBox(height: 3),
            Text(subtitle, style: caption(context).copyWith(fontSize: 10)),
          ],
        ),
      ),
      if (actionLabel != null) ...[
        const SizedBox(width: 8),
        CupertinoButton(
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: surface(context),
          borderRadius: BorderRadius.circular(18),
          onPressed: action,
          child: Text(
            actionLabel!,
            style: caption(context).copyWith(
              fontSize: 11,
              color: ink(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ],
  );
}

class TrackRail extends StatelessWidget {
  const TrackRail({
    super.key,
    required this.api,
    required this.tracks,
    required this.onPlay,
    this.columns = 3,
  });
  final VaiApi api;
  final List<Track> tracks;
  final ValueChanged<int> onPlay;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 11.0;
      final size = (constraints.maxWidth - gap * (columns - 1)) / columns;
      final textHeight = MediaQuery.textScalerOf(context)
          .scale(30)
          .clamp(32.0, 70.0);
      return SizedBox(
        height: size + textHeight + 8,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: tracks.length,
          separatorBuilder: (_, _) => const SizedBox(width: gap),
          itemBuilder: (_, index) => TrackCard(
            api: api,
            track: tracks[index],
            index: index,
            width: size,
            featured: columns == 2,
            onTap: () => onPlay(index),
          ),
        ),
      );
    },
  );
}

class TrackCard extends StatelessWidget {
  const TrackCard({
    super.key,
    required this.api,
    required this.track,
    required this.index,
    required this.onTap,
    required this.width,
    this.featured = false,
  });
  final VaiApi api;
  final Track track;
  final int index;
  final VoidCallback onTap;
  final double width;
  final bool featured;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      alignment: Alignment.topLeft,
      onPressed: onTap,
      child: featured
          ? ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: SizedBox.square(
                dimension: width,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Artwork(
                      api: api,
                      track: track,
                      size: width,
                      radius: 0,
                      index: index,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xcc050505)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'DISCOVER',
                            style: caption(context).copyWith(
                              color: mint,
                              fontSize: 9,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            track.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: title(
                              context,
                              17,
                            ).copyWith(color: const Color(0xfff8f8f8)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Artwork(
                  api: api,
                  track: track,
                  size: width,
                  radius: 15,
                  index: index,
                ),
                const SizedBox(height: 7),
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: title(context, 12),
                ),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption(context).copyWith(fontSize: 10),
                ),
              ],
            ),
    ),
  );
}

class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.api,
    required this.track,
    required this.index,
    required this.onTap,
    this.onMore,
    this.ranked = false,
  });
  final VaiApi api;
  final Track track;
  final int index;
  final VoidCallback onTap;
  final VoidCallback? onMore;
  final bool ranked;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (ranked)
        SizedBox(
          width: 20,
          child: Text(
            '${index + 1}',
            style: caption(context).copyWith(fontSize: 10),
          ),
        ),
      Expanded(
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 5),
          onPressed: onTap,
          child: Row(
            children: [
              Artwork(
                api: api,
                track: track,
                index: index,
                size: 48,
                radius: 12,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: title(context, 16),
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
      if (ranked)
        IconAction(CupertinoIcons.play_fill, 'Play ${track.title}', onTap)
      else if (onMore != null)
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          onPressed: onMore,
          child: Icon(
            CupertinoIcons.ellipsis,
            color: muted(context),
            semanticLabel: 'Options for ${track.title}',
          ),
        ),
    ],
  );
}

class SignIn extends StatefulWidget {
  const SignIn({super.key, required this.api});
  final VaiApi api;
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final identifier = TextEditingController();
  final password = TextEditingController();
  String? error;
  bool busy = false;

  Future<void> submit() async {
    if (busy) return;
    if (identifier.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'Enter your email or username and password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final account = await widget.api.login(
        identifier.text.trim(),
        password.text,
      );
      if (mounted) Navigator.pop(context, account);
    } catch (issue) {
      if (mounted) {
        setState(() {
          error = issue is VaiFailure ? issue.message : 'Could not reach VAI.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('VAI Account')),
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                Text('Sign in to VAI', style: title(context, 34)),
                const SizedBox(height: 8),
                Text(
                  'Access your music, saved tracks and V Party.',
                  style: caption(context),
                ),
                const SizedBox(height: 21),
                CupertinoTextField(
                  controller: identifier,
                  placeholder: 'Email or username',
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username],
                  padding: const EdgeInsets.all(15),
                ),
                const SizedBox(height: 10),
                CupertinoTextField(
                  controller: password,
                  placeholder: 'Password',
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  padding: const EdgeInsets.all(15),
                  onSubmitted: (_) => submit(),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Color(0xffff749e)),
                    ),
                  ),
                const SizedBox(height: 16),
                if (busy)
                  const CNProgressIndicator(
                    style: CNProgressStyle.spinner,
                    autoHideOnModal: false,
                  )
                else
                  VaiGlassButton(label: 'Sign in', onPressed: submit),
                CupertinoButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final account = await Navigator.of(context)
                              .push<Json>(
                                CupertinoPageRoute(
                                  builder: (_) => SignupPage(api: widget.api),
                                ),
                              );
                          if (account != null && context.mounted) {
                            Navigator.pop(context, account);
                          }
                        },
                  child: const Text('Create an account with an email code'),
                ),
                CupertinoButton(
                  onPressed: busy
                      ? null
                      : () => launchUrl(
                          Uri.parse('${VaiApi.origin}/auth'),
                          mode: LaunchMode.externalApplication,
                        ),
                  child: const Text('Recover your account'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    identifier.dispose();
    password.dispose();
    super.dispose();
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.api,
    required this.signedIn,
    required this.signIn,
    required this.tracks,
    required this.detail,
  });
  final VaiApi api;
  final bool signedIn;
  final VoidCallback signIn;
  final Widget Function(List<Track>) tracks;
  final void Function(Json, bool) detail;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String query = '';
  final searchController = CNSearchBarController();
  static const categories = ['songs', 'artists', 'releases'];
  Timer? debounce;
  String category = 'songs';
  int request = 0;
  bool busy = false;
  String? error;
  List<Json> result = [];

  void search() {
    debounce?.cancel();
    final value = query.trim();
    final token = ++request;
    setState(() {
      error = null;
      busy = value.length >= 2;
    });
    if (value.length < 2) {
      setState(() => result = []);
      return;
    }
    debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final data = widget.signedIn
            ? await widget.api.search(value, category)
            : category == 'songs'
            ? sampleTracks
                  .where(
                    (track) => '${track.title} ${track.artist}'
                        .toLowerCase()
                        .contains(value.toLowerCase()),
                  )
                  .map((track) => track.json)
                  .toList()
            : <Json>[];
        if (mounted && token == request) {
          setState(() {
            result = data;
            busy = false;
          });
        }
      } catch (issue) {
        if (mounted && token == request) {
          setState(() {
            error = issue.toString();
            busy = false;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => [
    Text('Search', style: title(context, 42)),
    const SizedBox(height: 15),
    CNSearchBar(
      controller: searchController,
      placeholder: 'Tracks, artists, albums',
      expandable: false,
      initiallyExpanded: true,
      labelFontFamily: vaiFont,
      recentsAutosaveName: 'vai-catalog',
      onChanged: (value) {
        query = value;
        search();
      },
    ),
    const SizedBox(height: 12),
    CNSegmentedControl(
      labels: const ['Tracks', 'Artists', 'Releases'],
      labelFontFamily: vaiFont,
      selectedIndex: categories.indexOf(category),
      onValueChanged: (index) {
        if (categories[index] == category) return;
        unawaited(HapticFeedback.selectionClick());
        setState(() {
          category = categories[index];
          result = [];
        });
        search();
      },
    ),
    const SizedBox(height: 13),
    if (!widget.signedIn)
      CupertinoButton(
        onPressed: widget.signIn,
        child: const Text('Sign in to search the VAI catalog'),
      ),
    if (busy)
      const Padding(
        padding: EdgeInsets.all(22),
        child: CNProgressIndicator(
          style: CNProgressStyle.spinner,
          autoHideOnModal: false,
        ),
      )
    else if (error != null)
      EmptyState(
        CupertinoIcons.exclamationmark_circle,
        'Search unavailable',
        error!,
      )
    else if (query.trim().length < 2)
      const EmptyState(
        CupertinoIcons.search,
        'Find your next favorite',
        'Enter at least two characters to search.',
      )
    else if (result.isEmpty)
      const EmptyState(
        CupertinoIcons.music_note,
        'No results',
        'Try another artist or title.',
      )
    else if (category == 'songs')
      widget.tracks(result.map(Track.new).toList())
    else
      for (final item in result)
        CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 6),
          onPressed: () => widget.detail(item, category == 'artists'),
          child: Row(
            children: [
              Artwork(
                api: widget.api,
                source: label(
                  item['artwork'],
                  label(item['coverHQ'], label(item['cover'])),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label(item['name'], label(item['title'], 'Untitled')),
                  style: title(context, 17),
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 15,
                color: muted(context),
              ),
            ],
          ),
        ),
  ].asSliverScreen();

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }
}

class CatalogDetail extends StatefulWidget {
  const CatalogDetail({
    super.key,
    required this.name,
    required this.api,
    required this.future,
    required this.tracks,
    this.image = '',
    this.releaseSaved,
    this.onSaveRelease,
  });
  final String name;
  final VaiApi api;
  final Future<Json> future;
  final Widget Function(List<Track>) tracks;
  final String image;
  final bool? releaseSaved;
  final Future<void> Function(Json release, bool saved)? onSaveRelease;

  @override
  State<CatalogDetail> createState() => _CatalogDetailState();
}

class _CatalogDetailState extends State<CatalogDetail> {
  late bool saved = widget.releaseSaved ?? false;
  bool saving = false;

  Future<void> toggle(Json release) async {
    if (saving || widget.onSaveRelease == null) return;
    setState(() => saving = true);
    try {
      await widget.onSaveRelease!(release, saved);
      if (mounted) setState(() => saved = !saved);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: CupertinoNavigationBar(middle: Text(widget.name)),
    child: SafeArea(
      child: FutureBuilder<Json>(
        future: widget.future,
        builder: (context, snapshot) {
          final data = snapshot.data ?? {};
          final values = rows(
            data['tracks'] ?? object(data['album'])['tracks'],
          );
          final artist = object(data['artist']);
          final art = label(artist['artworkHQ'], widget.image);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Artwork(
                  api: widget.api,
                  source: art,
                  size: 174,
                  radius: 29,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                widget.name,
                textAlign: TextAlign.center,
                style: title(context, 34),
              ),
              if (snapshot.hasData && widget.onSaveRelease != null)
                Center(
                  child: CNButton(
                    label: saved ? 'Remove from Library' : 'Save release',
                    onPressed: saving
                        ? null
                        : () => toggle(object(data['album'])),
                  ),
                ),
              const SizedBox(height: 20),
              if (snapshot.connectionState == ConnectionState.waiting)
                const CNProgressIndicator(
                  style: CNProgressStyle.spinner,
                  autoHideOnModal: false,
                )
              else if (snapshot.hasError)
                EmptyState(
                  CupertinoIcons.exclamationmark_circle,
                  'Could not load',
                  snapshot.error.toString(),
                )
              else if (values.isEmpty)
                const EmptyState(
                  CupertinoIcons.music_note_list,
                  'No tracks yet',
                  'Tracks in this collection will appear here.',
                )
              else
                widget.tracks(values.map(Track.new).toList()),
            ],
          );
        },
      ),
    ),
  );
}

class _BlurredPlayerArtwork extends StatefulWidget {
  const _BlurredPlayerArtwork({
    required this.api,
    required this.path,
    required this.opacity,
  });

  final VaiApi api;
  final String path;
  final double opacity;

  @override
  State<_BlurredPlayerArtwork> createState() => _BlurredPlayerArtworkState();
}

class _BlurredPlayerArtworkState extends State<_BlurredPlayerArtwork> {
  ImageStream? stream;
  ImageStreamListener? listener;
  ui.Image? blurred;
  int revision = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (stream == null) resolveArtwork();
  }

  @override
  void didUpdateWidget(_BlurredPlayerArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) resolveArtwork();
  }

  void resolveArtwork() {
    detachListener();
    final request = ++revision;
    blurred?.dispose();
    blurred = null;
    final path = Uri.tryParse(widget.path);
    final uri = path == null ? null : Uri.parse(VaiApi.origin).resolveUri(path);
    final ImageProvider<Object> source =
        widget.path.isNotEmpty && uri?.scheme == 'https' && !kIsWeb
        ? NetworkImage(
            uri.toString(),
            headers: uri!.origin == VaiApi.origin
                ? widget.api.mediaHeaders
                : null,
          )
        : const AssetImage(heroArt);
    stream = ResizeImage(
      source,
      width: 64,
    ).resolve(createLocalImageConfiguration(context));
    listener = ImageStreamListener((frame, _) {
      detachListener();
      unawaited(rasterize(frame, request));
    }, onError: (_, _) => detachListener());
    stream!.addListener(listener!);
  }

  void detachListener() {
    final current = listener;
    if (current != null) stream?.removeListener(current);
    listener = null;
  }

  Future<void> rasterize(ImageInfo frame, int request) async {
    const bounds = Rect.fromLTWH(0, 0, 64, 64);
    final image = frame.image;
    final dimension = math.min(image.width, image.height).toDouble();
    final source = Rect.fromCenter(
      center: Offset(image.width / 2, image.height / 2),
      width: dimension,
      height: dimension,
    );
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..saveLayer(
        bounds,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: 9,
            sigmaY: 9,
            tileMode: TileMode.clamp,
          ),
      )
      ..drawImageRect(image, source, bounds, Paint())
      ..restore();
    final picture = recorder.endRecording();
    try {
      final result = await picture.toImage(64, 64);
      if (!mounted || request != revision) {
        result.dispose();
        return;
      }
      setState(() => blurred = result);
    } on StateError {
      // The opaque player surface remains usable if rasterization fails.
    } finally {
      picture.dispose();
      frame.dispose();
    }
  }

  @override
  void dispose() {
    detachListener();
    blurred?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: RawImage(
      image: blurred,
      fit: BoxFit.cover,
      opacity: AlwaysStoppedAnimation(widget.opacity),
    ),
  );
}

class NowPlaying extends StatefulWidget {
  const NowPlaying({
    super.key,
    required this.player,
    required this.api,
    required this.toggleLike,
    required this.liked,
    required this.run,
    required this.menu,
    required this.artist,
    required this.album,
    required this.playlist,
    this.customAccent,
  });
  final VaiPlayer player;
  final VaiApi api;
  final Future<void> Function(Track) toggleLike;
  final bool Function(Track) liked;
  final Future<void> Function(Future<void> Function()) run;
  final Future<void> Function(Track) menu;
  final Future<void> Function(String) artist;
  final Future<void> Function(Track) album;
  final Future<void> Function(Track) playlist;
  final Color? customAccent;
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying> {
  bool queueVisible = false;
  final scrub = ValueNotifier<double?>(null);
  late final StreamSubscription<void> _sequence = widget
      .player
      .audio
      .sequenceStateStream
      .listen((_) {
        if (mounted) setState(() {});
      });

  @override
  void initState() {
    super.initState();
    _sequence;
  }

  Future<void> perform(Future<void> Function() action) async {
    await widget.run(action);
    if (mounted) setState(() {});
  }

  Future<void> chooseSleepTimer() async {
    final player = widget.player;
    final result = await showGlassSheet<DateTime>(
      context: context,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      builder: (context) => SleepTimerPage(initial: player.sleepUntil),
    );
    if (!mounted || result == null) return;
    player.setSleepTimer(result == SleepTimerPage.cancelTimer ? null : result);
    setState(() {});
  }

  String time(Duration duration) {
    final seconds = duration.inSeconds.clamp(0, 360000);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  Widget ambient(Track track, bool night) => Positioned.fill(
    child: IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: night ? const Color(0xff0a1011) : CupertinoColors.white,
          ),
          _BlurredPlayerArtwork(
            api: widget.api,
            path: track.art,
            opacity: night ? .28 : .13,
          ),
        ],
      ),
    ),
  );

  Widget progress(Track track, Color tint) {
    final player = widget.player;
    return StreamBuilder<Duration>(
      stream: player.audio.positionStream,
      initialData: player.audio.position,
      builder: (context, snapshot) {
        final duration =
            player.audio.duration ?? Duration(seconds: track.duration);
        final max = duration.inMilliseconds.clamp(1, 200000000).toDouble();
        return ValueListenableBuilder<double?>(
          valueListenable: scrub,
          builder: (context, pending, _) {
            final value =
                (pending ??
                        (snapshot.data ?? Duration.zero).inMilliseconds
                            .toDouble())
                    .clamp(0.0, max);
            return Column(
              children: [
                Semantics(
                  label: 'Playback position',
                  child: PlayerTrackSlider(
                    value: value,
                    max: max,
                    tint: tint,
                    semanticFormatter: (value) =>
                        time(Duration(milliseconds: value.round())),
                    onChangeStart: (_) =>
                        unawaited(HapticFeedback.selectionClick()),
                    onChanged: player.partyPlayback
                        ? null
                        : (value) => scrub.value = value,
                    onChangeEnd: player.partyPlayback
                        ? null
                        : (value) => perform(() async {
                            try {
                              await player.audio.seek(
                                Duration(milliseconds: value.round()),
                              );
                            } finally {
                              if (mounted) scrub.value = null;
                            }
                          }),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      time(Duration(milliseconds: value.round())),
                      style: clockStyle(context),
                    ),
                    Text(time(duration), style: clockStyle(context)),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  TextStyle clockStyle(BuildContext context) => caption(context).copyWith(
    fontFamily: vaiMonoFont,
    fontFamilyFallback: const [vaiFont, ...vaiFontFallback],
    fontSize: 11,
    fontFeatures: const [ui.FontFeature.tabularFigures()],
  );

  Widget playButton(bool night) {
    final player = widget.player;
    return StreamBuilder<bool>(
      stream: player.audio.playingStream,
      initialData: player.audio.playing,
      builder: (context, state) {
        final playing = state.data == true;
        final name = playing ? 'Pause' : 'Play';
        final glyph = playing
            ? CupertinoIcons.pause_fill
            : CupertinoIcons.play_fill;
        return LiquidGlass(
          glass: Glass.regular.tint(
            night ? const Color(0xeaffffff) : const Color(0xef111517),
          ),
          shape: const GlassShape.circle(),
          minSize: const Size.square(58),
          adaptiveForeground: false,
          onPressed: () {
            unawaited(HapticFeedback.lightImpact());
            unawaited(perform(player.toggle));
          },
          child: player.loading
              ? const CNProgressIndicator(
                  style: CNProgressStyle.spinner,
                  autoHideOnModal: false,
                )
              : AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  switchInCurve: springCurve,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Semantics(
                    key: ValueKey(playing),
                    label: name,
                    child: kIsWeb
                        ? Icon(
                            glyph,
                            size: 27,
                            color: night
                                ? const Color(0xff101515)
                                : const Color(0xffffffff),
                          )
                        : CNIcon(
                            customIcon: glyph,
                            size: 27,
                            color: night
                                ? const Color(0xff101515)
                                : const Color(0xffffffff),
                          ),
                  ),
                ),
        );
      },
    );
  }

  Widget playbackControls(bool night) {
    final player = widget.player;
    return GlassGroup(
      spacing: 9,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconAction(
            CupertinoIcons.shuffle,
            player.shuffle ? 'Shuffle on' : 'Shuffle off',
            () => setState(player.toggleShuffle),
            tint: player.shuffle ? accent(context) : null,
          ),
          IconAction(
            CupertinoIcons.backward_end_fill,
            'Previous track',
            () => perform(() => player.move(-1)),
          ),
          playButton(night),
          IconAction(
            CupertinoIcons.forward_end_fill,
            'Next track',
            () => perform(() => player.move(1)),
          ),
          IconAction(
            player.repeat == VaiRepeat.one
                ? CupertinoIcons.repeat_1
                : CupertinoIcons.repeat,
            'Repeat ${player.repeat.name}',
            () => perform(player.cycleRepeat),
            tint: player.repeat == VaiRepeat.off ? null : accent(context),
          ),
        ],
      ),
    );
  }

  Widget artworkAndInfo(Track track, double size, double radius, double gap) {
    final player = widget.player;
    final release = label(track.json['releaseId']);
    final artwork = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, 20),
            blurRadius: 45,
          ),
        ],
      ),
      child: Artwork(api: widget.api, track: track, size: size, radius: radius),
    );
    final liked = widget.liked(track);
    return Column(
      children: [
        StreamBuilder<bool>(
          stream: player.audio.playingStream,
          initialData: player.audio.playing,
          builder: (context, state) => AnimatedScale(
            scale: state.data == true ? 1.012 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: springCurve,
            child: artwork,
          ),
        ),
        SizedBox(height: gap),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: release.isEmpty || track.sample
                        ? null
                        : () {
                            Navigator.pop(context);
                            unawaited(widget.album(track));
                          },
                    child: Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          title(
                            context,
                            (MediaQuery.sizeOf(context).width * .049).clamp(
                              18,
                              24,
                            ),
                          ).copyWith(
                            fontFamily: 'SohneBreit',
                            fontFamilyFallback: const [vaiFont, 'Rokh'],
                            fontWeight: FontWeight.w700,
                            letterSpacing:
                                -(MediaQuery.sizeOf(context).width * .049)
                                    .clamp(18, 24) *
                                .035,
                          ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  GestureDetector(
                    onTap: track.sample
                        ? null
                        : () {
                            Navigator.pop(context);
                            unawaited(widget.artist(track.artist));
                          },
                    child: Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: caption(context).copyWith(
                        fontSize: (MediaQuery.sizeOf(context).width * .036)
                            .clamp(13, 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconAction(
              liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
              liked ? 'Unlike track' : 'Like track',
              track.sample
                  ? null
                  : () => perform(() => widget.toggleLike(track)),
              tint: liked ? accent(context) : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget queue(double height) {
    final player = widget.player;
    final start = player.index + 1;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Up next', style: title(context, 23))),
              Text(
                '${player.queue.length - player.index} tracks',
                style: caption(context),
              ),
            ],
          ),
          if (player.current case final current?)
            Container(
              height: 65,
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: mint.withValues(alpha: .13),
                border: Border.all(
                  color: accent(context).withValues(alpha: .45),
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Semantics(
                selected: true,
                label: 'Now playing',
                child: TrackRow(
                  api: widget.api,
                  track: current,
                  index: player.index,
                  onTap: () => setState(() => queueVisible = false),
                ),
              ),
            ),
          if (start < player.queue.length)
            Expanded(
              child: material.ReorderableListView.builder(
                buildDefaultDragHandles: false,
                itemCount: player.queue.length - start,
                onReorderItem: (oldIndex, newIndex) {
                  setState(
                    () => player.reorder(start + oldIndex, start + newIndex),
                  );
                  unawaited(HapticFeedback.selectionClick());
                },
                itemBuilder: (context, index) {
                  final position = start + index;
                  final track = player.queue[position];
                  return Row(
                    key: ValueKey((position, track.id)),
                    children: [
                      Expanded(
                        child: TrackRow(
                          api: widget.api,
                          track: track,
                          index: index,
                          onTap: () => perform(
                            () => player.start(player.queue, position),
                          ),
                        ),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(
                            CupertinoIcons.line_horizontal_3,
                            semanticLabel: 'Reorder track',
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    final screen = MediaQuery.sizeOf(context);
    final short = screen.height <= 680;
    final night = dark(context);
    final art = short
        ? (screen.height * .29).clamp(120.0, 220.0)
        : (screen.height * .32).clamp(190.0, 310.0);
    final sliderTint =
        widget.customAccent ??
        (night ? const Color(0xfff8f8f8) : const Color(0xff111517));
    return CupertinoPageScaffold(
      backgroundColor: night ? const Color(0xff0a1011) : CupertinoColors.white,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ambient(track, night),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    short ? 9 : 13,
                    22,
                    short ? 12 : 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - (short ? 21 : 37))
                          .clamp(0, double.infinity),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 410),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 35,
                              height: 4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(9),
                                color: ink(context).withValues(alpha: .39),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconAction(
                                  CupertinoIcons.chevron_down,
                                  'Close Now Playing',
                                  () => Navigator.pop(context),
                                ),
                                IconAction(
                                  CupertinoIcons.ellipsis,
                                  'Playback options',
                                  () => unawaited(
                                    perform(() => widget.menu(track)),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: short
                                  ? 8
                                  : (screen.height * .025).clamp(12, 24),
                            ),
                            AnimatedSize(
                              alignment: Alignment.topCenter,
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 360),
                              curve: springCurve,
                              child: queueVisible && !player.partyPlayback
                                  ? queue(
                                      (screen.height * .36).clamp(210.0, 370.0),
                                    )
                                  : artworkAndInfo(
                                      track,
                                      art.clamp(0, constraints.maxWidth - 44),
                                      (screen.width * .06).clamp(22.0, 32.0),
                                      short
                                          ? 15
                                          : (screen.height * .035).clamp(
                                              20.0,
                                              32.0,
                                            ),
                                    ),
                            ),
                            SizedBox(height: short ? 10 : 22),
                            progress(track, sliderTint),
                            SizedBox(height: short ? 5 : 15),
                            if (player.partyPlayback)
                              Text(
                                'Playback is controlled in V Party.',
                                style: caption(context),
                              )
                            else
                              playbackControls(night),
                            SizedBox(height: short ? 8 : 18),
                            if (!player.partyPlayback)
                              StreamBuilder<double>(
                                stream: player.audio.volumeStream,
                                initialData: player.audio.volume,
                                builder: (context, state) => Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.speaker_fill,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Semantics(
                                        label: 'Playback volume',
                                        child: PlayerTrackSlider(
                                          value: state.data ?? 1,
                                          tint: sliderTint,
                                          onChangeStart: (_) => unawaited(
                                            HapticFeedback.selectionClick(),
                                          ),
                                          onChanged: (value) => unawaited(
                                            player.audio.setVolume(value),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(
                                      CupertinoIcons.speaker_3_fill,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            SizedBox(height: short ? 7 : 16),
                            Container(
                              padding: EdgeInsets.only(top: short ? 7 : 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: ink(context).withValues(alpha: .17),
                                  ),
                                ),
                              ),
                              child: GlassGroup(
                                spacing: 10,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    IconAction(
                                      CupertinoIcons.list_bullet,
                                      queueVisible
                                          ? 'Hide queue'
                                          : 'Show queue',
                                      player.partyPlayback
                                          ? null
                                          : () => setState(
                                              () =>
                                                  queueVisible = !queueVisible,
                                            ),
                                      tint: queueVisible
                                          ? accent(context)
                                          : null,
                                    ),
                                    IconAction(
                                      CupertinoIcons.timer,
                                      'Sleep timer',
                                      player.partyPlayback
                                          ? null
                                          : chooseSleepTimer,
                                    ),
                                    IconAction(
                                      CupertinoIcons.share,
                                      'Share track',
                                      () => perform(() async {
                                        await SharePlus.instance.share(
                                          ShareParams(
                                            title: 'VAI · ${track.title}',
                                            text:
                                                '${track.title} — ${track.artist}',
                                          ),
                                        );
                                      }),
                                    ),
                                    IconAction(
                                      CupertinoIcons.music_note_list,
                                      'Add to playlist',
                                      track.sample
                                          ? null
                                          : () => perform(
                                              () => widget.playlist(track),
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
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_sequence.cancel());
    scrub.dispose();
    super.dispose();
  }
}

class SleepTimerPage extends StatefulWidget {
  const SleepTimerPage({super.key, this.initial});
  static final cancelTimer = DateTime.fromMillisecondsSinceEpoch(0);
  final DateTime? initial;
  @override
  State<SleepTimerPage> createState() => _SleepTimerPageState();
}

class _SleepTimerPageState extends State<SleepTimerPage> {
  late DateTime selected =
      widget.initial ?? DateTime.now().add(const Duration(minutes: 30));

  double minutes = 30;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: const Color(0x00000000),
    navigationBar: CupertinoNavigationBar(
      backgroundColor: const Color(0x00000000),
      middle: const Text('Sleep timer'),
      leading: IconAction(
        CupertinoIcons.xmark,
        'Close',
        () => Navigator.pop(context),
      ),
    ),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${minutes.round()} minutes',
                  style: title(context, 19),
                ),
              ),
              CNStepper(
                value: minutes,
                min: 5,
                max: 180,
                step: 5,
                autoHideOnModal: false,
                semanticLabel: 'Sleep timer minutes',
                onChanged: (value) {
                  unawaited(HapticFeedback.selectionClick());
                  setState(() => minutes = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 9),
          VaiGlassButton(
            label: 'Stop after ${minutes.round()} minutes',
            onPressed: () {
              Navigator.pop(
                context,
                DateTime.now().add(Duration(minutes: minutes.round())),
              );
            },
          ),
          const SizedBox(height: 22),
          Text('Stop playback at', style: title(context, 23)),
          const SizedBox(height: 12),
          CNDatePicker(
            value: selected,
            mode: CNDatePickerMode.time,
            style: CNDatePickerStyle.wheels,
            onChanged: (value) => setState(() => selected = value),
            semanticLabel: 'Stop playback time',
            autoHideOnModal: false,
          ),
          CNButton(
            label: 'Set sleep timer',
            onPressed: () {
              final now = DateTime.now();
              var target = DateTime(
                now.year,
                now.month,
                now.day,
                selected.hour,
                selected.minute,
              );
              if (!target.isAfter(now)) {
                target = DateTime(
                  now.year,
                  now.month,
                  now.day + 1,
                  selected.hour,
                  selected.minute,
                );
              }
              Navigator.pop(context, target);
            },
            config: const CNButtonConfig(style: CNButtonStyle.prominentGlass),
          ),
          if (widget.initial != null)
            CupertinoButton(
              onPressed: () =>
                  Navigator.pop(context, SleepTimerPage.cancelTimer),
              child: const Text('Cancel active timer'),
            ),
        ],
      ),
    ),
  );
}

Future<String?> prompt(
  BuildContext context,
  String title,
  String hint, {
  bool secret = false,
}) async {
  final answer = await CNAlert.show<bool>(
    context: context,
    title: title,
    fontFamily: vaiFont,
    textFields: [CNAlertTextField(placeholder: hint, obscureText: secret)],
    actions: const [
      CNAlertAction(label: 'Cancel', value: false, isCancel: true),
      CNAlertAction(label: 'Continue', value: true, isDefault: true),
    ],
  );
  if (answer?.value != true || answer!.textFields.isEmpty) return null;
  final value = answer.textFields.single.trim();
  return value.isEmpty ? null : value;
}
