import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';
import 'place_screen.dart';

/// The "Profile" tab: your profile, or a login prompt.
class MyProfileTab extends ConsumerWidget {
  const MyProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final session = ref.watch(sessionProvider);
    if (!session.loggedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(s.profile), actions: const [_SettingsButton()]),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.person_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => context.push('/login'), child: Text(s.login)),
          ]),
        ),
      );
    }
    return ProfileScreen(username: session.user!.username);
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.username});

  final String username;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final profile = ref.watch(profileProvider(username));
    final reviews = ref.watch(userReviewsProvider(username));
    return Scaffold(
      appBar: AppBar(
        title: Text('@$username'),
        actions: [
          if (profile.value?.me ?? false) ...[
            IconButton(
              tooltip: s.logout,
              icon: const Icon(Icons.logout),
              onPressed: () => ref.read(sessionProvider.notifier).logout(),
            ),
            const _SettingsButton(),
          ],
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetry(error: e, onRetry: () => ref.invalidate(profileProvider(username))),
        data: (p) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider(username));
            ref.invalidate(userReviewsProvider(username));
          },
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              GestureDetector(
                onTap: p.me ? () => _changeAvatar(context, ref) : null,
                child: Avatar(
                  user: UserSummary(id: p.id, username: p.username, displayName: p.displayName, avatarUrl: p.avatarUrl),
                  radius: 36,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.displayName, style: Theme.of(context).textTheme.titleLarge),
                  if (p.city != null) Text(p.city!, style: const TextStyle(color: Colors.grey)),
                ]),
              ),
            ]),
            if (p.bio != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(p.bio!)),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _Stat(p.reviews, s.reviews.toLowerCase()),
              _Stat(p.questions, s.questionsLabel),
              _Stat(p.helpfulVotes, s.helpfulVotes),
            ]),
            if (p.me)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: () => _edit(context, ref, p),
                  icon: const Icon(Icons.edit),
                  label: Text(s.editProfile),
                ),
              ),
            const SizedBox(height: 16),
            Text(s.reviews, style: Theme.of(context).textTheme.titleMedium),
            reviews.when(
              loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => ErrorRetry(error: e, onRetry: () => ref.invalidate(userReviewsProvider(username))),
              data: (page) => Column(children: [
                for (final r in page.items)
                  InkWell(
                    onTap: () => context.push('/places/${r.placeId}'),
                    child: ReviewCard(review: r, showPlace: true),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _changeAvatar(BuildContext context, WidgetRef ref) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (file == null) return;
    try {
      final p = await ref.read(apiProvider).uploadAvatar(file);
      await ref.read(sessionProvider.notifier).updateUser(p);
      ref.invalidate(profileProvider(username));
    } catch (e) {
      if (context.mounted) showMessage(context, S.of(context).errorText(e));
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Profile p) async {
    final s = S.of(context);
    final name = TextEditingController(text: p.displayName);
    final bio = TextEditingController(text: p.bio ?? '');
    final city = TextEditingController(text: p.city ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.editProfile),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: s.displayName), maxLength: 60),
          TextField(controller: bio, decoration: InputDecoration(labelText: s.bio), maxLength: 300, maxLines: 3),
          TextField(controller: city, decoration: InputDecoration(labelText: s.city), maxLength: 80),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.save)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final updated = await ref.read(apiProvider).updateProfile(name.text.trim(), bio.text.trim(), city.text.trim());
      await ref.read(sessionProvider.notifier).updateUser(updated);
      ref.invalidate(profileProvider(username));
    } catch (e) {
      if (context.mounted) showMessage(context, s.errorText(e));
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text('$value', style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ]);
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: S.of(context).settings,
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => context.push('/settings'),
      );
}

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final saved = ref.watch(savedProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.saved)),
      body: !loggedIn
          ? Center(child: FilledButton(onPressed: () => context.push('/login'), child: Text(s.login)))
          : saved.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetry(error: e, onRetry: () => ref.invalidate(savedProvider)),
              data: (list) => list.isEmpty
                  ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(s.noSaved, textAlign: TextAlign.center)))
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(savedProvider.future),
                      child: ListView(children: [for (final p in list) PlaceTile(place: p)]),
                    ),
            ),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final _url = TextEditingController(text: ref.read(settingsProvider).apiUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.language, style: Theme.of(context).textTheme.titleMedium),
        RadioGroup<String?>(
          groupValue: settings.language,
          onChanged: (v) => ref.read(settingsProvider.notifier).setLanguage(v),
          child: Column(children: [
            RadioListTile<String?>(value: null, title: Text(s.systemLanguage)),
            const RadioListTile<String?>(value: 'fr', title: Text('Français')),
            const RadioListTile<String?>(value: 'en', title: Text('English')),
          ]),
        ),
        const SizedBox(height: 16),
        Text(s.serverUrl, style: Theme.of(context).textTheme.titleMedium),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'http://192.168.1.10:8080'),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: () async {
              await ref.read(settingsProvider.notifier).setApiUrl(_url.text);
              if (context.mounted) showMessage(context, '${s.serverUrl}: ${_url.text}');
            },
            child: Text(s.save),
          ),
        ),
      ]),
    );
  }
}
