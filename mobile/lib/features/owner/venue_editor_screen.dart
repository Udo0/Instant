import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/venue.dart';
import '../../data/models/venue_category.dart';
import '../../data/providers.dart';
import '../../shared/widgets/arabic_input.dart';

/// Create or edit the owner's place (hours, slot length, capacity, services).
class VenueEditorScreen extends ConsumerStatefulWidget {
  const VenueEditorScreen({super.key});

  @override
  ConsumerState<VenueEditorScreen> createState() => _VenueEditorScreenState();
}

class _VenueEditorScreenState extends ConsumerState<VenueEditorScreen> {
  final _form = GlobalKey<FormState>();
  // Arabic + English versions of every customer-facing text.
  final _name = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _address = TextEditingController();
  final _addressEn = TextEditingController();
  final _area = TextEditingController();
  final _areaEn = TextEditingController();
  final _phone = TextEditingController();
  final _imageUrl = TextEditingController();
  final _capacity = TextEditingController(text: '10');

  Venue? _existing;
  VenueCategory _category = VenueCategory.restaurant;
  int _open = 9 * 60;
  int _close = 22 * 60;
  int _slotMinutes = 60;
  bool _active = true;
  List<ServiceItem> _services = [];
  Set<int> _closed = {};
  SalonAudience _audience = SalonAudience.women;
  bool _hijab = false;
  bool _bridal = false;
  Set<SportType> _sports = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final v = ref.read(ownerVenueProvider).valueOrNull;
    if (v != null) {
      _existing = v;
      _name.text = v.name;
      _description.text = v.description;
      _address.text = v.address;
      _area.text = v.area;
      _nameEn.text = v.nameEn;
      _descriptionEn.text = v.descriptionEn;
      _addressEn.text = v.addressEn;
      _areaEn.text = v.areaEn;
      _phone.text = v.phone;
      _imageUrl.text = v.imageUrl;
      _capacity.text = '${v.capacityPerSlot}';
      _category = v.category;
      _open = v.openMinutes;
      _close = v.closeMinutes;
      _slotMinutes = v.slotMinutes;
      _active = v.active;
      _services = [...v.services];
      _closed = {...v.closedWeekdays};
      _audience = v.audience ?? SalonAudience.women;
      _hijab = v.hijabSection;
      _bridal = v.bridalSection;
      _sports = {...v.sports};
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name, _nameEn, _description, _descriptionEn, _address, _addressEn,
      _area, _areaEn, _phone, _imageUrl, _capacity,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(bool isOpen) async {
    final current = isOpen ? _open : _close;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (t == null) return;
    setState(() {
      final m = t.hour * 60 + t.minute;
      if (isOpen) {
        _open = m;
      } else {
        _close = m;
      }
    });
  }

  Future<void> _addService() async {
    final s = S.of(context);
    final name = TextEditingController();
    final nameEn = TextEditingController();
    final price = TextEditingController();
    final minutes = TextEditingController();
    final item = await showDialog<ServiceItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.addService),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: '${s.serviceName} (${s.inArabic})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameEn,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: '${s.serviceName} (${s.inEnglish})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [ArabicDigitsFormatter()],
              decoration: InputDecoration(labelText: s.price),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minutes,
              keyboardType: TextInputType.number,
              inputFormatters: const [ArabicDigitsFormatter()],
              decoration: InputDecoration(labelText: s.duration),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          TextButton(
            onPressed: () {
              if (name.text.trim().isEmpty && nameEn.text.trim().isEmpty) return;
              Navigator.pop(
                ctx,
                ServiceItem(
                  name: name.text.trim(),
                  nameEn: nameEn.text.trim(),
                  price: num.tryParse(toLatinDigits(price.text.trim())) ?? 0,
                  minutes: int.tryParse(toLatinDigits(minutes.text.trim())) ?? 0,
                ),
              );
            },
            child: Text(s.add),
          ),
        ],
      ),
    );
    name.dispose();
    nameEn.dispose();
    price.dispose();
    minutes.dispose();
    if (item != null) setState(() => _services = [..._services, item]);
  }

  void _fillSample() {
    setState(() {
      switch (_category) {
        case VenueCategory.restaurant:
          _name.text = 'المشوي';
          _nameEn.text = 'El Mashwy Grill';
          _description.text = 'مشويات وطاولات عائلية في قلب المدينة.';
          _descriptionEn.text = 'Grilled specialties and family tables in the heart of the city.';
          _capacity.text = '24';
          _slotMinutes = 90;
          _services = [];
        case VenueCategory.cafe:
          _name.text = 'بن وبرق';
          _nameEn.text = 'Bean & Bolt Café';
          _description.text = 'قهوة مختصة وحلويات وركن هادئ للعمل.';
          _descriptionEn.text = 'Specialty coffee, desserts and a quiet corner to work.';
          _capacity.text = '16';
          _slotMinutes = 60;
          _services = [];
        case VenueCategory.salon:
          _name.text = 'صالون جلو';
          _nameEn.text = 'Glow Salon';
          _description.text = 'عناية بالشعر والأظافر والبشرة على أيدي خبيرات.';
          _descriptionEn.text = 'Hair, nails and skin care by experienced stylists.';
          _capacity.text = '3';
          _slotMinutes = 60;
          _services = const [
            ServiceItem(name: 'قص شعر', nameEn: 'Haircut', price: 250, minutes: 45),
            ServiceItem(name: 'صبغة', nameEn: 'Hair colour', price: 700, minutes: 90),
            ServiceItem(name: 'مانيكير', nameEn: 'Manicure', price: 180, minutes: 40),
          ];
        case VenueCategory.sports:
          _name.text = 'بيك فايت كلوب';
          _nameEn.text = 'Peak Fight Club';
          _description.text = 'جيم ورفع أثقال مع كلاسات جوجيتسو ومواي تاي ومدربين معتمدين.';
          _descriptionEn.text =
              'Gym and weightlifting with jiu-jitsu and Muay Thai classes and certified coaches.';
          _capacity.text = '20';
          _slotMinutes = 60;
          _sports = {SportType.weightlifting, SportType.jiujitsu, SportType.muayThai};
          _services = const [
            ServiceItem(name: 'حصة جيم', nameEn: 'Gym session', price: 120, minutes: 60),
            ServiceItem(name: 'كلاس جوجيتسو', nameEn: 'Jiu-jitsu class', price: 180, minutes: 90),
            ServiceItem(name: 'كلاس مواي تاي', nameEn: 'Muay Thai class', price: 170, minutes: 60),
            ServiceItem(
                name: 'تدريب شخصي', nameEn: 'Personal training', price: 400, minutes: 60),
          ];
      }
      _area.text = 'مدينة نصر';
      _areaEn.text = 'Nasr City';
      _address.text = '١٢ شارع ٩';
      _addressEn.text = '12 Street 9';
      _phone.text = '+20 100 000 0000';
    });
  }

  Future<void> _save() async {
    final s = S.of(context);
    if (!_form.currentState!.validate()) return;
    if (_close <= _open) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.closeAfterOpen)));
      return;
    }
    if (_closed.length >= 7) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.allDaysOff)));
      return;
    }
    final user = ref.read(appUserProvider).valueOrNull;
    if (user == null) return;

    setState(() => _busy = true);
    try {
      final old = _existing;
      final isSalon = _category == VenueCategory.salon;
      await ref.read(venueRepoProvider).save(Venue(
            id: old?.id ?? '',
            ownerId: user.uid,
            name: _name.text.trim(),
            nameEn: _nameEn.text.trim(),
            category: _category,
            description: _description.text.trim(),
            descriptionEn: _descriptionEn.text.trim(),
            address: _address.text.trim(),
            addressEn: _addressEn.text.trim(),
            area: _area.text.trim(),
            areaEn: _areaEn.text.trim(),
            phone: _phone.text.trim(),
            imageUrl: _imageUrl.text.trim(),
            openMinutes: _open,
            closeMinutes: _close,
            slotMinutes: _slotMinutes,
            capacityPerSlot: int.parse(toLatinDigits(_capacity.text.trim())),
            services: _services,
            rating: old?.rating ?? 0,
            ratingCount: old?.ratingCount ?? 0,
            active: _active,
            closedWeekdays: _closed,
            audience: isSalon ? _audience : null,
            hijabSection: isSalon && _audience == SalonAudience.women && _hijab,
            bridalSection: isSalon && _bridal,
            sports: _category == VenueCategory.sports ? _sports : const {},
          ));
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/owner');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_existing == null ? s.createPlace : s.editPlace),
        actions: [
          if (kDebugMode)
            TextButton(onPressed: _fillSample, child: Text(s.fillSample)),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(s.category, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in VenueCategory.values)
                  ChoiceChip(
                    avatar: Icon(c.icon,
                        size: 18, color: _category == c ? AppColors.onPrimary : c.color),
                    label: Text(c.label(s)),
                    selected: _category == c,
                    showCheckmark: false,
                    selectedColor: c.color,
                    labelStyle: TextStyle(
                        color: _category == c ? AppColors.onPrimary : AppColors.ink,
                        fontWeight: FontWeight.w700),
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            if (_category == VenueCategory.salon) ...[
              const SizedBox(height: 16),
              Text(s.salonType, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<SalonAudience>(
                segments: [
                  ButtonSegment(
                    value: SalonAudience.women,
                    icon: const Icon(Icons.woman_rounded),
                    label: Text(s.womenSalon),
                  ),
                  ButtonSegment(
                    value: SalonAudience.men,
                    icon: const Icon(Icons.man_rounded),
                    label: Text(s.menSalon),
                  ),
                ],
                selected: {_audience},
                onSelectionChanged: (v) => setState(() => _audience = v.first),
              ),
              if (_audience == SalonAudience.women)
                SwitchListTile(
                  value: _hijab,
                  onChanged: (v) => setState(() => _hijab = v),
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.lock_rounded, color: Color(0xFF8B5CF6)),
                  title: Text(s.hijabSectionLong),
                  subtitle: Text(s.hijabSectionHelp),
                ),
              SwitchListTile(
                value: _bridal,
                onChanged: (v) => setState(() => _bridal = v),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.diamond_rounded, color: Color(0xFFF59E0B)),
                title: Text(s.bridalSectionLong),
                subtitle: Text(s.bridalSectionHelp),
              ),
            ],
            if (_category == VenueCategory.sports) ...[
              const SizedBox(height: 16),
              Text(s.sportTypes, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(s.sportTypesHelp,
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in SportType.values)
                    FilterChip(
                      avatar: Icon(t.icon,
                          size: 18,
                          color: _sports.contains(t) ? AppColors.onPrimary : t.color),
                      label: Text(t.label(s)),
                      selected: _sports.contains(t),
                      showCheckmark: false,
                      selectedColor: t.color,
                      labelStyle: TextStyle(
                          color: _sports.contains(t) ? AppColors.onPrimary : AppColors.ink,
                          fontWeight: FontWeight.w700),
                      onSelected: (on) => setState(() {
                        _sports = {..._sports};
                        on ? _sports.add(t) : _sports.remove(t);
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.translate_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(s.bilingualHint,
                        style: TextStyle(fontSize: 12.5, color: AppColors.ink, height: 1.4)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _BilingualField(label: s.placeName, ar: _name, en: _nameEn, isRequired: true),
            _BilingualField(label: s.description, ar: _description, en: _descriptionEn, maxLines: 3),
            _BilingualField(label: s.address, ar: _address, en: _addressEn, isRequired: true),
            _BilingualField(label: s.area, ar: _area, en: _areaEn, isRequired: true),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: const [ArabicDigitsFormatter()],
              decoration: InputDecoration(labelText: s.phone),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageUrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: s.imageUrl),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _TimeField(
                    label: s.opens,
                    value: fmtTime(_open, s.ar),
                    onTap: () => _pickTime(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimeField(
                    label: s.closes,
                    value: fmtTime(_close, s.ar),
                    onTap: () => _pickTime(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(s.daysOff, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(s.daysOffHelp, style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                // Saturday first, like the Egyptian week.
                for (final d in const [6, 7, 1, 2, 3, 4, 5])
                  FilterChip(
                    label: Text(weekdayName(d, s.lang, short: true)),
                    selected: _closed.contains(d),
                    showCheckmark: false,
                    selectedColor: AppColors.danger.withValues(alpha: 0.15),
                    side: BorderSide(
                        color: _closed.contains(d) ? AppColors.danger : AppColors.line),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _closed.contains(d) ? AppColors.danger : AppColors.ink,
                    ),
                    onSelected: (on) => setState(() {
                      _closed = {..._closed};
                      if (on) {
                        _closed.add(d);
                      } else {
                        _closed.remove(d);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _slotMinutes,
              decoration: InputDecoration(labelText: s.slotLength),
              items: [
                for (final m in const [30, 45, 60, 90, 120])
                  DropdownMenuItem(value: m, child: Text(s.minutes(m))),
              ],
              onChanged: (v) => setState(() => _slotMinutes = v ?? 60),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              inputFormatters: const [ArabicDigitsFormatter()],
              decoration: InputDecoration(labelText: s.capacity, helperText: s.capacityHelp),
              validator: (v) {
                final n = int.tryParse(toLatinDigits(v?.trim() ?? ''));
                return (n == null || n < 1) ? s.required : null;
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(s.services,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addService,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(s.addService),
                ),
              ],
            ),
            for (var i = 0; i < _services.length; i++)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(_services[i].nameIn(s.ar)),
                  subtitle: Text(
                      '${fmtPrice(_services[i].price, s.ar)}'
                      '${_services[i].minutes > 0 ? ' · ${s.minutes(_services[i].minutes)}' : ''}'),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    onPressed: () => setState(() => _services = [
                          for (var j = 0; j < _services.length; j++)
                            if (j != i) _services[j],
                        ]),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              title: Text(s.visible),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onPrimary),
                    )
                  : Text(s.save),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.schedule_rounded),
          ),
          child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );
}

/// One text in two languages: an Arabic box (right-to-left) and an English
/// box (left-to-right). When [isRequired], at least one of them must be filled.
class _BilingualField extends StatelessWidget {
  const _BilingualField({
    required this.label,
    required this.ar,
    required this.en,
    this.isRequired = false,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController ar;
  final TextEditingController en;
  final bool isRequired;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? check(String? _) =>
        isRequired && ar.text.trim().isEmpty && en.text.trim().isEmpty ? s.oneLangRequired : null;

    Widget langTag(String text) => Container(
          margin: const EdgeInsetsDirectional.only(start: 10, end: 6),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(text,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted)),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextFormField(
            controller: ar,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: s.inArabic,
              prefixIcon: langTag('ع'),
              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            ),
            validator: check,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: en,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: s.inEnglish,
              prefixIcon: langTag('EN'),
              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            ),
            validator: check,
          ),
        ],
      ),
    );
  }
}
