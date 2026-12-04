import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';

const brandColor = Color(0xFFE0533D);

IconData categoryIcon(String category) => switch (category) {
      'CAFE' => Icons.local_cafe,
      'BAKERY' => Icons.bakery_dining,
      'PASTRY' => Icons.cake,
      'STREET_FOOD' => Icons.kebab_dining,
      'FAST_FOOD' => Icons.lunch_dining,
      'SEAFOOD_STALL' => Icons.set_meal,
      'ICE_CREAM' => Icons.icecream,
      'MARKET' => Icons.storefront,
      _ => Icons.restaurant,
    };

Color categoryColor(String category) => switch (category) {
      'CAFE' => const Color(0xFF8D6E63),
      'BAKERY' => const Color(0xFFF9A825),
      'PASTRY' => const Color(0xFFEC407A),
      'STREET_FOOD' => const Color(0xFFEF6C00),
      'FAST_FOOD' => const Color(0xFFD84315),
      'SEAFOOD_STALL' => const Color(0xFF0277BD),
      'ICE_CREAM' => const Color(0xFF26A69A),
      'MARKET' => const Color(0xFF558B2F),
      _ => brandColor,
    };

String priceText(int? level) => level == null ? '' : List.filled(level, '\$').join();

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final icon = value >= i + 0.75
            ? Icons.star
            : value >= i + 0.25
                ? Icons.star_half
                : Icons.star_border;
        return Icon(icon, size: size, color: Colors.amber.shade700);
      }),
    );
  }
}

/// Tappable 1–5 star picker.
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged, this.size = 36});

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return IconButton(
          key: Key('star-${i + 1}'),
          iconSize: size,
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(i + 1),
          icon: Icon(i < value ? Icons.star : Icons.star_border, color: Colors.amber.shade700),
        );
      }),
    );
  }
}

class Avatar extends ConsumerWidget {
  const Avatar({super.key, required this.user, this.radius = 18});

  final UserSummary user;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiProvider);
    return CircleAvatar(
      radius: radius,
      backgroundColor: brandColor.withValues(alpha: 0.15),
      backgroundImage: user.avatarUrl == null ? null : NetworkImage(api.mediaUrl(user.avatarUrl!)),
      child: user.avatarUrl == null
          ? Text(user.displayName.isEmpty ? '?' : user.displayName[0].toUpperCase(),
              style: TextStyle(color: brandColor, fontWeight: FontWeight.bold, fontSize: radius * 0.9))
          : null,
    );
  }
}

/// Square picture of a place, or its category icon when there is no photo.
class PlaceThumb extends ConsumerWidget {
  const PlaceThumb({super.key, required this.category, this.photoUrl, this.size = 56});

  final String category;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = categoryColor(category);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: color.withValues(alpha: 0.15),
        child: photoUrl == null
            ? Icon(categoryIcon(category), color: color, size: size * 0.5)
            : Image.network(ref.watch(apiProvider).mediaUrl(photoUrl!), fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(categoryIcon(category), color: color)),
      ),
    );
  }
}

class OpenBadge extends StatelessWidget {
  const OpenBadge(this.open, {super.key});

  final bool? open;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (open == null) return const SizedBox.shrink();
    return Text(open! ? s.open : s.closed,
        style: TextStyle(color: open! ? Colors.green.shade700 : Colors.red.shade700, fontWeight: FontWeight.w600));
  }
}

class PlaceTile extends StatelessWidget {
  const PlaceTile({super.key, required this.place, this.onTap});

  final PlaceSummary place;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final meta = [
      s.category(place.category),
      if (place.priceLevel != null) priceText(place.priceLevel),
      if (place.neighborhood != null) place.neighborhood!,
      if (place.distanceKm != null) s.kmAway(place.distanceKm!),
    ].join(' · ');
    return ListTile(
      onTap: onTap ?? () => context.push('/places/${place.id}'),
      leading: PlaceThumb(category: place.category, photoUrl: place.photoUrl),
      title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (place.rating != null) ...[
              Text(place.rating!.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 4),
              Stars(place.rating!, size: 14),
              const SizedBox(width: 4),
            ],
            Text('(${place.reviewCount})'),
            const SizedBox(width: 8),
            OpenBadge(place.openNow),
          ]),
          Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
      isThreeLine: true,
    );
  }
}

/// Error with a retry button, for failed loads.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(s.errorText(error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(s.retry)),
        ]),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Runs [action] if logged in; otherwise sends the user to the login page.
bool requireLogin(BuildContext context, WidgetRef ref) {
  if (ref.read(sessionProvider).loggedIn) return true;
  showMessage(context, S.of(context).loginNeeded);
  context.push('/login');
  return false;
}
