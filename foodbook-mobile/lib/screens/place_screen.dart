import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

class PlaceScreen extends ConsumerWidget {
  const PlaceScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeProvider(id));
    return Scaffold(
      body: place.when(
        data: (p) => _PlaceBody(place: p),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: ErrorRetry(error: e, onRetry: () => ref.invalidate(placeProvider(id))),
        ),
      ),
    );
  }
}

class _PlaceBody extends ConsumerStatefulWidget {
  const _PlaceBody({required this.place});

  final PlaceDetail place;

  @override
  ConsumerState<_PlaceBody> createState() => _PlaceBodyState();
}

class _PlaceBodyState extends ConsumerState<_PlaceBody> {
  String _sort = 'recent';
  final List<Review> _reviews = [];
  int _total = 0;
  int _page = 0;
  bool _loading = false;
  Object? _error;
  late bool _saved = widget.place.saved;

  PlaceDetail get p => widget.place;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void didUpdateWidget(covariant _PlaceBody old) {
    super.didUpdateWidget(old);
    if (old.place != widget.place) {
      _saved = widget.place.saved;
      _load(reset: true);
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref.read(apiProvider).reviews(p.id, sort: _sort, page: reset ? 0 : _page + 1);
      if (!mounted) return;
      setState(() {
        if (reset) {
          _reviews.clear();
          _page = 0;
        } else {
          _page++;
        }
        _reviews.addAll(page.items);
        _total = page.total;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleSave() async {
    if (!requireLogin(context, ref)) return;
    final next = !_saved;
    setState(() => _saved = next);
    try {
      await ref.read(apiProvider).setSaved(p.id, next);
      ref.invalidate(savedProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = !next);
      showMessage(context, S.of(context).errorText(e));
    }
  }

  Future<void> _toggleHelpful(int index) async {
    if (!requireLogin(context, ref)) return;
    final r = _reviews[index];
    try {
      final count = await ref.read(apiProvider).setHelpful(r.id, !r.helpfulByMe);
      if (!mounted) return;
      setState(() => _reviews[index] = r.copyWith(helpfulCount: count, helpfulByMe: !r.helpfulByMe));
    } catch (e) {
      if (mounted) showMessage(context, S.of(context).errorText(e));
    }
  }

  Future<void> _writeReview() async {
    if (!requireLogin(context, ref)) return;
    final changed = await context.push<bool>('/places/${p.id}/review');
    if (changed == true) {
      ref.invalidate(placeProvider(p.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final api = ref.watch(apiProvider);
    final color = categoryColor(p.category);
    return CustomScrollView(slivers: [
      SliverAppBar(
        pinned: true,
        expandedHeight: 180,
        backgroundColor: color,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            key: const Key('save-place'),
            tooltip: _saved ? s.savedLabel : s.save,
            icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleSave,
          ),
        ],
        flexibleSpace: FlexibleSpaceBar(
          title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          background: p.photoUrl != null
              ? Image.network(api.mediaUrl(p.photoUrl!), fit: BoxFit.cover)
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.6)]),
                  ),
                  child: Icon(categoryIcon(p.category), size: 80, color: Colors.white24),
                ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.list(children: [
          if (!p.verified)
            Card(
              color: Colors.amber.shade50,
              child: ListTile(leading: const Icon(Icons.info_outline), title: Text(s.notVerified)),
            ),
          Row(children: [
            if (p.rating != null) ...[
              Text(p.rating!.toStringAsFixed(1), style: theme.textTheme.headlineSmall),
              const SizedBox(width: 6),
              Stars(p.rating!, size: 20),
              const SizedBox(width: 6),
            ],
            Text(s.reviewsCount(p.reviewCount)),
          ]),
          const SizedBox(height: 4),
          Text([
            s.category(p.category),
            if (p.priceLevel != null) priceText(p.priceLevel),
            ...p.cuisines.map(s.cuisineLabel),
          ].join(' · ')),
          const SizedBox(height: 4),
          Row(children: [
            OpenBadge(p.openNow),
            if (p.openNow == null) Text(s.hoursUnknown, style: const TextStyle(color: Colors.grey)),
          ]),
          if (p.description != null) ...[
            const SizedBox(height: 12),
            Text(p.description!),
          ],
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.place),
            title: Text(p.address),
            subtitle: Text([p.neighborhood, p.city].whereType<String>().join(', ')),
          ),
          if (p.phone != null)
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.phone), title: Text(p.phone!)),
          if (p.website != null)
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.language), title: Text(p.website!)),
          if (p.hours.isNotEmpty) _HoursCard(hours: p.hours),
          if (p.popularDishes.isNotEmpty) ...[
            _Section(s.popularDishes),
            for (final d in p.popularDishes)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.thumb_up_alt_outlined),
                title: Text(d.name),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(d.rating.toStringAsFixed(1)),
                  const Icon(Icons.star, size: 16, color: Colors.amber),
                  Text('  ×${d.mentions}'),
                ]),
              ),
          ],
          if (p.dishes.isNotEmpty) ...[
            _Section(s.menu),
            for (final d in p.dishes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(d.name)),
                  if (d.priceMad != null) Text('${d.priceMad!.toStringAsFixed(0)} ${s.mad}'),
                ]),
              ),
          ],
          _Section(s.reviews),
          if (p.reviewCount > 0) _RatingBars(distribution: p.ratingDistribution, total: p.reviewCount),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('write-review'),
            onPressed: _writeReview,
            icon: const Icon(Icons.rate_review),
            label: Text(p.myReviewId == null ? s.writeReview : s.editReview),
          ),
          const SizedBox(height: 8),
          if (_total > 1)
            DropdownButton<String>(
              value: _sort,
              onChanged: (v) {
                setState(() => _sort = v!);
                _load(reset: true);
              },
              items: [
                DropdownMenuItem(value: 'recent', child: Text(s.sortRecent)),
                DropdownMenuItem(value: 'helpful', child: Text(s.sortHelpful)),
                DropdownMenuItem(value: 'rating_high', child: Text(s.sortHigh)),
                DropdownMenuItem(value: 'rating_low', child: Text(s.sortLow)),
              ],
            ),
          if (_reviews.isEmpty && !_loading && _error == null)
            Padding(padding: const EdgeInsets.all(16), child: Text(s.noReviews, textAlign: TextAlign.center)),
          for (var i = 0; i < _reviews.length; i++)
            ReviewCard(review: _reviews[i], onHelpful: () => _toggleHelpful(i)),
          if (_error != null) ErrorRetry(error: _error!, onRetry: () => _load(reset: _reviews.isEmpty)),
          if (_loading) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
          if (!_loading && _reviews.length < _total)
            TextButton(onPressed: _load, child: Text(s.loadMore)),
          const SizedBox(height: 32),
        ]),
      ),
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 6),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      );
}

class _HoursCard extends StatelessWidget {
  const _HoursCard({required this.hours});

  final List<Hours> hours;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final today = DateTime.now().weekday;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: const Icon(Icons.schedule),
      title: Text(s.hours),
      children: [
        for (var day = 1; day <= 7; day++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              SizedBox(
                width: 110,
                child: Text(s.days[day - 1],
                    style: TextStyle(fontWeight: day == today ? FontWeight.bold : FontWeight.normal)),
              ),
              Text(() {
                final slots = hours.where((h) => h.dayOfWeek == day).map((h) => '${h.opens}–${h.closes}').toList();
                return slots.isEmpty ? s.closedAllDay : slots.join(', ');
              }()),
            ]),
          ),
      ],
    );
  }
}

class _RatingBars extends StatelessWidget {
  const _RatingBars({required this.distribution, required this.total});

  final Map<int, int> distribution;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var star = 5; star >= 1; star--)
        Row(children: [
          SizedBox(width: 16, child: Text('$star')),
          const Icon(Icons.star, size: 14, color: Colors.amber),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : (distribution[star] ?? 0) / total,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                color: Colors.amber.shade600,
              ),
            ),
          ),
          SizedBox(width: 30, child: Text(' ${distribution[star] ?? 0}')),
        ]),
    ]);
  }
}

class ReviewCard extends ConsumerWidget {
  const ReviewCard({super.key, required this.review, this.onHelpful, this.showPlace = false});

  final Review review;
  final VoidCallback? onHelpful;
  final bool showPlace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final api = ref.watch(apiProvider);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            GestureDetector(
              onTap: () => context.push('/users/${review.author.username}'),
              child: Avatar(user: review.author, radius: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(showPlace ? review.placeName : review.author.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(s.timeAgo(review.createdAt), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
            Stars(review.rating.toDouble()),
          ]),
          if (review.text != null) ...[const SizedBox(height: 8), Text(review.text!)],
          if (review.dishes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final d in review.dishes)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${d.name} · ${d.rating}★'),
                ),
            ]),
          ],
          if (review.photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(api.mediaUrl(review.photos[i]), width: 90, height: 90, fit: BoxFit.cover),
                ),
              ),
            ),
          ],
          if (onHelpful != null && !review.mine)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onHelpful,
                icon: Icon(review.helpfulByMe ? Icons.thumb_up : Icons.thumb_up_outlined, size: 18),
                label: Text('${s.helpful} (${review.helpfulCount})'),
              ),
            )
          else if (review.helpfulCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${s.helpful} (${review.helpfulCount})', style: const TextStyle(color: Colors.grey)),
            ),
        ]),
      ),
    );
  }
}
