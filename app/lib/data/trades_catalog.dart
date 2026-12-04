class TradeSkill {
  final String id;
  final String categoryId;
  final String en;
  final String ur;

  const TradeSkill({
    required this.id,
    required this.categoryId,
    required this.en,
    required this.ur,
  });

  String label(bool isUrdu) => isUrdu ? ur : en;
}

class TradeCategory {
  final String id;
  final String en;
  final String ur;
  final List<TradeSkill> skills;

  const TradeCategory({
    required this.id,
    required this.en,
    required this.ur,
    required this.skills,
  });

  String label(bool isUrdu) => isUrdu ? ur : en;
}

const kTradeCategories = [
  TradeCategory(
    id: 'construction',
    en: 'Construction, Masonry & Civil',
    ur: 'تعمیرات، مستری اور سول کام',
    skills: [
      TradeSkill(id: 'mistri', categoryId: 'construction', en: 'Mistri (Mason)', ur: 'مستری (میسن)'),
      TradeSkill(id: 'mazdoor', categoryId: 'construction', en: 'Mazdoor (Helper)', ur: 'مزدور (ہیلپر)'),
      TradeSkill(id: 'tile_marble', categoryId: 'construction', en: 'Tile & Marble Fixer', ur: 'ٹائل اور ماربل فکسر'),
      TradeSkill(id: 'plumbing', categoryId: 'construction', en: 'Plumber', ur: 'پلمبر'),
      TradeSkill(id: 'electrical', categoryId: 'construction', en: 'Electrician', ur: 'الیکٹریشن'),
      TradeSkill(id: 'painter', categoryId: 'construction', en: 'Painter & Polish Worker', ur: 'پینٹر اور پالش ورکر'),
      TradeSkill(id: 'carpentry', categoryId: 'construction', en: 'Carpenter (Tarkhan)', ur: 'کارپینٹر (ترکھان)'),
      TradeSkill(id: 'welder', categoryId: 'construction', en: 'Welder & Steel Fixer', ur: 'ویلڈر اور اسٹیل فکسر'),
      TradeSkill(id: 'ceiling', categoryId: 'construction', en: 'False Ceiling & Gypsum', ur: 'فالس سیلنگ اور جپسم'),
      TradeSkill(id: 'glass_alu', categoryId: 'construction', en: 'Glass & Aluminum Fitter', ur: 'شیشہ اور ایلومینیم فٹر'),
    ],
  ),
  TradeCategory(
    id: 'appliances',
    en: 'Appliances, Solar & Electronics',
    ur: 'گھریلو آلات، سولر اور الیکٹرانکس',
    skills: [
      TradeSkill(id: 'ac_appliance', categoryId: 'appliances', en: 'AC & Fridge Tech', ur: 'اے سی اور فریج ٹیکنیشن'),
      TradeSkill(id: 'washer_geyser', categoryId: 'appliances', en: 'Washing Machine & Geyser', ur: 'واشنگ مشین اور گیزر'),
      TradeSkill(id: 'solar', categoryId: 'appliances', en: 'Solar Tech & Panel Cleaner', ur: 'سولر ٹیکنیشن اور پینل کلینر'),
      TradeSkill(id: 'ro_filter', categoryId: 'appliances', en: 'RO Water Filter Tech', ur: 'آر او واٹر فلٹر ٹیکنیشن'),
      TradeSkill(id: 'cctv', categoryId: 'appliances', en: 'CCTV & Intercom Installer', ur: 'سی سی ٹی وی اور انٹرکام'),
      TradeSkill(id: 'mobile_laptop', categoryId: 'appliances', en: 'Mobile & Laptop Hardware', ur: 'موبائل اور لیپ ٹاپ مرمت'),
    ],
  ),
  TradeCategory(
    id: 'household',
    en: 'Household, Cleaning & Domestic',
    ur: 'گھریلو صفائی اور ملازمین',
    skills: [
      TradeSkill(id: 'maid', categoryId: 'household', en: 'House Maid (Kaam Wali)', ur: 'کام والی (گھریلو صفائی)'),
      TradeSkill(id: 'deep_cleaner', categoryId: 'household', en: 'Deep Cleaner & Sofa/Carpet', ur: 'ڈیپ کلینر اور صوفہ/قالین دھلائی'),
      TradeSkill(id: 'cook', categoryId: 'household', en: 'Home Cook / Chef', ur: 'گھریلو کک / باورچی'),
      TradeSkill(id: 'babysitter', categoryId: 'household', en: 'Babysitter / Nanny (Aya)', ur: 'آیا / بچوں اور بزرگوں کی دیکھ بھال'),
      TradeSkill(id: 'gardener', categoryId: 'household', en: 'Gardener (Mali)', ur: 'مالی (باغبانی)'),
      TradeSkill(id: 'pest_control', categoryId: 'household', en: 'Pest Control Sprayer', ur: 'دیمک اور کیڑے مار سپرے'),
      TradeSkill(id: 'dhobi', categoryId: 'household', en: 'Washerman / Ironing (Dhobi)', ur: 'دھوبی (کپڑے دھلائی و استری)'),
      TradeSkill(id: 'guard', categoryId: 'household', en: 'Watchman / Guard (Chowkidar)', ur: 'چوکیدار / گارڈ'),
    ],
  ),
  TradeCategory(
    id: 'automotive',
    en: 'Automotive & Mechanical',
    ur: 'گاڑیوں اور مکینیکل کام',
    skills: [
      TradeSkill(id: 'auto_mech', categoryId: 'automotive', en: 'Auto Mechanic', ur: 'آٹو مکینک'),
      TradeSkill(id: 'auto_elec', categoryId: 'automotive', en: 'Auto Electrician', ur: 'آٹو الیکٹریشن'),
      TradeSkill(id: 'bike_mech', categoryId: 'automotive', en: 'Bike Mechanic', ur: 'موٹرسائیکل مکینک'),
      TradeSkill(id: 'denter', categoryId: 'automotive', en: 'Denter & Auto Painter', ur: 'ڈینٹر اور آٹو پینٹر'),
      TradeSkill(id: 'car_wash', categoryId: 'automotive', en: 'Car Washer & Detailer', ur: 'کار واشر اور ڈیٹیلر'),
      TradeSkill(id: 'puncture', categoryId: 'automotive', en: 'Puncture & Tyre Worker', ur: 'پنکچر اور ٹائر ورکر'),
      TradeSkill(id: 'radiator', categoryId: 'automotive', en: 'Radiator & Silencer Repairer', ur: 'ریڈی ایٹر اور سائلنسر مرمت'),
    ],
  ),
  TradeCategory(
    id: 'transport',
    en: 'Transport, Loading & Delivery',
    ur: 'ٹرانسپورٹ، لوڈنگ اور ڈیلیوری',
    skills: [
      TradeSkill(id: 'driver', categoryId: 'transport', en: 'Personal / Family Driver', ur: 'فیملی / پرسنل ڈرائیور'),
      TradeSkill(id: 'loader', categoryId: 'transport', en: 'Loader & Rickshaw Driver', ur: 'لوڈر / چنگ چی / شہزور ڈرائیور'),
      TradeSkill(id: 'packer', categoryId: 'transport', en: 'Packer & Mover Helper', ur: 'سامان شفٹنگ ہیلپر'),
      TradeSkill(id: 'rider', categoryId: 'transport', en: 'Bike Rider / Courier', ur: 'بائیک رائیڈر / کوریئر'),
    ],
  ),
  TradeCategory(
    id: 'grooming',
    en: 'Tailoring, Grooming & Craft',
    ur: 'سلائی، گرومنگ اور دستکاری',
    skills: [
      TradeSkill(id: 'tailor', categoryId: 'grooming', en: 'Tailor (Darzi)', ur: 'درزی (سلائی)'),
      TradeSkill(id: 'embroidery', categoryId: 'grooming', en: 'Embroidery Artisan (Adda)', ur: 'کڑھائی / اڈا ورک کاریگر'),
      TradeSkill(id: 'cobbler', categoryId: 'grooming', en: 'Cobbler (Mochi)', ur: 'موچی (جوتوں کی مرمت)'),
      TradeSkill(id: 'barber', categoryId: 'grooming', en: 'Home Barber / Hairdresser', ur: 'ہوم باربر / حجام'),
      TradeSkill(id: 'beautician', categoryId: 'grooming', en: 'Beautician / Mehndi Artist', ur: 'بیوٹیشن / مہندی آرٹسٹ'),
      TradeSkill(id: 'masseur', categoryId: 'grooming', en: 'Home Masseur / Physio Asst', ur: 'ہوم مساج / فزیو اسسٹنٹ'),
    ],
  ),
  TradeCategory(
    id: 'industrial',
    en: 'Industrial, Factory & Workshop',
    ur: 'انڈسٹریل اور ورکشاپ ہنر',
    skills: [
      TradeSkill(id: 'lathe', categoryId: 'industrial', en: 'CNC / Lathe Operator (Kharadia)', ur: 'خرادیا / سی این سی آپریٹر'),
      TradeSkill(id: 'die_mold', categoryId: 'industrial', en: 'Die & Mold Maker', ur: 'ڈائی اور مولڈ میکر'),
      TradeSkill(id: 'forklift', categoryId: 'industrial', en: 'Forklift / Crane Operator', ur: 'فورک لفٹ / کرین آپریٹر'),
      TradeSkill(id: 'generator', categoryId: 'industrial', en: 'Generator Mechanic', ur: 'جنریٹر مکینک'),
      TradeSkill(id: 'upholsterer', categoryId: 'industrial', en: 'Upholsterer (Poshish)', ur: 'پوشش ورکر (صوفہ/کار سیٹ)'),
    ],
  ),
];

List<TradeSkill> get kAllTradeSkills =>
    kTradeCategories.expand((c) => c.skills).toList(growable: false);

String localizedSkillName(String raw, bool isUrdu) {
  final lower = raw.toLowerCase().trim();
  for (final s in kAllTradeSkills) {
    if (s.id.toLowerCase() == lower ||
        s.en.toLowerCase() == lower ||
        s.ur == raw) {
      return s.label(isUrdu);
    }
  }
  return raw;
}

String localizedTierName(String tier, bool isUrdu) {
  switch (tier.toLowerCase()) {
    case 'economy':
      return isUrdu ? 'سستا (اکانومی)' : 'Economy';
    case 'master':
      return isUrdu ? 'ماہر (ماسٹر)' : 'Master';
    default:
      return isUrdu ? 'درمیانہ (ماڈریٹ)' : 'Moderate';
  }
}
