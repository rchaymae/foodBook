import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

/// Suggest a place missing from the map, at the current map centre. It shows as "not verified".
class AddPlaceScreen extends ConsumerStatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  ConsumerState<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends ConsumerState<AddPlaceScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _neighborhood = TextEditingController();
  final _city = TextEditingController(text: 'Casablanca');
  final _cuisines = TextEditingController();
  final _description = TextEditingController();
  String _category = 'RESTAURANT';
  int? _price;
  bool _saving = false;
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    for (final c in [_name, _address, _neighborhood, _city, _cuisines, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final s = S.of(context);
    final at = ref.read(mapCenterProvider);
    setState(() => _saving = true);
    try {
      final place = await ref.read(apiProvider).suggestPlace({
        'name': _name.text.trim(),
        'category': _category,
        'address': _address.text.trim(),
        'neighborhood': _neighborhood.text.trim(),
        'city': _city.text.trim(),
        'description': _description.text.trim(),
        'cuisines': _cuisines.text.split(',').map((c) => c.trim()).where((c) => c.isNotEmpty).toList(),
        'priceLevel': _price,
        'latitude': at.latitude,
        'longitude': at.longitude,
      });
      if (!mounted) return;
      showMessage(context, s.suggestedThanks);
      context.pushReplacement('/places/${place.id}');
    } on ApiException catch (e) {
      setState(() => _errors = e.fieldErrors);
      if (mounted) showMessage(context, s.errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? required(String? v) => v == null || v.trim().isEmpty ? s.requiredField : null;
    final at = ref.watch(mapCenterProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.addPlace)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.place),
              title: Text('${at.latitude.toStringAsFixed(5)}, ${at.longitude.toStringAsFixed(5)}'),
              subtitle: Text(s.placeOnMap),
            ),
          ),
          TextFormField(controller: _name, decoration: InputDecoration(labelText: s.name, errorText: _errors['name']), validator: required),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(labelText: s.categoryLabel),
            items: [for (final c in S.categoryKeys) DropdownMenuItem(value: c, child: Text(s.category(c)))],
            onChanged: (v) => setState(() => _category = v!),
          ),
          TextFormField(controller: _address, decoration: InputDecoration(labelText: s.address), validator: required),
          TextFormField(controller: _neighborhood, decoration: InputDecoration(labelText: s.neighborhood)),
          TextFormField(controller: _city, decoration: InputDecoration(labelText: s.city), validator: required),
          TextFormField(controller: _cuisines, decoration: InputDecoration(labelText: s.cuisinesComma)),
          TextFormField(controller: _description, maxLines: 3, decoration: InputDecoration(labelText: s.bio)),
          const SizedBox(height: 12),
          Text(s.priceLevel),
          Wrap(spacing: 6, children: [
            for (final p in [1, 2, 3, 4])
              ChoiceChip(label: Text(priceText(p)), selected: _price == p, onSelected: (_) => setState(() => _price = _price == p ? null : p)),
          ]),
          const SizedBox(height: 24),
          FilledButton(onPressed: _saving ? null : _submit, child: Text(s.publish)),
        ]),
      ),
    );
  }
}
