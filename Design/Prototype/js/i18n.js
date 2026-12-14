/* ============================================================================
   FarmFelo (ফার্মফেলো) — Bangla-First & English Mandatory Localization Engine
   Natural educated Bangladeshi Bengali + Clean Direct English + BDT Formatting
   ============================================================================ */
window.FFi18n = (function () {
  const BN_DIGITS = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  function toBnDigits(str) {
    return String(str).replace(/\d/g, d => BN_DIGITS[Number(d)]);
  }

  function formatSouthAsian(num) {
    const neg = num < 0;
    const parts = Math.abs(num).toFixed(Number.isInteger(num) ? 0 : 2).split('.');
    let intPart = parts[0];
    if (intPart.length > 3) {
      const last3 = intPart.slice(-3);
      const rest = intPart.slice(0, -3).replace(/\B(?=(\d{2})+(?!\d))/g, ',');
      intPart = rest + ',' + last3;
    }
    return (neg ? '-' : '') + intPart + (parts[1] ? '.' + parts[1] : '');
  }

  function num(val, state) {
    const s = formatSouthAsian(Number(val));
    return (state && state.lang === 'bn' && state.bnNumerals) ? toBnDigits(s) : s;
  }

  function bdt(val, state) {
    return '৳ ' + num(val, state);
  }

  function txtNum(str, state) {
    return (state && state.lang === 'bn' && state.bnNumerals) ? toBnDigits(str) : String(str);
  }

  const dict = {
    // Brand & Shell
    brandBn: { bn: 'ফার্মফেলো', en: 'ফার্মফেলো' },
    brandEn: { bn: 'FarmFelo', en: 'FarmFelo' },
    tagline: {
      bn: 'প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।',
      en: 'Care for every animal. Clarity for every farm.'
    },
    searchPlaceholder: {
      bn: 'প্রাণী, ব্যাচ, রোগ বা হিসাব খুঁজুন...',
      en: 'Search animal, batch, disease or ledger...'
    },
    offlineReady: { bn: 'অফলাইনে প্রস্তুত', en: 'Offline Ready' },
    airplaneMode: { bn: 'অফলাইন মোড চালু', en: 'Offline Mode Active' },
    airplaneBanner: {
      bn: 'আপনি এখন ইন্টারনেট ছাড়াই (অফলাইন মোড) কাজ করছেন। সব স্থানীয় তথ্য ও সংরক্ষিত ভেটেরিনারি তথ্যভান্ডার স্বাভাবিকভাবে চালু আছে।',
      en: 'Working offline (airplane mode). All local farm records and downloaded Veterinary Library references remain available.'
    },
    goOnline: { bn: 'অনলাইন মোডে ফিরুন', en: 'Return Online' },

    // Navigation (15 Desktop items + 5 Android bottom items)
    nav_dashboard: { bn: 'সংক্ষিপ্ত চিত্র', en: 'Dashboard' },
    nav_farms: { bn: 'খামারসমূহ', en: 'Farms' },
    nav_livestock: { bn: 'গবাদিপশু', en: 'Livestock' },
    nav_poultry: { bn: 'পোল্ট্রি', en: 'Poultry' },
    nav_pets: { bn: 'পোষা প্রাণী', en: 'Pets' },
    nav_operations: { bn: 'প্রতিদিনের কাজ', en: 'Daily Operations' },
    nav_vet: { bn: 'ভেটেরিনারি ডেস্ক', en: 'Veterinary Desk' },
    nav_inventory: { bn: 'খাদ্য ও মজুত', en: 'Feed & Inventory' },
    nav_sales: { bn: 'বিক্রয় ও ক্রয়', en: 'Sales & Purchases' },
    nav_finance: { bn: 'আর্থিক চিত্র', en: 'Finance' },
    nav_employees: { bn: 'কর্মী ব্যবস্থাপনা', en: 'Employees' },
    nav_reports: { bn: 'প্রতিবেদন', en: 'Reports' },
    nav_library: { bn: 'তথ্যভান্ডার', en: 'Knowledge Library' },
    nav_backup: { bn: 'ব্যাকআপ ও তথ্য', en: 'Data & Backup' },
    nav_settings: { bn: 'সেটিংস', en: 'Settings' },
    nav_design_system: { bn: 'ডিজাইন সিস্টেম', en: 'Design System' },
    nav_onboarding: { bn: 'প্রাথমিক সেটআপ', en: 'Onboarding Flow' },

    // Android 5 Bottom Nav
    bnav_home: { bn: 'হোম', en: 'Home' },
    bnav_animals: { bn: 'প্রাণী', en: 'Animals' },
    bnav_ops: { bn: 'কাজ', en: 'Operations' },
    bnav_health: { bn: 'স্বাস্থ্য', en: 'Health' },
    bnav_more: { bn: 'আরও', en: 'More' },

    // Sidebar Groups
    grp_core: { bn: 'মূল কার্যক্রম', en: 'Core' },
    grp_animals: { bn: 'প্রাণী ও পরিচর্যা', en: 'Animals & Care' },
    grp_clinical: { bn: 'চিকিৎসা ও জ্ঞান', en: 'Clinical & Reference' },
    grp_business: { bn: 'খামার ব্যবসা', en: 'Farm Business' },
    grp_system: { bn: 'তথ্য ও ব্যবস্থা', en: 'System & Data' },

    // Roles
    role_owner: { bn: 'খামার মালিক', en: 'Farm Owner' },
    role_manager: { bn: 'খামার ম্যানেজার', en: 'Farm Manager' },
    role_worker: { bn: 'খামার কর্মী', en: 'Farm Worker' },
    role_pet_owner: { bn: 'পোষা প্রাণীর মালিক', en: 'Pet Owner' },
    role_vet: { bn: 'ভেটেরিনারি চিকিৎসক', en: 'Veterinarian' },
    role_readonly: { bn: 'শুধুমাত্র দেখার অনুমতি', en: 'Read-Only Viewer' },

    // Common Actions
    quickAction: { bn: 'দ্রুত যোগ করুন', en: 'Quick Add' },
    addAnimal: { bn: 'নতুন প্রাণী যোগ করুন', en: 'Add Animal' },
    newBatch: { bn: 'নতুন ব্যাচ শুরু করুন', en: 'New Batch' },
    registerPet: { bn: 'পোষা প্রাণী নিবন্ধন', en: 'Register Pet' },
    newCase: { bn: 'নতুন ক্লিনিক্যাল কেস', en: 'New Clinical Case' },
    createBackup: { bn: 'ব্যাকআপ তৈরি করুন', en: 'Create Backup' },
    restoreBackup: { bn: 'পুনরুদ্ধার করুন', en: 'Restore Backup' },
    save: { bn: 'সংরক্ষণ করুন', en: 'Save' },
    cancel: { bn: 'বাতিল', en: 'Cancel' },
    close: { bn: 'বন্ধ করুন', en: 'Close' },
    exportBtn: { bn: 'রপ্তানি (CSV / PDF)', en: 'Export (CSV / PDF)' },
    viewDetails: { bn: 'বিস্তারিত দেখুন', en: 'View Details' },
    guidedFlows: { bn: '৮টি মূল ব্যবহারপ্রবাহ', en: '8 Guided UX Flows' },
    illustrativeNotice: {
      bn: 'নমুনা প্রোটোটাইপ তথ্য — চিকিৎসার কোনো নির্দেশনা বা ডোজ এখানে অনুমোদিত পরামর্শ নয়।',
      en: 'Illustrative UX prototype records — clinical notes shown here are sample templates, not medical advice.'
    }
  };

  function t(key, lang) {
    const entry = dict[key];
    if (!entry) return key;
    return entry[lang || 'bn'] || entry.bn;
  }

  return { t, num, bdt, txtNum, toBnDigits };
})();
