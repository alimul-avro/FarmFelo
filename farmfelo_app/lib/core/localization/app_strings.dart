/// Bangla-first (bn-BD) and mandatory English (en-US) natural product strings.
/// Authored directly in natural educated Bangladeshi Bengali (never mechanical translation).
final class AppStrings {
  const AppStrings(this.isBangla);
  final bool isBangla;

  String tr(String bn, String en) => isBangla ? bn : en;

  String get appTitle => tr('ফার্মফেলো', 'FarmFelo');
  String get tagline => tr(
        'প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।',
        'Care for every animal. Clarity for every farm.',
      );

  // Navigation
  String get navDashboard => tr('সংক্ষিপ্ত চিত্র', 'Dashboard');
  String get navFarms => tr('খামারসমূহ', 'Farms');
  String get navLivestock => tr('গবাদিপশু', 'Livestock');
  String get navPoultry => tr('পোল্ট্রি', 'Poultry');
  String get navPets => tr('পোষা প্রাণী', 'Pets');
  String get navOperations => tr('প্রতিদিনের কাজ', 'Daily Operations');
  String get navVetDesk => tr('ভেটেরিনারি ডেস্ক', 'Veterinary Desk');
  String get navInventory => tr('খাদ্য ও মজুত', 'Feed & Inventory');
  String get navSales => tr('বিক্রয় ও ক্রয়', 'Sales & Purchases');
  String get navFinance => tr('আর্থিক চিত্র', 'Finance');
  String get navEmployees => tr('কর্মী ব্যবস্থাপনা', 'Employees');
  String get navReports => tr('প্রতিবেদন', 'Reports');
  String get navLibrary => tr('তথ্যভান্ডার', 'Knowledge Library');
  String get navBackup => tr('ব্যাকআপ ও তথ্য', 'Data & Backup');
  String get navSettings => tr('সেটিংস', 'Settings');

  // Android 5 Bottom Nav
  String get bnavHome => tr('হোম', 'Home');
  String get bnavAnimals => tr('প্রাণী', 'Animals');
  String get bnavOps => tr('কাজ', 'Ops');
  String get bnavHealth => tr('স্বাস্থ্য', 'Health');
  String get bnavMore => tr('আরও', 'More');

  // Common Labels
  String get save => tr('সংরক্ষণ করুন', 'Save');
  String get cancel => tr('বাতিল', 'Cancel');
  String get close => tr('বন্ধ করুন', 'Close');
  String get search => tr('খুঁজুন...', 'Search...');
  String get offlineReady => tr('অফলাইনে প্রস্তুত', 'Offline Ready');
  String get clinicalDisclaimer => tr(
        'তথ্যসূত্র কেবল পেশাগত সহায়তার জন্য; রোগনির্ণয় ও চিকিৎসাপত্র সর্বদা নিবন্ধিত ভেটেরিনারি চিকিৎসকের সিদ্ধান্তে নথিভুক্ত হয়।',
        'Reference material is informational only; diagnoses and prescriptions are strictly authored by registered veterinarians.',
      );
}
