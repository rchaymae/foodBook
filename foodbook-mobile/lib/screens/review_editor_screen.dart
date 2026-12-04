import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

/// Write or edit your review of a place: stars, text, dishes you tried and up to 5 photos.
class ReviewEditorScreen extends ConsumerStatefulWidget {
  const ReviewEditorScreen({super.key, required this.placeId});

  final int placeId;

  @override
  ConsumerState<ReviewEditorScreen> createState() => _ReviewEditorScreenState();
}

class _ReviewEditorScreenState extends ConsumerState<ReviewEditorScreen> {
  static const maxPhotos = 5;

  final _text = TextEditingController();
  final _dishName = TextEditingController();
  int _rating = 0;
  int _dishRating = 5;
  final List<DishRating> _dishes = [];
  List<String> _keptPhotos = [];
  final List<XFile> _newPhotos = [];
  int? _reviewId;
  bool _loading = true;
  bool _saving = false;
  PlaceDetail? _place;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final place = await ref.read(placeProvider(widget.placeId).future);
      _place = place;
      if (place.myReviewId != null) {
        final r = await ref.read(apiProvider).review(place.myReviewId!);
        _reviewId = r.id;
        _rating = r.rating;
        _text.text = r.text ?? '';
        _dishes.addAll(r.dishes);
        _keptPhotos = List.of(r.photos);
      }
    } catch (e) {
      if (mounted) showMessage(context, S.of(context).errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _dishName.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final room = maxPhotos - _keptPhotos.length - _newPhotos.length;
    if (room <= 0) {
      showMessage(context, S.of(context).maxPhotos);
      return;
    }
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1600, limit: room);
    if (picked.isEmpty || !mounted) return;
    setState(() => _newPhotos.addAll(picked.take(room)));
  }

  void _addDish() {
    final name = _dishName.text.trim();
    if (name.isEmpty || _dishes.length >= 10) return;
    setState(() {
      _dishes.add(DishRating(name, _dishRating));
      _dishName.clear();
      _dishRating = 5;
    });
  }

  Future<void> _publish() async {
    final s = S.of(context);
    if (_rating == 0) {
      showMessage(context, s.pickRating);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).saveReview(
            placeId: widget.placeId,
            reviewId: _reviewId,
            rating: _rating,
            text: _text.text,
            dishes: _dishes,
            keepPhotos: _reviewId == null ? null : _keptPhotos,
            newPhotos: _newPhotos,
          );
      if (mounted) context.pop(true);
    } catch (e) {
      if (mounted) showMessage(context, s.errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteReviewConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.delete)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).deleteReview(_reviewId!);
      if (mounted) context.pop(true);
    } catch (e) {
      if (mounted) showMessage(context, s.errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final api = ref.watch(apiProvider);
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: Text(_place?.name ?? ''),
        actions: [
          if (_reviewId != null) IconButton(tooltip: s.delete, icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.yourRating, style: Theme.of(context).textTheme.titleMedium),
        StarPicker(value: _rating, onChanged: (v) => setState(() => _rating = v)),
        const SizedBox(height: 12),
        TextField(
          key: const Key('review-text'),
          controller: _text,
          maxLines: 5,
          maxLength: 2000,
          decoration: InputDecoration(hintText: s.yourReview, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        Text(s.dishesYouTried, style: Theme.of(context).textTheme.titleMedium),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (var i = 0; i < _dishes.length; i++)
            InputChip(
              label: Text('${_dishes[i].name} · ${_dishes[i].rating}★'),
              onDeleted: () => setState(() => _dishes.removeAt(i)),
            ),
        ]),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('dish-name'),
              controller: _dishName,
              decoration: InputDecoration(labelText: s.dishName),
              onSubmitted: (_) => _addDish(),
            ),
          ),
          DropdownButton<int>(
            value: _dishRating,
            items: [for (var r = 5; r >= 1; r--) DropdownMenuItem(value: r, child: Text('$r★'))],
            onChanged: (v) => setState(() => _dishRating = v!),
          ),
          IconButton(tooltip: s.addDish, onPressed: _addDish, icon: const Icon(Icons.add_circle_outline)),
        ]),
        if (_place != null && _place!.dishes.isNotEmpty)
          Wrap(spacing: 6, children: [
            for (final d in _place!.dishes.where((d) => !_dishes.any((x) => x.name == d.name)))
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: Text(d.name),
                onPressed: () => setState(() => _dishName.text = d.name),
              ),
          ]),
        const SizedBox(height: 16),
        Text(s.photos, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final url in _keptPhotos)
            _PhotoTile(
              image: NetworkImage(api.mediaUrl(url)),
              onRemove: () => setState(() => _keptPhotos.remove(url)),
            ),
          for (final file in _newPhotos)
            FutureBuilder(
              future: file.readAsBytes(),
              builder: (_, snap) => snap.hasData
                  ? _PhotoTile(image: MemoryImage(snap.data!), onRemove: () => setState(() => _newPhotos.remove(file)))
                  : const SizedBox(width: 80, height: 80),
            ),
          if (_keptPhotos.length + _newPhotos.length < maxPhotos)
            InkWell(
              onTap: _pickPhotos,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.add_a_photo_outlined),
              ),
            ),
        ]),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('publish-review'),
          onPressed: _saving ? null : _publish,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(s.publish),
        ),
      ]),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.image, required this.onRemove});

  final ImageProvider image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image(image: image, width: 80, height: 80, fit: BoxFit.cover),
      ),
      Positioned(
        right: 0,
        top: 0,
        child: GestureDetector(
          onTap: onRemove,
          child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
        ),
      ),
    ]);
  }
}
