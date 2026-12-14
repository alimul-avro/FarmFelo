/* ============================================================================
   FarmFelo (ফার্মফেলো) — Modules A (Onboarding), B (Dashboard), C (Farms), D (Livestock)
   ============================================================================ */
window.FFScreensCore = (function () {
  const I = window.FFIcons.get;
  const { t, num, bdt, txtNum } = window.FFi18n;

  function renderOnboarding(app) {
    const L = app.state.lang;
    const step = app.state.onboardingStep || 1;
    const purpose = app.state.onboardingPurpose || 'farmer';
    const logoFile = app.state.resolvedTheme === 'dark'
      ? '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-compact-dark.svg'
      : '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-compact-light.svg';

    let body = '';
    if (step === 1) {
      body = `
        <div style="text-align:center; padding:8px 0 18px;">
          <img src="${logoFile}" alt="ফার্মফেলো FarmFelo" style="height:108px; width:auto; margin:0 auto 14px; display:block;">
          <h1 style="font-size:22px; margin-bottom:6px;">${L === 'bn' ? 'ফার্মফেলোতে স্বাগতম' : 'Welcome to FarmFelo'}</h1>
          <p style="color:var(--text-secondary); margin:0 auto 20px; max-width:460px;">
            ${L === 'bn'
              ? 'প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব। শুরু করার আগে আপনার পছন্দের ভাষা বেছে নিন।'
              : 'Care for every animal. Clarity for every farm. Choose your preferred language to begin.'}
          </p>
          <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px; max-width:420px; margin:0 auto 20px;">
            <button class="panel" style="cursor:pointer; text-align:left; border-width:2px; border-color:${L === 'bn' ? 'var(--brand-olive)' : 'var(--border-subtle)'}; background:${L === 'bn' ? 'var(--brand-olive-soft)' : 'var(--bg-surface)'};" onclick="FFApp.setLang('bn')">
              <div style="font-weight:700; font-size:18px;">বাংলা</div>
              <div style="font-size:12px; color:var(--text-secondary);">প্রধান ভাষা • বাংলাদেশ</div>
            </button>
            <button class="panel" style="cursor:pointer; text-align:left; border-width:2px; border-color:${L === 'en' ? 'var(--brand-olive)' : 'var(--border-subtle)'}; background:${L === 'en' ? 'var(--brand-olive-soft)' : 'var(--bg-surface)'};" onclick="FFApp.setLang('en')">
              <div style="font-weight:700; font-size:17px;">English</div>
              <div style="font-size:12px; color:var(--text-secondary);">Secondary • Full UI Support</div>
            </button>
          </div>
          <p class="field-hint">${L === 'bn' ? 'সেটিংস থেকে যেকোনো সময় ভাষা পরিবর্তন করা যাবে; সংরক্ষিত তথ্যে কোনো প্রভাব পড়বে না।' : 'Switch language anytime from Settings without affecting stored records or figures.'}</p>
        </div>
        <div style="display:flex; justify-content:space-between; align-items:center; margin-top:10px;">
          <button class="btn btn-ghost" onclick="FFApp.navigate('dashboard')">${L === 'bn' ? 'সরাসরি ড্যাশবোর্ডে যান' : 'Skip to Dashboard'}</button>
          <button class="btn btn-primary" onclick="FFApp.setOnboardingStep(2)">${L === 'bn' ? 'পরবর্তী ধাপ' : 'Continue'} ${I('chevronRight', 16)}</button>
        </div>`;
    } else if (step === 2) {
      const choices = [
        { id: 'farmer', icon: 'farm', tBn: 'খামার পরিচালনা (গবাদিপশু ও পোল্ট্রি)', tEn: 'Farm Management (Livestock & Poultry)', dBn: 'গরু, মহিষ, ছাগল, ব্রয়লার/লেয়ার ও খামারের আয়-ব্যয় হিসাব।', dEn: 'Cattle, goats, broilers/layers, feed & farm finances.' },
        { id: 'pet', icon: 'pet', tBn: 'পোষা প্রাণীর যত্ন (কুকুর ও বিড়াল)', tEn: 'Companion Pet Care (Dogs & Cats)', dBn: 'টিকা, অ্যালার্জি, চিকিৎসা ও ভেট ভিজিটের ইতিহাস। খামার তৈরির প্রয়োজন নেই।', dEn: 'Vaccines, allergies, vet visits & health cards. No farm creation required.' },
        { id: 'vet', icon: 'vet', tBn: 'ভেটেরিনারি চিকিৎসক ও ক্লিনিক', tEn: 'Veterinary Doctor & Clinic Desk', dBn: 'রোগী, SOAP নোট, ব্যবস্থাপত্র ও অফলাইন তথ্যভান্ডার। খামার তৈরির প্রয়োজন নেই।', dEn: 'Patients, SOAP notes, prescriptions & offline library. No farm required.' }
      ];
      body = `
        <h2 style="font-size:20px; margin-bottom:4px;">${L === 'bn' ? 'আপনি কীভাবে ফার্মফেলো ব্যবহার করবেন?' : 'How will you use FarmFelo?'}</h2>
        <p style="color:var(--text-secondary); margin:0 0 16px; font-size:13.5px;">${L === 'bn' ? 'আপনার উদ্দেশ্য অনুযায়ী প্রাথমিক সেটআপ সাজানো হবে। পরে যেকোনো মডিউল চালু করা যাবে।' : 'Setup adapts to your purpose — veterinarians and pet owners are never forced to create a farm.'}</p>
        <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:18px;">
          ${choices.map(c => `
            <button class="panel" style="cursor:pointer; display:flex; align-items:flex-start; gap:14px; text-align:left; padding:14px 16px; border-width:2px; border-color:${purpose === c.id ? 'var(--brand-olive)' : 'var(--border-subtle)'}; background:${purpose === c.id ? 'var(--brand-olive-soft)' : 'var(--bg-surface)'};" onclick="FFApp.setOnboardingPurpose('${c.id}')">
              <div class="kpi-icon" style="width:38px;height:38px;">${I(c.icon, 20)}</div>
              <div>
                <div style="font-weight:700; font-size:14.5px;">${L === 'bn' ? c.tBn : c.tEn}</div>
                <div style="font-size:12.5px; color:var(--text-secondary); margin-top:2px;">${L === 'bn' ? c.dBn : c.dEn}</div>
              </div>
            </button>`).join('')}
        </div>
        <div style="display:flex; justify-content:space-between;">
          <button class="btn btn-secondary" onclick="FFApp.setOnboardingStep(1)">${I('chevronLeft', 16)} ${L === 'bn' ? 'পেছনে' : 'Back'}</button>
          <button class="btn btn-primary" onclick="FFApp.setOnboardingStep(3)">${L === 'bn' ? 'পরবর্তী ধাপ' : 'Continue'} ${I('chevronRight', 16)}</button>
        </div>`;
    } else if (step === 3) {
      if (purpose === 'farmer') {
        body = `
          <h2 style="font-size:20px; margin-bottom:4px;">${L === 'bn' ? 'আপনার খামারের প্রাথমিক তথ্য' : 'Set up your farm'}</h2>
          <p style="color:var(--text-secondary); margin:0 0 16px; font-size:13.5px;">${L === 'bn' ? 'খামারের নাম, ধরন ও অবস্থান দিন—পরে একাধিক খামার ও শেড যোগ করতে পারবেন।' : 'Enter farm name, type, and location — you can add sheds and additional farms later.'}</p>
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'খামারের নাম' : 'Farm Name'}</label><input class="input" value="${L === 'bn' ? 'রহমান ডেইরি ও মিশ্র খামার' : 'Rahman Dairy & Mixed Farm'}"></div>
            <div class="field"><label>${L === 'bn' ? 'খামারের ধরন' : 'Farm Type'}</label>
              <select class="select"><option>${L === 'bn' ? 'মিশ্র খামার (গরু, ছাগল ও পোল্ট্রি)' : 'Mixed Farm (Livestock & Poultry)'}</option><option>${L === 'bn' ? 'ডেইরি খামার' : 'Dairy Farm'}</option><option>${L === 'bn' ? 'বাণিজ্যিক পোল্ট্রি' : 'Commercial Poultry'}</option></select>
            </div>
            <div class="field"><label>${L === 'bn' ? 'জেলা ও উপজেলা' : 'District & Upazila'}</label><input class="input" value="${L === 'bn' ? 'সাভার, ঢাকা' : 'Savar, Dhaka'}"></div>
            <div class="field"><label>${L === 'bn' ? 'প্রাথমিক প্রাণী সংখ্যা (ঐচ্ছিক)' : 'Initial Animals (Optional)'}</label><input class="input mono" value="18"></div>
          </div>`;
      } else if (purpose === 'pet') {
        body = `
          <h2 style="font-size:20px; margin-bottom:4px;">${L === 'bn' ? 'আপনার প্রথম পোষা প্রাণী যোগ করুন' : 'Register your first pet'}</h2>
          <p style="color:var(--text-secondary); margin:0 0 16px; font-size:13.5px;">${L === 'bn' ? 'খামার তৈরির প্রয়োজন নেই—সরাসরি পোষা প্রাণীর স্বাস্থ্য কার্ড ও টিকার সময়সূচি শুরু করুন।' : 'No farm creation needed — start directly with pet health cards and vaccination reminders.'}</p>
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'পোষা প্রাণীর নাম' : 'Pet Name'}</label><input class="input" value="${L === 'bn' ? 'মাইলো' : 'Milo'}"></div>
            <div class="field"><label>${L === 'bn' ? 'প্রজাতি' : 'Species'}</label><select class="select"><option>${L === 'bn' ? 'বিড়াল' : 'Cat'}</option><option>${L === 'bn' ? 'কুকুর' : 'Dog'}</option></select></div>
            <div class="field"><label>${L === 'bn' ? 'মালিকের নাম' : 'Owner Name'}</label><input class="input" value="${L === 'bn' ? 'তানভীর আহমেদ' : 'Tanvir Ahmed'}"></div>
            <div class="field"><label>${L === 'bn' ? 'অ্যালার্জি (যদি থাকে)' : 'Known Allergies'}</label><input class="input" value="${L === 'bn' ? 'মুরগির প্রোটিন' : 'Chicken protein'}"></div>
          </div>`;
      } else {
        body = `
          <h2 style="font-size:20px; margin-bottom:4px;">${L === 'bn' ? 'ভেটেরিনারি প্রোফাইল ও ক্লিনিক সেটআপ' : 'Veterinary Professional Setup'}</h2>
          <p style="color:var(--text-secondary); margin:0 0 16px; font-size:13.5px;">${L === 'bn' ? 'সরাসরি ভেটেরিনারি ডেস্ক, রোগীর নথি ও অফলাইন তথ্যভান্ডারে প্রবেশ করুন।' : 'Proceed directly to Veterinary Desk, patient records, and offline reference library.'}</p>
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'চিকিৎসকের নাম' : 'Veterinarian Name'}</label><input class="input" value="${L === 'bn' ? 'ডা. ফারজানা হক' : 'Dr. Farzana Haque'}"></div>
            <div class="field"><label>${L === 'bn' ? 'নিবন্ধন নম্বর (BVC)' : 'Registration No. (BVC)'}</label><input class="input mono" value="B-4812"></div>
            <div class="field"><label>${L === 'bn' ? 'ক্লিনিক / কর্মস্থল' : 'Clinic / Practice'}</label><input class="input" value="${L === 'bn' ? 'ধানমন্ডি পেট ও অ্যানিম্যাল ক্লিনিক' : 'Dhanmondi Pet & Animal Clinic'}"></div>
            <div class="field"><label>${L === 'bn' ? 'অফলাইন তথ্যভান্ডার প্যাক' : 'Offline Knowledge Pack'}</label><select class="select"><option>${L === 'bn' ? 'বাংলাদেশ মূল প্যাক (সংরক্ষিত)' : 'Bangladesh Core Pack (Bundled)'}</option></select></div>
          </div>`;
      }
      body += `
        <div style="display:flex; justify-content:space-between; margin-top:16px;">
          <button class="btn btn-secondary" onclick="FFApp.setOnboardingStep(2)">${I('chevronLeft', 16)} ${L === 'bn' ? 'পেছনে' : 'Back'}</button>
          <button class="btn btn-primary" onclick="FFApp.setOnboardingStep(4)">${L === 'bn' ? 'পরবর্তী ধাপ' : 'Continue'} ${I('chevronRight', 16)}</button>
        </div>`;
    } else {
      body = `
        <h2 style="font-size:20px; margin-bottom:6px;">${L === 'bn' ? 'আপনার তথ্য সম্পূর্ণ অফলাইন ও নিরাপদ' : 'Offline-First Privacy & Cross-Platform Backup'}</h2>
        <div class="callout positive">
          ${I('shield', 20)}
          <div class="callout-body">
            <div class="callout-title">${L === 'bn' ? 'ইন্টারনেট ছাড়াই পূর্ণ ব্যবহার + এনক্রিপ্টেড ব্যাকআপ' : 'Works in Airplane Mode + Encrypted Backups'}</div>
            ${L === 'bn'
              ? 'আপনার সব তথ্য নিজের ডিভাইসেই সংরক্ষিত থাকে। অ্যান্ড্রয়েড ও উইন্ডোজের মধ্যে পাসওয়ার্ড-সুরক্ষিত ব্যাকআপ ফাইল (.ffbak) সহজেই স্থানান্তর ও পুনরুদ্ধার করা যায়।'
              : 'All records stay locally on your device. Password-protected .ffbak backup files transfer cleanly between Android and Windows anytime.'}
          </div>
        </div>
        <div style="display:flex; gap:10px; flex-wrap:wrap; margin-bottom:20px;">
          <button class="btn btn-secondary" onclick="FFApp.navigate('backup')">${I('upload', 16)} ${L === 'bn' ? 'পুরোনো ব্যাকআপ আমদানি করুন' : 'Import Existing Backup'}</button>
        </div>
        <div style="display:flex; justify-content:space-between;">
          <button class="btn btn-secondary" onclick="FFApp.setOnboardingStep(3)">${I('chevronLeft', 16)} ${L === 'bn' ? 'পেছনে' : 'Back'}</button>
          <button class="btn btn-olive btn-lg" onclick="FFApp.finishOnboarding()">${I('check', 18)} ${L === 'bn' ? 'ফার্মফেলো শুরু করুন' : 'Enter FarmFelo'}</button>
        </div>`;
    }

    return `
      <div class="onboarding-shell">
        <div class="onboarding-card">
          <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:18px;">
            <span class="badge badge-neutral">${L === 'bn' ? `ধাপ ${txtNum(step, app.state)} / ৪` : `Step ${step} of 4`}</span>
            <div style="display:flex; gap:6px;">
              ${[1, 2, 3, 4].map(n => `<span style="width:28px;height:5px;border-radius:99px;background:${n <= step ? 'var(--brand-olive)' : 'var(--border-subtle)'};"></span>`).join('')}
            </div>
          </div>
          ${body}
        </div>
      </div>`;
  }

  function renderDashboard(app) {
    const L = app.state.lang;
    const S = app.state;
    const farm = window.FFData.farms.find(f => f.id === S.selectedFarmId) || window.FFData.farms[0];
    const totalLivestock = app.data.livestock.length;
    const totalPoultry = app.data.poultryBatches.reduce((a, b) => a + b.currentCount, 0);
    const totalPets = app.data.pets.length;
    const todayMilk = app.data.livestock.reduce((a, b) => a + (b.milkDailyL || 0), 0);
    const todayEggs = app.data.poultryBatches.reduce((a, b) => a + (b.todayEggs || 0), 0);
    const fin = app.data.finance;
    const pendingTasks = app.data.tasks.filter(x => !x.done);

    const kpis = [
      { key: 'livestock', icon: 'livestock', route: 'livestock', cls: '', label: L === 'bn' ? 'মোট গবাদিপশু' : 'Total Livestock', val: num(totalLivestock, S) + (L === 'bn' ? 'টি' : ''), meta: L === 'bn' ? `দৈনিক দুধ: ${num(todayMilk, S)} লিটার` : `Daily milk: ${num(todayMilk, S)} L` },
      { key: 'poultry', icon: 'poultry', route: 'poultry', cls: '', label: L === 'bn' ? 'বর্তমান পোল্ট্রি সংখ্যা' : 'Active Poultry Birds', val: num(totalPoultry, S), meta: L === 'bn' ? `আজকের ডিম: ${num(todayEggs, S)}টি • ৩টি ব্যাচ` : `Today eggs: ${num(todayEggs, S)} • 3 batches` },
      { key: 'pets', icon: 'pet', route: 'pets', cls: 'info', label: L === 'bn' ? 'নিবন্ধিত পোষা প্রাণী' : 'Registered Pets', val: num(totalPets, S) + (L === 'bn' ? 'টি' : ''), meta: L === 'bn' ? '১টি ফলো-আপ নির্ধারিত' : '1 follow-up scheduled' },
      { key: 'finance', icon: 'finance', route: 'finance', cls: 'accent', label: L === 'bn' ? 'চলতি মাসের নিট উদ্বৃত্ত' : 'Monthly Net Profit', val: bdt(fin.netProfit, S), meta: L === 'bn' ? `আয় ${bdt(fin.revenue, S)} • ব্যয় ${bdt(fin.expenses, S)}` : `Rev ${bdt(fin.revenue, S)} • Exp ${bdt(fin.expenses, S)}` }
    ];

    const milkTrend = [
      { label: L === 'bn' ? 'রবি' : 'Sun', v: 25.5 },
      { label: L === 'bn' ? 'সোম' : 'Mon', v: 26.8 },
      { label: L === 'bn' ? 'মঙ্গল' : 'Tue', v: 27.1 },
      { label: L === 'bn' ? 'বুধ' : 'Wed', v: 26.4 },
      { label: L === 'bn' ? 'বৃহঃ' : 'Thu', v: 27.9 },
      { label: L === 'bn' ? 'শুক্র' : 'Fri', v: 27.7 }
    ];

    const finBars = fin.monthlyTrend.map(m => ({ label: L === 'bn' ? m.labelBn : m.labelEn, a: m.a, b: m.b }));

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'সংক্ষিপ্ত চিত্র' : 'Farm & Care Overview'}</h1>
          <div class="page-subtitle">${L === 'bn' ? `${farm.nameBn} • ${farm.locationBn} • আজ ২২ নভেম্বর ২০২৬` : `${farm.nameEn} • ${farm.locationEn} • 22 Nov 2026`}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('customizeDashboard')">${I('settings', 15)} ${L === 'bn' ? 'ড্যাশবোর্ড সাজান' : 'Customize'}</button>
          <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('flowPicker')">${I('play', 14)} ${t('guidedFlows', L)}</button>
          <button class="btn btn-primary btn-sm" onclick="FFApp.openQuickActionSheet()">${I('plus', 15)} ${t('quickAction', L)}</button>
        </div>
      </div>

      <div class="grid-kpi">
        ${kpis.map(k => `
          <div class="kpi-card" onclick="FFApp.navigate('${k.route}')">
            <div class="kpi-top">
              <span class="kpi-label">${k.label}</span>
              <span class="kpi-icon ${k.cls}">${I(k.icon, 16)}</span>
            </div>
            <div class="kpi-value">${k.val}</div>
            <div class="kpi-meta">${k.meta}</div>
          </div>`).join('')}
      </div>

      <!-- Critical Operational Alerts Strip (Icon + Label + Action, never color alone) -->
      <div class="panel" style="margin-bottom:18px; padding:14px 18px;">
        <div class="panel-header" style="margin-bottom:10px;">
          <div class="panel-title">${I('alert', 17)} ${L === 'bn' ? 'জরুরি সতর্কতা ও রিমাইন্ডার' : 'Health, Vaccine & Stock Alerts'}</div>
          <span class="badge badge-warning">${L === 'bn' ? '৪টি মনোযোগ প্রয়োজন' : '4 need attention'}</span>
        </div>
        <div class="grid-2" style="margin-bottom:0; gap:10px;">
          <div class="callout warning" style="margin-bottom:0; cursor:pointer;" onclick="FFApp.openAnimalDetail('COW-001')">
            ${I('vet', 17)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'টিকার সময়সূচি: COW-001 (লক্ষ্মী)' : 'Vaccine Due: COW-001 (Lakshmi)'}</div>
              ${L === 'bn' ? 'খুরারোগ (FMD) বুস্টার ২৯ নভেম্বর ২০২৬ তারিখে নির্ধারিত।' : 'FMD Booster scheduled for 29 Nov 2026.'}
            </div>
          </div>
          <div class="callout error" style="margin-bottom:0; cursor:pointer;" onclick="FFApp.navigate('inventory')">
            ${I('inventory', 17)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'কম মজুত ও মেয়াদ সতর্কতা' : 'Low Stock & Medicine Expiry'}</div>
              ${L === 'bn' ? 'ব্রয়লার ফিড ৪২০ কেজি (সর্বনিম্ন ৫০০) • FMD টিকার মেয়াদ ৮ ডিসেম্বর।' : 'Broiler feed 420 kg (min 500 kg) • FMD vial expires 08 Dec.'}
            </div>
          </div>
        </div>
      </div>

      <div class="grid-2-asym">
        <div class="panel">
          <div class="panel-header">
            <div>
              <div class="panel-title">${L === 'bn' ? 'মাসিক আয় বনাম ব্যয় (৬ মাস)' : 'Monthly Revenue vs Expenses (6 Months)'}</div>
              <div class="panel-sub">${L === 'bn' ? 'ঋণের অর্থ আলাদা দায় হিসেবে হিসাব করা হয়েছে' : 'Loans tracked separately as liabilities — never mixed with revenue'}</div>
            </div>
            <button class="btn btn-ghost btn-sm" onclick="FFApp.navigate('finance')">${L === 'bn' ? 'আর্থিক বিবরণী' : 'Open Finance'}</button>
          </div>
          <div class="chart-box">
            ${window.FFCharts.barCompareChart(finBars, { c1: 'var(--chart-1)', c2: 'var(--chart-2)', fmt: v => num(Math.round(v / 1000), S) + 'k' })}
          </div>
          <div class="chart-legend">
            <span><i style="background:var(--chart-1);"></i>${L === 'bn' ? 'মোট আয় (৳)' : 'Revenue (BDT)'}</span>
            <span><i style="background:var(--chart-2);"></i>${L === 'bn' ? 'মোট ব্যয় (৳)' : 'Expenses (BDT)'}</span>
          </div>
        </div>

        <div class="panel">
          <div class="panel-header">
            <div>
              <div class="panel-title">${L === 'bn' ? 'সামনে থাকা কাজ' : 'Upcoming Daily Tasks'}</div>
              <div class="panel-sub">${L === 'bn' ? `বাকি ${num(pendingTasks.length, S)}টি কাজ` : `${pendingTasks.length} remaining today`}</div>
            </div>
            <button class="btn btn-ghost btn-sm" onclick="FFApp.navigate('operations')">${L === 'bn' ? 'সব কাজ' : 'All Tasks'}</button>
          </div>
          <div style="display:flex; flex-direction:column; gap:8px;">
            ${app.data.tasks.map(tk => `
              <label style="display:flex; align-items:flex-start; gap:10px; padding:9px 10px; border-radius:var(--r-md); border:1px solid var(--border-subtle); background:${tk.done ? 'var(--bg-inset)' : 'var(--bg-surface)'}; cursor:pointer;">
                <input type="checkbox" ${tk.done ? 'checked' : ''} onchange="FFApp.toggleTask('${tk.id}')" style="margin-top:3px; width:17px; height:17px; accent-color:var(--brand-olive);">
                <div style="flex:1; min-width:0;">
                  <div style="font-size:13px; font-weight:600; text-decoration:${tk.done ? 'line-through' : 'none'}; opacity:${tk.done ? '0.65' : '1'};">${L === 'bn' ? tk.titleBn : tk.titleEn}</div>
                  <div style="font-size:11.5px; color:var(--text-muted); margin-top:2px;">${txtNum(tk.time, S)} • ${L === 'bn' ? tk.assigneeBn : tk.assigneeEn}</div>
                </div>
              </label>`).join('')}
          </div>
        </div>
      </div>

      <div class="grid-2">
        <div class="panel">
          <div class="panel-header">
            <div>
              <div class="panel-title">${L === 'bn' ? 'দৈনিক দুধ উৎপাদন প্রবণতা (লিটার)' : 'Daily Milk Production Trend (Liters)'}</div>
              <div class="panel-sub">${L === 'bn' ? 'দুগ্ধবতী গাভী ও মহিষ সমন্বিত' : 'Dairy cows & buffalo combined'}</div>
            </div>
            <span class="badge badge-positive">${I('check', 12)} ${L === 'bn' ? '+৪.২% সপ্তাহে' : '+4.2% wk'}</span>
          </div>
          <div class="chart-box">${window.FFCharts.lineTrendChart(milkTrend, { color: 'var(--chart-1)', fmt: v => num(v, S) + 'L' })}</div>
        </div>

        <div class="panel">
          <div class="panel-header">
            <div class="panel-title">${L === 'bn' ? 'সাম্প্রতিক কার্যক্রম' : 'Recent Activity Timeline'}</div>
            <button class="btn btn-ghost btn-sm" onclick="FFApp.navigate('reports')">${L === 'bn' ? 'প্রতিবেদন' : 'Reports'}</button>
          </div>
          <div class="timeline">
            <div class="tl-item"><span class="tl-dot"></span><div class="tl-date">2026-11-21 • 20:30</div><div class="tl-title">${L === 'bn' ? 'এনক্রিপ্টেড ব্যাকআপ সম্পন্ন (.ffbak)' : 'Encrypted backup verified (.ffbak)'}</div><div class="tl-desc">${L === 'bn' ? 'উইন্ডোজ ডেস্কটপ • ১,৪২৮টি রেকর্ড যাচাইকৃত' : 'Windows Desktop • 1,428 records verified'}</div></div>
            <div class="tl-item"><span class="tl-dot info"></span><div class="tl-date">2026-11-20 • 16:15</div><div class="tl-title">${L === 'bn' ? 'মাইলো ক্লিনিক্যাল কেস VC-2026-019 হালনাগাদ' : 'Milo clinical case VC-2026-019 updated'}</div><div class="tl-desc">${L === 'bn' ? 'ডা. ফারজানা হক • ফলো-আপ ২৭ নভেম্বর' : 'Dr. Farzana Haque • Follow-up 27 Nov'}</div></div>
            <div class="tl-item"><span class="tl-dot accent"></span><div class="tl-date">2026-11-19 • 11:00</div><div class="tl-title">${L === 'bn' ? 'BUF-002 (রানী) ১৪ দিনের কোয়ারেন্টাইনে যুক্ত' : 'BUF-002 (Rani) placed in 14-day quarantine'}</div><div class="tl-desc">${L === 'bn' ? 'শেড–ক কোয়ারেন্টাইন কক্ষ • জৈব-নিরাপত্তা প্রোটোকল' : 'Shed A Quarantine Room • Biosecurity protocol'}</div></div>
          </div>
        </div>
      </div>`;
  }

  function renderFarms(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'খামার, শেড ও পেন ব্যবস্থাপনা' : 'Farms, Sheds & Enclosures'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'একাধিক খামার, অবস্থান, শেড ধারণক্ষমতা ও দৈনিক কার্যক্রম একত্রে পরিচালনা করুন।' : 'Manage multiple farm locations, sheds, pens, capacity, and activity timelines.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('createFarm')">${I('plus', 16)} ${L === 'bn' ? 'নতুন খামার যোগ করুন' : 'Create Farm'}</button>
        </div>
      </div>
      <div class="grid-2">
        ${app.data.farms.map(f => `
          <div class="panel">
            <div class="panel-header">
              <div>
                <div class="panel-title">${I('farm', 18)} ${L === 'bn' ? f.nameBn : f.nameEn}</div>
                <div class="panel-sub">${L === 'bn' ? `${f.locationBn} • ${f.typeBn} • ${f.areaBn}` : `${f.locationEn} • ${f.typeEn} • ${f.areaEn}`}</div>
              </div>
              <span class="badge ${S.selectedFarmId === f.id ? 'badge-positive' : 'badge-neutral'}">${S.selectedFarmId === f.id ? (L === 'bn' ? 'সক্রিয় খামার' : 'Active Farm') : (L === 'bn' ? 'সংরক্ষিত' : 'Saved')}</span>
            </div>
            <div style="font-size:12.5px; color:var(--text-secondary); margin-bottom:12px;">
              ${L === 'bn' ? 'দায়িত্বপ্রাপ্ত ম্যানেজার:' : 'Farm Manager:'} <strong>${L === 'bn' ? f.managerBn : f.managerEn}</strong>
            </div>
            <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:14px;">
              ${f.sheds.map(sh => {
                const pct = Math.round((sh.occupied / sh.capacity) * 100);
                return `
                  <div style="padding:10px 12px; border:1px solid var(--border-subtle); border-radius:var(--r-md); background:var(--bg-canvas);">
                    <div style="display:flex; justify-content:space-between; font-size:13px; font-weight:600; margin-bottom:6px;">
                      <span>${L === 'bn' ? sh.nameBn : sh.nameEn}</span>
                      <span class="mono">${num(sh.occupied, S)} / ${num(sh.capacity, S)} (${num(pct, S)}%)</span>
                    </div>
                    <div class="progress-track"><div class="progress-fill ${pct > 85 ? 'warning' : ''}" style="width:${pct}%;"></div></div>
                    <div style="font-size:11.5px; color:var(--text-muted); margin-top:6px;">${L === 'bn' ? 'পেন:' : 'Pens:'} ${sh.pens.join(' • ')}</div>
                  </div>`;
              }).join('')}
            </div>
            <div style="display:flex; gap:8px; flex-wrap:wrap;">
              <button class="btn btn-secondary btn-sm" onclick="FFApp.selectFarm('${f.id}')">${L === 'bn' ? 'এই খামার নির্বাচন করুন' : 'Switch to Farm'}</button>
              <button class="btn btn-ghost btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'শেড ও অবস্থান সেটিংস খোলা হয়েছে' : 'Opened shed & location settings'}')">${L === 'bn' ? 'খামার সেটিংস' : 'Farm Settings'}</button>
            </div>
          </div>`).join('')}
      </div>`;
  }

  function renderLivestock(app) {
    const L = app.state.lang;
    const S = app.state;
    const filter = S.livestockFilter || 'all';
    const q = (S.livestockSearch || '').toLowerCase();
    const list = app.data.livestock.filter(a => {
      if (filter !== 'all' && a.species !== filter) return false;
      if (!q) return true;
      return (a.id + a.nameBn + a.nameEn + a.breedBn + a.breedEn + a.earTag).toLowerCase().includes(q);
    });

    const chips = [
      { id: 'all', bn: 'সব প্রাণী', en: 'All' },
      { id: 'cattle', bn: 'গরু', en: 'Cattle' },
      { id: 'buffalo', bn: 'মহিষ', en: 'Buffalo' },
      { id: 'goat', bn: 'ছাগল', en: 'Goats' },
      { id: 'sheep', bn: 'ভেড়া', en: 'Sheep' }
    ];

    const statusBadge = (a) => {
      const cls = a.status === 'healthy' ? 'badge-positive' : a.status === 'quarantine' ? 'badge-error' : 'badge-warning';
      const ic = a.status === 'healthy' ? 'check' : 'alert';
      return `<span class="badge ${cls}">${I(ic, 12)} ${L === 'bn' ? a.statusBn : a.statusEn}</span>`;
    };

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'গবাদিপশু ব্যবস্থাপনা' : 'Livestock Management'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'গরু, মহিষ, ছাগল ও ভেড়ার একক প্রোফাইল, ওজন, টিকা, প্রজনন ও QR পরিচয়।' : 'Individual cattle, buffalo, goat & sheep profiles, weights, vaccines, breeding & QR IDs.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('bulkImport')">${I('upload', 15)} ${L === 'bn' ? 'বাল্ক আমদানি' : 'Bulk Import'}</button>
          <button class="btn btn-secondary btn-sm" onclick="FFApp.exportCSV('livestock')">${I('download', 15)} ${t('exportBtn', L)}</button>
          <button class="btn btn-primary" onclick="FFApp.openModal('addAnimal')">${I('plus', 16)} ${t('addAnimal', L)}</button>
        </div>
      </div>

      <div class="table-toolbar">
        <div class="chip-row">
          ${chips.map(c => `<button class="chip ${filter === c.id ? 'active' : ''}" onclick="FFApp.setLivestockFilter('${c.id}')">${L === 'bn' ? c.bn : c.en}</button>`).join('')}
        </div>
        <div style="display:flex; gap:8px; align-items:center; flex:1; max-width:300px; min-width:200px;">
          <input class="input" style="min-height:36px;" placeholder="${L === 'bn' ? 'আইডি, নাম বা ট্যাগ খুঁজুন...' : 'Filter by ID, name or tag...'}" value="${S.livestockSearch || ''}" oninput="FFApp.setLivestockSearch(this.value)">
        </div>
      </div>

      ${list.length === 0 ? `
        <div class="state-box">
          <div class="state-icon">${I('search', 22)}</div>
          <h3>${L === 'bn' ? 'কোনো প্রাণী পাওয়া যায়নি' : 'No matching animals found'}</h3>
          <p style="color:var(--text-secondary); margin:0;">${L === 'bn' ? 'ফিল্টার পরিবর্তন করুন অথবা নতুন প্রাণী নিবন্ধন করুন।' : 'Adjust your filters or register a new animal.'}</p>
          <button class="btn btn-primary btn-sm" onclick="FFApp.setLivestockFilter('all'); FFApp.setLivestockSearch('');">${L === 'bn' ? 'ফিল্টার রিসেট' : 'Reset Filters'}</button>
        </div>
      ` : `
        <div class="responsive-table">
          <div class="table-wrap">
            <table class="data-table">
              <thead>
                <tr>
                  <th>${L === 'bn' ? 'আইডি ও নাম' : 'ID & Name'}</th>
                  <th>${L === 'bn' ? 'প্রজাতি ও জাত' : 'Species & Breed'}</th>
                  <th>${L === 'bn' ? 'অবস্থান' : 'Shed / Pen'}</th>
                  <th>${L === 'bn' ? 'ওজন' : 'Weight'}</th>
                  <th>${L === 'bn' ? 'অবস্থা' : 'Status'}</th>
                  <th>${L === 'bn' ? 'পরবর্তী টিকা' : 'Next Vaccine'}</th>
                  <th>${L === 'bn' ? 'পদক্ষেপ' : 'Action'}</th>
                </tr>
              </thead>
              <tbody>
                ${list.map(a => `
                  <tr class="${S.detailContext && S.detailContext.id === a.id ? 'selected' : ''}" onclick="FFApp.openAnimalDetail('${a.id}')" style="cursor:pointer;">
                    <td><strong class="mono">${a.id}</strong><div style="font-size:12.5px; color:var(--text-secondary);">${L === 'bn' ? a.nameBn : a.nameEn} • ${a.earTag}</div></td>
                    <td>${L === 'bn' ? a.speciesBn : a.speciesEn}<div style="font-size:12px; color:var(--text-muted);">${L === 'bn' ? a.breedBn : a.breedEn}</div></td>
                    <td>${L === 'bn' ? a.shedBn : a.shedEn}</td>
                    <td class="mono"><strong>${num(a.weightKg, S)}</strong> ${L === 'bn' ? 'কেজি' : 'kg'}</td>
                    <td>${statusBadge(a)}</td>
                    <td style="font-size:12.5px;">${L === 'bn' ? a.nextVaccineBn : a.nextVaccineEn}</td>
                    <td><button class="btn btn-secondary btn-sm" onclick="event.stopPropagation(); FFApp.openAnimalDetail('${a.id}')">${t('viewDetails', L)}</button></td>
                  </tr>`).join('')}
              </tbody>
            </table>
          </div>
          <div class="mobile-record-list">
            ${list.map(a => `
              <div class="mobile-record-item" onclick="FFApp.openAnimalDetail('${a.id}')">
                <div class="mri-top">
                  <div>
                    <div class="mri-title"><span class="mono">${a.id}</span> — ${L === 'bn' ? a.nameBn : a.nameEn}</div>
                    <div class="mri-sub">${L === 'bn' ? `${a.speciesBn} • ${a.breedBn}` : `${a.speciesEn} • ${a.breedEn}`}</div>
                  </div>
                  ${statusBadge(a)}
                </div>
                <div class="mri-meta">
                  <span><strong>${num(a.weightKg, S)} ${L === 'bn' ? 'কেজি' : 'kg'}</strong></span>
                  <span>${L === 'bn' ? a.shedBn : a.shedEn}</span>
                  <span>${L === 'bn' ? a.nextVaccineBn : a.nextVaccineEn}</span>
                </div>
              </div>`).join('')}
          </div>
        </div>
      `}`;
  }

  function renderAnimalDetailPanel(app, animalId) {
    const L = app.state.lang;
    const S = app.state;
    const a = app.data.livestock.find(x => x.id === animalId);
    if (!a) return '';
    const tab = S.detailTab || 'overview';
    const wPoints = a.weights.map(w => ({ label: w.date.slice(5), v: w.kg }));

    let tabBody = '';
    if (tab === 'overview') {
      tabBody = `
        <div class="grid-2" style="gap:10px; margin-bottom:14px;">
          <div style="padding:10px 12px; background:var(--bg-canvas); border:1px solid var(--border-subtle); border-radius:var(--r-md);">
            <div style="font-size:11.5px; color:var(--text-muted);">${L === 'bn' ? 'সর্বশেষ ওজন' : 'Latest Weight'}</div>
            <div style="font-size:19px; font-weight:700;" class="mono">${num(a.weightKg, S)} ${L === 'bn' ? 'কেজি' : 'kg'}</div>
          </div>
          <div style="padding:10px 12px; background:var(--bg-canvas); border:1px solid var(--border-subtle); border-radius:var(--r-md);">
            <div style="font-size:11.5px; color:var(--text-muted);">${L === 'bn' ? 'দৈনিক দুধ' : 'Daily Milk'}</div>
            <div style="font-size:19px; font-weight:700;" class="mono">${a.milkDailyL ? num(a.milkDailyL, S) + (L === 'bn' ? ' লি.' : ' L') : '—'}</div>
          </div>
        </div>
        <div style="font-size:13px; display:flex; flex-direction:column; gap:6px; margin-bottom:16px;">
          <div><span style="color:var(--text-muted);">${L === 'bn' ? 'জাত:' : 'Breed:'}</span> <strong>${L === 'bn' ? a.breedBn : a.breedEn}</strong></div>
          <div><span style="color:var(--text-muted);">${L === 'bn' ? 'বয়স ও লিঙ্গ:' : 'Age & Sex:'}</span> ${L === 'bn' ? `${a.ageBn} • ${a.sexBn}` : `${a.ageEn} • ${a.sexEn}`}</div>
          <div><span style="color:var(--text-muted);">${L === 'bn' ? 'শেড ও পেন:' : 'Location:'}</span> ${L === 'bn' ? a.shedBn : a.shedEn}</div>
          <div><span style="color:var(--text-muted);">${L === 'bn' ? 'পরবর্তী টিকা:' : 'Next Vaccine:'}</span> <strong>${L === 'bn' ? a.nextVaccineBn : a.nextVaccineEn}</strong></div>
        </div>
        <h4 style="font-size:13px; margin-bottom:10px;">${L === 'bn' ? 'সাম্প্রতিক ইতিহাস' : 'Recent History'}</h4>
        <div class="timeline">
          ${a.history.map(h => `<div class="tl-item"><span class="tl-dot ${h.type === 'vet' ? 'accent' : ''}"></span><div class="tl-date">${txtNum(h.date, S)}</div><div class="tl-title">${L === 'bn' ? h.titleBn : h.titleEn}</div></div>`).join('')}
        </div>`;
    } else if (tab === 'weight') {
      tabBody = `
        <div style="margin-bottom:14px;">${window.FFCharts.lineTrendChart(wPoints, { color: 'var(--chart-1)', fmt: v => num(v, S) })}</div>
        <form onsubmit="FFApp.logAnimalWeight(event, '${a.id}')" style="display:flex; gap:8px; margin-bottom:14px;">
          <input class="input mono" name="kg" type="number" step="0.1" required placeholder="${L === 'bn' ? 'নতুন ওজন (কেজি)' : 'New weight (kg)'}">
          <button class="btn btn-olive" type="submit">${L === 'bn' ? 'যোগ করুন' : 'Log'}</button>
        </form>
        <div style="font-size:12.5px; color:var(--text-secondary);">
          ${a.weights.slice().reverse().map(w => `<div style="display:flex; justify-content:space-between; padding:6px 0; border-bottom:1px solid var(--border-subtle);"><span class="mono">${txtNum(w.date, S)}</span><strong class="mono">${num(w.kg, S)} ${L === 'bn' ? 'কেজি' : 'kg'}</strong></div>`).join('')}
        </div>`;
    } else if (tab === 'vaccines') {
      tabBody = `
        <button class="btn btn-primary btn-sm" style="margin-bottom:12px; width:100%;" onclick="FFApp.logQuickVaccine('${a.id}')">${I('plus', 15)} ${L === 'bn' ? 'টিকা ও রিমাইন্ডার লিপিবদ্ধ করুন' : 'Record Vaccination & Reminder'}</button>
        ${a.vaccines.length ? a.vaccines.map(v => `
          <div style="padding:10px 12px; border:1px solid var(--border-subtle); border-radius:var(--r-md); margin-bottom:8px;">
            <div style="font-weight:700; font-size:13.5px;">${L === 'bn' ? v.nameBn : v.nameEn}</div>
            <div style="font-size:12px; color:var(--text-secondary);">${txtNum(v.date, S)} • ${L === 'bn' ? v.byBn : v.byEn}</div>
          </div>`).join('') : `<p style="color:var(--text-muted); font-size:13px;">${L === 'bn' ? 'কোনো টিকার রেকর্ড এখনো যোগ করা হয়নি।' : 'No vaccinations recorded yet.'}</p>`}
        <h4 style="font-size:13px; margin:14px 0 8px;">${L === 'bn' ? 'প্রজনন ইতিহাস' : 'Breeding History'}</h4>
        ${a.breeding.length ? a.breeding.map(b => `<div style="padding:8px 10px; background:var(--bg-canvas); border-radius:var(--r-sm); margin-bottom:6px; font-size:12.5px;"><strong class="mono">${txtNum(b.date, S)}</strong> — ${L === 'bn' ? b.eventBn : b.eventEn}</div>`).join('') : `<div style="font-size:12.5px; color:var(--text-muted);">${L === 'bn' ? 'প্রযোজ্য নয় / নথিভুক্ত নেই' : 'None recorded'}</div>`}`;
    } else if (tab === 'qr') {
      tabBody = `
        <div style="text-align:center; padding:16px; border:1px solid var(--border-subtle); border-radius:var(--r-md); background:var(--bg-canvas);">
          <svg width="136" height="136" viewBox="0 0 120 120" style="background:#fff; padding:8px; border-radius:8px; border:1px solid #ddd;">
            <rect x="8" y="8" width="32" height="32" fill="#1C252C"/><rect x="14" y="14" width="20" height="20" fill="#fff"/><rect x="19" y="19" width="10" height="10" fill="#1C252C"/>
            <rect x="80" y="8" width="32" height="32" fill="#1C252C"/><rect x="86" y="14" width="20" height="20" fill="#fff"/><rect x="91" y="19" width="10" height="10" fill="#1C252C"/>
            <rect x="8" y="80" width="32" height="32" fill="#1C252C"/><rect x="14" y="86" width="20" height="20" fill="#fff"/><rect x="19" y="91" width="10" height="10" fill="#1C252C"/>
            <rect x="50" y="16" width="10" height="10" fill="#1C252C"/><rect x="50" y="34" width="10" height="20" fill="#3D6B52"/><rect x="66" y="48" width="16" height="10" fill="#1C252C"/>
            <rect x="48" y="64" width="14" height="14" fill="#C85D3B"/><rect x="70" y="72" width="14" height="14" fill="#1C252C"/><rect x="90" y="90" width="18" height="18" fill="#1C252C"/>
          </svg>
          <div class="mono" style="font-weight:700; margin-top:10px;">${a.id} • ${a.earTag}</div>
          <div style="font-size:12.5px; color:var(--text-secondary); margin-bottom:12px;">${L === 'bn' ? `${a.nameBn} — ${a.shedBn}` : `${a.nameEn} — ${a.shedEn}`}</div>
          <div style="display:flex; gap:8px; justify-content:center; flex-wrap:wrap;">
            <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('reportPreview')">${L === 'bn' ? 'প্রাণী প্রতিবেদন (PDF)' : 'Animal Report PDF'}</button>
            <button class="btn btn-ghost btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'কোয়ারেন্টাইন / স্থানান্তর নথি খোলা হয়েছে' : 'Opened movement & quarantine log'}')">${L === 'bn' ? 'স্থানান্তর / বিক্রয়' : 'Move / Sale'}</button>
          </div>
        </div>`;
    }

    return `
      <div style="padding:16px 18px; border-bottom:1px solid var(--border-subtle); display:flex; justify-content:space-between; align-items:flex-start; gap:10px;">
        <div>
          <span class="mono" style="font-size:12px; color:var(--brand-olive); font-weight:700;">${a.id} • ${a.earTag}</span>
          <h3 style="font-size:18px; margin-top:2px;">${L === 'bn' ? a.nameBn : a.nameEn}</h3>
          <div style="font-size:12.5px; color:var(--text-secondary);">${L === 'bn' ? a.speciesBn : a.speciesEn}</div>
        </div>
        <button class="icon-btn" onclick="FFApp.closeDetailPanel()" aria-label="Close">${I('close', 16)}</button>
      </div>
      <div style="padding:12px 18px 20px;">
        <div class="tabs">
          <button class="tab-btn ${tab === 'overview' ? 'active' : ''}" onclick="FFApp.setDetailTab('overview')">${L === 'bn' ? 'সংক্ষিপ্ত' : 'Overview'}</button>
          <button class="tab-btn ${tab === 'weight' ? 'active' : ''}" onclick="FFApp.setDetailTab('weight')">${L === 'bn' ? 'ওজন' : 'Weight'}</button>
          <button class="tab-btn ${tab === 'vaccines' ? 'active' : ''}" onclick="FFApp.setDetailTab('vaccines')">${L === 'bn' ? 'টিকা ও স্বাস্থ্য' : 'Health'}</button>
          <button class="tab-btn ${tab === 'qr' ? 'active' : ''}" onclick="FFApp.setDetailTab('qr')">${L === 'bn' ? 'QR ও প্রতিবেদন' : 'QR & Report'}</button>
        </div>
        ${tabBody}
      </div>`;
  }

  return { renderOnboarding, renderDashboard, renderFarms, renderLivestock, renderAnimalDetailPanel };
})();
