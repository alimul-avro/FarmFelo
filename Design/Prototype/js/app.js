/* ============================================================================
   FarmFelo (ফার্মফেলো) — Interactive Prototype Controller (Stage 2 UX Review)
   Supports: Bangla/English, Light/Dark/System, Role Permissions, Keyboard Ctrl+K,
   Contextual Right Panel, Android Bottom Nav + FAB Sheet, Modals & 8 Guided Flows
   ============================================================================ */
window.FFApp = (function () {
  const I = window.FFIcons.get;
  const { t, num, bdt, txtNum } = window.FFi18n;

  const STORAGE_KEY = 'farmfelo_proto_v2_prefs';

  // Role-based visible navigation routes (Section 9.3)
  const ROLE_ROUTES = {
    owner: ['dashboard', 'farms', 'livestock', 'poultry', 'pets', 'operations', 'vet', 'inventory', 'sales', 'finance', 'employees', 'reports', 'library', 'backup', 'settings', 'design-system', 'onboarding', 'more'],
    manager: ['dashboard', 'farms', 'livestock', 'poultry', 'pets', 'operations', 'vet', 'inventory', 'sales', 'employees', 'reports', 'library', 'backup', 'settings', 'design-system', 'onboarding', 'more'],
    worker: ['dashboard', 'operations', 'livestock', 'poultry', 'inventory', 'library', 'settings', 'more'],
    pet_owner: ['dashboard', 'pets', 'library', 'backup', 'settings', 'more'],
    vet: ['dashboard', 'vet', 'pets', 'livestock', 'library', 'reports', 'backup', 'settings', 'more'],
    readonly: ['dashboard', 'farms', 'livestock', 'poultry', 'pets', 'reports', 'library', 'settings', 'more']
  };

  const NAV_GROUPS = [
    { groupKey: 'grp_core', items: [
      { route: 'dashboard', icon: 'home', key: 'nav_dashboard' },
      { route: 'farms', icon: 'farm', key: 'nav_farms' },
      { route: 'operations', icon: 'ops', key: 'nav_operations', badge: '3' }
    ]},
    { groupKey: 'grp_animals', items: [
      { route: 'livestock', icon: 'livestock', key: 'nav_livestock' },
      { route: 'poultry', icon: 'poultry', key: 'nav_poultry' },
      { route: 'pets', icon: 'pet', key: 'nav_pets' }
    ]},
    { groupKey: 'grp_clinical', items: [
      { route: 'vet', icon: 'vet', key: 'nav_vet' },
      { route: 'library', icon: 'library', key: 'nav_library' }
    ]},
    { groupKey: 'grp_business', items: [
      { route: 'inventory', icon: 'inventory', key: 'nav_inventory', badge: '2' },
      { route: 'sales', icon: 'sales', key: 'nav_sales' },
      { route: 'finance', icon: 'finance', key: 'nav_finance' },
      { route: 'employees', icon: 'employees', key: 'nav_employees' },
      { route: 'reports', icon: 'reports', key: 'nav_reports' }
    ]},
    { groupKey: 'grp_system', items: [
      { route: 'backup', icon: 'backup', key: 'nav_backup' },
      { route: 'settings', icon: 'settings', key: 'nav_settings' },
      { route: 'design-system', icon: 'palette', key: 'nav_design_system' }
    ]}
  ];

  // Deep clone illustrative data so live prototype edits work cleanly in session
  const data = JSON.parse(JSON.stringify(window.FFData));

  const state = {
    lang: 'bn',
    theme: 'light', // light | dark | system
    resolvedTheme: 'light',
    bnNumerals: true,
    appLock: false,
    offlineMode: false,
    role: 'owner',
    selectedFarmId: 'FARM-01',
    route: 'dashboard',
    sidebarCollapsed: false,
    detailContext: null, // { type: 'animal'|'batch'|'pet'|'vet'|'ref', id }
    detailTab: 'overview',
    livestockFilter: 'all',
    livestockSearch: '',
    poultryFilter: 'all',
    libSpecies: 'all',
    libSearch: '',
    invCat: 'all',
    onboardingStep: 1,
    onboardingPurpose: 'farmer',
    activeFlow: null, // { id, stepIdx }
    modal: null,
    restoreStep: 1,
    backupStep: 1
  };

  function loadPrefs() {
    try {
      const saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}');
      if (saved.lang) state.lang = saved.lang;
      if (saved.theme) state.theme = saved.theme;
      if (typeof saved.bnNumerals === 'boolean') state.bnNumerals = saved.bnNumerals;
      if (saved.role) state.role = saved.role;
      if (saved.selectedFarmId) state.selectedFarmId = saved.selectedFarmId;
    } catch (e) {}

    // Allow deterministic URL params for QA & screenshot verification (?route=vet&lang=en&theme=dark&detail=VC-2026-019)
    const params = new URLSearchParams(window.location.search);
    if (params.get('lang')) state.lang = params.get('lang');
    if (params.get('theme')) state.theme = params.get('theme');
    if (params.get('route')) state.route = params.get('route');
    if (params.get('role')) state.role = params.get('role');
    if (params.get('offline') === '1') state.offlineMode = true;
    if (params.get('obstep')) state.onboardingStep = Number(params.get('obstep')) || 1;
    if (params.get('detailType') && params.get('detailId')) {
      state.detailContext = { type: params.get('detailType'), id: params.get('detailId') };
    }
    if (params.get('modal')) state.modal = { type: params.get('modal') };
  }

  function savePrefs() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify({
        lang: state.lang,
        theme: state.theme,
        bnNumerals: state.bnNumerals,
        role: state.role,
        selectedFarmId: state.selectedFarmId
      }));
    } catch (e) {}
  }

  function applyThemeAndLang() {
    const sysDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
    state.resolvedTheme = state.theme === 'system' ? (sysDark ? 'dark' : 'light') : state.theme;
    document.documentElement.setAttribute('data-theme', state.resolvedTheme);
    document.documentElement.setAttribute('lang', state.lang);
    document.title = state.lang === 'bn'
      ? 'ফার্মফেলো (FarmFelo) — UI/UX প্রোটোটাইপ'
      : 'FarmFelo (ফার্মফেলো) — Interactive UI/UX Prototype';
  }

  function toast(msg, kind) {
    const stack = document.getElementById('toast-stack');
    if (!stack) return;
    const el = document.createElement('div');
    el.className = 'toast ' + (kind || '');
    el.innerHTML = `${I(kind === 'error' ? 'alert' : 'check', 16)}<span>${msg}</span>`;
    stack.appendChild(el);
    setTimeout(() => el.remove(), 3400);
  }

  function renderSidebar() {
    const L = state.lang;
    const allowed = ROLE_ROUTES[state.role] || ROLE_ROUTES.owner;
    const fullLogo = state.resolvedTheme === 'dark'
      ? '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-dark.svg'
      : '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-light.svg';
    const symLogo = state.resolvedTheme === 'dark'
      ? '../../Branding/Concepts/Concept-06/svg/symbol-dark-bg.svg'
      : '../../Branding/Concepts/Concept-06/svg/symbol-color.svg';

    let navHtml = '';
    NAV_GROUPS.forEach(g => {
      const visible = g.items.filter(it => allowed.includes(it.route));
      if (!visible.length) return;
      navHtml += `<div class="nav-section-title">${t(g.groupKey, L)}</div>`;
      visible.forEach(it => {
        navHtml += `
          <button class="nav-item ${state.route === it.route ? 'active' : ''}" onclick="FFApp.navigate('${it.route}')" title="${t(it.key, L)}">
            <span class="nav-icon">${I(it.icon, 18)}</span>
            <span class="nav-label">${t(it.key, L)}</span>
            ${it.badge ? `<span class="nav-badge">${txtNum(it.badge, state)}</span>` : ''}
          </button>`;
      });
    });

    return `
      <aside class="sidebar ${state.sidebarCollapsed ? 'collapsed' : ''}" aria-label="Primary Navigation">
        <div class="sidebar-brand">
          <div class="brand-logo-wrap" onclick="FFApp.navigate('dashboard')">
            <img class="brand-logo-full" src="${fullLogo}" alt="ফার্মফেলো FarmFelo Concept 06">
            <img class="brand-logo-sym" src="${symLogo}" alt="FarmFelo Matra Seal">
          </div>
          <button class="icon-btn" style="width:30px;height:30px;min-width:30px;" onclick="FFApp.toggleSidebar()" title="${L === 'bn' ? 'সাইডবার ছোট/বড় করুন' : 'Toggle Sidebar'}">
            ${I(state.sidebarCollapsed ? 'chevronRight' : 'chevronLeft', 15)}
          </button>
        </div>
        <nav class="sidebar-nav">${navHtml}</nav>
        <div class="sidebar-footer">
          <button class="nav-item" onclick="FFApp.navigate('onboarding')">
            <span class="nav-icon">${I('play', 16)}</span>
            <span class="nav-label">${t('nav_onboarding', L)}</span>
          </button>
        </div>
      </aside>`;
  }

  function renderTopbar() {
    const L = state.lang;
    const symLogo = state.resolvedTheme === 'dark'
      ? '../../Branding/Concepts/Concept-06/svg/symbol-dark-bg.svg'
      : '../../Branding/Concepts/Concept-06/svg/symbol-color.svg';
    const titleKey = 'nav_' + (state.route === 'design-system' ? 'design_system' : state.route === 'more' ? 'dashboard' : state.route);
    const pageTitle = state.route === 'more' ? t('bnav_more', L) : t(titleKey, L);

    return `
      <header class="topbar">
        <div class="topbar-left">
          <div class="mobile-brand-bar" onclick="FFApp.navigate('dashboard')" style="cursor:pointer;">
            <img src="${symLogo}" alt="FarmFelo">
            <span class="mobile-brand-title">${pageTitle}</span>
          </div>
          <select class="topbar-select farm-select-pill desktop-only" onchange="FFApp.selectFarm(this.value)" aria-label="Select Farm">
            ${data.farms.map(f => `<option value="${f.id}" ${state.selectedFarmId === f.id ? 'selected' : ''}>${L === 'bn' ? f.nameBn : f.nameEn}</option>`).join('')}
          </select>
          <button class="global-search-trigger" onclick="FFApp.openModal('globalSearch')">
            ${I('search', 15)}
            <span style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${t('searchPlaceholder', L)}</span>
            <span class="kbd-hint">Ctrl+K</span>
          </button>
        </div>
        <div class="topbar-right">
          <div class="role-select-wrap desktop-flex" style="align-items:center;">
            <select class="topbar-select" onchange="FFApp.setRole(this.value)" title="${L === 'bn' ? 'ব্যবহারকারীর ভূমিকা পরিবর্তন' : 'Preview Role'}">
              ${['owner', 'manager', 'worker', 'pet_owner', 'vet', 'readonly'].map(r => `<option value="${r}" ${state.role === r ? 'selected' : ''}>${t('role_' + r, L)}</option>`).join('')}
            </select>
          </div>
          <button class="icon-btn" onclick="FFApp.toggleOfflineMode()" title="${state.offlineMode ? t('airplaneMode', L) : t('offlineReady', L)}" style="color:${state.offlineMode ? 'var(--brand-terracotta)' : 'var(--status-positive)'};">
            ${I(state.offlineMode ? 'wifiOff' : 'wifi', 17)}
          </button>
          <button class="btn btn-secondary btn-sm" style="min-height:36px; padding:0 10px;" onclick="FFApp.toggleLang()" title="Switch Bangla / English">
            ${L === 'bn' ? 'EN' : 'বাংলা'}
          </button>
          <button class="icon-btn" onclick="FFApp.cycleTheme()" title="${L === 'bn' ? 'থিম পরিবর্তন' : 'Toggle Theme'}">
            ${I(state.resolvedTheme === 'dark' ? 'sun' : 'moon', 17)}
          </button>
          <button class="icon-btn" onclick="FFApp.openModal('notifications')" title="${L === 'bn' ? 'নোটিফিকেশন' : 'Notifications'}">
            ${I('bell', 17)}<span class="notif-dot"></span>
          </button>
        </div>
      </header>`;
  }

  function renderAndroidBottomNav() {
    const L = state.lang;
    const isAnimals = ['livestock', 'poultry', 'pets'].includes(state.route);
    const isHealth = ['vet', 'library'].includes(state.route);
    const isMore = !['dashboard', 'livestock', 'poultry', 'pets', 'operations', 'vet', 'library'].includes(state.route);

    const tabs = [
      { route: 'dashboard', icon: 'home', label: t('bnav_home', L), active: state.route === 'dashboard' },
      { route: 'livestock', icon: 'livestock', label: t('bnav_animals', L), active: isAnimals },
      { route: 'operations', icon: 'ops', label: t('bnav_ops', L), active: state.route === 'operations' },
      { route: 'vet', icon: 'vet', label: t('bnav_health', L), active: isHealth },
      { route: 'more', icon: 'more', label: t('bnav_more', L), active: isMore }
    ];

    return `
      <button class="android-fab" onclick="FFApp.openQuickActionSheet()" aria-label="${t('quickAction', L)}">
        ${I('plus', 20)}<span class="fab-text">${t('quickAction', L)}</span>
      </button>
      <nav class="android-bottom-nav" aria-label="Android Bottom Navigation">
        ${tabs.map(tb => `
          <button class="bnav-btn ${tb.active ? 'active' : ''}" onclick="FFApp.navigate('${tb.route}')">
            <span class="bnav-pill">${I(tb.icon, 19)}</span>
            <span>${tb.label}</span>
          </button>`).join('')}
      </nav>`;
  }

  function renderActiveScreen() {
    const api = { state, data };
    switch (state.route) {
      case 'dashboard': return window.FFScreensCore.renderDashboard(api);
      case 'farms': return window.FFScreensCore.renderFarms(api);
      case 'livestock': return window.FFScreensCore.renderLivestock(api);
      case 'poultry': return window.FFScreensAnimals.renderPoultry(api);
      case 'pets': return window.FFScreensAnimals.renderPets(api);
      case 'vet': return window.FFScreensAnimals.renderVetDesk(api);
      case 'library': return window.FFScreensAnimals.renderLibrary(api);
      case 'operations': return window.FFScreensOps.renderOperations(api);
      case 'inventory': return window.FFScreensOps.renderInventory(api);
      case 'sales': return window.FFScreensOps.renderSales(api);
      case 'finance': return window.FFScreensOps.renderFinance(api);
      case 'employees': return window.FFScreensOps.renderEmployees(api);
      case 'reports': return window.FFScreensOps.renderReports(api);
      case 'backup': return window.FFScreensOps.renderBackup(api);
      case 'settings': return window.FFScreensOps.renderSettings(api);
      case 'design-system': return window.FFScreensOps.renderDesignSystem(api);
      case 'more': return window.FFScreensOps.renderMoreMenu(api);
      default: return window.FFScreensCore.renderDashboard(api);
    }
  }

  function renderDetailDrawer() {
    if (!state.detailContext) return '';
    const api = { state, data };
    const { type, id } = state.detailContext;
    if (type === 'animal') return window.FFScreensCore.renderAnimalDetailPanel(api, id);
    if (type === 'batch') return window.FFScreensAnimals.renderBatchDetailPanel(api, id);
    if (type === 'pet') return window.FFScreensAnimals.renderPetDetailPanel(api, id);
    if (type === 'vet') return window.FFScreensAnimals.renderVetCaseDetailPanel(api, id);
    if (type === 'ref') return window.FFScreensAnimals.renderRefDetailPanel(api, id);
    return '';
  }

  function renderModal() {
    if (!state.modal) return '';
    const L = state.lang;
    const S = state;
    const m = state.modal;
    let title = '', body = '', foot = '', wide = false, sheet = false;

    if (m.type === 'quickActions') {
      sheet = true;
      title = L === 'bn' ? 'দ্রুত কার্যক্রম (Quick Actions)' : 'Quick Actions';
      body = `
        <div class="more-grid" style="grid-template-columns:repeat(2,1fr);">
          <button class="more-tile" onclick="FFApp.openModal('addAnimal')">${I('livestock', 20)}<span>${t('addAnimal', L)}</span></button>
          <button class="more-tile" onclick="FFApp.openModal('createBatch')">${I('poultry', 20)}<span>${t('newBatch', L)}</span></button>
          <button class="more-tile" onclick="FFApp.openQuickLog('milk', '${L === 'bn' ? 'দুধ সংগ্রহ' : 'Record Milk'}')">${I('ops', 20)}<span>${L === 'bn' ? 'দুধ / খাদ্য এন্ট্রি' : 'Milk / Feed Log'}</span></button>
          <button class="more-tile" onclick="FFApp.openModal('newVetCase')">${I('vet', 20)}<span>${t('newCase', L)}</span></button>
          <button class="more-tile" onclick="FFApp.openModal('addExpense')">${I('finance', 20)}<span>${L === 'bn' ? 'আয় / ব্যয় যোগ' : 'Income / Expense'}</span></button>
          <button class="more-tile" onclick="FFApp.openModal('createBackup')">${I('backup', 20)}<span>${t('createBackup', L)}</span></button>
        </div>`;
    } else if (m.type === 'addAnimal') {
      title = t('addAnimal', L);
      body = `
        <form id="add-animal-form" onsubmit="FFApp.submitAddAnimal(event)">
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'প্রাণীর আইডি *' : 'Animal ID *'}</label><input class="input mono" name="id" value="COW-009" required></div>
            <div class="field"><label>${L === 'bn' ? 'নাম *' : 'Name *'}</label><input class="input" name="name" placeholder="${L === 'bn' ? 'যেমন: তারা' : 'e.g. Tara'}" required></div>
            <div class="field"><label>${L === 'bn' ? 'প্রজাতি' : 'Species'}</label>
              <select class="select" name="species"><option value="cattle">${L === 'bn' ? 'গরু' : 'Cattle'}</option><option value="goat">${L === 'bn' ? 'ছাগল' : 'Goat'}</option><option value="buffalo">${L === 'bn' ? 'মহিষ' : 'Buffalo'}</option><option value="sheep">${L === 'bn' ? 'ভেড়া' : 'Sheep'}</option></select>
            </div>
            <div class="field"><label>${L === 'bn' ? 'বর্তমান ওজন (কেজি) *' : 'Current Weight (kg) *'}</label><input class="input mono" name="weight" type="number" step="0.1" value="315" required></div>
            <div class="field"><label>${L === 'bn' ? 'জাত' : 'Breed'}</label><input class="input" name="breed" value="${L === 'bn' ? 'দেশি ক্রস' : 'Deshi Cross'}"></div>
            <div class="field"><label>${L === 'bn' ? 'কানের ট্যাগ' : 'Ear Tag'}</label><input class="input mono" name="tag" value="BD-SVR-009"></div>
          </div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" form="add-animal-form" type="submit">${t('save', L)}</button>`;
    } else if (m.type === 'createBatch') {
      title = t('newBatch', L);
      body = `
        <form id="add-batch-form" onsubmit="FFApp.submitCreateBatch(event)">
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'ব্যাচ আইডি' : 'Batch ID'}</label><input class="input mono" name="id" value="BR-2026-04" required></div>
            <div class="field"><label>${L === 'bn' ? 'পোল্ট্রি ধরন' : 'Poultry Type'}</label>
              <select class="select" name="type"><option value="broiler">${L === 'bn' ? 'ব্রয়লার' : 'Broiler'}</option><option value="layer">${L === 'bn' ? 'লেয়ার' : 'Layer'}</option><option value="sonali">${L === 'bn' ? 'সোনালি' : 'Sonali'}</option></select>
            </div>
            <div class="field"><label>${L === 'bn' ? 'প্রাথমিক বাচ্চা সংখ্যা' : 'Starting Bird Count'}</label><input class="input mono" name="count" type="number" value="1000" required></div>
            <div class="field"><label>${L === 'bn' ? 'শেড' : 'Shed'}</label><input class="input" name="shed" value="${L === 'bn' ? 'পোল্ট্রি ঘর–০১' : 'Poultry House 01'}"></div>
          </div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" form="add-batch-form" type="submit">${t('save', L)}</button>`;
    } else if (m.type === 'registerPet') {
      title = t('registerPet', L);
      body = `
        <form id="add-pet-form" onsubmit="FFApp.submitRegisterPet(event)">
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'পোষা প্রাণীর নাম *' : 'Pet Name *'}</label><input class="input" name="name" placeholder="${L === 'bn' ? 'যেমন: কোকো' : 'e.g. Coco'}" required></div>
            <div class="field"><label>${L === 'bn' ? 'প্রজাতি' : 'Species'}</label><select class="select" name="species"><option value="cat">${L === 'bn' ? 'বিড়াল' : 'Cat'}</option><option value="dog">${L === 'bn' ? 'কুকুর' : 'Dog'}</option></select></div>
            <div class="field"><label>${L === 'bn' ? 'মালিক' : 'Owner'}</label><input class="input" name="owner" value="${L === 'bn' ? 'তানভীর আহমেদ' : 'Tanvir Ahmed'}"></div>
            <div class="field"><label>${L === 'bn' ? 'অ্যালার্জি (মালিক-প্রদত্ত)' : 'Allergy (Owner-Reported)'}</label><input class="input" name="allergy" placeholder="${L === 'bn' ? 'না থাকলে খালি রাখুন' : 'Leave blank if none'}"></div>
          </div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" form="add-pet-form" type="submit">${t('save', L)}</button>`;
    } else if (m.type === 'newVetCase') {
      title = t('newCase', L);
      body = `
        <form id="vet-case-form" onsubmit="FFApp.submitVetCase(event)">
          <div class="callout info" style="font-size:12px;">${I('shield', 16)}<div class="callout-body">${L === 'bn' ? 'নমুনা ক্লিনিক্যাল ফর্ম — রোগনির্ণয় ও ব্যবস্থাপত্র কেবল নিবন্ধিত চিকিৎসকের অনুমোদনে সংরক্ষিত হয়।' : 'Illustrative clinical form — diagnosis & treatment plans are strictly veterinarian-authored.'}</div></div>
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'রোগী নির্বাচন' : 'Select Patient'}</label>
              <select class="select" name="patient"><option value="COW-001">COW-001 — লক্ষ্মী (গাভী)</option><option value="PET-101">PET-101 — মাইলো (বিড়াল)</option><option value="PET-102">PET-102 — ব্রুনো (কুকুর)</option></select>
            </div>
            <div class="field"><label>${L === 'bn' ? 'ফলো-আপ তারিখ' : 'Follow-Up Date'}</label><input class="input mono" name="followup" type="date" value="2026-11-29"></div>
          </div>
          <div class="field"><label>${L === 'bn' ? 'S: মালিক-প্রদত্ত উপসর্গ (Owner-Reported)' : 'S: Presenting Complaint (Owner-Reported)'}</label><textarea class="textarea" name="complaint" required placeholder="${L === 'bn' ? 'মালিকের বর্ণিত লক্ষণ লিখুন...' : 'Enter owner-reported symptoms...'}"></textarea></div>
          <div class="field"><label>${L === 'bn' ? 'O/A: চিকিৎসকের পর্যবেক্ষণ ও প্রাথমিক সিদ্ধান্ত' : 'O/A: Clinical Findings & Assessment'}</label><textarea class="textarea" name="findings" required placeholder="${L === 'bn' ? 'তাপমাত্রা, শারীরিক পরীক্ষা ও সম্ভাব্য রোগ নির্ণয়...' : 'Temperature, physical exam & differentials...'}"></textarea></div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-primary" form="vet-case-form" type="submit">${t('save', L)}</button>`;
    } else if (m.type === 'createBackup') {
      title = L === 'bn' ? 'এনক্রিপ্টেড ব্যাকআপ তৈরি করুন (.ffbak)' : 'Create Encrypted Backup (.ffbak)';
      const bs = state.backupStep || 1;
      if (bs === 1) {
        body = `
          <div class="callout info" style="font-size:12.5px;">${I('desktop', 18)}<div class="callout-body"><strong>${L === 'bn' ? 'সিস্টেম ফাইল পিকার হ্যান্ড-অফ:' : 'Native OS File Dialog Handoff:'}</strong> ${L === 'bn' ? 'উইন্ডোজে Save File Dialog এবং অ্যান্ড্রয়েডে Android Document Picker (SAF) ব্যবহার করে ফাইল সংরক্ষণ হবে।' : 'Uses native Windows Save Dialog or Android Storage Access Framework (SAF) — never a fake storage browser.'}</div></div>
          <div class="field"><label>${L === 'bn' ? 'এনক্রিপশন পাসওয়ার্ড সেট করুন *' : 'Set Encryption Password *'}</label><input class="input" id="bk-pass" type="password" value="FarmFelo@2026" required><span class="field-error">${L === 'bn' ? 'সতর্কতা: এই পাসওয়ার্ড হারিয়ে গেলে ব্যাকআপ পুনরুদ্ধার সম্ভব নাও হতে পারে।' : 'Warning: Losing this password may make recovery impossible.'}</span></div>
          <div class="field"><label>${L === 'bn' ? 'গন্তব্য প্ল্যাটফর্ম' : 'Destination Handoff'}</label><select class="select"><option>${L === 'bn' ? 'উইন্ডোজ নেটিভ Save Dialog / ইউএসবি / ফোল্ডার' : 'Windows Native Save Dialog / Local Folder'}</option><option>${L === 'bn' ? 'অ্যান্ড্রয়েড ডকুমেন্ট পিকার (SAF) / ডাউনলোডস' : 'Android Document Picker (SAF)'}</option></select></div>`;
        foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" onclick="FFApp.runBackupSim()">${I('lock', 15)} ${L === 'bn' ? 'এনক্রিপ্ট ও সংরক্ষণ করুন' : 'Encrypt & Save'}</button>`;
      } else {
        body = `
          <div class="state-box" style="border-style:solid; border-color:var(--status-positive-border);">
            <div class="state-icon" style="background:var(--status-positive-bg); color:var(--status-positive);">${I('check', 24)}</div>
            <h3>${L === 'bn' ? 'ব্যাকআপ সফলভাবে সম্পন্ন ও যাচাইকৃত' : 'Encrypted Backup Completed & Verified'}</h3>
            <p class="mono" style="margin:0; font-size:12.5px;">FarmFelo_2026-11-22_0845.ffbak • 4.9 MB • SHA-256 OK</p>
            <p style="font-size:12.5px; color:var(--text-secondary); margin:0;">${L === 'bn' ? 'এই ফাইলটি এখন অ্যান্ড্রয়েড বা উইন্ডোজ — যেকোনো প্ল্যাটফর্মে নিরাপদে পুনরুদ্ধার করা যাবে।' : 'This file can now be transferred to Android or Windows and restored safely.'}</p>
          </div>`;
        foot = `<button class="btn btn-primary" onclick="FFApp.closeModal()">${L === 'bn' ? 'সম্পন্ন' : 'Done'}</button>`;
      }
    } else if (m.type === 'restoreBackup') {
      title = L === 'bn' ? 'নিরাপদ ব্যাকআপ পুনরুদ্ধার (Restore Preview)' : 'Safe Cross-Platform Restore Preview';
      const rs = state.restoreStep || 1;
      if (rs === 1) {
        body = `
          <div class="field"><label>${L === 'bn' ? '১. নেটিভ ডায়ালগ দিয়ে ব্যাকআপ ফাইল নির্বাচন' : '1. Choose Backup File via Native Picker'}</label>
            <div style="display:flex; gap:8px;"><input class="input mono" value="FarmFelo_2026-11-15_1910.ffbak (Android Phone)" readonly><button class="btn btn-secondary btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'নেটিভ ফাইল পিকার খোলা হয়েছে' : 'Opened native OS file picker'}')">${L === 'bn' ? 'ব্রাউজ' : 'Browse'}</button></div>
          </div>
          <div class="field"><label>${L === 'bn' ? '২. ব্যাকআপ পাসওয়ার্ড দিন' : '2. Enter Backup Password'}</label><input class="input" type="password" value="••••••••••"></div>
          <div class="panel" style="background:var(--bg-canvas); padding:12px; margin-bottom:12px; font-size:12.5px;">
            <div style="font-weight:700; margin-bottom:6px;">${L === 'bn' ? 'পুনরুদ্ধার প্রিভিউ (চেকসাম যাচাইকৃত)' : 'Restore Preview (Checksum Validated)'}</div>
            <div>• ${L === 'bn' ? 'উৎস: অ্যান্ড্রয়েড ফোন → গন্তব্য: উইন্ডোজ ডেস্কটপ (সামঞ্জস্যপূর্ণ)' : 'Source: Android Phone → Target: Windows Desktop (Compatible)'}</div>
            <div>• ${L === 'bn' ? 'মোট রেকর্ড: ১,৩৬২টি (প্রাণী, ব্যাচ, ভেট নোট ও আর্থিক হিসাব)' : 'Total records: 1,362 (animals, batches, vet notes & finance)'}</div>
          </div>
          <div class="callout error" style="margin-bottom:0; font-size:12.5px;">
            ${I('alert', 18)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'সতর্কতা: বর্তমান তথ্য প্রতিস্থাপন (Replace) বনাম সংযুক্তি (Merge)' : 'Destructive Action Warning: Replace vs Safe Merge'}</div>
              ${L === 'bn' ? 'প্রতিস্থাপন করলে বর্তমান তথ্য মুছে ব্যাকআপের তথ্য বসবে। কোনো ত্রুটি ঘটলে স্বয়ংক্রিয় রোলব্যাক বর্তমান তথ্য রক্ষা করবে।' : 'Replacing overwrites active local records. Automatic rollback protects existing data if any failure occurs.'}
            </div>
          </div>`;
        foot = `
          <button class="btn btn-secondary btn-sm" onclick="FFApp.setRestoreStep(3)">${L === 'bn' ? 'ব্যর্থ অবস্থা পরীক্ষা' : 'Test Safe Failure'}</button>
          <button class="btn btn-olive" onclick="FFApp.setRestoreStep(2)">${I('check', 15)} ${L === 'bn' ? 'নিরাপদে পুনরুদ্ধার নিশ্চিত করুন' : 'Confirm Safe Restore'}</button>`;
      } else if (rs === 2) {
        body = `<div class="state-box" style="border-color:var(--status-positive-border);"><div class="state-icon" style="background:var(--status-positive-bg); color:var(--status-positive);">${I('check', 24)}</div><h3>${L === 'bn' ? 'পুনরুদ্ধার সফল হয়েছে' : 'Restore Completed Successfully'}</h3><p style="font-size:13px; color:var(--text-secondary); margin:0;">${L === 'bn' ? 'অ্যান্ড্রয়েড ব্যাকআপ থেকে ১,৩৬২টি রেকর্ড অক্ষতভাবে পুনরুদ্ধার করা হয়েছে।' : '1,362 records restored cleanly from Android .ffbak archive.'}</p></div>`;
        foot = `<button class="btn btn-primary" onclick="FFApp.closeModal()">${t('close', L)}</button>`;
      } else {
        body = `<div class="state-box" style="border-color:var(--status-error-border);"><div class="state-icon" style="background:var(--status-error-bg); color:var(--status-error);">${I('alert', 24)}</div><h3>${L === 'bn' ? 'পুনরুদ্ধার ব্যর্থ — বর্তমান তথ্য সম্পূর্ণ নিরাপদ' : 'Restore Failed — Existing Data Untouched'}</h3><p style="font-size:13px; color:var(--text-secondary); margin:0;">${L === 'bn' ? 'পাসওয়ার্ড মেলেনি অথবা ফাইল অসম্পূর্ণ। স্বয়ংক্রিয় রোলব্যাকের মাধ্যমে আপনার বর্তমান ডেটা অক্ষত রাখা হয়েছে।' : 'Incorrect password or corrupt archive detected. Safe rollback kept your active farm data 100% intact.'}</p></div>`;
        foot = `<button class="btn btn-secondary" onclick="FFApp.setRestoreStep(1)">${L === 'bn' ? 'আবার চেষ্টা করুন' : 'Try Again'}</button><button class="btn btn-primary" onclick="FFApp.closeModal()">${t('close', L)}</button>`;
      }
    } else if (m.type === 'receipt' || m.type === 'reportPreview') {
      wide = true;
      const logoLight = '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-light.svg';
      title = m.type === 'receipt' ? (L === 'bn' ? 'প্রিন্টযোগ্য রসিদ প্রিভিউ' : 'Printable Receipt Preview') : (L === 'bn' ? 'PDF প্রতিবেদন প্রিভিউ (Concept 06)' : 'Branded PDF Report Preview (Concept 06)');
      body = `
        <div class="paper-doc">
          <div class="paper-head">
            <div>
              <img src="${logoLight}" alt="ফার্মফেলো FarmFelo" style="height:38px; width:auto; display:block; margin-bottom:6px;">
              <div style="font-size:11.5px; color:#535E65;">${L === 'bn' ? 'রহমান ডেইরি ও মিশ্র খামার • আশুলিয়া, সাভার, ঢাকা' : 'Rahman Dairy & Mixed Farm • Savar, Dhaka'}</div>
            </div>
            <div style="text-align:right; font-size:11.5px;" class="mono">
              <strong>${m.id || 'RPT-2026-1122'}</strong><br>22 Nov 2026
            </div>
          </div>
          <p style="margin:0 0 10px;"><strong>${L === 'bn' ? 'সারাংশ:' : 'Summary:'}</strong> ${L === 'bn' ? 'নভেম্বর ২০২৬ — মোট গবাদিপশু ৫টি, সক্রিয় পোল্ট্রি ২,৫৬৬টি, মাসিক আয় ৳ ৩,৪২,৫০০, ব্যয় ৳ ২,২৮,৯০০, নিট মুনাফা ৳ ১,১৩,৬০০।' : 'November 2026 — 5 Livestock, 2,566 Poultry Birds, Revenue ৳ 3,42,500, Expenses ৳ 2,28,900, Net Profit ৳ 1,13,600.'}</p>
          <div style="font-size:11px; color:#68737A; padding-top:10px; border-top:1px dashed #CCC4B6;">
            ${t('illustrativeNotice', L)} • ${t('tagline', L)}
          </div>
        </div>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('close', L)}</button><button class="btn btn-primary" onclick="window.print()">${I('download', 15)} ${L === 'bn' ? 'প্রিন্ট / PDF সংরক্ষণ' : 'Print / Save PDF'}</button>`;
    } else if (m.type === 'globalSearch') {
      title = L === 'bn' ? 'সর্বব্যাপী অনুসন্ধান (Ctrl+K)' : 'Global Search (Ctrl+K)';
      body = `
        <input class="input" id="gs-input" placeholder="${t('searchPlaceholder', L)}" oninput="FFApp.filterGlobalSearch(this.value)" autofocus>
        <div id="gs-results" style="margin-top:12px; display:flex; flex-direction:column; gap:6px;">
          <button class="nav-item" onclick="FFApp.closeModal(); FFApp.openAnimalDetail('COW-001');">${I('livestock', 16)} <span><strong>COW-001</strong> — লক্ষ্মী (Dairy Cow)</span></button>
          <button class="nav-item" onclick="FFApp.closeModal(); FFApp.openBatchDetail('BR-2026-01');">${I('poultry', 16)} <span><strong>BR-2026-01</strong> — ব্রয়লার ব্যাচ (FCR 1.68)</span></button>
          <button class="nav-item" onclick="FFApp.closeModal(); FFApp.openPetDetail('PET-101');">${I('pet', 16)} <span><strong>PET-101</strong> — মাইলো (Milo, Domestic Cat)</span></button>
          <button class="nav-item" onclick="FFApp.closeModal(); FFApp.openVetCaseDetail('VC-2026-019');">${I('vet', 16)} <span><strong>VC-2026-019</strong> — SOAP Clinical Case</span></button>
          <button class="nav-item" onclick="FFApp.closeModal(); FFApp.openRefDetail('REF-001');">${I('library', 16)} <span><strong>REF-001</strong> — খুরারোগ (FMD) অফলাইন নির্দেশিকা</span></button>
        </div>`;
    } else if (m.type === 'flowPicker') {
      wide = true;
      title = L === 'bn' ? '৮টি সম্পূর্ণ ব্যবহারপ্রবাহ (Interactive UX Walkthrough)' : '8 End-to-End Interactive User Flows';
      body = `<div style="display:flex; flex-direction:column; gap:8px;">
        ${data.guidedFlows.map(fl => `
          <button class="panel" style="cursor:pointer; text-align:left; padding:12px 14px; display:flex; justify-content:space-between; align-items:center; gap:10px;" onclick="FFApp.startFlow(${fl.id})">
            <div><strong style="font-size:14px;">${L === 'bn' ? fl.titleBn : fl.titleEn}</strong><div style="font-size:12px; color:var(--text-secondary);">${fl.steps.map(s => L === 'bn' ? s.noteBn : s.noteEn).join(' → ')}</div></div>
            <span class="badge badge-positive">${I('play', 11)} ${L === 'bn' ? 'শুরু' : 'Run'}</span>
          </button>`).join('')}
      </div>`;
    } else if (m.type === 'quickLog') {
      sheet = true;
      title = m.label || (L === 'bn' ? 'দ্রুত দৈনিক এন্ট্রি' : 'Quick Daily Log');
      body = `
        <form id="qlog-form" onsubmit="event.preventDefault(); FFApp.closeModal(); FFApp.toast('${L === 'bn' ? 'দৈনিক রেকর্ড সফলভাবে সংরক্ষিত হয়েছে' : 'Daily record saved locally'}');">
          <div class="field"><label>${L === 'bn' ? 'পরিমাণ / মান' : 'Quantity / Value'}</label><input class="input mono" value="18.5" required></div>
          <div class="field"><label>${L === 'bn' ? 'মন্তব্য (ঐচ্ছিক)' : 'Note (Optional)'}</label><input class="input" placeholder="${L === 'bn' ? 'শেড বা ব্যাচ নোট লিখুন...' : 'Shed or batch note...'}"></div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" form="qlog-form" type="submit">${t('save', L)}</button>`;
    } else if (m.type === 'addExpense') {
      title = L === 'bn' ? 'আয় বা ব্যয় লিপিবদ্ধ করুন' : 'Record Income or Expense';
      body = `
        <form id="tx-form" onsubmit="FFApp.submitTransaction(event)">
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'ধরন' : 'Type'}</label><select class="select" name="kind"><option value="expense">${L === 'bn' ? 'পরিচালন ব্যয় (Expense)' : 'Operating Expense'}</option><option value="income">${L === 'bn' ? 'বিক্রয় আয় (Revenue)' : 'Business Revenue'}</option><option value="loan_inflow">${L === 'bn' ? 'ঋণ গ্রহণ (দায় — আয় নয়)' : 'Loan Received (Liability — Not Income)'}</option></select></div>
            <div class="field"><label>${L === 'bn' ? 'টাকার পরিমাণ (৳)' : 'Amount (BDT)'}</label><input class="input mono" name="amount" type="number" value="4500" required></div>
          </div>
          <div class="field"><label>${L === 'bn' ? 'বিবরণ' : 'Description'}</label><input class="input" name="desc" value="${L === 'bn' ? 'পশুখাদ্য ও খনিজ মিশ্রণ ক্রয়' : 'Feed & mineral supplement purchase'}" required></div>
        </form>`;
      foot = `<button class="btn btn-secondary" onclick="FFApp.closeModal()">${t('cancel', L)}</button><button class="btn btn-olive" form="tx-form" type="submit">${t('save', L)}</button>`;
    } else {
      title = L === 'bn' ? 'কার্যক্রম ও নোটিফিকেশন' : 'Notifications & Controls';
      body = `
        <div class="callout warning">${I('vet', 17)}<div class="callout-body"><strong>COW-001 (লক্ষ্মী)</strong> — ${L === 'bn' ? 'খুরারোগ টিকা ২৯ নভেম্বর নির্ধারিত।' : 'FMD Booster due 29 Nov.'}</div></div>
        <div class="callout error">${I('inventory', 17)}<div class="callout-body"><strong>${L === 'bn' ? 'ব্রয়লার ফিড মজুত কম' : 'Low Broiler Feed Stock'}</strong> — ${L === 'bn' ? 'বর্তমানে ৪২০ কেজি (সর্বনিম্ন ৫০০ কেজি)।' : '420 kg remaining (min 500 kg).'}</div></div>`;
      foot = `<button class="btn btn-primary" onclick="FFApp.closeModal()">${t('close', L)}</button>`;
    }

    return `
      <div class="overlay open ${sheet ? 'sheet-mode' : ''}" onclick="if(event.target===this) FFApp.closeModal()">
        <div class="modal ${wide ? 'wide' : ''}" role="dialog" aria-modal="true">
          <div class="modal-head">
            <h3 style="font-size:16.5px;">${title}</h3>
            <button class="icon-btn" onclick="FFApp.closeModal()" aria-label="Close">${I('close', 16)}</button>
          </div>
          <div class="modal-body">${body}</div>
          ${foot ? `<div class="modal-foot">${foot}</div>` : ''}
        </div>
      </div>`;
  }

  function renderFlowStrip() {
    if (!state.activeFlow) return '';
    const L = state.lang;
    const fl = data.guidedFlows.find(x => x.id === state.activeFlow.id);
    if (!fl) return '';
    const st = fl.steps[state.activeFlow.stepIdx];
    const hasNext = state.activeFlow.stepIdx < fl.steps.length - 1;
    return `
      <div class="flow-strip visible">
        <div style="font-size:13px;"><strong>${L === 'bn' ? fl.titleBn : fl.titleEn}</strong> — <span style="color:var(--text-secondary);">${L === 'bn' ? st.noteBn : st.noteEn}</span></div>
        <div style="display:flex; gap:8px;">
          ${hasNext ? `<button class="btn btn-olive btn-sm" onclick="FFApp.nextFlowStep()">${L === 'bn' ? 'পরবর্তী ধাপ' : 'Next Step'} ${I('chevronRight', 14)}</button>` : ''}
          <button class="btn btn-ghost btn-sm" onclick="FFApp.stopFlow()">${t('close', L)}</button>
        </div>
      </div>`;
  }

  function render() {
    applyThemeAndLang();
    const root = document.getElementById('app-root');
    if (state.route === 'onboarding') {
      root.innerHTML = window.FFScreensCore.renderOnboarding({ state, data }) + renderModal();
      return;
    }

    const detailHtml = renderDetailDrawer();
    root.innerHTML = `
      <div class="app-shell">
        ${renderSidebar()}
        <div class="main-column">
          ${renderTopbar()}
          <div class="offline-banner ${state.offlineMode ? 'visible' : ''}">
            <span style="display:flex;align-items:center;gap:8px;">${I('wifiOff', 16)} ${t('airplaneBanner', state.lang)}</span>
            <button class="btn btn-secondary btn-sm" onclick="FFApp.toggleOfflineMode()">${t('goOnline', state.lang)}</button>
          </div>
          ${renderFlowStrip()}
          <div class="workspace-body">
            <main class="content-scroll">${renderActiveScreen()}</main>
            <aside class="detail-panel ${detailHtml ? 'open' : ''}" aria-label="Detail Panel">${detailHtml}</aside>
          </div>
        </div>
        ${renderAndroidBottomNav()}
      </div>
      ${renderModal()}`;
  }

  // Public interactive actions
  const api = {
    init() {
      loadPrefs();
      render();
      window.addEventListener('keydown', e => {
        if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
          e.preventDefault();
          api.openModal('globalSearch');
        } else if (e.key === 'Escape') {
          if (state.modal) api.closeModal();
          else if (state.detailContext) api.closeDetailPanel();
        }
      });
    },
    navigate(route) {
      state.route = route;
      state.detailContext = null;
      render();
      window.scrollTo({ top: 0, behavior: 'instant' });
    },
    toggleSidebar() { state.sidebarCollapsed = !state.sidebarCollapsed; render(); },
    setLang(l) { state.lang = l; savePrefs(); render(); },
    toggleLang() { api.setLang(state.lang === 'bn' ? 'en' : 'bn'); },
    setTheme(th) { state.theme = th; savePrefs(); render(); },
    cycleTheme() { api.setTheme(state.resolvedTheme === 'dark' ? 'light' : 'dark'); },
    toggleBnNumerals() { state.bnNumerals = !state.bnNumerals; savePrefs(); render(); },
    toggleAppLock() { state.appLock = !state.appLock; render(); toast(state.lang === 'bn' ? 'অ্যাপ লক সেটিং হালনাগাদ হয়েছে' : 'App lock preference updated'); },
    toggleOfflineMode() { state.offlineMode = !state.offlineMode; render(); },
    selectFarm(id) { state.selectedFarmId = id; savePrefs(); render(); },
    setRole(r) {
      state.role = r;
      savePrefs();
      const allowed = ROLE_ROUTES[r] || ROLE_ROUTES.owner;
      if (!allowed.includes(state.route)) state.route = 'dashboard';
      render();
      toast((state.lang === 'bn' ? 'ভূমিকা পরিবর্তিত: ' : 'Switched role view: ') + t('role_' + r, state.lang));
    },
    setOnboardingStep(n) { state.onboardingStep = n; render(); },
    setOnboardingPurpose(p) { state.onboardingPurpose = p; render(); },
    finishOnboarding() {
      state.role = state.onboardingPurpose === 'vet' ? 'vet' : state.onboardingPurpose === 'pet' ? 'pet_owner' : 'owner';
      state.route = state.onboardingPurpose === 'vet' ? 'vet' : state.onboardingPurpose === 'pet' ? 'pets' : 'dashboard';
      savePrefs();
      render();
      toast(state.lang === 'bn' ? 'ফার্মফেলো প্রস্তুত!' : 'FarmFelo setup complete!');
    },
    setLivestockFilter(f) { state.livestockFilter = f; render(); },
    setLivestockSearch(q) { state.livestockSearch = q; render(); },
    setPoultryFilter(f) { state.poultryFilter = f; render(); },
    setLibSpecies(s) { state.libSpecies = s; render(); },
    setLibSearch(q) { state.libSearch = q; render(); },
    setInvCat(c) { state.invCat = c; render(); },
    openAnimalDetail(id) { state.route = 'livestock'; state.detailContext = { type: 'animal', id }; state.detailTab = 'overview'; render(); },
    openBatchDetail(id) { state.route = 'poultry'; state.detailContext = { type: 'batch', id }; render(); },
    openPetDetail(id) { state.route = 'pets'; state.detailContext = { type: 'pet', id }; render(); },
    openVetCaseDetail(id) { state.route = 'vet'; state.detailContext = { type: 'vet', id }; render(); },
    openRefDetail(id) { state.route = 'library'; state.detailContext = { type: 'ref', id }; render(); },
    setDetailTab(tb) { state.detailTab = tb; render(); },
    closeDetailPanel() { state.detailContext = null; render(); },
    openModal(type, extra) { state.backupStep = 1; state.restoreStep = 1; state.modal = Object.assign({ type }, extra || {}); render(); },
    openQuickActionSheet() { api.openModal('quickActions'); },
    openQuickLog(id, label) { api.openModal('quickLog', { id, label }); },
    openReceipt(id) { api.openModal('receipt', { id }); },
    closeModal() { state.modal = null; render(); },
    toggleTask(id) {
      const tk = data.tasks.find(x => x.id === id);
      if (tk) tk.done = !tk.done;
      render();
    },
    logAnimalWeight(e, id) {
      e.preventDefault();
      const kg = Number(new FormData(e.target).get('kg'));
      const a = data.livestock.find(x => x.id === id);
      if (a && kg > 0) {
        a.weightKg = kg;
        a.weights.push({ date: '2026-11-22', kg });
        a.history.unshift({ date: '2026-11-22', titleBn: `নতুন ওজন লিপিবদ্ধ: ${kg} কেজি`, titleEn: `Weight logged: ${kg} kg`, type: 'weight' });
        render();
        toast(state.lang === 'bn' ? 'ওজন সফলভাবে যোগ হয়েছে' : 'Weight recorded');
      }
    },
    logQuickVaccine(id) {
      const a = data.livestock.find(x => x.id === id);
      if (a) {
        a.vaccines.unshift({ date: '2026-11-22', nameBn: 'খুরারোগ (FMD) বুস্টার', nameEn: 'FMD Booster', byBn: 'ডা. মাহবুব আলম', byEn: 'Dr. Mahbub Alam' });
        render();
        toast(state.lang === 'bn' ? 'টিকা ও পরবর্তী রিমাইন্ডার সংরক্ষিত হয়েছে' : 'Vaccination & reminder saved');
      }
    },
    logPoultryDaily(e, id) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const feedKg = Number(fd.get('feedKg')) || 0;
      const dead = Number(fd.get('dead')) || 0;
      const b = data.poultryBatches.find(x => x.id === id);
      if (b) {
        b.feedUsedKg += feedKg;
        b.mortalityTotal += dead;
        b.currentCount = Math.max(0, b.currentCount - dead);
        render();
        toast(state.lang === 'bn' ? 'দৈনিক পোল্ট্রি রেকর্ড হালনাগাদ হয়েছে' : 'Daily flock record updated');
      }
    },
    submitAddAnimal(e) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const id = String(fd.get('id')).trim();
      const nm = String(fd.get('name')).trim();
      const sp = String(fd.get('species'));
      const w = Number(fd.get('weight')) || 100;
      data.livestock.unshift({
        id, nameBn: nm, nameEn: nm, species: sp,
        speciesBn: sp === 'goat' ? 'ছাগল' : 'গরু', speciesEn: sp === 'goat' ? 'Goat' : 'Cattle',
        breedBn: String(fd.get('breed')), breedEn: String(fd.get('breed')),
        sexBn: 'স্ত্রী', sexEn: 'Female', ageBn: 'নতুন নিবন্ধন', ageEn: 'Newly Registered',
        weightKg: w, milkDailyL: 0, shedBn: 'শেড–ক', shedEn: 'Shed A',
        status: 'healthy', statusBn: 'সুস্থ', statusEn: 'Healthy',
        nextVaccineBn: 'পরিকল্পনাধীন', nextVaccineEn: 'Pending schedule',
        earTag: String(fd.get('tag')), weights: [{ date: '2026-11-22', kg: w }],
        vaccines: [], breeding: [],
        history: [{ date: '2026-11-22', titleBn: 'ফার্মফেলোতে নতুন নিবন্ধন সম্পন্ন', titleEn: 'Registered in FarmFelo', type: 'weight' }]
      });
      state.modal = null;
      api.openAnimalDetail(id);
      toast(state.lang === 'bn' ? `${id} সফলভাবে নিবন্ধিত হয়েছে` : `${id} registered successfully`);
    },
    submitCreateBatch(e) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const id = String(fd.get('id'));
      const cnt = Number(fd.get('count')) || 500;
      data.poultryBatches.unshift({
        id, type: String(fd.get('type')), typeBn: 'ব্রয়লার', typeEn: 'Broiler',
        breedBn: 'কব–৫০০', breedEn: 'Cobb 500', shedBn: String(fd.get('shed')), shedEn: String(fd.get('shed')),
        startDate: '2026-11-22', ageDays: 1, initialCount: cnt, currentCount: cnt, mortalityTotal: 0,
        avgWeightG: 42, feedUsedKg: 0, fcr: 0, eggRatePct: null,
        costBreakdown: { chicks: cnt * 58, feed: 0, medicine: 0, litterUtility: 2500 },
        estRevenue: cnt * 310, status: 'active', statusBn: 'নতুন ব্যাচ (দিন ১)', statusEn: 'New Batch (Day 1)',
        growthSamples: [{ day: '১', g: 42, ref: 42 }]
      });
      state.modal = null;
      api.openBatchDetail(id);
      toast(state.lang === 'bn' ? `নতুন ব্যাচ ${id} তৈরি হয়েছে` : `Batch ${id} created`);
    },
    submitRegisterPet(e) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const id = 'PET-' + (104 + data.pets.length);
      const nm = String(fd.get('name'));
      const al = String(fd.get('allergy')).trim();
      data.pets.unshift({
        id, nameBn: nm, nameEn: nm,
        speciesBn: fd.get('species') === 'dog' ? 'কুকুর' : 'বিড়াল',
        speciesEn: fd.get('species') === 'dog' ? 'Dog' : 'Cat',
        ownerId: 'OWN-01', ownerBn: String(fd.get('owner')), ownerEn: String(fd.get('owner')),
        ageBn: 'নতুন', ageEn: 'New', sexBn: '—', sexEn: '—', weightKg: 3.5,
        allergies: al ? [{ itemBn: al, itemEn: al, source: 'owner' }] : [],
        vaccines: [], surgeries: [],
        timeline: [{ date: '2026-11-22', titleBn: 'মালিক কর্তৃক নতুন নিবন্ধন', titleEn: 'Registered by owner', source: 'owner' }]
      });
      state.modal = null;
      api.openPetDetail(id);
      toast(state.lang === 'bn' ? `${nm} নিবন্ধিত হয়েছে` : `${nm} registered`);
    },
    submitVetCase(e) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const id = 'VC-2026-0' + (21 + data.vetCases.length);
      data.vetCases.unshift({
        id, patientId: String(fd.get('patient')), patientNameBn: String(fd.get('patient')), patientNameEn: String(fd.get('patient')),
        clientBn: 'রহমান ডেইরি / নিবন্ধিত ক্লায়েন্ট', clientEn: 'Registered Client',
        speciesBn: 'প্রাণী', speciesEn: 'Patient', date: '2026-11-22',
        vetBn: 'ডা. ফারজানা হক (বিভিএম)', vetEn: 'Dr. Farzana Haque (DVM)',
        status: 'open', statusBn: 'চলমান কেস', statusEn: 'Active Case',
        ownerComplaintBn: String(fd.get('complaint')), ownerComplaintEn: String(fd.get('complaint')),
        clinicalFindingsBn: String(fd.get('findings')), clinicalFindingsEn: String(fd.get('findings')),
        differentialsBn: ['চিকিৎসক পর্যালোচনাধীন'], differentialsEn: ['Under clinical assessment'],
        confirmedDiagnosisBn: 'নমুনা নথিভুক্ত', confirmedDiagnosisEn: 'Documented (Illustrative)',
        labResultBn: 'অপেক্ষমাণ', labResultEn: 'Pending',
        treatmentPlanBn: 'চিকিৎসক-প্রণীত পরিকল্পনা (নমুনা)', treatmentPlanEn: 'Veterinarian-authored care plan (Illustrative)',
        followUpDate: String(fd.get('followup'))
      });
      state.modal = null;
      api.openVetCaseDetail(id);
      toast(state.lang === 'bn' ? `নতুন ক্লিনিক্যাল কেস ${id} সংরক্ষিত` : `Clinical case ${id} created`);
    },
    submitTransaction(e) {
      e.preventDefault();
      const fd = new FormData(e.target);
      const kind = String(fd.get('kind'));
      const amt = Number(fd.get('amount')) || 0;
      const desc = String(fd.get('desc'));
      if (kind === 'income') { data.finance.revenue += amt; data.finance.netProfit += amt; data.finance.cashBalance += amt; }
      else if (kind === 'expense') { data.finance.expenses += amt; data.finance.netProfit -= amt; data.finance.cashBalance -= amt; }
      else { data.finance.borrowedLoanLiability += amt; data.finance.cashBalance += amt; }
      data.finance.transactions.unshift({ id: 'TX-' + Date.now(), date: '2026-11-22', kind, catBn: desc, catEn: desc, descBn: 'নতুন এন্ট্রি', descEn: 'New entry', amount: amt });
      state.modal = null;
      render();
      toast(state.lang === 'bn' ? 'লেনদেন সঠিকভাবে হিসাবভুক্ত হয়েছে' : 'Ledger entry recorded');
    },
    runBackupSim() {
      data.backups.unshift({ id: 'BK-20261122', file: 'FarmFelo_2026-11-22_0845.ffbak', date: '2026-11-22 08:45', platform: 'Windows Desktop', encrypted: true, sizeMb: '4.9 MB', records: 1435, checksum: 'sha256:e41b...90a2', verified: true });
      state.backupStep = 2;
      render();
    },
    setRestoreStep(n) { state.restoreStep = n; render(); },
    exportCSV(name) {
      const csv = 'ID,Name,Category,Note\nCOW-001,Lakshmi,Livestock,Illustrative FarmFelo Prototype Export\nBR-2026-01,Broiler Batch,Poultry,FCR 1.68\n';
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url; a.download = `FarmFelo_${name}_sample.csv`;
      document.body.appendChild(a); a.click(); a.remove();
      URL.revokeObjectURL(url);
      toast(state.lang === 'bn' ? `CSV ফাইল (${name}) ডাউনলোড হয়েছে` : `Exported sample CSV (${name})`);
    },
    startFlow(id) {
      state.modal = null;
      state.activeFlow = { id, stepIdx: 0 };
      api._applyFlowStep();
    },
    nextFlowStep() {
      if (!state.activeFlow) return;
      state.activeFlow.stepIdx += 1;
      api._applyFlowStep();
    },
    stopFlow() { state.activeFlow = null; render(); },
    _applyFlowStep() {
      const fl = data.guidedFlows.find(x => x.id === state.activeFlow.id);
      const st = fl.steps[state.activeFlow.stepIdx];
      state.route = st.route;
      state.detailContext = null;
      if (st.action === 'openCow001') state.detailContext = { type: 'animal', id: 'COW-001' };
      if (st.action === 'openBatch1') state.detailContext = { type: 'batch', id: 'BR-2026-01' };
      if (st.action === 'openMilo') state.detailContext = { type: 'pet', id: 'PET-101' };
      if (st.action === 'openCase19') state.detailContext = { type: 'vet', id: 'VC-2026-019' };
      if (st.action === 'toggleOfflineOn') state.offlineMode = true;
      if (st.action === 'openRef1') state.detailContext = { type: 'ref', id: 'REF-001' };
      if (st.action === 'openRestore') state.modal = { type: 'restoreBackup' };
      render();
    },
    filterGlobalSearch(q) {
      const box = document.getElementById('gs-results');
      if (!box) return;
      const ql = q.toLowerCase();
      Array.from(box.children).forEach(el => {
        el.style.display = el.textContent.toLowerCase().includes(ql) ? 'flex' : 'none';
      });
    },
    toast
  };

  return api;
})();

document.addEventListener('DOMContentLoaded', () => window.FFApp.init());
