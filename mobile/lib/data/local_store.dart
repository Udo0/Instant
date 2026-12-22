import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/app_user.dart';
import 'models/booking.dart';
import 'models/promo.dart';
import 'models/review.dart';
import 'models/venue.dart';
import 'models/venue_category.dart';

/// In-memory database used instead of Firebase (testing only).
/// All data lives in RAM and is reset every time the app restarts.
///
/// Demo profiles (not authentication accounts):
///   customer@example.com  -> customer
///   owner@example.com     -> owner (owns "مطعم النيل")
class LocalStore extends ChangeNotifier {
  LocalStore() {
    _seed();
  }

  static const customerEmail = 'customer@example.com';
  static const ownerEmail = 'owner@example.com';

  final Map<String, AppUser> users = {};
  final Map<String, Venue> venues = {};
  final Map<String, Booking> bookings = {};
  final Map<String, Review> reviews = {};

  /// Promo codes by normalized code (see [PromoCode.normalize]).
  final Map<String, PromoCode> promoCodes = {};

  /// '$venueId|$dateKey|$startMinutes' -> units already booked.
  final Map<String, int> slots = {};

  String? currentUid;
  int _seq = 0;

  String nextId(String prefix) => '${prefix}_${++_seq}';

  static String slotKey(String venueId, String dateKey, int start) =>
      '$venueId|$dateKey|$start';

  AppUser? findUserByEmail(String email) {
    final e = email.trim().toLowerCase();
    for (final u in users.values) {
      if (u.email.toLowerCase() == e) return u;
    }
    return null;
  }

  void changed() => notifyListeners();

  /// English names for the Arabic demo data (venues, areas, streets,
  /// descriptions and menu items).
  static const Map<String, String> _en = {
    'مطعم النيل': 'Nile Restaurant',
    'بيت المشويات': 'Grill House',
    'بيتزا روما': 'Pizza Roma',
    'أسماك البحر': 'Sea Fish',
    'قهوة الحارة': 'Al Hara Café',
    'بن وكتاب': 'Beans & Books',
    'لاتيه هاوس': 'Latte House',
    'سكر وقهوة': 'Sugar & Coffee',
    'صالون لمسة': 'Lamsa Salon',
    'بيوتي لاونج': 'Beauty Lounge',
    'صالون الأناقة للرجال': 'Elegance Men\'s Salon',
    'سبا روز': 'Rose Spa',
    'جيم الطاقة': 'Energy Gym',
    'فيت زون': 'Fit Zone',
    'باور هاوس': 'Power House',
    'ستوديو صفا لليوغا': 'Safa Yoga Studio',
    'أكاديمية النمر للجوجيتسو': 'Tiger Jiu-Jitsu Academy',
    'سيام فايت كامب': 'Siam Fight Camp',
    'جوجيتسو برازيلي بالجي والنوجي لكل الأعمار مع مدربين حاصلين على الحزام الأسود.': 'Brazilian jiu-jitsu in gi and no-gi for all ages, with black-belt coaches.',
    'مواي تاي وكيك بوكسينج وملاكمة مع حلبة كاملة وتدريب لياقة.': 'Muay Thai, kickboxing and boxing with a full ring and conditioning training.',
    'كلاس جوجيتسو للمبتدئين': 'Beginner jiu-jitsu class',
    'جوجيتسو نوجي': 'No-gi jiu-jitsu',
    'جوجيتسو أطفال': 'Kids jiu-jitsu',
    'حصة خاصة': 'Private lesson',
    'كلاس مواي تاي': 'Muay Thai class',
    'كيك بوكسينج': 'Kickboxing',
    'تدريب على الحلبة': 'Ring sparring',
    'الزمالك': 'Zamalek',
    'التجمع الخامس': 'Fifth Settlement',
    'الشيخ زايد': 'Sheikh Zayed',
    'المهندسين': 'Mohandessin',
    'وسط البلد': 'Downtown',
    'مصر الجديدة': 'Heliopolis',
    'المعادي': 'Maadi',
    'مدينة نصر': 'Nasr City',
    'الدقي': 'Dokki',
    'شارع رئيسي': 'Main St.',
    'شارع ٢٦ يوليو': '26th of July St.',
    'شارع التسعين': '90th St.',
    'مول أركان': 'Arkan Mall',
    'شارع جامعة الدول العربية': 'Gameat El Dewal St.',
    'شارع طلعت حرب': 'Talaat Harb St.',
    'شارع البرازيل': 'Brazil St.',
    'شارع الكوربة': 'El Korba St.',
    'شارع ٩': 'Street 9',
    'شارع عباس العقاد': 'Abbas El Akkad St.',
    'شارع أبو الفدا': 'Abu El Feda St.',
    'شارع التحرير': 'El Tahrir St.',
    'شارع النرجس': 'El Narges St.',
    'شارع ٢٣٣': 'Street 233',
    'الحي السادس عشر': 'District 16',
    'شارع مكرم عبيد': 'Makram Ebeid St.',
    'شارع النصر': 'El Nasr St.',
    'مطبخ مصري وشرقي بإطلالة على النيل، مثالي للعائلات والعزومات.': 'Egyptian and oriental cuisine with a Nile view — perfect for families and gatherings.',
    'كباب وكفتة على الفحم وطواجن ساخنة، وجلسات داخلية وخارجية.': 'Charcoal kebab and kofta, hot tagines, indoor and outdoor seating.',
    'بيتزا إيطالية في فرن حطب وباستا طازجة كل يوم.': 'Wood-fired Italian pizza and fresh pasta made daily.',
    'أسماك وجمبري طازج مشوي أو مقلي على طريقة إسكندرية.': 'Fresh fish and shrimp, grilled or fried Alexandria-style.',
    'قهوة بلدي وشاي بالنعناع في جو وسط البلد الأصيل.': 'Traditional coffee and mint tea in an authentic downtown atmosphere.',
    'كافيه هادئ للقراءة والعمل، مع قهوة مختصة وإنترنت سريع.': 'A quiet café for reading and working, with specialty coffee and fast Wi-Fi.',
    'قهوة مثلجة ووافل ومشروبات صيفية في قلب الكوربة.': 'Iced coffee, waffles and summer drinks in the heart of El Korba.',
    'حلويات منزلية وكيك يومي مع أفضل موكا في المعادي.': 'Homemade desserts, fresh cakes every day and Maadi\'s best mocha.',
    'صالون نسائي متكامل للشعر والأظافر والعناية بالبشرة.': 'A full-service women\'s salon for hair, nails and skin care.',
    'مكياج سهرات وتسريحات عرائس وخبيرات بشرة معتمدات.': 'Evening make-up, bridal hairstyles and certified skin experts.',
    'حلاقة رجالي كلاسيك وتهذيب لحية وعناية بالبشرة.': 'Classic men\'s haircuts, beard trims and skin care.',
    'مساج واسترخاء وحمّام مغربي في أجواء هادئة.': 'Massage, relaxation and Moroccan bath in a calm setting.',
    'أجهزة حديثة ومنطقة أوزان حرة ومدربون معتمدون.': 'Modern machines, a free-weights area and certified trainers.',
    'نادي رياضي متكامل مع حمام سباحة وكلاسات جماعية يومية.': 'A complete sports club with a swimming pool and daily group classes.',
    'متخصص في بناء الأجسام ورفع الأثقال مع برامج تغذية.': 'Specialised in bodybuilding and weightlifting, with nutrition plans.',
    'يوغا وبيلاتس وتأمل لكل المستويات في مساحة مريحة.': 'Yoga, Pilates and meditation for all levels in a relaxing space.',
    'مشويات مشكلة': 'Mixed grill',
    'ملوخية بالأرانب': 'Molokhia with rabbit',
    'سلطة الشيف': 'Chef\'s salad',
    'كباب وكفتة (ربع كيلو)': 'Kebab & kofta (250 g)',
    'طاجن بامية باللحمة': 'Okra & beef tagine',
    'أرز بالخلطة': 'Spiced rice with nuts',
    'بيتزا مارجريتا': 'Margherita pizza',
    'باستا ألفريدو': 'Fettuccine Alfredo',
    'برجر أنجوس': 'Angus burger',
    'جمبري مشوي': 'Grilled shrimp',
    'سمك بوري سنجاري': 'Sengari mullet',
    'شوربة سي فود': 'Seafood soup',
    'قهوة تركي': 'Turkish coffee',
    'شاي بالنعناع': 'Mint tea',
    'كرواسون بالزبدة': 'Butter croissant',
    'لاتيه': 'Latte',
    'كابتشينو': 'Cappuccino',
    'تشيز كيك': 'Cheesecake',
    'آيس كوفي': 'Iced coffee',
    'وافل بالنوتيلا': 'Nutella waffle',
    'إسبريسو دبل': 'Double espresso',
    'موكا': 'Mocha',
    'كيكة شوكولاتة': 'Chocolate cake',
    'بان كيك بالتوت': 'Blueberry pancakes',
    'قص شعر': 'Haircut',
    'صبغة': 'Hair colour',
    'مانيكير': 'Manicure',
    'سشوار واستشوار': 'Blow-dry',
    'تنظيف بشرة': 'Facial',
    'باديكير': 'Pedicure',
    'مكياج سهرة': 'Evening make-up',
    'تسريحة شعر': 'Hairstyling',
    'رموش ورسم حواجب': 'Lashes & brows',
    'مانيكير جل': 'Gel manicure',
    'حلاقة شعر': 'Men\'s haircut',
    'تهذيب لحية': 'Beard trim',
    'ماسك للوجه': 'Face mask',
    'صبغة رجالي': 'Men\'s hair colour',
    'مساج استرخاء': 'Relaxing massage',
    'حمّام مغربي': 'Moroccan bath',
    'تنظيف بشرة عميق': 'Deep facial',
    'باديكير سبا': 'Spa pedicure',
    'حصة عامة': 'General session',
    'مع مدرب': 'With a trainer',
    'كروس فيت': 'CrossFit',
    'سبينينج': 'Spinning',
    'ملاكمة': 'Boxing',
    'حصة جيم': 'Gym session',
    'سباحة': 'Swimming',
    'كلاس زومبا': 'Zumba class',
    'رفع أثقال': 'Weightlifting',
    'تدريب شخصي': 'Personal training',
    'كارديو': 'Cardio',
    'يوغا للمبتدئين': 'Yoga for beginners',
    'بيلاتس': 'Pilates',
    'تأمل وتنفس': 'Meditation & breathing',
    'صالون ياسمين': 'Yasmine Salon',
    'باربر شوب كلاسيك': 'Classic Barber Shop',
    'جنتلمان': 'Gentleman',
    'صالون الأسطى': 'Al Osta Salon',
    'شارع الحجاز': 'El Hegaz St.',
    'شارع شهاب': 'Shehab St.',
    'شارع شريف': 'Sherif St.',
    'صالون نسائي بقسم مغلق للمحجبات وطاقم نسائي بالكامل، وقسم خاص لتجهيز العرايس.': 'A women\'s salon with a private section for hijabi customers, an all-female team and a dedicated bridal suite.',
    'باربر شوب على الطراز الكلاسيكي مع حلاقة بالموس والفوطة السخنة.': 'A classic-style barber shop with straight-razor and hot-towel shaves.',
    'صالون رجالي فاخر للعناية بالشعر والبشرة مع مشروب ترحيبي.': 'A premium men\'s salon for hair and skin care, with a welcome drink.',
    'حلاق شعبي بأسعار مناسبة وخبرة أكثر من ٢٠ سنة.': 'A neighbourhood barber with fair prices and over 20 years of experience.',
    'باقة العروسة': 'Bridal package',
    'مكياج خطوبة': 'Engagement make-up',
    'رسم حنة': 'Henna',
    'حلاقة ذقن بالموس': 'Straight-razor shave',
    'باقة العريس': 'Groom package',
    'حلاقة وتصفيف': 'Cut & style',
    'تنظيف بشرة رجالي': 'Men\'s facial',
    'صبغة لحية': 'Beard colour',
    'مساج رأس': 'Head massage',
    'حلاقة ذقن': 'Shave',
    'حلاقة أطفال': 'Kids\' haircut',
  };

  static String _tr(String ar) => _en[ar] ?? '';

  /// Unsplash photo id -> sized image URL.
  static String _img(String id) =>
      'https://images.unsplash.com/photo-$id?w=900&q=80&auto=format&fit=crop';

  /// Emits the current value immediately, then again after every change.
  Stream<T> watch<T>(T Function() read) {
    late final StreamController<T> controller;
    void emit() {
      if (!controller.isClosed) controller.add(read());
    }

    controller = StreamController<T>(
      onListen: () {
        addListener(emit);
        emit();
      },
      onCancel: () => removeListener(emit),
    );
    return controller.stream;
  }

  // ── Demo data ───────────────────────────────────────────────────
  void _seed() {
    final customer = AppUser(
        uid: 'u_customer',
        name: 'عميل تجريبي',
        email: customerEmail,
        role: UserRole.customer,
        phone: '');
    final owner = AppUser(
        uid: 'u_owner',
        name: 'مالك تجريبي',
        email: ownerEmail,
        role: UserRole.owner,
        phone: '');
    for (final u in [customer, owner]) {
      users[u.uid] = u;
    }

    Venue venue(
      String id,
      String ownerId,
      String name,
      VenueCategory category,
      String area, {
      required int open,
      required int close,
      required int slot,
      required int capacity,
      required String image,
      required String description,
      String street = 'شارع رئيسي',
      String phone = '',
      List<ServiceItem> services = const [],
      double rating = 4.5,
      int ratingCount = 20,
      Set<int> closed = const {},
      SalonAudience? audience,
      bool hijab = false,
      bool bridal = false,
      Set<SportType> sports = const {},
    }) =>
        Venue(
          id: id,
          ownerId: ownerId,
          name: name,
          category: category,
          description: description,
          address: '$street، $area',
          area: area,
          nameEn: _tr(name),
          descriptionEn: _tr(description),
          addressEn: '${_tr(street)}, ${_tr(area)}',
          areaEn: _tr(area),
          audience: audience,
          hijabSection: hijab,
          bridalSection: bridal,
          sports: sports,
          phone: phone,
          imageUrl: _img(image),
          openMinutes: open,
          closeMinutes: close,
          slotMinutes: slot,
          capacityPerSlot: capacity,
          services: services,
          rating: rating,
          ratingCount: ratingCount,
          active: true,
          closedWeekdays: closed,
        );

    ServiceItem item(String name, num price, int minutes, String image) =>
        ServiceItem(
            name: name,
            nameEn: _tr(name),
            price: price,
            minutes: minutes,
            imageUrl: _img(image));

    final seeded = [
      // ── Restaurants ───────────────────────────────────────────
      venue('v_1', owner.uid, 'مطعم النيل', VenueCategory.restaurant, 'الزمالك',
          open: 12 * 60, close: 23 * 60, slot: 60, capacity: 20,
          street: 'شارع ٢٦ يوليو',
          image: '1517248135467-4c7edcad34c4',
          description: 'مطبخ مصري وشرقي بإطلالة على النيل، مثالي للعائلات والعزومات.',
          services: [
            item('مشويات مشكلة', 320, 0, '1529006557810-274b9b2fc783'),
            item('ملوخية بالأرانب', 210, 0, '1547592166-23ac45744acd'),
            item('سلطة الشيف', 85, 0, '1546069901-ba9599a7e63c'),
          ]),
      venue('v_5', 'seed_owner_5', 'بيت المشويات', VenueCategory.restaurant, 'التجمع الخامس',
          open: 13 * 60, close: 24 * 60, slot: 60, capacity: 30,
          street: 'شارع التسعين',
          image: '1555396273-367ea4eb4db5',
          description: 'كباب وكفتة على الفحم وطواجن ساخنة، وجلسات داخلية وخارجية.',
          rating: 4.6, ratingCount: 112,
          services: [
            item('كباب وكفتة (ربع كيلو)', 260, 0, '1600891964092-4316c288032e'),
            item('طاجن بامية باللحمة', 180, 0, '1547592166-23ac45744acd'),
            item('أرز بالخلطة', 70, 0, '1512058564366-18510be2db19'),
          ]),
      venue('v_6', 'seed_owner_6', 'بيتزا روما', VenueCategory.restaurant, 'الشيخ زايد',
          open: 12 * 60, close: 24 * 60, slot: 60, capacity: 24,
          street: 'مول أركان',
          image: '1414235077428-338989a2e8c0',
          description: 'بيتزا إيطالية في فرن حطب وباستا طازجة كل يوم.',
          rating: 4.4, ratingCount: 76,
          services: [
            item('بيتزا مارجريتا', 190, 0, '1565299624946-b28f40a0ae38'),
            item('باستا ألفريدو', 210, 0, '1621996346565-e3dbc646d9a9'),
            item('برجر أنجوس', 230, 0, '1568901346375-23c9450c58cd'),
          ]),
      venue('v_7', 'seed_owner_7', 'أسماك البحر', VenueCategory.restaurant, 'المهندسين',
          open: 13 * 60, close: 23 * 60, slot: 60, capacity: 18,
          street: 'شارع جامعة الدول العربية',
          image: '1552566626-52f8b828add9',
          description: 'أسماك وجمبري طازج مشوي أو مقلي على طريقة إسكندرية.',
          rating: 4.7, ratingCount: 58,
          services: [
            item('جمبري مشوي', 380, 0, '1559737558-2f5a35f4523b'),
            item('سمك بوري سنجاري', 290, 0, '1519708227418-c8fd9a32b7a2'),
            item('شوربة سي فود', 140, 0, '1547592166-23ac45744acd'),
          ]),

      // ── Cafés ─────────────────────────────────────────────────
      venue('v_2', 'seed_owner_2', 'قهوة الحارة', VenueCategory.cafe, 'وسط البلد',
          open: 8 * 60, close: 23 * 60, slot: 60, capacity: 12,
          street: 'شارع طلعت حرب',
          image: '1554118811-1e0d58224f24',
          description: 'قهوة بلدي وشاي بالنعناع في جو وسط البلد الأصيل.',
          rating: 4.2, ratingCount: 35,
          services: [
            item('قهوة تركي', 45, 0, '1510591509098-f4fdc6d0ff04'),
            item('شاي بالنعناع', 30, 0, '1544787219-7f47ccb76574'),
            item('كرواسون بالزبدة', 55, 0, '1555507036-ab1f4038808a'),
          ]),
      venue('v_8', 'seed_owner_8', 'بن وكتاب', VenueCategory.cafe, 'الزمالك',
          open: 9 * 60, close: 22 * 60, slot: 60, capacity: 16,
          street: 'شارع البرازيل',
          image: '1501339847302-ac426a4a7cbb',
          description: 'كافيه هادئ للقراءة والعمل، مع قهوة مختصة وإنترنت سريع.',
          rating: 4.8, ratingCount: 94,
          services: [
            item('لاتيه', 75, 0, '1509042239860-f550ce710b93'),
            item('كابتشينو', 70, 0, '1572442388796-11668a67e53d'),
            item('تشيز كيك', 95, 0, '1578985545062-69928b1d9587'),
          ]),
      venue('v_9', 'seed_owner_9', 'لاتيه هاوس', VenueCategory.cafe, 'مصر الجديدة',
          open: 8 * 60, close: 24 * 60, slot: 60, capacity: 20,
          street: 'شارع الكوربة',
          image: '1445116572660-236099ec97a0',
          description: 'قهوة مثلجة ووافل ومشروبات صيفية في قلب الكوربة.',
          rating: 4.3, ratingCount: 41,
          services: [
            item('آيس كوفي', 80, 0, '1461023058943-07fcbe16d735'),
            item('وافل بالنوتيلا', 110, 0, '1562376552-0d160a2f238d'),
            item('إسبريسو دبل', 60, 0, '1510591509098-f4fdc6d0ff04'),
          ]),
      venue('v_10', 'seed_owner_10', 'سكر وقهوة', VenueCategory.cafe, 'المعادي',
          open: 10 * 60, close: 23 * 60, slot: 60, capacity: 14,
          street: 'شارع ٩',
          image: '1521017432531-fbd92d768814',
          description: 'حلويات منزلية وكيك يومي مع أفضل موكا في المعادي.',
          rating: 4.5, ratingCount: 63,
          services: [
            item('موكا', 80, 0, '1572442388796-11668a67e53d'),
            item('كيكة شوكولاتة', 90, 0, '1578985545062-69928b1d9587'),
            item('بان كيك بالتوت', 115, 0, '1488477181946-6428a0291777'),
          ]),

      // ── Salons ────────────────────────────────────────────────
      venue('v_3', 'seed_owner_3', 'صالون لمسة', VenueCategory.salon, 'مدينة نصر',
          open: 10 * 60, close: 21 * 60, slot: 30, capacity: 3,
          street: 'شارع عباس العقاد',
          image: '1560066984-138dadb4c035',
          description: 'صالون نسائي متكامل للشعر والأظافر والعناية بالبشرة.',
          closed: const {DateTime.friday},
          audience: SalonAudience.women, hijab: true,
          rating: 4.7, ratingCount: 48,
          services: [
            item('قص شعر', 150, 30, '1562322140-8baeececf3df'),
            item('صبغة', 400, 60, '1560869713-7d0a29430803'),
            item('مانيكير', 120, 30, '1604654894610-df63bc536371'),
            item('سشوار واستشوار', 130, 30, '1522337360788-8b13dee7a37e'),
            item('تنظيف بشرة', 350, 45, '1570172619644-dfd03ed5d881'),
            item('باديكير', 140, 30, '1519014816548-bf5fe059798b'),
          ]),
      venue('v_11', 'seed_owner_11', 'بيوتي لاونج', VenueCategory.salon, 'الزمالك',
          open: 11 * 60, close: 22 * 60, slot: 30, capacity: 4,
          street: 'شارع أبو الفدا',
          image: '1521590832167-7bcbfaa6381f',
          description: 'مكياج سهرات وتسريحات عرائس وخبيرات بشرة معتمدات.',
          audience: SalonAudience.women, bridal: true,
          rating: 4.9, ratingCount: 131,
          services: [
            item('مكياج سهرة', 600, 60, '1487412947147-5cebf100ffc2'),
            item('تسريحة شعر', 300, 45, '1522337360788-8b13dee7a37e'),
            item('رموش ورسم حواجب', 200, 30, '1487412947147-5cebf100ffc2'),
            item('مانيكير جل', 220, 45, '1604654894610-df63bc536371'),
            item('باقة العروسة', 3500, 180, '1519741497674-611481863552'),
            item('مكياج خطوبة', 1200, 90, '1487412947147-5cebf100ffc2'),
          ]),
      venue('v_12', 'seed_owner_12', 'صالون الأناقة للرجال', VenueCategory.salon, 'الدقي',
          open: 12 * 60, close: 24 * 60, slot: 30, capacity: 5,
          street: 'شارع التحرير',
          image: '1503951914875-452162b0f3f1',
          description: 'حلاقة رجالي كلاسيك وتهذيب لحية وعناية بالبشرة.',
          closed: const {DateTime.sunday},
          audience: SalonAudience.men,
          rating: 4.6, ratingCount: 87,
          services: [
            item('حلاقة شعر', 100, 30, '1599351431202-1e0f0137899a'),
            item('تهذيب لحية', 60, 15, '1503951914875-452162b0f3f1'),
            item('ماسك للوجه', 120, 20, '1570172619644-dfd03ed5d881'),
            item('صبغة رجالي', 200, 30, '1560869713-7d0a29430803'),
          ]),
      venue('v_13', 'seed_owner_13', 'سبا روز', VenueCategory.salon, 'التجمع الخامس',
          open: 10 * 60, close: 22 * 60, slot: 30, capacity: 3,
          street: 'شارع النرجس',
          image: '1540555700478-4be289fbecef',
          description: 'مساج واسترخاء وحمّام مغربي في أجواء هادئة.',
          audience: SalonAudience.women,
          rating: 4.8, ratingCount: 69,
          services: [
            item('مساج استرخاء', 450, 60, '1544161515-4ab6ce6db874'),
            item('حمّام مغربي', 500, 60, '1540555700478-4be289fbecef'),
            item('تنظيف بشرة عميق', 380, 45, '1570172619644-dfd03ed5d881'),
            item('باديكير سبا', 180, 30, '1519014816548-bf5fe059798b'),
          ]),
      venue('v_17', 'seed_owner_17', 'صالون ياسمين', VenueCategory.salon, 'مصر الجديدة',
          open: 10 * 60, close: 22 * 60, slot: 30, capacity: 4,
          street: 'شارع الحجاز',
          image: '1600948836101-f9ffda59d250',
          description: 'صالون نسائي بقسم مغلق للمحجبات وطاقم نسائي بالكامل، وقسم خاص لتجهيز العرايس.',
          audience: SalonAudience.women, hijab: true, bridal: true,
          rating: 4.8, ratingCount: 92,
          services: [
            item('قص شعر', 160, 30, '1562322140-8baeececf3df'),
            item('سشوار واستشوار', 140, 30, '1522337360788-8b13dee7a37e'),
            item('صبغة', 450, 60, '1560869713-7d0a29430803'),
            item('مكياج سهرة', 550, 60, '1487412947147-5cebf100ffc2'),
            item('باقة العروسة', 3000, 180, '1519741497674-611481863552'),
            item('رسم حنة', 300, 60, '1595475884562-073c30d45670'),
          ]),
      venue('v_18', 'seed_owner_18', 'باربر شوب كلاسيك', VenueCategory.salon, 'المهندسين',
          open: 11 * 60, close: 24 * 60, slot: 30, capacity: 4,
          street: 'شارع شهاب',
          image: '1585747860715-2ba37e788b70',
          description: 'باربر شوب على الطراز الكلاسيكي مع حلاقة بالموس والفوطة السخنة.',
          audience: SalonAudience.men,
          rating: 4.7, ratingCount: 118,
          services: [
            item('حلاقة شعر', 120, 30, '1599351431202-1e0f0137899a'),
            item('حلاقة ذقن بالموس', 80, 30, '1503951914875-452162b0f3f1'),
            item('تهذيب لحية', 70, 15, '1503951914875-452162b0f3f1'),
            item('باقة العريس', 600, 90, '1585747860715-2ba37e788b70'),
          ]),
      venue('v_19', 'seed_owner_19', 'جنتلمان', VenueCategory.salon, 'التجمع الخامس',
          open: 12 * 60, close: 24 * 60, slot: 30, capacity: 3,
          street: 'شارع التسعين',
          image: '1621605815971-fbc98d665033',
          description: 'صالون رجالي فاخر للعناية بالشعر والبشرة مع مشروب ترحيبي.',
          audience: SalonAudience.men,
          rating: 4.5, ratingCount: 44,
          services: [
            item('حلاقة وتصفيف', 150, 30, '1599351431202-1e0f0137899a'),
            item('تنظيف بشرة رجالي', 250, 45, '1570172619644-dfd03ed5d881'),
            item('صبغة لحية', 100, 30, '1560869713-7d0a29430803'),
            item('مساج رأس', 90, 15, '1544161515-4ab6ce6db874'),
          ]),
      venue('v_20', 'seed_owner_20', 'صالون الأسطى', VenueCategory.salon, 'وسط البلد',
          open: 10 * 60, close: 23 * 60, slot: 30, capacity: 3,
          street: 'شارع شريف',
          image: '1503951914875-452162b0f3f1',
          description: 'حلاق شعبي بأسعار مناسبة وخبرة أكثر من ٢٠ سنة.',
          audience: SalonAudience.men,
          closed: const {DateTime.friday},
          rating: 4.4, ratingCount: 210,
          services: [
            item('حلاقة شعر', 60, 30, '1599351431202-1e0f0137899a'),
            item('حلاقة ذقن', 40, 15, '1503951914875-452162b0f3f1'),
            item('حلاقة أطفال', 50, 30, '1599351431202-1e0f0137899a'),
          ]),

      // ── Sports ────────────────────────────────────────────────
      venue('v_4', 'seed_owner_4', 'جيم الطاقة', VenueCategory.sports, 'المعادي',
          open: 6 * 60, close: 23 * 60, slot: 60, capacity: 15,
          sports: const {SportType.weightlifting, SportType.boxing},
          street: 'شارع ٢٣٣',
          image: '1534438327276-14e5300c3a48',
          description: 'أجهزة حديثة ومنطقة أوزان حرة ومدربون معتمدون.',
          rating: 4.4, ratingCount: 60,
          services: [
            item('حصة عامة', 100, 60, '1534438327276-14e5300c3a48'),
            item('مع مدرب', 250, 60, '1571019613454-1cb2f99b2d8b'),
            item('كروس فيت', 150, 60, '1517963879433-6ad2b056d712'),
            item('سبينينج', 120, 45, '1534787238916-9ba6764efd4f'),
            item('ملاكمة', 180, 60, '1549719386-74dfcbf7dbed'),
          ]),
      venue('v_14', 'seed_owner_14', 'فيت زون', VenueCategory.sports, 'الشيخ زايد',
          open: 6 * 60, close: 24 * 60, slot: 60, capacity: 25,
          sports: const {SportType.weightlifting, SportType.swimming},
          street: 'الحي السادس عشر',
          image: '1571902943202-507ec2618e8f',
          description: 'نادي رياضي متكامل مع حمام سباحة وكلاسات جماعية يومية.',
          rating: 4.5, ratingCount: 104,
          services: [
            item('حصة جيم', 120, 60, '1571902943202-507ec2618e8f'),
            item('سباحة', 150, 60, '1530549387789-4c1017266635'),
            item('كلاس زومبا', 130, 45, '1524594152303-9fd13543fe6e'),
          ]),
      venue('v_15', 'seed_owner_15', 'باور هاوس', VenueCategory.sports, 'مدينة نصر',
          open: 7 * 60, close: 23 * 60, slot: 60, capacity: 20,
          sports: const {SportType.weightlifting},
          street: 'شارع مكرم عبيد',
          image: '1540497077202-7c8a3999166f',
          description: 'متخصص في بناء الأجسام ورفع الأثقال مع برامج تغذية.',
          rating: 4.3, ratingCount: 52,
          services: [
            item('رفع أثقال', 110, 60, '1517836357463-d25dfeac3438'),
            item('تدريب شخصي', 300, 60, '1571019613454-1cb2f99b2d8b'),
            item('كارديو', 90, 45, '1571008887538-b36bb32f4571'),
          ]),
      venue('v_16', 'seed_owner_16', 'ستوديو صفا لليوغا', VenueCategory.sports, 'المعادي',
          open: 7 * 60, close: 21 * 60, slot: 60, capacity: 12,
          sports: const {SportType.yoga},
          street: 'شارع النصر',
          image: '1544367567-0f2fcb009e0b',
          description: 'يوغا وبيلاتس وتأمل لكل المستويات في مساحة مريحة.',
          closed: const {DateTime.friday},
          rating: 4.9, ratingCount: 77,
          services: [
            item('يوغا للمبتدئين', 140, 60, '1544367567-0f2fcb009e0b'),
            item('بيلاتس', 160, 60, '1518611012118-696072aa579a'),
            item('تأمل وتنفس', 100, 45, '1506126613408-eca07ce68773'),
          ]),
      venue('v_17', 'seed_owner_17', 'أكاديمية النمر للجوجيتسو', VenueCategory.sports,
          'الشيخ زايد',
          open: 10 * 60, close: 23 * 60, slot: 90, capacity: 16,
          street: 'الحي السادس عشر',
          image: '1517963879433-6ad2b056d712',
          description:
              'جوجيتسو برازيلي بالجي والنوجي لكل الأعمار مع مدربين حاصلين على الحزام الأسود.',
          sports: const {SportType.jiujitsu, SportType.mma},
          rating: 4.8, ratingCount: 41,
          services: [
            item('كلاس جوجيتسو للمبتدئين', 180, 90, '1517963879433-6ad2b056d712'),
            item('جوجيتسو نوجي', 200, 90, '1517963879433-6ad2b056d712'),
            item('جوجيتسو أطفال', 150, 60, '1517963879433-6ad2b056d712'),
            item('حصة خاصة', 450, 60, '1571019613454-1cb2f99b2d8b'),
          ]),
      venue('v_18', 'seed_owner_18', 'سيام فايت كامب', VenueCategory.sports, 'مدينة نصر',
          open: 9 * 60, close: 23 * 60, slot: 60, capacity: 14,
          street: 'شارع مكرم عبيد',
          image: '1549719386-74dfcbf7dbed',
          description: 'مواي تاي وكيك بوكسينج وملاكمة مع حلبة كاملة وتدريب لياقة.',
          sports: const {SportType.muayThai, SportType.boxing, SportType.weightlifting},
          rating: 4.7, ratingCount: 58,
          services: [
            item('كلاس مواي تاي', 170, 60, '1549719386-74dfcbf7dbed'),
            item('كيك بوكسينج', 160, 60, '1549719386-74dfcbf7dbed'),
            item('ملاكمة', 150, 60, '1549719386-74dfcbf7dbed'),
            item('تدريب على الحلبة', 220, 60, '1549719386-74dfcbf7dbed'),
          ]),
    ];
    for (final v in seeded) {
      venues[v.id] = v;
    }

    // Demo reviews (the seeded rating/ratingCount already include them).
    final now = DateTime.now();
    var r = 0;
    void review(String venueId, String name, String nameEn, int stars, String comment,
        String commentEn, int daysAgo) {
      final id = 'r_seed_${++r}';
      reviews[id] = Review(
        id: id,
        venueId: venueId,
        bookingId: '',
        customerId: 'seed',
        customerName: name,
        rating: stars,
        comment: comment,
        customerNameEn: nameEn,
        commentEn: commentEn,
        createdAt: now.subtract(Duration(days: daysAgo)),
      );
    }

    review('v_1', 'أحمد م.', 'Ahmed M.', 5, 'أكل ممتاز وخدمة سريعة، والإطلالة على النيل تجنن.',
        'Excellent food, fast service and an amazing Nile view.', 3);
    review('v_1', 'سارة ع.', 'Sara A.', 4, 'المشويات رائعة، بس المكان بيزحم بالليل.',
        'Great grills, but it gets crowded at night.', 10);
    review('v_8', 'مريم ك.', 'Mariam K.', 5, 'أهدى كافيه للشغل في الزمالك والقهوة ممتازة.',
        'The quietest café to work from in Zamalek, and the coffee is excellent.', 2);
    review('v_3', 'نورا س.', 'Noura S.', 5, 'الصبغة طلعت حلوة جداً والتعامل راقي.',
        'My hair colour turned out beautiful and the staff were lovely.', 5);
    review('v_4', 'كريم ح.', 'Karim H.', 4, 'أجهزة نضيفة ومدربين محترمين.',
        'Clean machines and respectful trainers.', 7);
    review('v_11', 'هبة ر.', 'Heba R.', 5, 'مكياج سهرة ثابت ومظبوط، أنصح بيه.',
        'Long-lasting, perfect evening make-up. Highly recommended.', 1);

    // Demo promo codes.
    const promos = [
      PromoCode(code: 'WELCOME10', kind: DiscountKind.percent, value: 10, maxDiscount: 100),
      PromoCode(code: 'INSTANT50', kind: DiscountKind.fixed, value: 50, minSubtotal: 200),
      PromoCode(
          code: 'SALON30',
          kind: DiscountKind.percent,
          value: 30,
          category: VenueCategory.salon,
          maxDiscount: 250),
      PromoCode(
          code: 'GYM100', kind: DiscountKind.fixed, value: 100, category: VenueCategory.sports),
      PromoCode(
          code: 'FOOD15',
          kind: DiscountKind.percent,
          value: 15,
          category: VenueCategory.restaurant,
          minSubtotal: 150),
    ];
    for (final p in promos) {
      promoCodes[p.code] = p;
    }
  }
}
