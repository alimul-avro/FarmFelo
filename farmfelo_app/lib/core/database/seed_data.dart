import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

/// Seeds mandatory foundational reference rows (idempotent `INSERT OR IGNORE`):
/// - 7 System Roles & Granular Permissions
/// - Standard Inventory, Income & Expense Categories (NO loan income category!)
/// - Verified Veterinary Knowledge Sources, Topics, Species, Bangla<->English Synonyms
/// - Open-access / Public-authority Veterinary Reference Metadata (DLS, BLRI, FAO, WOAH)
///
/// NOTE: Does NOT inject fake farm operational records! Production farms start clean.
/// Optional sample Bangladesh demo data is strictly separated in [SampleBangladeshDataSeeder].
class FoundationSeedService {
  static void seedReferenceData(FarmFeloDatabase db) {
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      _seedRolesAndPermissions(db);
      _seedCategories(db);
      _seedKnowledgeBaseFoundation(db, now);
    });
  }

  static void _seedRolesAndPermissions(FarmFeloDatabase db) {
    const roles = <(String, String, String, String, String, String)>[
      ('role_farm_owner', 'farm_owner', 'খামার মালিক', 'Farm Owner', 'সম্পূর্ণ খামার, অর্থ ও ব্যাকআপ নিয়ন্ত্রণ', 'Full farm, financial, and backup control'),
      ('role_farm_manager', 'farm_manager', 'খামার ব্যবস্থাপক', 'Farm Manager', 'দৈনিক কার্যক্রম, পশু, মজুদ ও বিক্রয় পরিচালনা', 'Daily operations, animals, inventory, and sales'),
      ('role_farm_worker', 'farm_worker', 'খামার কর্মী', 'Farm Worker', 'দৈনিক খাদ্য, দুধ, ডিম ও কাজ লিপিবদ্ধকরণ', 'Daily feed, milk, eggs, and task logging'),
      ('role_pet_owner', 'pet_owner', 'পোষা প্রাণীর মালিক', 'Pet Owner', 'পোষা প্রাণীর প্রোফাইল, টিকা ও অ্যাপয়েন্টমেন্ট', 'Companion animal profiles, vaccines, and visits'),
      ('role_veterinarian', 'veterinarian', 'পশু চিকিৎসক', 'Veterinarian', 'পূর্ণ SOAP ক্লিনিক্যাল কেস, রোগ নির্ণয় ও প্রেসক্রিপশন', 'Full clinical SOAP notes, diagnoses, and prescriptions'),
      ('role_clinic_staff', 'clinic_staff', 'ক্লিনিক সহকারী', 'Clinic Staff', 'রোগী নিবন্ধন, ফলো-আপ ও ক্লিনিক্যাল বিলিং', 'Patient intake, follow-ups, and clinic billing'),
      ('role_read_only_viewer', 'read_only_viewer', 'পর্যবেক্ষক', 'Read-Only Viewer', 'কেবল দেখার অনুমতি', 'Read-only access to permitted modules'),
    ];
    for (final r in roles) {
      db.execute(
        'INSERT OR IGNORE INTO roles (id, code, name_bn, name_en, description_bn, description_en, is_system) '
        'VALUES (?, ?, ?, ?, ?, ?, 1);',
        <Object?>[r.$1, r.$2, r.$3, r.$4, r.$5, r.$6],
      );
    }

    const perms = <(String, String, String)>[
      (PermissionKeys.farmRead, 'farms', 'Read farm data'),
      (PermissionKeys.farmWrite, 'farms', 'Create/edit farms & sheds'),
      (PermissionKeys.farmDelete, 'farms', 'Archive/delete farms'),
      (PermissionKeys.animalRead, 'animals', 'Read animals, poultry & pets'),
      (PermissionKeys.animalWrite, 'animals', 'Create/edit animals & batches'),
      (PermissionKeys.operationsWrite, 'operations', 'Log daily operations'),
      (PermissionKeys.healthObservationWrite, 'health', 'Record owner observations'),
      (PermissionKeys.clinicalExamWrite, 'vet', 'Author vet SOAP objective findings'),
      (PermissionKeys.clinicalDiagnosisWrite, 'vet', 'Author vet diagnoses'),
      (PermissionKeys.clinicalPrescriptionWrite, 'vet', 'Author vet prescriptions'),
      (PermissionKeys.inventoryRead, 'inventory', 'View inventory'),
      (PermissionKeys.inventoryWrite, 'inventory', 'Modify inventory & stock'),
      (PermissionKeys.financeRead, 'finance', 'View cashbook, sales & P&L'),
      (PermissionKeys.financeWrite, 'finance', 'Record sales, purchases, payments & loans'),
      (PermissionKeys.knowledgeRead, 'knowledge', 'Read offline knowledge library'),
      (PermissionKeys.knowledgeImport, 'knowledge', 'Import local reference files'),
      (PermissionKeys.knowledgeApprove, 'knowledge', 'Approve/verify imported clinical references'),
      (PermissionKeys.backupCreate, 'backup', 'Create .farmfelo backups'),
      (PermissionKeys.backupRestore, 'backup', 'Restore .farmfelo backups'),
      (PermissionKeys.exportReports, 'reports', 'Export PDF/CSV/XLSX reports'),
      (PermissionKeys.userManage, 'admin', 'Manage local user profiles & roles'),
    ];
    for (final p in perms) {
      db.execute(
        'INSERT OR IGNORE INTO permissions (id, code, module_code, description_en) VALUES (?, ?, ?, ?);',
        <Object?>['perm_${p.$1}', p.$1, p.$2, p.$3],
      );
    }

    for (final role in FarmRole.values) {
      final roleId = 'role_${role.code}';
      for (final permCode in RbacPolicyService.permissionsForRole(role)) {
        db.execute(
          'INSERT OR IGNORE INTO role_permissions (role_id, permission_id) VALUES (?, ?);',
          <Object?>[roleId, 'perm_$permCode'],
        );
      }
    }
  }

  static void _seedCategories(FarmFeloDatabase db) {
    const invCats = <(String, String, String, String)>[
      ('icat_feed', 'feed', 'পশুখাদ্য ও ফিড', 'Animal & Poultry Feed'),
      ('icat_medicine', 'medicine', 'ওষুধ ও এন্টিবায়োটিক', 'Veterinary Medicine'),
      ('icat_vaccine', 'vaccine', 'টিকা (ভ্যাকসিন)', 'Vaccines'),
      ('icat_supplement', 'supplement', 'ভিটামিন ও মিনারেল', 'Vitamins & Supplements'),
      ('icat_disinfectant', 'disinfectant', 'জীবাণুনাশক', 'Disinfectants & Biosecurity'),
      ('icat_equipment', 'equipment', 'সরঞ্জাম ও উপকরণ', 'Farm Equipment'),
    ];
    for (final c in invCats) {
      db.execute(
        'INSERT OR IGNORE INTO inventory_categories (id, code, name_bn, name_en) VALUES (?, ?, ?, ?);',
        <Object?>[c.$1, c.$2, c.$3, c.$4],
      );
    }

    const expCats = <(String, String, String, String)>[
      ('ecat_feed', 'feed', 'খাদ্য ও ফিড ক্রয়', 'Feed Purchase'),
      ('ecat_medicine', 'medicine', 'ওষুধ ও টিকা', 'Medicine & Vaccines'),
      ('ecat_vet', 'vet_fee', 'পশু চিকিৎসক ফি', 'Veterinary Fees'),
      ('ecat_salary', 'salary', 'কর্মী বেতন ও মজুরি', 'Staff Salaries & Wages'),
      ('ecat_chicks', 'chick_purchase', 'বাচ্চা (DOC) ক্রয়', 'Day-Old Chicks Purchase'),
      ('ecat_livestock', 'animal_purchase', 'গবাদিপশু ক্রয়', 'Livestock Purchase'),
      ('ecat_utilities', 'utilities', 'বিদ্যুৎ, পানি ও জ্বালানি', 'Electricity, Water & Fuel'),
      ('ecat_maintenance', 'maintenance', 'শেড মেরামত ও পরিচ্ছন্নতা', 'Shed Maintenance & Cleaning'),
      ('ecat_transport', 'transport', 'পরিবহন ব্যয়', 'Transport & Logistics'),
      ('ecat_loan_interest', 'loan_interest', 'ঋণের সুদ ব্যয়', 'Loan Interest Expense'),
      ('ecat_misc', 'misc', 'অন্যান্য খামার ব্যয়', 'Miscellaneous Farm Expense'),
    ];
    for (final c in expCats) {
      db.execute(
        'INSERT OR IGNORE INTO expense_categories (id, code, name_bn, name_en) VALUES (?, ?, ?, ?);',
        <Object?>[c.$1, c.$2, c.$3, c.$4],
      );
    }

    // Strictly operating revenue categories (loans are NEVER revenue!)
    const incCats = <(String, String, String, String)>[
      ('inc_milk', 'milk_sale', 'দুধ বিক্রয়', 'Milk Sales'),
      ('inc_egg', 'egg_sale', 'ডিম বিক্রয়', 'Egg Sales'),
      ('inc_poultry', 'poultry_sale', 'মুরগি / পোল্ট্রি বিক্রয়', 'Poultry Bird Sales'),
      ('inc_livestock', 'livestock_sale', 'গবাদিপশু বিক্রয়', 'Livestock Sales'),
      ('inc_manure', 'manure_sale', 'গোবর ও জৈব সার বিক্রয়', 'Manure & Compost Sales'),
      ('inc_vet', 'consultation_fee', 'ক্লিনিক্যাল কনসালটেশন ফি', 'Veterinary Consultation Fees'),
      ('inc_vax', 'vaccination_fee', 'টিকা প্রদান সার্ভিস', 'Vaccination Service Fees'),
      ('inc_misc', 'misc_income', 'অন্যান্য খামার আয়', 'Other Operating Income'),
    ];
    for (final c in incCats) {
      db.execute(
        'INSERT OR IGNORE INTO income_categories (id, code, name_bn, name_en) VALUES (?, ?, ?, ?);',
        <Object?>[c.$1, c.$2, c.$3, c.$4],
      );
    }
  }

  static void _seedKnowledgeBaseFoundation(FarmFeloDatabase db, String now) {
    const sources = <(String, String, String, String, String, String, String, String)>[
      ('ksrc_dls', 'dls_bd', 'প্রাণিসম্পদ অধিদপ্তর (DLS বাংলাদেশ)', 'Department of Livestock Services (DLS Bangladesh)', 'official_govt', 'https://dls.gov.bd', 'Public Government Advisory (Bangladesh)', 'Official national livestock & vaccination advisories'),
      ('ksrc_blri', 'blri_bd', 'বাংলাদেশ প্রাণিসম্পদ গবেষণা ইনস্টিটিউট (BLRI)', 'Bangladesh Livestock Research Institute (BLRI)', 'official_govt', 'https://blri.gov.bd', 'Public Research Extension Summary', 'National research extension bulletins'),
      ('ksrc_fao', 'fao', 'খাদ্য ও কৃষি সংস্থা (FAO)', 'Food and Agriculture Organization (FAO)', 'international_body', 'https://www.fao.org/animal-health', 'CC BY-NC-SA 3.0 IGO (Attribution Required)', 'Global animal production & biosecurity manuals'),
      ('ksrc_woah', 'woah', 'বিশ্ব প্রাণী স্বাস্থ্য সংস্থা (WOAH)', 'World Organisation for Animal Health (WOAH)', 'international_body', 'https://www.woah.org', 'Open-Access Technical Reference Citation', 'Notifiable animal disease terrestrial standards'),
      ('ksrc_who', 'who', 'বিশ্ব স্বাস্থ্য সংস্থা (WHO)', 'World Health Organization (WHO)', 'international_body', 'https://www.who.int', 'CC BY-NC-SA 3.0 IGO', 'Zoonotic disease & Rabies One-Health guidelines'),
      ('ksrc_local', 'local_clinic', 'স্থানীয় ক্লিনিক / ব্যবহারকারী আমদানি', 'Local Clinic / User Imported Library', 'user_import', '', 'User-provided local reference file', 'Requires veterinarian verification before clinical approval'),
    ];
    for (final s in sources) {
      db.execute(
        'INSERT OR IGNORE INTO knowledge_sources '
        '(id, code, name_bn, name_en, source_tier, website_url, license_summary, trust_note) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[s.$1, s.$2, s.$3, s.$4, s.$5, s.$6, s.$7, s.$8],
      );
    }

    const topics = <(String, String, String, String)>[
      ('ktop_disease', 'disease', 'রোগ ও জৈব-নিরাপত্তা', 'Disease & Biosecurity'),
      ('ktop_vaccine', 'vaccination', 'টিকা ও সময়সূচি', 'Vaccination Schedules'),
      ('ktop_nutrition', 'nutrition', 'পুষ্টি ও খাদ্য ব্যবস্থাপনা', 'Nutrition & Feed'),
      ('ktop_withdrawal', 'withdrawal', 'ওষুধ প্রত্যাহার কাল', 'Medicine Withdrawal Safety'),
      ('ktop_zoonosis', 'zoonosis', 'জুনোটিক রোগ ও পোষা প্রাণী', 'Zoonotic & Companion Health'),
    ];
    for (final t in topics) {
      db.execute(
        'INSERT OR IGNORE INTO knowledge_topics (id, code, name_bn, name_en) VALUES (?, ?, ?, ?);',
        <Object?>[t.$1, t.$2, t.$3, t.$4],
      );
    }

    const species = <(String, String, String, String)>[
      ('ksp_cattle', 'cattle', 'গরু ও মহিষ', 'Cattle & Buffalo'),
      ('ksp_goat', 'goat', 'ছাগল ও ভেড়া', 'Goat & Sheep'),
      ('ksp_poultry', 'poultry', 'পোল্ট্রি ও হাঁস-মুরগি', 'Poultry & Duck'),
      ('ksp_pet', 'pet', 'পোষা প্রাণী (কুকুর ও বিড়াল)', 'Companion Animals (Dog & Cat)'),
      ('ksp_all', 'all', 'সকল প্রাণী', 'All Species'),
    ];
    for (final sp in species) {
      db.execute(
        'INSERT OR IGNORE INTO knowledge_species (id, code, name_bn, name_en) VALUES (?, ?, ?, ?);',
        <Object?>[sp.$1, sp.$2, sp.$3, sp.$4],
      );
    }

    // Bilingual Bangla <-> English <-> Scientific synonym table for offline FTS5 expansion
    const synonyms = <(String, String, String)>[
      ('ksyn_01', 'খুরারোগ', 'FMD'),
      ('ksyn_02', 'FMD', 'Foot and Mouth Disease'),
      ('ksyn_03', 'খুরারোগ', 'Aphthovirus'),
      ('ksyn_04', 'রানীক্ষেত', 'Newcastle'),
      ('ksyn_05', 'Newcastle', 'NDV'),
      ('ksyn_06', 'গামবোরো', 'Gumboro'),
      ('ksyn_07', 'Gumboro', 'IBD'),
      ('ksyn_08', 'তড়কা', 'Anthrax'),
      ('ksyn_09', 'গলাফুলা', 'Hemorrhagic Septicemia'),
      ('ksyn_10', 'বাদলা', 'Black Quarter'),
      ('ksyn_11', 'পিপিআর', 'PPR'),
      ('ksyn_12', 'ম্যাস্টাইটিস', 'Mastitis'),
      ('ksyn_13', 'ওলান প্রদাহ', 'Mastitis'),
      ('ksyn_14', 'জলাতঙ্ক', 'Rabies'),
      ('ksyn_15', 'পারভো', 'Parvovirus'),
      ('ksyn_16', 'কক্সিডিওসিস', 'Coccidiosis'),
      ('ksyn_17', 'কৃমি', 'Deworming'),
      ('ksyn_18', 'প্রত্যাহার', 'Withdrawal'),
    ];
    for (final syn in synonyms) {
      db.execute(
        'INSERT OR IGNORE INTO knowledge_synonyms (id, term_a, term_b) VALUES (?, ?, ?);',
        <Object?>[syn.$1, syn.$2, syn.$3],
      );
    }

    // Verified open-access/public-authority starter reference sheets (purely factual
    // public advisories with explicit attribution — NOT diagnosis automation or copyrighted text).
    const starterDocs = <Map<String, Object?>>[
      <String, Object?>{
        'id': 'kdoc_dls_fmd_01',
        'source_id': 'ksrc_dls',
        'topic_code': 'disease',
        'species_code': 'cattle',
        'doc_type': 'disease_sheet',
        'language_code': 'bilingual',
        'title_bn': 'খুরারোগ (FMD) — জৈব-নিরাপত্তা ও প্রতিরোধ নির্দেশিকা',
        'title_en': 'Foot and Mouth Disease (FMD) — Biosecurity & Prevention Guide',
        'summary_bn': 'গরু, মহিষ ও ছাগলের সংক্রামক খুরারোগ প্রতিরোধে নিয়মিত টিকা, খামার পৃথকীকরণ ও জীবাণুনাশক ব্যবস্থাপনা।',
        'body_text': 'খুরারোগ (Foot and Mouth Disease / FMD) একটি অত্যন্ত সংক্রামক ভাইরাসজনিত রোগ। প্রতিরোধ: (১) প্রতি ৬ মাস পর পর নিবন্ধিত পশু চিকিৎসকের তত্ত্বাবধানে FMD ভ্যাকসিন প্রদান; (২) নতুন কেনা প্রাণী অন্তত ১৪ দিন কোয়ারেন্টাইনে রাখা; (৩) শেডের প্রবেশপথে জীবাণুনাশক ফুটবাথ ব্যবহার; (৪) মুখ বা খুরে ফোসকা ও অতিরিক্ত লালা দেখলে দ্রুত প্রাণী আলাদা করে উপজেলা প্রাণিসম্পদ দপ্তর বা নিবন্ধিত ভেটেরিনারি সার্জনের পরামর্শ গ্রহণ করুন। সতর্কতা: এই তথ্য কেবল রেফারেন্সের জন্য — চূড়ান্ত রোগ নির্ণয় ও চিকিৎসা নিবন্ধিত পশু চিকিৎসকের এখতিয়ার।',
        'attribution_text': 'প্রাণিসম্পদ অধিদপ্তর (DLS বাংলাদেশ) — জনসচেতনতা ও খামার জৈব-নিরাপত্তা নির্দেশিকা সারসংক্ষেপ।',
        'external_url': 'https://dls.gov.bd',
        'license_notice': 'Public Government Extension Advisory Summary',
        'published_date': '2025-06-01',
        'trust_status': 'approved',
        'tags_text': 'খুরারোগ FMD cattle buffalo biosecurity vaccine DLS',
      },
      <String, Object?>{
        'id': 'kdoc_blri_poultry_ndv_02',
        'source_id': 'ksrc_blri',
        'topic_code': 'vaccination',
        'species_code': 'poultry',
        'doc_type': 'vaccine_schedule',
        'language_code': 'bilingual',
        'title_bn': 'পোল্ট্রি রানীক্ষেত (Newcastle/NDV) ও গামবোরো (IBD) টিকাদান সূচি',
        'title_en': 'Poultry Newcastle Disease (NDV) & Gumboro (IBD) Vaccination Schedule',
        'summary_bn': 'ব্রয়লার, লেয়ার ও সোনালী মুরগির ব্যাচভিত্তিক টিকাদান ও কোল্ড-চেইন সংরক্ষণ নির্দেশিকা।',
        'body_text': 'বাংলাদেশে ব্রয়লার ও সোনালী ব্যাচে রানীক্ষেত (BCRDV / RDV / LaSota) ও গামবোরো (IBD) প্রতিরোধে কোল্ড-চেইন (২–৮° সেলসিয়াস) বজায় রেখে টিকা প্রয়োগ অত্যন্ত জরুরি। সাধারণ ব্রয়লার প্রোটোকল (স্থানীয় ভেটেরিনারির পরামর্শে সমন্বয়যোগ্য): দিন ৪–৭ BCRDV চোখে ফোঁটা, দিন ১২–১৪ গামবোরো (IBD), দিন ১৮–২১ বুস্টার। টিকা প্রয়োগের আগে ক্লোরিনমুক্ত ঠান্ডা পানি ব্যবহার করুন এবং অসুস্থ ঝাঁকে টিকা দেওয়া থেকে বিরত থাকুন।',
        'attribution_text': 'বাংলাদেশ প্রাণিসম্পদ গবেষণা ইনস্টিটিউট (BLRI) ও DLS পোল্ট্রি সম্প্রসারণ সারসংক্ষেপ।',
        'external_url': 'https://blri.gov.bd',
        'license_notice': 'Public Research Extension Summary',
        'published_date': '2025-08-15',
        'trust_status': 'approved',
        'tags_text': 'রানীক্ষেত Newcastle NDV গামবোরো IBD Gumboro poultry broiler sonali layer vaccine',
      },
      <String, Object?>{
        'id': 'kdoc_dls_goat_ppr_03',
        'source_id': 'ksrc_dls',
        'topic_code': 'disease',
        'species_code': 'goat',
        'doc_type': 'disease_sheet',
        'language_code': 'bilingual',
        'title_bn': 'ছাগলের পিপিআর (PPR) প্রতিরোধ ও বার্ষিক টিকাদান',
        'title_en': 'Peste des Petits Ruminants (PPR) Prevention in Goats & Sheep',
        'summary_bn': 'ব্ল্যাক বেঙ্গল ছাগল ও ভেড়ার মারাত্মক পিপিআর রোগ প্রতিরোধে বার্ষিক ভ্যাকসিনেশন ও ব্যবস্থাপনা।',
        'body_text': 'পিপিআর (PPR — Peste des Petits Ruminants) ছাগল ও ভেড়ার তীব্র সংক্রামক ভাইরাসজনিত রোগ। লক্ষণ পর্যবেক্ষণ: উচ্চ জ্বর, নাক-চোখ দিয়ে স্রাব, মুখের ভেতর ঘা ও পাতলা পায়খানা। প্রতিরোধ: ৩ মাস বা তদূর্ধ্ব বয়সে পিপিআর টিকা প্রদান এবং প্রতি বছর বুস্টার। আক্রান্ত বা সন্দেহভাজন ছাগল অবিলম্বে সুস্থ পাল থেকে আলাদা করুন এবং নিবন্ধিত পশু চিকিৎসকের সহায়তা নিন।',
        'attribution_text': 'প্রাণিসম্পদ অধিদপ্তর (DLS) ও FAO-WOAH গ্লোবাল পিপিআর নির্মূল নির্দেশিকা।',
        'external_url': 'https://www.woah.org/en/disease/peste-des-petits-ruminants/',
        'license_notice': 'Open-Access Public Extension Summary',
        'published_date': '2025-05-10',
        'trust_status': 'approved',
        'tags_text': 'পিপিআর PPR goat sheep ছাগল vaccine biosecurity',
      },
      <String, Object?>{
        'id': 'kdoc_fao_withdrawal_04',
        'source_id': 'ksrc_fao',
        'topic_code': 'withdrawal',
        'species_code': 'all',
        'doc_type': 'guideline',
        'language_code': 'bilingual',
        'title_bn': 'এন্টিবায়োটিক ও ওষুধ প্রত্যাহার কাল (Withdrawal Period) — খাদ্য নিরাপত্তা নির্দেশিকা',
        'title_en': 'Veterinary Medicine Withdrawal Periods & Food Safety Guideline',
        'summary_bn': 'চিকিৎসাধীন প্রাণীর দুধ, ডিম ও মাংস নিরাপদ সময়ের আগে বাজারজাত না করার বাধ্যতামূলক নীতিমালা।',
        'body_text': 'গবাদিপশু ও পোল্ট্রিতে এন্টিবায়োটিক বা অন্যান্য ওষুধ প্রয়োগের পর প্রতিটি ওষুধের নির্দিষ্ট প্রত্যাহার কাল (Withdrawal Period) থাকে। দুধের প্রত্যাহার কাল শেষ না হওয়া পর্যন্ত ওই গাভীর দুধ মানুষের ভোগে বা বিক্রয়ে ব্যবহার করা যাবে না। একইভাবে মাংস ও ডিমের প্রত্যাহার কাল কঠোরভাবে মেনে চলা অ্যান্টিমাইক্রোবিয়াল রেজিস্ট্যান্স (AMR) রোধে অপরিহার্য। ওষুধের লেবেল ও নিবন্ধিত ভেটেরিনারির প্রেসক্রিপশন অনুসরণ করুন।',
        'attribution_text': 'FAO / WOAH — Prudent Use of Antimicrobials in Animals (Summary Citation).',
        'external_url': 'https://www.fao.org/antimicrobial-resistance',
        'license_notice': 'CC BY-NC-SA 3.0 IGO Summary Attribution',
        'published_date': '2025-04-20',
        'trust_status': 'approved',
        'tags_text': 'withdrawal প্রত্যাহার antibiotic milk meat egg safety AMR FAO',
      },
      <String, Object?>{
        'id': 'kdoc_who_rabies_pet_05',
        'source_id': 'ksrc_who',
        'topic_code': 'zoonosis',
        'species_code': 'pet',
        'doc_type': 'vaccine_schedule',
        'language_code': 'bilingual',
        'title_bn': 'পোষা কুকুর ও বিড়ালের জলাতঙ্ক (Rabies) এবং মূল টিকাদান নির্দেশিকা',
        'title_en': 'Companion Animal Rabies & Core Vaccination Guide (Dogs & Cats)',
        'summary_bn': 'কুকুর ও বিড়ালের জলাতঙ্ক (ARV), DHPPiL, FVRCP এবং নিয়মিত কৃমিনাশক সূচি।',
        'body_text': 'পোষা কুকুর ও বিড়ালকে ৩ মাস বয়সে প্রথম জলাতঙ্ক প্রতিরোধী টিকা (Anti-Rabies Vaccine) এবং প্রতি বছর নির্ধারিত বুস্টার প্রদান পরিবার ও জনস্বাস্থ্যের জন্য অপরিহার্য। কুকুরের ক্ষেত্রে ৬–৮ সপ্তাহ থেকে DHPPiL ও বিড়ালের ক্ষেত্রে FVRCP টিকা নিবন্ধিত পশু চিকিৎসকের তত্ত্বাবধানে সম্পন্ন করুন। কোনো কামড় বা আঁচড়ের ঘটনায় তাৎক্ষণিকভাবে সাবান ও প্রবহমান পানি দিয়ে ১৫ মিনিট ধুয়ে চিকিৎসকের শরণাপন্ন হন।',
        'attribution_text': 'WHO One-Health Rabies Control & Bangladesh Companion Animal Care Reference.',
        'external_url': 'https://www.who.int/health-topics/rabies',
        'license_notice': 'WHO Open-Access Public Health Summary',
        'published_date': '2025-09-01',
        'trust_status': 'approved',
        'tags_text': 'জলাতঙ্ক Rabies dog cat pet কুকুর বিড়াল পারভো Parvovirus vaccine WHO',
      },
      <String, Object?>{
        'id': 'kdoc_blri_dairy_mastitis_06',
        'source_id': 'ksrc_blri',
        'topic_code': 'disease',
        'species_code': 'cattle',
        'doc_type': 'disease_sheet',
        'language_code': 'bilingual',
        'title_bn': 'দুগ্ধবতী গাভীর ওলান প্রদাহ (Mastitis) প্রতিরোধ ও পরিচ্ছন্ন দুধ দোহন',
        'title_en': 'Dairy Cow Mastitis Prevention & Hygienic Milking Protocol',
        'summary_bn': 'দুধ দোহনের আগে ও পরে ওলান পরিষ্কার, টিট-ডিপ ব্যবহার ও সাব-ক্লিনিক্যাল ম্যাস্টাইটিস শনাক্তকরণ।',
        'body_text': 'ওলান প্রদাহ বা ম্যাস্টাইটিস (Mastitis) ডেইরি খামারের অন্যতম অর্থনৈতিক ক্ষতির কারণ। প্রতিরোধমূলক অভ্যাস: (১) দোহনের আগে হাত ও ওলান পরিষ্কার পানি ও জীবাণুনাশকে ধুয়ে মুছে নেওয়া; (২) প্রথম কয়েক ফোঁটা দুধ স্ট্রিপ-কাপে পরীক্ষা করা; (৩) দোহন শেষে পোস্ট-মিল্কিং টিট-ডিপ ব্যবহার এবং গাভীকে অন্তত ৩০ মিনিট দাঁড় করিয়ে রাখা (খাদ্য দিয়ে); (৪) দুধে দলা, রক্ত বা ওলান ফোলা দেখলে দ্রুত ভেটেরিনারির পরামর্শে চিকিৎসা নিন ও প্রত্যাহার কাল অনুসরণ করুন।',
        'attribution_text': 'BLRI ডেইরি স্বাস্থ্য ও পরিচ্ছন্ন দুগ্ধ উৎপাদন নির্দেশিকা সারসংক্ষেপ।',
        'external_url': 'https://blri.gov.bd',
        'license_notice': 'Public Research Extension Summary',
        'published_date': '2025-07-12',
        'trust_status': 'approved',
        'tags_text': 'ম্যাস্টাইটিস ওলান প্রদাহ Mastitis dairy cow milk hygiene BLRI',
      },
    ];

    for (final doc in starterDocs) {
      final exists = db.select('SELECT id FROM knowledge_documents WHERE id = ?;', <Object?>[doc['id']]);
      if (exists.isNotEmpty) continue;
      db.execute(
        'INSERT INTO knowledge_documents '
        '(id, source_id, topic_code, species_code, doc_type, language_code, title_bn, title_en, '
        'summary_bn, body_text, attribution_text, external_url, license_notice, published_date, '
        'trust_status, is_offline_available, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          doc['id'],
          doc['source_id'],
          doc['topic_code'],
          doc['species_code'],
          doc['doc_type'],
          doc['language_code'],
          doc['title_bn'],
          doc['title_en'],
          doc['summary_bn'],
          doc['body_text'],
          doc['attribution_text'],
          doc['external_url'],
          doc['license_notice'],
          doc['published_date'],
          doc['trust_status'],
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO knowledge_search_fts (doc_id, title_bn, title_en, summary_bn, body_text, tags_text) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[
          doc['id'],
          doc['title_bn'],
          doc['title_en'],
          doc['summary_bn'],
          doc['body_text'],
          doc['tags_text'],
        ],
      );
    }
  }
}

/// Optional Bangladesh sample dataset — ONLY executed if the user explicitly chooses
/// "নমুনা খামার ডেটা যোগ করুন / Load Sample Bangladesh Data" in Onboarding or Settings.
/// Never auto-injected into blank production farms.
class SampleBangladeshDataSeeder {
  static void loadSampleData(FarmFeloDatabase db, {required String ownerUserId}) {
    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();
    final yesterday = DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
    final in3Days = DateTime.now().add(const Duration(days: 3)).toUtc().toIso8601String();
    final nextMonth = DateTime.now().add(const Duration(days: 30)).toIso8601String().substring(0, 10);

    db.transaction(() {
      // Check if sample farm already loaded
      final existing = db.select("SELECT id FROM farms WHERE id = 'sample_farm_rahman_01';");
      if (existing.isNotEmpty) return;

      // Ensure a sample veterinarian user exists for authentic vet-authored clinical SOAP notes
      db.execute(
        'INSERT OR IGNORE INTO user_profiles '
        '(id, display_name_bn, display_name_en, phone, bvc_registration_no, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          'sample_vet_dr_hasan',
          'ডা. মাহমুদুল হাসান (DVM)',
          'Dr. Mahmudul Hasan (DVM)',
          '01711-000111',
          'BVC-4821',
          now,
          now,
        ],
      );
      db.execute(
        'INSERT OR IGNORE INTO user_roles (id, user_id, role_id, farm_id, farm_scope, assigned_at_utc) '
        'VALUES (?, ?, ?, NULL, ?, ?);',
        <Object?>['sample_ur_vet', 'sample_vet_dr_hasan', 'role_veterinarian', '__global__', now],
      );

      // 1. Farm + Location + Sheds
      db.execute(
        'INSERT INTO farms (id, owner_user_id, name_bn, name_en, farm_type, phone, registration_no, notes, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          'sample_farm_rahman_01',
          ownerUserId,
          'রহমান ডেইরি ও মিশ্র খামার',
          'Rahman Dairy & Mixed Farm',
          'mixed',
          '01715-550120',
          'DLS-DHK-2026-041',
          'সাভার, ঢাকা — নমুনা খামার (ডেইরি, ছাগল, পোল্ট্রি ও পোষা প্রাণী)',
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO farm_locations (id, farm_id, division_bn, district_bn, upazila_bn, address_line, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_loc_01', 'sample_farm_rahman_01', 'ঢাকা', 'ঢাকা', 'সাভার', 'আশুলিয়া রোড, সাভার', now],
      );

      const sheds = <(String, String, String, String, String, int)>[
        ('sample_shed_dairy', 'SH-01', 'ডেইরি শেড ১', 'Dairy Shed 1', 'cattle', 18),
        ('sample_shed_goat', 'SH-02', 'ছাগল শেড ২', 'Goat Shed 2', 'goat_sheep', 30),
        ('sample_shed_poultry', 'SH-03', 'ব্রয়লার ও সোনালী শেড ৩', 'Poultry Shed 3', 'poultry', 2500),
        ('sample_shed_quarantine', 'SH-Q1', 'কোয়ারেন্টাইন শেড', 'Quarantine Isolation Shed', 'quarantine', 6),
      ];
      for (final sh in sheds) {
        db.execute(
          'INSERT INTO farm_sheds (id, farm_id, code, name_bn, name_en, shed_kind, capacity, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[sh.$1, 'sample_farm_rahman_01', sh.$2, sh.$3, sh.$4, sh.$5, sh.$6, now, now],
        );
      }

      // 2. Employees, Customers, Suppliers
      db.execute(
        'INSERT INTO employees (id, farm_id, full_name_bn, full_name_en, designation, phone, monthly_salary_poisha, join_date, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>['sample_emp_01', 'sample_farm_rahman_01', 'মো. করিম মিয়া', 'Md. Karim Mia', 'খামার তত্ত্বাবধায়ক', '01819-223344', 1500000, '2025-01-01', now, now],
      );
      db.execute(
        'INSERT INTO customers (id, farm_id, name_bn, name_en, phone, customer_type, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_cust_01', 'sample_farm_rahman_01', 'সাভার মিল্ক কালেকশন সেন্টার', 'Savar Milk Collection Center', '01712-889900', 'dairy_collector', now, now],
      );
      db.execute(
        'INSERT INTO suppliers (id, farm_id, name_bn, name_en, phone, supplier_type, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_supp_01', 'sample_farm_rahman_01', 'নিউ হোপ অ্যাগ্রো ফিড ডিলার', 'New Hope Agro Feed Dealer', '01911-776655', 'feed', now, now],
      );

      // 3. Livestock & Companion Pets
      const animals = <(String, String, String, String, String, String, String, String, String, int)>[
        ('sample_cow_01', 'livestock', 'cattle', 'COW-001', 'লক্ষ্মী', 'Lakshmi', 'হলস্টেইন–দেশি', 'female', 'sample_shed_dairy', 428000),
        ('sample_cow_02', 'livestock', 'cattle', 'COW-002', 'বাদশা', 'Badsha', 'শাহীওয়াল', 'male', 'sample_shed_dairy', 515000),
        ('sample_cow_03', 'livestock', 'cattle', 'COW-003', 'সোনালী গাভী', 'Sonali Cow', 'ফ্রিজিয়ান ক্রস', 'female', 'sample_shed_dairy', 392000),
        ('sample_goat_01', 'livestock', 'goat', 'GT-014', 'কালু', 'Kalu', 'ব্ল্যাক বেঙ্গল', 'male', 'sample_shed_goat', 28500),
        ('sample_pet_01', 'pet', 'cat', 'PET-001', 'মাইলো', 'Milo', 'পার্সিয়ান মিক্স', 'male', 'sample_shed_quarantine', 4200),
        ('sample_pet_02', 'pet', 'dog', 'PET-002', 'টমি', 'Tommy', 'দেশি কম্প্যানিয়ন', 'male', 'sample_shed_quarantine', 14800),
      ];
      for (final a in animals) {
        db.execute(
          'INSERT INTO animal_registry '
          '(id, farm_id, registry_kind, species_code, tag_code, name_bn, name_en, breed, sex, current_shed_id, status, current_weight_grams, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[
            a.$1,
            'sample_farm_rahman_01',
            a.$2,
            a.$3,
            a.$4,
            a.$5,
            a.$6,
            a.$7,
            a.$8,
            a.$2 == 'livestock' ? a.$9 : null,
            'active',
            a.$10,
            now,
            now,
          ],
        );
        if (a.$2 == 'livestock') {
          db.execute(
            'INSERT INTO livestock_details (animal_id, purpose, lactation_stage, parity_count, acquisition_type, purchase_price_poisha) '
            'VALUES (?, ?, ?, ?, ?, ?);',
            <Object?>[
              a.$1,
              a.$3 == 'cattle' && a.$8 == 'female' ? 'dairy' : 'beef',
              a.$3 == 'cattle' && a.$8 == 'female' ? 'lactating' : 'none',
              a.$1 == 'sample_cow_01' ? 2 : 1,
              'purchased',
              a.$3 == 'cattle' ? 14500000 : 1200000,
            ],
          );
        } else {
          db.execute(
            'INSERT INTO pet_details (animal_id, microchip_no, neutered_status, diet_notes, temperament, owner_name_bn, owner_phone) '
            'VALUES (?, ?, ?, ?, ?, ?, ?);',
            <Object?>[
              a.$1,
              a.$1 == 'sample_pet_01' ? 'BD-900112233' : '',
              'neutered',
              a.$3 == 'cat' ? 'সিদ্ধ মাছ ও ড্রাই ক্যাট ফুড' : 'ঘরোয়া ভাত, মুরগি ও ভেট ডায়েট',
              'বন্ধুত্বপূর্ণ',
              'রহমান পরিবার',
              '01715-550120',
            ],
          );
        }
        db.execute(
          'INSERT INTO animal_weights (id, animal_id, weight_grams, recorded_date, method, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          <Object?>['sample_wt_${a.$1}', a.$1, a.$10, today, 'scale', now],
        );
      }

      // 4. Poultry Batches + Daily Reconciled Records
      db.execute(
        'INSERT INTO poultry_batches '
        '(id, farm_id, shed_id, batch_code, name_bn, poultry_type, breed_strain, placement_date, initial_count, current_count, chick_unit_cost_poisha, status, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'sample_pb_broiler_01',
          'sample_farm_rahman_01',
          'sample_shed_poultry',
          'BR-2026-01',
          'ব্রয়লার ব্যাচ ১ (কব ৫০০)',
          'broiler',
          'Cobb 500',
          DateTime.now().subtract(const Duration(days: 22)).toIso8601String().substring(0, 10),
          1200,
          1178,
          4800,
          'active',
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO poultry_daily_records '
        '(id, batch_id, record_date, age_days, opening_count, added_count, mortality_count, cull_count, sold_count, closing_count, feed_grams, water_ml, avg_weight_grams, created_at_utc) '
        'VALUES (?, ?, ?, 21, 1182, 0, 2, 0, 0, 1180, 118000, 240000, 1120, ?);',
        <Object?>['sample_pdr_01', 'sample_pb_broiler_01', yesterday, now],
      );
      db.execute(
        'INSERT INTO poultry_daily_records '
        '(id, batch_id, record_date, age_days, opening_count, added_count, mortality_count, cull_count, sold_count, closing_count, feed_grams, water_ml, avg_weight_grams, created_at_utc) '
        'VALUES (?, ?, ?, 22, 1180, 0, 2, 0, 0, 1178, 124000, 255000, 1210, ?);',
        <Object?>['sample_pdr_02', 'sample_pb_broiler_01', today, now],
      );

      db.execute(
        'INSERT INTO poultry_batches '
        '(id, farm_id, shed_id, batch_code, name_bn, poultry_type, breed_strain, placement_date, initial_count, current_count, chick_unit_cost_poisha, status, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'sample_pb_sonali_02',
          'sample_farm_rahman_01',
          'sample_shed_poultry',
          'SN-2026-02',
          'সোনালী ব্যাচ ২',
          'sonali',
          'Sonali Classic',
          DateTime.now().subtract(const Duration(days: 45)).toIso8601String().substring(0, 10),
          800,
          785,
          3600,
          'active',
          now,
          now,
        ],
      );

      // 5. Milk & Egg Records + Tasks + Vaccinations
      db.execute(
        'INSERT INTO milk_records (id, farm_id, animal_id, record_date, session, volume_ml, fat_pct, discarded_for_withdrawal, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?);',
        <Object?>['sample_milk_01', 'sample_farm_rahman_01', 'sample_cow_01', today, 'morning', 9500, 4.1, now],
      );
      db.execute(
        'INSERT INTO milk_records (id, farm_id, animal_id, record_date, session, volume_ml, fat_pct, discarded_for_withdrawal, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?);',
        <Object?>['sample_milk_02', 'sample_farm_rahman_01', 'sample_cow_01', today, 'evening', 7000, 4.3, now],
      );
      db.execute(
        'INSERT INTO milk_records (id, farm_id, animal_id, record_date, session, volume_ml, fat_pct, discarded_for_withdrawal, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?);',
        <Object?>['sample_milk_03', 'sample_farm_rahman_01', 'sample_cow_03', today, 'morning', 11200, 3.9, now],
      );

      db.execute(
        'INSERT INTO vaccination_records (id, farm_id, animal_id, vaccine_name, disease_target, dose_text, route, administered_date, next_due_date, provenance_kind, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_vax_01', 'sample_farm_rahman_01', 'sample_cow_01', 'FMD Trivalent', 'খুরারোগ (FMD)', '2 ml', 'SC', yesterday, nextMonth, 'vet_authored', now],
      );
      db.execute(
        'INSERT INTO vaccination_records (id, farm_id, animal_id, vaccine_name, disease_target, dose_text, route, administered_date, next_due_date, provenance_kind, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_vax_02', 'sample_farm_rahman_01', 'sample_pet_01', 'Anti-Rabies (ARV)', 'জলাতঙ্ক (Rabies)', '1 ml', 'SC', yesterday, nextMonth, 'vet_authored', now],
      );

      db.execute(
        'INSERT INTO tasks (id, farm_id, title_bn, title_en, category, priority, status, due_date, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_task_01', 'sample_farm_rahman_01', 'ডেইরি শেড ১ জীবাণুনাশক স্প্রে ও ফুটবাথ পরিবর্তন', 'Disinfect Dairy Shed 1 & refresh footbath', 'biosecurity', 'high', 'pending', today, now, now],
      );
      db.execute(
        'INSERT INTO tasks (id, farm_id, title_bn, title_en, category, priority, status, due_date, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_task_02', 'sample_farm_rahman_01', 'ব্রয়লার ব্যাচ BR-2026-01 ওজন নমুনা গ্রহণ', 'Weigh Broiler Batch BR-2026-01 sample', 'poultry', 'medium', 'pending', today, now, now],
      );

      // 6. Veterinary SOAP Case + Active Milk Withdrawal Period on COW-003 (সোনালী গাভী)
      db.execute(
        'INSERT INTO clinical_clients (id, farm_id, client_type, full_name_bn, full_name_en, phone, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_cc_01', 'sample_farm_rahman_01', 'farm_client', 'রহমান ডেইরি ও মিশ্র খামার', 'Rahman Dairy & Mixed Farm', '01715-550120', now, now],
      );
      db.execute(
        'INSERT INTO clinical_patients (id, client_id, animal_id, patient_code, species_label, display_name_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_cp_01', 'sample_cc_01', 'sample_cow_03', 'PAT-2026-001', 'Cattle (গাভী)', 'সোনালী গাভী (COW-003)', now],
      );
      db.execute(
        'INSERT INTO clinical_visits (id, farm_id, patient_id, client_id, attending_vet_user_id, case_code, visit_date, visit_type, status, consultation_fee_poisha, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_cv_01', 'sample_farm_rahman_01', 'sample_cp_01', 'sample_cc_01', 'sample_vet_dr_hasan', 'VET-2026-001', yesterday, 'farm_call', 'monitoring', 100000, now, now],
      );
      db.execute(
        'INSERT INTO clinical_complaints (id, visit_id, chief_complaint_bn, history_notes, onset_date, provenance_kind, reported_by_name, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_s_01', 'sample_cv_01', 'ডান পেছনের বাঁটে হালকা ফোলা ও দুধে দলা দেখা যাচ্ছে', 'গতকাল সকাল থেকে দুধ কমছে', yesterday, 'owner_reported', 'খামার কর্মী করিম', now],
      );
      db.execute(
        'INSERT INTO clinical_observations (id, visit_id, temp_celsius, heart_rate_bpm, resp_rate_rpm, body_weight_grams, exam_findings, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_o_01', 'sample_cv_01', 39.6, 76, 30, 392000, 'CMT (+2) ডান পেছনের কোয়ার্টারে; হালকা তাপমাত্রা ও প্রদাহ উপস্থিত।', 'vet_authored', 'sample_vet_dr_hasan', now],
      );
      db.execute(
        'INSERT INTO clinical_diagnoses (id, visit_id, diagnosis_type, diagnosis_name_bn, diagnosis_name_en, clinical_rationale, linked_knowledge_doc_id, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_a_01', 'sample_cv_01', 'confirmed', 'ক্লিনিক্যাল ম্যাস্টাইটিস (ওলান প্রদাহ)', 'Clinical Mastitis', 'CMT পজিটিভ এবং স্থানীয় প্রদাহের ভিত্তিতে নিশ্চিত', 'kdoc_blri_dairy_mastitis_06', 'vet_authored', 'sample_vet_dr_hasan', now],
      );
      db.execute(
        'INSERT INTO clinical_treatments (id, visit_id, procedure_or_plan_bn, supportive_care, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_p_01', 'sample_cv_01', 'ইন্ট্রাম্যামারি এন্টিবায়োটিক ও প্রদাহনাশক কোর্স (৩ দিন)', 'প্রতিবার দোহনের পর আক্রান্ত বাঁট আলাদাভাবে খালি করে দুধ নষ্ট করুন', 'vet_authored', 'sample_vet_dr_hasan', now],
      );
      db.execute(
        'INSERT INTO prescriptions (id, visit_id, vet_user_id, rx_code, issued_date, general_advice_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_rx_01', 'sample_cv_01', 'sample_vet_dr_hasan', 'RX-2026-001', yesterday, 'দুধ প্রত্যাহার কাল শেষ না হওয়া পর্যন্ত COW-003 এর দুধ বিক্রয় বা ভোগ সম্পূর্ণ নিষিদ্ধ।', now],
      );
      db.execute(
        'INSERT INTO prescription_items (id, prescription_id, medicine_name, dosage_instruction, route, frequency, duration_days, milk_withdrawal_days, meat_withdrawal_days, egg_withdrawal_days) '
        'VALUES (?, ?, ?, ?, ?, ?, 3, 4, 14, 0);',
        <Object?>['sample_rxi_01', 'sample_rx_01', 'Ceftiofur Intramammary Suspension', '1 syringe per affected quarter', 'Intramammary', 'OD', ],
      );
      db.execute(
        'INSERT INTO medication_administrations (id, farm_id, animal_id, prescription_item_id, medicine_name, dose_given, administered_at_utc, administered_by_user_id) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_med_01', 'sample_farm_rahman_01', 'sample_cow_03', 'sample_rxi_01', 'Ceftiofur Intramammary', '1 syringe', now, 'sample_vet_dr_hasan'],
      );
      db.execute(
        'INSERT INTO withdrawal_periods (id, administration_id, farm_id, animal_id, product_type, medicine_name, started_at_utc, withdrawal_days, clearance_at_utc, is_active) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 4, ?, 1);',
        <Object?>['sample_wp_01', 'sample_med_01', 'sample_farm_rahman_01', 'sample_cow_03', 'milk', 'Ceftiofur Intramammary', now, in3Days],
      );

      // 7. Inventory, Financial Accounts, Operating Transactions & Isolated Bank Loan
      db.execute(
        'INSERT INTO inventory_items (id, farm_id, category_id, sku, name_bn, name_en, base_unit, current_qty_base, reorder_level_base, default_unit_cost_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>['sample_inv_feed1', 'sample_farm_rahman_01', 'icat_feed', 'FD-BR-G', 'ব্রয়লার গ্রোয়ার ফিড (৫০ কেজি বস্তা)', 'Broiler Grower Feed', 'grams', 450000, 150000, 7, now, now],
      );
      db.execute(
        'INSERT INTO inventory_items (id, farm_id, category_id, sku, name_bn, name_en, base_unit, current_qty_base, reorder_level_base, default_unit_cost_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>['sample_inv_feed2', 'sample_farm_rahman_01', 'icat_feed', 'FD-DY-C', 'ডেইরি কনসেনট্রেট ফিড', 'Dairy Concentrate Feed', 'grams', 80000, 100000, 6, now, now],
      );

      db.execute(
        'INSERT INTO financial_accounts (id, farm_id, name_bn, name_en, account_type, provider_name, opening_balance_poisha, current_balance_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>['sample_acc_cash', 'sample_farm_rahman_01', 'খামার নগদ ক্যাশ', 'Farm Cash Drawer', 'cash', 'Cash', 5000000, 9650000, now, now],
      );
      db.execute(
        'INSERT INTO financial_accounts (id, farm_id, name_bn, name_en, account_type, provider_name, account_no_masked, opening_balance_poisha, current_balance_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>['sample_acc_bkash', 'sample_farm_rahman_01', 'বিকাশ মার্চেন্ট ওয়ালেট', 'bKash Merchant Wallet', 'mfs', 'bKash', '01715-***120', 2500000, 6200000, now, now],
      );

      // Operating income: ৳ 98,500.00 (9,850,000 poisha)
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, income_category_id, amount_poisha, tx_date, description_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_tx_inc1', 'sample_farm_rahman_01', 'sample_acc_bkash', 'income', 'inc_milk', 6150000, yesterday, 'পাক্ষিক দুধ বিক্রয় — সাভার মিল্ক কালেকশন', now],
      );
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, income_category_id, amount_poisha, tx_date, description_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_tx_inc2', 'sample_farm_rahman_01', 'sample_acc_cash', 'income', 'inc_poultry', 3700000, today, 'সোনালী মুরগি পাইকারি বিক্রয়', now],
      );

      // Operating expense: ৳ 52,000.00 (5,200,000 poisha)
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, expense_category_id, amount_poisha, tx_date, description_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_tx_exp1', 'sample_farm_rahman_01', 'sample_acc_bkash', 'expense', 'ecat_feed', 3700000, yesterday, 'ব্রয়লার ও ডেইরি ফিড ক্রয় (নিউ হোপ)', now],
      );
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, expense_category_id, amount_poisha, tx_date, description_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_tx_exp2', 'sample_farm_rahman_01', 'sample_acc_cash', 'expense', 'ecat_salary', 1500000, today, 'কর্মী বেতন পরিশোধ — মো. করিম মিয়া', now],
      );

      // Isolated Agricultural Loan (৳ 2,00,000.00) — STRICTLY LIABILITY, NEVER REVENUE!
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, amount_poisha, tx_date, description_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>['sample_tx_loan1', 'sample_farm_rahman_01', 'sample_acc_cash', 'loan_disbursement', 20000000, yesterday, 'বাংলাদেশ কৃষি ব্যাংক — খামার সম্প্রসারণ ঋণ (দায়)', now],
      );
      db.execute(
        'INSERT INTO loans (id, farm_id, lender_name_bn, lender_type, principal_poisha, interest_rate_bps, outstanding_poisha, disbursement_date, maturity_date, disbursement_tx_id, status, notes, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, 900, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'sample_loan_01',
          'sample_farm_rahman_01',
          'বাংলাদেশ কৃষি ব্যাংক (সাভার শাখা)',
          'bank',
          20000000,
          18500000,
          yesterday,
          '2028-11-01',
          'sample_tx_loan1',
          'active',
          'আয় হিসেবে গণ্য নয় — পৃথক দায় খতিয়ান',
          now,
          now,
        ],
      );
    });
  }
}
