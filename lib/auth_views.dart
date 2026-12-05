part of 'main.dart';

enum _SignupStep { email, code, profile }

class SignupPage extends StatefulWidget {
  const SignupPage({super.key, required this.api});
  final VaiApi api;

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final email = TextEditingController();
  final code = TextEditingController();
  final username = TextEditingController();
  final name = TextEditingController();
  final year = TextEditingController();
  final region = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  _SignupStep step = _SignupStep.email;
  bool busy = false;
  String? feedback;

  Future<void> submit({bool resend = false}) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      feedback = null;
      busy = true;
    });
    try {
      if (resend) {
        await widget.api.resendSignup();
        if (mounted) setState(() => feedback = 'Verification code resent.');
        return;
      }
      switch (step) {
        case _SignupStep.email:
          await widget.api.startSignup(email.text.trim());
          if (mounted) setState(() => step = _SignupStep.code);
        case _SignupStep.code:
          await widget.api.verifySignup(code.text.trim());
          if (mounted) setState(() => step = _SignupStep.profile);
        case _SignupStep.profile:
          final account = await widget.api.finishSignup({
            'username': username.text.trim(),
            'firstName': name.text.trim(),
            'birthYear': int.tryParse(year.text.trim()),
            'region': region.text.trim().toUpperCase(),
            'password': password.text,
            'confirmPassword': confirm.text,
          });
          if (mounted) Navigator.pop(context, account);
      }
    } catch (issue) {
      if (mounted) {
        setState(
          () => feedback = issue is VaiFailure
              ? issue.message
              : 'Could not reach VAI. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    TextEditingController controller,
    String placeholder, {
    TextInputType? keyboard,
    Iterable<String>? hints,
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      keyboardType: keyboard,
      autofillHints: hints,
      obscureText: secret,
      enabled: !busy,
      autocorrect: false,
      padding: const EdgeInsets.all(14),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final heading = switch (step) {
      _SignupStep.email => 'Create your VAI account',
      _SignupStep.code => 'Verify your email',
      _SignupStep.profile => 'Finish your account',
    };
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('VAI Account')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CNPageControl(
              numberOfPages: _SignupStep.values.length,
              currentPage: step.index,
              currentPageIndicatorColor: accent(context),
              enabled: false,
              semanticLabel: 'Account creation progress',
            ),
            Text(heading, style: title(context, 31)),
            const SizedBox(height: 17),
            AutofillGroup(
              child: Column(
                children: [
                  if (step == _SignupStep.email)
                    field(
                      email,
                      'Email',
                      keyboard: TextInputType.emailAddress,
                      hints: const [AutofillHints.email],
                    ),
                  if (step == _SignupStep.code) ...[
                    Text(
                      'Enter the five-digit code sent to ${email.text.trim()}.',
                      style: caption(context),
                    ),
                    const SizedBox(height: 12),
                    field(
                      code,
                      'Verification code',
                      keyboard: TextInputType.number,
                      hints: const [AutofillHints.oneTimeCode],
                    ),
                    CupertinoButton(
                      onPressed: busy ? null : () => submit(resend: true),
                      child: const Text('Resend code'),
                    ),
                  ],
                  if (step == _SignupStep.profile) ...[
                    field(
                      name,
                      'First name',
                      hints: const [AutofillHints.givenName],
                    ),
                    field(
                      username,
                      'Username',
                      hints: const [AutofillHints.newUsername],
                    ),
                    field(year, 'Birth year', keyboard: TextInputType.number),
                    field(region, 'Two-letter country code, e.g. US'),
                    field(
                      password,
                      'Password',
                      secret: true,
                      hints: const [AutofillHints.newPassword],
                    ),
                    field(
                      confirm,
                      'Confirm password',
                      secret: true,
                      hints: const [AutofillHints.newPassword],
                    ),
                  ],
                ],
              ),
            ),
            if (feedback != null) ...[
              Text(feedback!, style: caption(context)),
              const SizedBox(height: 10),
            ],
            if (busy)
              const Center(child: CupertinoActivityIndicator())
            else
              VaiGlassButton(
                label: switch (step) {
                  _SignupStep.email => 'Send code',
                  _SignupStep.code => 'Verify email',
                  _SignupStep.profile => 'Create account',
                },
                onPressed: submit,
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in [
      email,
      code,
      username,
      name,
      year,
      region,
      password,
      confirm,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
}

class MusicOnboarding extends StatefulWidget {
  const MusicOnboarding({super.key, required this.api, required this.user});
  final VaiApi api;
  final Json user;
  @override
  State<MusicOnboarding> createState() => _MusicOnboardingState();
}

class _MusicOnboardingState extends State<MusicOnboarding> {
  final languages = <String>{};
  final genres = <String>{};
  final artists = <String, Json>{};
  final query = TextEditingController();
  List<Json> matches = [];
  List<Json> languageOptions = [];
  List<Json> genreOptions = [];
  bool pending = false;
  String? error;
  int minimum = 3;

  String get region => label(widget.user['region'], 'US');

  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> perform(Future<void> Function() task) async {
    if (pending) return;
    setState(() {
      pending = true;
      error = null;
    });
    try {
      await task();
    } catch (issue) {
      if (mounted) {
        setState(
          () => error = issue is VaiFailure
              ? issue.message
              : 'Could not reach VAI.',
        );
      }
    } finally {
      if (mounted) setState(() => pending = false);
    }
  }

  Future<void> load() => perform(() async {
    final config = await widget.api.get('${VaiApi.auth}/music/options', {
      'region': region,
    });
    if (!mounted) return;
    setState(() {
      languageOptions = rows(config['languages']);
      genreOptions = rows(config['genres']);
      minimum = (config['minimumArtists'] as num?)?.toInt() ?? 3;
    });
  });

  Json get preferences => {
    'languages': languages.toList(),
    'genres': genres.toList(),
    'artists': artists.keys.toList(),
  };

  Future<void> search() => perform(() async {
    FocusScope.of(context).unfocus();
    final result = await widget.api.request(
      'POST',
      '${VaiApi.auth}/signup/music/artists',
      data: {...preferences, 'region': region, 'query': query.text.trim()},
    );
    if (mounted) setState(() => matches = rows(result['artists']));
  });

  Future<void> finish() => perform(() async {
    await widget.api.request(
      'PUT',
      '${VaiApi.auth}/music/preferences',
      data: preferences,
    );
    final user = await widget.api.session();
    if (mounted) Navigator.pop(context, user);
  });

  Widget choices(List<Json> options, Set<String> selected) => Wrap(
    spacing: 6,
    children: [
      for (final item in options)
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: selected.contains(item['id'])
              ? accent(context).withValues(alpha: .18)
              : null,
          onPressed: pending
              ? null
              : () => setState(() {
                  final id = label(item['id']);
                  if (!selected.remove(id)) selected.add(id);
                  matches = [];
                }),
          child: Text(
            label(item['name'], label(item['id'])),
            style: caption(context),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final ready = languages.isNotEmpty && genres.isNotEmpty;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Your music')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SectionTitle('Music languages'),
            choices(languageOptions, languages),
            const SizedBox(height: 12),
            const SectionTitle('Genres'),
            choices(genreOptions, genres),
            const SizedBox(height: 12),
            Text('Choose at least $minimum artists', style: title(context, 21)),
            const SizedBox(height: 8),
            CupertinoSearchTextField(
              controller: query,
              enabled: ready && !pending,
              placeholder: 'Find an artist',
              onSubmitted: (_) => search(),
            ),
            CupertinoButton(
              onPressed: ready && !pending ? search : null,
              child: const Text('Browse artists'),
            ),
            for (final item in [
              ...artists.values,
              ...matches.where((row) => !artists.containsKey(row['id'])),
            ])
              CupertinoListTile(
                title: Text(label(item['name'])),
                trailing: Icon(
                  artists.containsKey(item['id'])
                      ? CupertinoIcons.check_mark
                      : CupertinoIcons.add,
                ),
                onTap: pending
                    ? null
                    : () => setState(() {
                        final id = label(item['id']);
                        if (artists.remove(id) == null && id.isNotEmpty) {
                          artists[id] = item;
                        }
                      }),
              ),
            if (error != null) Text(error!, style: caption(context)),
            if (error != null && languageOptions.isEmpty)
              CupertinoButton(
                onPressed: pending ? null : load,
                child: const Text('Retry'),
              ),
            if (pending) const Center(child: CupertinoActivityIndicator()),
            const SizedBox(height: 10),
            VaiGlassButton(
              label: 'Save and open VAI',
              onPressed: ready && artists.length >= minimum && !pending
                  ? finish
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }
}
