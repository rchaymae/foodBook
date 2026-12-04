import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

/// The home screen: an OpenStreetMap map with food places, a search bar, quick filters and a results list.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _map = MapController();
  final _searchText = TextEditingController();
  final _sheet = DraggableScrollableController();

  SearchFilters _filters = const SearchFilters();
  SearchResult? _result;
  Object? _error;
  bool _loading = false;
  bool _mapMoved = false;
  bool _mapReady = false;
  int? _selectedId;
  LatLng? _me;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    // Center on the user once their position is known.
    ref.listenManual(locationProvider, (_, next) {
      final pos = next.value;
      if (pos != null && mounted) {
        setState(() => _me = pos);
        if (_mapReady) {
          _map.move(pos, 15);
          _search();
        }
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _searchText.dispose();
    _sheet.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!_mapReady) return;
    final id = ++_requestId;
    final bounds = _map.camera.visibleBounds;
    final center = _map.camera.center;
    ref.read(mapCenterProvider.notifier).set(center);
    setState(() {
      _loading = true;
      _mapMoved = false;
      _error = null;
    });
    try {
      final origin = _me ?? center;
      final result = await ref.read(apiProvider).search(
            filters: _filters,
            lat: origin.latitude,
            lng: origin.longitude,
            north: bounds.north,
            south: bounds.south,
            east: bounds.east,
            west: bounds.west,
          );
      if (!mounted || id != _requestId) return;
      setState(() => _result = result);
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  /// Text search: look around the whole city first, then fit the map to the results.
  Future<void> _submitQuery(String q) async {
    _filters = _filters.copyWith(query: q.trim());
    if (q.trim().isEmpty) {
      _search();
      return;
    }
    final id = ++_requestId;
    setState(() => _loading = true);
    try {
      final center = _me ?? _map.camera.center;
      final result = await ref.read(apiProvider).search(
            filters: _filters,
            lat: center.latitude,
            lng: center.longitude,
          );
      if (!mounted || id != _requestId) return;
      setState(() {
        _result = result;
        _error = null;
        _mapMoved = false;
      });
      if (result.items.isNotEmpty) {
        final points = result.items.map((p) => LatLng(p.latitude, p.longitude)).toList();
        if (points.length == 1) {
          _map.move(points.first, 16);
        } else {
          _map.fitCamera(CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.fromLTRB(40, 160, 40, 260)));
        }
      }
    } catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _setFilters(SearchFilters f) {
    setState(() => _filters = f);
    _search();
  }

  void _select(PlaceSummary p) {
    setState(() => _selectedId = p.id);
    _map.move(LatLng(p.latitude, p.longitude), _map.camera.zoom < 15 ? 15 : _map.camera.zoom);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final items = _result?.items ?? const <PlaceSummary>[];
    final selected = items.where((p) => p.id == _selectedId).firstOrNull;
    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: casablanca,
            initialZoom: 14,
            minZoom: 4,
            maxZoom: 19,
            onMapReady: () {
              _mapReady = true;
              if (_me != null) _map.move(_me!, 15);
              _search();
            },
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && !_mapMoved) setState(() => _mapMoved = true);
            },
            onTap: (_, _) => setState(() => _selectedId = null),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.foodbook.foodbook',
            ),
            MarkerLayer(markers: [
              if (_me != null)
                Marker(
                  point: _me!,
                  width: 22,
                  height: 22,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
                    ),
                  ),
                ),
              for (final p in items)
                Marker(
                  point: LatLng(p.latitude, p.longitude),
                  width: p.id == _selectedId ? 52 : 40,
                  height: p.id == _selectedId ? 52 : 40,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    key: Key('marker-${p.id}'),
                    onTap: () => _select(p),
                    child: _Pin(category: p.category, selected: p.id == _selectedId),
                  ),
                ),
            ]),
            const _Attribution(),
          ],
        ),
        SafeArea(
          child: Column(children: [
            _SearchBar(
              controller: _searchText,
              onSubmitted: _submitQuery,
              onClear: () {
                _searchText.clear();
                _submitQuery('');
              },
              onFilters: () => _openFilters(context),
              filtersActive: _filters.cuisine != null || _filters.maxPrice != null || _filters.sort != null,
            ),
            _QuickFilters(filters: _filters, onChanged: _setFilters),
            if (_mapMoved)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.tonalIcon(
                  onPressed: _search,
                  icon: const Icon(Icons.refresh),
                  label: Text(s.searchThisArea),
                ),
              ),
            if (_loading) const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
          ]),
        ),
        Positioned(
          right: 12,
          bottom: 200,
          child: Column(children: [
            FloatingActionButton.small(
              heroTag: 'add-place',
              tooltip: s.addPlace,
              onPressed: () {
                ref.read(mapCenterProvider.notifier).set(_map.camera.center);
                if (requireLogin(context, ref)) context.push('/places/new');
              },
              child: const Icon(Icons.add_location_alt),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.small(
              heroTag: 'locate',
              tooltip: s.myLocation,
              onPressed: () async {
                ref.invalidate(locationProvider);
                final pos = await ref.read(locationProvider.future);
                if (!context.mounted) return;
                if (pos == null) {
                  showMessage(context, s.locationDenied);
                } else {
                  _map.move(pos, 15);
                  _search();
                }
              },
              child: const Icon(Icons.my_location),
            ),
          ]),
        ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: Card(
              elevation: 6,
              child: PlaceTile(place: selected),
            ),
          )
        else
          DraggableScrollableSheet(
            controller: _sheet,
            initialChildSize: 0.22,
            minChildSize: 0.12,
            maxChildSize: 0.9,
            snap: true,
            builder: (context, scroll) => Material(
              elevation: 8,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: CustomScrollView(controller: scroll, slivers: [
                SliverToBoxAdapter(
                  child: Column(children: [
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 6),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(children: [
                        Text(_result == null ? '' : s.resultsCount(_result!.total),
                            key: const Key('results-count'), style: Theme.of(context).textTheme.titleMedium),
                      ]),
                    ),
                  ]),
                ),
                if (_error != null)
                  SliverToBoxAdapter(child: ErrorRetry(error: _error!, onRetry: _search))
                else if (_result != null && items.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(padding: const EdgeInsets.all(24), child: Text(s.noResults, textAlign: TextAlign.center)),
                  )
                else
                  SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) => PlaceTile(place: items[i]),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    final result = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FiltersSheet(initial: _filters),
    );
    if (result != null) _setFilters(result);
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.category, required this.selected});

  final String category;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: EdgeInsets.all(selected ? 8 : 5),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black38)],
        ),
        child: Icon(categoryIcon(category), color: Colors.white, size: selected ? 22 : 16),
      ),
    ]);
  }
}

/// OpenStreetMap's licence requires visible credit.
class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 2, left: 2),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        color: Colors.white70,
        child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10, color: Colors.black87)),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilters,
    required this.filtersActive,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilters;
  final bool filtersActive;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(28),
        child: TextField(
          key: const Key('search-field'),
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: s.searchHint,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
              ListenableBuilder(
                listenable: controller,
                builder: (_, _) => controller.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(icon: const Icon(Icons.close), onPressed: onClear),
              ),
              IconButton(
                tooltip: s.filters,
                icon: Badge(isLabelVisible: filtersActive, child: const Icon(Icons.tune)),
                onPressed: onFilters,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _QuickFilters extends StatelessWidget {
  const _QuickFilters({required this.filters, required this.onChanged});

  final SearchFilters filters;
  final ValueChanged<SearchFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget chip(String label, bool selected, VoidCallback onTap, {IconData? icon}) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            label: Text(label),
            avatar: icon == null ? null : Icon(icon, size: 16),
            selected: selected,
            onSelected: (_) => onTap(),
            backgroundColor: Colors.white,
            elevation: 2,
          ),
        );
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          chip(s.openNow, filters.openNow, () => onChanged(filters.copyWith(openNow: !filters.openNow)),
              icon: Icons.schedule),
          chip(s.rating4, filters.minRating == 4,
              () => onChanged(filters.copyWith(minRating: () => filters.minRating == 4 ? null : 4)),
              icon: Icons.star),
          chip(s.cheap, filters.maxPrice == 1,
              () => onChanged(filters.copyWith(maxPrice: () => filters.maxPrice == 1 ? null : 1))),
          for (final c in S.categoryKeys)
            chip(s.category(c), filters.category == c,
                () => onChanged(filters.copyWith(category: () => filters.category == c ? null : c)),
                icon: categoryIcon(c)),
        ],
      ),
    );
  }
}

class _FiltersSheet extends ConsumerStatefulWidget {
  const _FiltersSheet({required this.initial});

  final SearchFilters initial;

  @override
  ConsumerState<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<_FiltersSheet> {
  late SearchFilters f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cuisines = ref.watch(cuisinesProvider).value ?? const [];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.filters, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(s.sortBy, style: Theme.of(context).textTheme.titleSmall),
            Wrap(spacing: 6, children: [
              for (final (key, label) in [
                (null, s.sortDistance),
                ('rating', s.sortRating),
                ('reviews', s.sortReviews),
                ('relevance', s.sortRelevance),
              ])
                ChoiceChip(label: Text(label), selected: f.sort == key, onSelected: (_) => setState(() => f = f.copyWith(sort: () => key))),
            ]),
            const SizedBox(height: 12),
            Text(s.maxPrice, style: Theme.of(context).textTheme.titleSmall),
            Wrap(spacing: 6, children: [
              for (final p in [1, 2, 3, 4])
                ChoiceChip(
                  label: Text(priceText(p)),
                  selected: f.maxPrice == p,
                  onSelected: (_) => setState(() => f = f.copyWith(maxPrice: () => f.maxPrice == p ? null : p)),
                ),
            ]),
            const SizedBox(height: 12),
            Text(s.minRating, style: Theme.of(context).textTheme.titleSmall),
            Wrap(spacing: 6, children: [
              for (final r in [3.0, 3.5, 4.0, 4.5])
                ChoiceChip(
                  label: Text('$r ★'),
                  selected: f.minRating == r,
                  onSelected: (_) => setState(() => f = f.copyWith(minRating: () => f.minRating == r ? null : r)),
                ),
            ]),
            const SizedBox(height: 12),
            Text(s.cuisine, style: Theme.of(context).textTheme.titleSmall),
            Wrap(spacing: 6, runSpacing: 4, children: [
              ChoiceChip(
                label: Text(s.anyCuisine),
                selected: f.cuisine == null,
                onSelected: (_) => setState(() => f = f.copyWith(cuisine: () => null)),
              ),
              for (final c in cuisines)
                ChoiceChip(
                  label: Text('${s.cuisineLabel(c.key)} (${c.places})'),
                  selected: f.cuisine == c.key,
                  onSelected: (_) => setState(() => f = f.copyWith(cuisine: () => c.key)),
                ),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              TextButton(
                onPressed: () => Navigator.pop(context, SearchFilters(query: f.query)),
                child: Text(s.reset),
              ),
              const Spacer(),
              FilledButton(onPressed: () => Navigator.pop(context, f), child: Text(s.apply)),
            ]),
          ]),
        ),
      ),
    );
  }
}
