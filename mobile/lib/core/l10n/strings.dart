import 'package:flutter/widgets.dart';

/// Tiny bilingual (Arabic / English) string table.
/// Usage: `final s = S.of(context); Text(s.login)`
class S {
  const S(this.ar);
  final bool ar;

  static S of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode == 'ar');

  String get lang => ar ? 'ar' : 'en';
  String _t(String en, String arabic) => ar ? arabic : en;

  // ── Brand / auth ──────────────────────────────────────────────
  String get tagline => _t('Book local services instantly', 'احجز خدماتك المحلية فوراً');
  String get login => _t('Log in', 'تسجيل الدخول');
  String get register => _t('Create account', 'إنشاء حساب');
  String get email => _t('Email', 'البريد الإلكتروني');
  String get password => _t('Password', 'كلمة المرور');
  String get fullName => _t('Full name', 'الاسم الكامل');
  String get imCustomer => _t('I want to book', 'أريد الحجز');
  String get imOwner => _t('I own a business', 'أملك نشاطاً');
  String get noAccount => _t("Don't have an account?", 'ليس لديك حساب؟');
  String get haveAccount => _t('Already have an account?', 'لديك حساب بالفعل؟');
  String get required => _t('Required', 'مطلوب');
  String get invalidEmail => _t('Enter a valid email', 'أدخل بريداً صحيحاً');
  String get shortPassword => _t('At least 6 characters', '٦ أحرف على الأقل');
  String authError(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return _t('Wrong email or password', 'البريد أو كلمة المرور غير صحيحة');
      case 'email-already-in-use':
        return _t('This email is already registered', 'هذا البريد مسجّل مسبقاً');
      case 'weak-password':
        return _t('Password is too weak', 'كلمة المرور ضعيفة');
      case 'network-request-failed':
        return _t('No internet connection', 'لا يوجد اتصال بالإنترنت');
      default:
        return _t('Something went wrong, try again', 'حدث خطأ، حاول مرة أخرى');
    }
  }

  // ── Navigation ────────────────────────────────────────────────
  String get explore => _t('Explore', 'استكشف');
  String get myBookings => _t('My bookings', 'حجوزاتي');
  String get profile => _t('Profile', 'حسابي');
  String get today => _t('Today', 'اليوم');
  String get bookings => _t('Bookings', 'الحجوزات');
  String get myPlace => _t('My place', 'مكاني');

  // ── Categories ────────────────────────────────────────────────
  String get restaurants => _t('Restaurants', 'مطاعم');
  String get cafes => _t('Cafés', 'كافيهات');
  String get salons => _t('Salons', 'صالونات');
  String get sports => _t('Sports', 'رياضات');
  String get all => _t('All', 'الكل');

  // ── Customer: discovery ───────────────────────────────────────
  String hello(String name) => _t('Hi, $name 👋', 'أهلاً $name 👋');
  String get whatToBook => _t('What do you want to book today?', 'شو بدك تحجز اليوم؟');
  String get searchHint => _t('Search places or areas', 'ابحث عن مكان أو منطقة');
  String get noPlaces => _t('No places found', 'لا توجد أماكن');
  String get isNew => _t('New', 'جديد');
  String fromPrice(String p) => _t('From $p', 'من $p');

  // ── Customer: venue + booking ─────────────────────────────────
  String get bookNow => _t('Book now', 'احجز الآن');
  String get about => _t('About', 'نبذة');
  String get servicesPrices => _t('Services & prices', 'الخدمات والأسعار');
  String get openHours => _t('Opening hours', 'ساعات العمل');
  String get chooseDate => _t('Choose a date', 'اختر التاريخ');
  String get chooseTime => _t('Choose a time', 'اختر الوقت');
  String get partySize => _t('Party size', 'عدد الأشخاص');
  String get chooseService => _t('Choose a service', 'اختر الخدمة');
  String left(int n) => _t('$n left', 'متبقي $n');
  String get full => _t('Full', 'مكتمل');
  String get noSlots => _t('No times available', 'لا توجد مواعيد متاحة');
  String get confirmBooking => _t('Confirm booking', 'تأكيد الحجز');
  String get bookingConfirmed => _t('Booking confirmed!', 'تم تأكيد حجزك!');
  String get bookingConfirmedBody =>
      _t('Your spot is reserved. See you there!', 'تم حجز مكانك. بانتظارك!');
  String get viewBookings => _t('View my bookings', 'عرض حجوزاتي');
  String get slotTaken => _t(
      'Sorry, that time just filled up. Please pick another one.',
      'للأسف هذا الموعد امتلأ للتو. اختر موعداً آخر.');
  String get slotPast => _t('That time has already passed.', 'هذا الموعد انتهى.');
  String guests(int n) => _t(n == 1 ? '1 guest' : '$n guests', n == 1 ? 'شخص واحد' : '$n أشخاص');
  String minutes(int n) => _t('$n min', '$n د');
  String get menu => _t('Menu', 'القائمة');
  String get chooseServices => _t('Choose your services', 'اختر خدماتك');
  String get multiServiceHint =>
      _t('You can pick more than one service', 'يمكنك اختيار أكثر من خدمة');
  String get bookingSummary => _t('Booking summary', 'ملخص الحجز');
  String get noServiceSelected =>
      _t('Pick at least one service', 'اختر خدمة واحدة على الأقل');
  String servicesSelected(int n) => _t(
      n == 1 ? '1 service' : '$n services',
      n == 1 ? 'خدمة واحدة' : (n == 2 ? 'خدمتان' : '$n خدمات'));
  String get totalDuration => _t('Total time', 'المدة الإجمالية');
  String get dateTime => _t('Date & time', 'الموعد');
  String get featured => _t('Top rated', 'الأعلى تقييماً');
  String get allPlaces => _t('All places', 'كل الأماكن');
  String placesCount(int n) => _t('$n places', '$n أماكن');
  String get categoriesTitle => _t('Categories', 'الأقسام');
  String get perPerson => _t('Menu prices for reference', 'أسعار القائمة للاطلاع فقط');
  String get freeTable => _t('Free table reservation', 'حجز الطاولة مجاني');
  String get reviews => _t('reviews', 'تقييم');

  // ── Bookings ──────────────────────────────────────────────────
  String get upcoming => _t('Upcoming', 'القادمة');
  String get past => _t('Past', 'السابقة');
  String get noBookings => _t('No bookings yet', 'لا توجد حجوزات بعد');
  String get cancelBooking => _t('Cancel booking', 'إلغاء الحجز');
  String get cancelAsk => _t('Cancel this booking?', 'هل تريد إلغاء هذا الحجز؟');
  String get yes => _t('Yes', 'نعم');
  String get no => _t('No', 'لا');
  String get confirmed => _t('Confirmed', 'مؤكد');
  String get completed => _t('Completed', 'مكتمل');
  String get cancelled => _t('Cancelled', 'ملغي');
  String get noShow => _t('No-show', 'لم يحضر');

  // ── New: phone, notes, codes, policy ─────────────────────────
  String get mobile => _t('Mobile number', 'رقم الموبايل');
  String get mobileHelp =>
      _t('So the place can reach you about your booking', 'ليتواصل معك المكان بخصوص حجزك');
  String get notesTitle => _t('Notes for the place', 'ملاحظات للمكان');
  String get notesHint => _t('Allergies, occasion, seating preference… (optional)',
      'حساسية من أكل، مناسبة، مكان الجلوس… (اختياري)');
  String get bookingCode => _t('Booking no.', 'رقم الحجز');
  String get showCodeHint =>
      _t('Show this number when you arrive', 'اعرض هذا الرقم عند وصولك');
  String get copied => _t('Copied', 'تم النسخ');
  String get customerNotes => _t('Notes', 'ملاحظات');
  String freeCancelUntil(int h) => _t(
      'Free cancellation up to $h hours before',
      'إلغاء مجاني حتى $h ساعات قبل الموعد');
  String cancelTooLate(int h) => _t(
      'Cancellation is only possible up to $h hours before the booking. Please contact the place.',
      'الإلغاء متاح فقط حتى $h ساعات قبل الموعد. تواصل مع المكان مباشرة.');
  String get notEnoughTime => _t(
      'Not enough free time from this slot for the chosen services. Pick an earlier time.',
      'لا يوجد وقت كافٍ متاح من هذا الموعد للخدمات المختارة. اختر وقتاً أبكر.');
  String get ends => _t('Ends', 'ينتهي');
  String timeRange(String from, String to) => _t('$from – $to', '$from – $to');

  // ── New: days off ────────────────────────────────────────────
  String get closed => _t('Closed', 'مغلق');
  String get daysOff => _t('Weekly days off', 'أيام العطلة الأسبوعية');
  String get daysOffHelp =>
      _t('Customers can\'t book on these days', 'لن يتمكن الزبائن من الحجز في هذه الأيام');
  String closedOn(String days) => _t('Closed on $days', 'مغلق يوم $days');
  String get closedDay => _t('The place is closed on this day.', 'المكان مغلق في هذا اليوم.');
  String get allDaysOff =>
      _t('You can\'t close all seven days', 'لا يمكن إغلاق المكان كل أيام الأسبوع');

  // ── New: reviews ─────────────────────────────────────────────
  String get reviewsTitle => _t('Reviews', 'التقييمات');
  String get noReviews => _t('No reviews yet — be the first after your visit.',
      'لا توجد تقييمات بعد — كن أول من يقيّم بعد زيارتك.');
  String get rateVisit => _t('Rate your visit', 'قيّم زيارتك');
  String get rated => _t('Rated', 'تم التقييم');
  String get howWasIt => _t('How was your visit?', 'كيف كانت زيارتك؟');
  String get reviewHint =>
      _t('Tell others about your experience (optional)', 'احكِ للآخرين عن تجربتك (اختياري)');
  String get submitReview => _t('Submit review', 'إرسال التقييم');
  String get thanksReview => _t('Thanks for your review!', 'شكراً على تقييمك!');
  String get pickStars => _t('Tap the stars to rate', 'اضغط على النجوم للتقييم');
  String get showAllReviews => _t('Show all', 'عرض الكل');
  String starsLabel(int n) => switch (n) {
        1 => _t('Bad', 'سيئ'),
        2 => _t('Not great', 'مقبول'),
        3 => _t('Good', 'جيد'),
        4 => _t('Very good', 'جيد جداً'),
        _ => _t('Excellent', 'ممتاز'),
      };

  // ── New: bilingual content ───────────────────────────────────
  String get inArabic => _t('Arabic', 'بالعربي');
  String get inEnglish => _t('English', 'بالإنجليزي');
  String get oneLangRequired =>
      _t('Write it in Arabic or English at least', 'اكتبه بالعربي أو بالإنجليزي على الأقل');
  String get bilingualHint => _t(
      'Fill both languages so customers see your place in the language they use. If one is empty, the other is shown.',
      'املأ اللغتين ليرى الزبائن مكانك بلغة التطبيق عندهم. إذا تركت لغة فارغة تظهر الأخرى.');

  // ── New: salon types ─────────────────────────────────────────
  String get menSalon => _t('Men', 'رجالي');
  String get womenSalon => _t('Women', 'نسائي');
  String get hijabSection => _t('Hijabi section', 'قسم المحجبات');
  String get bridalSection => _t('Brides', 'العرايس');
  String get hijabSectionLong =>
      _t('Private hijabi section · female staff', 'قسم خاص للمحجبات · طاقم نسائي');
  String get bridalSectionLong => _t('Bridal section', 'قسم خاص للعرايس');
  String get salonType => _t('Salon type', 'نوع الصالون');

  // ── Sport types ──────────────────────────────────────────────
  String get sportTypes => _t('Sports offered', 'الرياضات المتاحة');
  String get sportTypesHelp =>
      _t('Pick every sport your place offers', 'اختر كل الرياضات المتوفرة عندك');
  String get sportWeightlifting => _t('Gym & weightlifting', 'جيم ورفع أثقال');
  String get sportJiujitsu => _t('Jiu-jitsu', 'جوجيتسو');
  String get sportMuayThai => _t('Muay Thai', 'مواي تاي');
  String get sportBoxing => _t('Boxing', 'ملاكمة');
  String get sportMma => _t('MMA', 'فنون قتالية مختلطة');
  String get sportKarate => _t('Karate & taekwondo', 'كاراتيه وتايكوندو');
  String get sportYoga => _t('Yoga & pilates', 'يوغا وبيلاتس');
  String get sportSwimming => _t('Swimming', 'سباحة');
  String get hijabSectionHelp => _t(
      'A closed area with an all-female team', 'مكان مغلق وطاقم نسائي بالكامل');
  String get bridalSectionHelp =>
      _t('Bridal packages, henna, bridal make-up', 'باقات عرايس، حنة، مكياج عروسة');

  // ── New: favourites ──────────────────────────────────────────
  String get favorites => _t('My favourites', 'مفضلتي');
  String get addedToFavorites => _t('Added to favourites', 'أُضيف إلى المفضلة');
  String get removedFromFavorites => _t('Removed from favourites', 'أُزيل من المفضلة');
  String get complete => _t('Complete', 'إتمام');

  // ── Account ───────────────────────────────────────────────────
  String get signOut => _t('Sign out', 'تسجيل الخروج');
  String get language => _t('Language', 'اللغة');
  String get otherLanguage => _t('العربية', 'English');
  String get appearance => _t('Appearance', 'المظهر');
  String get lightMode => _t('Light', 'فاتح');
  String get darkMode => _t('Dark', 'داكن');
  String get switchToDark => _t('Switch to dark mode', 'التبديل إلى الوضع الداكن');
  String get switchToLight => _t('Switch to light mode', 'التبديل إلى الوضع الفاتح');
  String get preorderTitle => _t('Pre-order from the menu', 'اطلب من القائمة مسبقاً');
  String get preorderHint => _t('Optional — pay online now or at the venue',
      'اختياري — ادفع أونلاين الآن أو عند الوصول');
  String get payHintService => _t('Pick a service to pay online',
      'اختر خدمة لتتمكّن من الدفع أونلاين');
  String get payHintPreorder => _t('Pre-order items above to pay online',
      'اطلب أصنافاً من القائمة لتتمكّن من الدفع أونلاين');
  String get preorder => _t('Pre-order', 'الطلب المسبق');

  // ── Discounts ────────────────────────────────────────────────
  String firstBookingBanner(int pct, String category) => _t(
      'First booking? You get $pct% off at $category — one time only.',
      'أول حجز لك؟ خصم $pct% على $category — لمرة واحدة فقط.');
  String firstBookingBadge(int pct) => _t('$pct% off your first booking', 'خصم $pct% على أول حجز');
  String get firstBookingDiscount => _t('First-booking discount', 'خصم أول حجز');
  String get subtotal => _t('Subtotal', 'المجموع قبل الخصم');
  String get promoTitle => _t('Promo code', 'كود الخصم');
  String get promoHint => _t('Enter code', 'أدخل الكود');
  String get apply => _t('Apply', 'تطبيق');
  String get remove => _t('Remove', 'إزالة');
  String promoApplied(String code) => _t('Code $code applied', 'تم تطبيق الكود $code');
  String get promoNotFound => _t('This code is not valid', 'هذا الكود غير صحيح');
  String promoWrongCategory(String category) =>
      _t('This code only works for $category', 'هذا الكود صالح فقط لـ $category');
  String promoBelowMinimum(String min) =>
      _t('Minimum order for this code is $min', 'الحد الأدنى للطلب لهذا الكود $min');
  String get promoNeedsAmount =>
      _t('Choose something to pay for first', 'اختر خدمة أو صنفاً أولاً');
  String get promoBeatsFirst => _t(
      'Discounts don\'t stack — the bigger one is applied.',
      'الخصومات لا تُجمع — يُطبَّق الخصم الأكبر.');
  String discountLine(String label) => _t('Discount · $label', 'الخصم · $label');
  String youSave(String amount) => _t('You save $amount', 'وفّرت $amount');

  // ── Owner ─────────────────────────────────────────────────────
  String get todaysBookings => _t("Today's bookings", 'حجوزات اليوم');
  String get guestsToday => _t('Guests today', 'ضيوف اليوم');
  String get next7 => _t('Next 7 days', 'الأيام ٧ القادمة');
  String get cancelledTotal => _t('Cancelled', 'الملغاة');
  String get noBookingsToday => _t('No bookings for today', 'لا توجد حجوزات اليوم');
  String get setupPlace => _t('Set up your place', 'جهّز مكانك');
  String get setupPlaceBody => _t(
      'Add your business details, opening hours and capacity so customers can start booking.',
      'أضف تفاصيل نشاطك وساعات العمل والسعة ليبدأ الزبائن بالحجز.');
  String get createPlace => _t('Create place', 'إنشاء المكان');
  String get editPlace => _t('Edit place', 'تعديل المكان');
  String get placeName => _t('Place name', 'اسم المكان');
  String get category => _t('Category', 'الفئة');
  String get description => _t('Description', 'الوصف');
  String get address => _t('Address', 'العنوان');
  String get area => _t('Area / neighbourhood', 'المنطقة');
  String get phone => _t('Phone', 'الهاتف');
  String get imageUrl => _t('Image URL (optional)', 'رابط الصورة (اختياري)');
  String get opens => _t('Opens', 'يفتح');
  String get closes => _t('Closes', 'يغلق');
  String get slotLength => _t('Slot length', 'مدة الموعد');
  String get capacity => _t('Capacity per slot', 'السعة لكل موعد');
  String get capacityHelp => _t(
      'Seats for restaurants/cafés, chairs or class spots for salons/sports',
      'مقاعد للمطاعم والكافيهات، أو كراسي/أماكن للصالونات والرياضات');
  String get services => _t('Services', 'الخدمات');
  String get addService => _t('Add service', 'إضافة خدمة');
  String get serviceName => _t('Service name', 'اسم الخدمة');
  String get price => _t('Price (EGP)', 'السعر (ج.م)');
  String get duration => _t('Duration (min)', 'المدة (دقيقة)');
  String get visible => _t('Visible to customers', 'ظاهر للزبائن');
  String get save => _t('Save', 'حفظ');
  String get cancel => _t('Cancel', 'إلغاء');
  String get add => _t('Add', 'إضافة');
  String get tomorrow => _t('Tomorrow', 'غداً');
  String get welcome => _t('Hello,', 'أهلاً،');
  String get totalLabel => _t('Total', 'الإجمالي');
  // String get bookNow => _t('Book now', 'احجز الآن');
  String get noUpcoming => _t('No upcoming bookings', 'لا توجد حجوزات قادمة');
  String get noPast => _t('No past bookings', 'لا توجد حجوزات سابقة');
  String get noUpcomingHint => _t('Find a place and book your spot in seconds.', 'اختر مكاناً واحجز موعدك في ثوانٍ.');
  String get bookingsOf => _t('Bookings of', 'حجوزات');
  String get bookingFor => _t('Booking for', 'الحجز باسم');
  String get fillSample => _t('Fill sample data (debug)', 'تعبئة بيانات تجريبية');
  String get closeAfterOpen => _t('Closing must be after opening', 'الإغلاق يجب أن يكون بعد الفتح');

  // ── Payment ───────────────────────────────────────────────────
  String get paymentMethod => _t('Payment method', 'طريقة الدفع');
  String get amountDue => _t('Amount due', 'المبلغ المستحق');
  String get payAtVenue => _t('Pay at venue', 'الدفع عند الوصول');
  String get payAtVenueSub =>
      _t('Pay the venue when you arrive', 'ادفع للمكان عند وصولك');
  String get payCard => _t('Credit / debit card', 'بطاقة ائتمان / خصم');
  String get payCardSub => _t('Visa · Mastercard · Meeza', 'فيزا · ماستركارد · ميزة');
  String get payWallet => _t('Mobile wallet', 'محفظة إلكترونية');
  String get payWalletSub => _t('Vodafone Cash · Orange Cash · Etisalat Cash · WE Pay',
      'فودافون كاش · أورنج كاش · اتصالات كاش · WE Pay');
  String get payInstapay => _t('InstaPay', 'إنستا باي');
  String get payInstapaySub =>
      _t('Pay instantly from your bank account', 'ادفع فوراً من حسابك البنكي');
  String get cardNumber => _t('Card number', 'رقم البطاقة');
  String get cardHolder => _t('Name on card', 'الاسم على البطاقة');
  String get cardExpiry => _t('Expiry (MM/YY)', 'الانتهاء (شهر/سنة)');
  String get cardCvv => _t('CVV', 'رمز الأمان CVV');
  String get walletPhone => _t('Wallet mobile number', 'رقم الموبايل المسجّل بالمحفظة');
  String get instapayAddress =>
      _t('InstaPay address or phone', 'عنوان إنستا باي أو رقم الهاتف');
  String get invalidCard => _t('Enter a valid card number', 'أدخل رقم بطاقة صحيحاً');
  String get invalidExpiry => _t('Invalid or expired', 'غير صحيح أو منتهي');
  String get invalidCvv => _t('3 digits', '٣ أرقام');
  String get invalidPhone =>
      _t('Enter an 11-digit Egyptian mobile number', 'أدخل رقم موبايل مصري من ١١ رقماً');
  String get invalidInstapay => _t(
      'Enter a valid InstaPay address or phone', 'أدخل عنوان إنستا باي أو رقماً صحيحاً');
  String get cardNotSaved => _t('Your card details are not saved in the app.',
      'لا يتم حفظ بيانات بطاقتك داخل التطبيق.');
  String get demoPaymentNote => _t(
      'Demo mode — no real charge. 4242 4242 4242 4242 succeeds, 4000 0000 0000 0002 is declined.',
      'وضع تجريبي — لن يتم خصم أي مبلغ. الرقم 4242 4242 4242 4242 ينجح، و 4000 0000 0000 0002 يُرفض.');
  String payAndConfirm(String amount) =>
      _t('Pay $amount & confirm', 'ادفع $amount وأكّد الحجز');
  String get paymentDeclined => _t(
      'Payment was declined. Check your details or try another method.',
      'تم رفض عملية الدفع. تحقق من البيانات أو جرّب وسيلة أخرى.');
  String get paymentFailed => _t('Payment could not be completed. Please try again.',
      'تعذّر إتمام الدفع. حاول مرة أخرى.');
  String paidVia(String method) => _t('Paid · $method', 'مدفوع · $method');
  String get refunded => _t('Refunded', 'تم الاسترداد');
  String get reference => _t('Reference', 'رقم العملية');
  String get bookingPaidBody => _t(
      'Payment received and your spot is reserved. See you there!',
      'تم الدفع وحجز مكانك. بانتظارك!');
  String bookingPayLaterBody(String amount) => _t(
      'Your spot is reserved. Please pay $amount when you arrive.',
      'تم حجز مكانك. ادفع $amount عند وصولك.');
}
