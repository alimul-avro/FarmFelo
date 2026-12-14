/* ============================================================================
   FarmFelo (ফার্মফেলো) — Modules I (Operations), J (Inventory), K (Sales),
   L (Finance), M (Employees), N (Reports), O (Backup/Restore), P (Settings)
   + Live Design System & Theme Showcase
   ============================================================================ */
window.FFScreensOps = (function () {
  const I = window.FFIcons.get;
  const { t, num, bdt, txtNum } = window.FFi18n;

  /* ---------- MODULE I: DAILY OPERATIONS ---------- */
  function renderOperations(app) {
    const L = app.state.lang;
    const S = app.state;
    const quickLogs = [
      { id: 'feed', icon: 'inventory', bn: 'খাদ্য প্রদান', en: 'Record Feed' },
      { id: 'water', icon: 'info', bn: 'পানি ও পরিচ্ছন্নতা', en: 'Water & Cleaning' },
      { id: 'milk', icon: 'livestock', bn: 'দুধ সংগ্রহ', en: 'Record Milk' },
      { id: 'eggs', icon: 'poultry', bn: 'ডিম সংগ্রহ', en: 'Record Eggs' },
      { id: 'mortality', icon: 'alert', bn: 'মৃত্যু নথিভুক্তি', en: 'Log Mortality' },
      { id: 'weight', icon: 'reports', bn: 'ওজন পরিমাপ', en: 'Record Weight' },
      { id: 'vaccine', icon: 'vet', bn: 'টিকা ও চিকিৎসা', en: 'Vaccine / Care' },
      { id: 'move', icon: 'farm', bn: 'প্রাণী স্থানান্তর', en: 'Move Animal' }
    ];

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'প্রতিদিনের কাজ ও দ্রুত এন্ট্রি' : 'Daily Operations & Quick Field Logging'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'অ্যান্ড্রয়েড ফোনে এক হাতেই খাদ্য, দুধ, ডিম, ওজন ও নির্ধারিত কাজ সম্পন্ন করুন।' : 'Fast one-handed Android entry for workers and managers — feed, milk, eggs, mortality & tasks.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('quickLog')">${I('plus', 16)} ${L === 'bn' ? 'নতুন এন্ট্রি' : 'New Entry'}</button>
        </div>
      </div>

      <div class="panel" style="margin-bottom:18px;">
        <div class="panel-header"><div class="panel-title">${L === 'bn' ? 'দ্রুত দৈনিক এন্ট্রি (১ ট্যাপ)' : 'One-Tap Daily Loggers'}</div></div>
        <div class="more-grid" style="grid-template-columns:repeat(auto-fill, minmax(135px, 1fr));">
          ${quickLogs.map(q => `
            <button class="more-tile" onclick="FFApp.openQuickLog('${q.id}', '${L === 'bn' ? q.bn : q.en}')">
              <span class="kpi-icon" style="width:36px;height:36px;">${I(q.icon, 18)}</span>
              <span>${L === 'bn' ? q.bn : q.en}</span>
            </button>`).join('')}
        </div>
      </div>

      <div class="panel">
        <div class="panel-header">
          <div class="panel-title">${L === 'bn' ? 'আজকের নির্ধারিত কাজের তালিকা' : 'Assigned Tasks — Today'}</div>
          <span class="badge badge-positive">${num(app.data.tasks.filter(x => x.done).length, S)} / ${num(app.data.tasks.length, S)} ${L === 'bn' ? 'সম্পন্ন' : 'Done'}</span>
        </div>
        <div style="display:flex; flex-direction:column; gap:8px;">
          ${app.data.tasks.map(tk => `
            <div style="display:flex; align-items:center; justify-content:space-between; gap:12px; padding:12px 14px; border:1px solid var(--border-subtle); border-radius:var(--r-md); background:${tk.done ? 'var(--bg-inset)' : 'var(--bg-surface)'};">
              <label style="display:flex; align-items:flex-start; gap:12px; cursor:pointer; flex:1;">
                <input type="checkbox" ${tk.done ? 'checked' : ''} onchange="FFApp.toggleTask('${tk.id}')" style="margin-top:3px; width:20px; height:20px; accent-color:var(--brand-olive);">
                <div>
                  <div style="font-weight:600; font-size:14px; text-decoration:${tk.done ? 'line-through' : 'none'};">${L === 'bn' ? tk.titleBn : tk.titleEn}</div>
                  <div style="font-size:12px; color:var(--text-secondary);">${txtNum(tk.time, S)} • ${L === 'bn' ? tk.assigneeBn : tk.assigneeEn}</div>
                </div>
              </label>
              <span class="badge ${tk.done ? 'badge-positive' : 'badge-neutral'}">${tk.done ? (L === 'bn' ? 'সম্পন্ন' : 'Done') : (L === 'bn' ? 'চলমান' : 'Pending')}</span>
            </div>`).join('')}
        </div>
      </div>`;
  }

  /* ---------- MODULE J: FEED & INVENTORY ---------- */
  function renderInventory(app) {
    const L = app.state.lang;
    const S = app.state;
    const cat = S.invCat || 'all';
    const items = app.data.inventory.filter(x => cat === 'all' || x.cat === cat);

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'খাদ্য, ঔষধ ও সরঞ্জাম মজুত' : 'Feed, Medicine & Supply Inventory'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'সঠিক একক, সর্বনিম্ন মজুত সতর্কতা, মেয়াদোত্তীর্ণ নজরদারি ও সরবরাহকারী তথ্য।' : 'Clear units, low-stock thresholds, medicine expiry tracking & supplier logs.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('purchaseStock')">${I('plus', 16)} ${L === 'bn' ? 'মজুত ক্রয় / যোগ' : 'Purchase / Add Stock'}</button>
        </div>
      </div>

      <div class="chip-row" style="margin-bottom:14px;">
        ${[['all', 'সব মজুত', 'All Stock'], ['feed', 'খাদ্য', 'Feed'], ['medicine', 'টিকা ও ঔষধ', 'Medicines'], ['supply', 'সরঞ্জাম', 'Supplies']].map(([id, bn, en]) =>
          `<button class="chip ${cat === id ? 'active' : ''}" onclick="FFApp.setInvCat('${id}')">${L === 'bn' ? bn : en}</button>`
        ).join('')}
      </div>

      <div class="responsive-table">
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>${L === 'bn' ? 'পণ্যের নাম' : 'Item'}</th>
                <th>${L === 'bn' ? 'বর্তমান মজুত' : 'Current Stock'}</th>
                <th>${L === 'bn' ? 'সর্বনিম্ন সীমা' : 'Min Threshold'}</th>
                <th>${L === 'bn' ? 'মেয়াদ' : 'Expiry'}</th>
                <th>${L === 'bn' ? 'অবস্থা' : 'Status'}</th>
              </tr>
            </thead>
            <tbody>
              ${items.map(it => {
                const badge = it.status === 'low'
                  ? `<span class="badge badge-warning">${I('alert', 12)} ${L === 'bn' ? 'কম মজুত' : 'Low Stock'}</span>`
                  : it.status === 'expiring'
                    ? `<span class="badge badge-error">${I('alert', 12)} ${L === 'bn' ? 'মেয়াদ আসন্ন' : 'Expiring Soon'}</span>`
                    : `<span class="badge badge-positive">${I('check', 12)} ${L === 'bn' ? 'স্বাভাবিক' : 'Healthy'}</span>`;
                return `
                  <tr>
                    <td><strong>${L === 'bn' ? it.nameBn : it.nameEn}</strong><div style="font-size:12px; color:var(--text-muted);">${it.supplierBn}</div></td>
                    <td class="mono"><strong>${num(it.qty, S)}</strong> ${L === 'bn' ? it.unitBn : it.unitEn}</td>
                    <td class="mono">${num(it.minQty, S)} ${L === 'bn' ? it.unitBn : it.unitEn}</td>
                    <td class="mono">${txtNum(it.expiry, S)}</td>
                    <td>${badge}</td>
                  </tr>`;
              }).join('')}
            </tbody>
          </table>
        </div>
        <div class="mobile-record-list">
          ${items.map(it => `
            <div class="mobile-record-item">
              <div class="mri-top">
                <div class="mri-title">${L === 'bn' ? it.nameBn : it.nameEn}</div>
                <span class="badge ${it.status === 'ok' ? 'badge-positive' : it.status === 'low' ? 'badge-warning' : 'badge-error'}">${it.status === 'ok' ? (L === 'bn' ? 'স্বাভাবিক' : 'OK') : it.status === 'low' ? (L === 'bn' ? 'কম মজুত' : 'Low') : (L === 'bn' ? 'মেয়াদ আসন্ন' : 'Expiring')}</span>
              </div>
              <div class="mri-meta"><strong class="mono">${num(it.qty, S)} ${L === 'bn' ? it.unitBn : it.unitEn}</strong><span>${L === 'bn' ? 'মেয়াদ:' : 'Exp:'} ${txtNum(it.expiry, S)}</span></div>
            </div>`).join('')}
        </div>
      </div>`;
  }

  /* ---------- MODULE K: SALES & PURCHASES ---------- */
  function renderSales(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'বিক্রয়, ক্রয় ও প্রিন্টযোগ্য রসিদ' : 'Sales, Purchases & Printable Receipts'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'ক্রেতা, সরবরাহকারী, বকেয়া হিসাব এবং বাংলা/ইংরেজি রসিদ ব্যবস্থাপনা।' : 'Invoices, customers, suppliers, outstanding balances & print-ready receipts.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('newSale')">${I('plus', 16)} ${L === 'bn' ? 'নতুন বিক্রয় / ক্রয়' : 'New Sale / Purchase'}</button>
        </div>
      </div>

      <div class="responsive-table">
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>${L === 'bn' ? 'চালান নং' : 'Invoice'}</th>
                <th>${L === 'bn' ? 'ক্রেতা / সরবরাহকারী' : 'Customer / Supplier'}</th>
                <th>${L === 'bn' ? 'বিবরণ' : 'Description'}</th>
                <th>${L === 'bn' ? 'মোট (৳)' : 'Amount'}</th>
                <th>${L === 'bn' ? 'অবস্থা' : 'Status'}</th>
                <th>${L === 'bn' ? 'রসিদ' : 'Receipt'}</th>
              </tr>
            </thead>
            <tbody>
              ${app.data.salesInvoices.map(inv => `
                <tr>
                  <td><strong class="mono">${inv.id}</strong><div style="font-size:11.5px; color:var(--text-muted);">${txtNum(inv.date, S)}</div></td>
                  <td>${L === 'bn' ? inv.partyBn : inv.partyEn}</td>
                  <td>${L === 'bn' ? inv.itemBn : inv.itemEn}</td>
                  <td class="mono"><strong>${bdt(inv.amount, S)}</strong></td>
                  <td><span class="badge ${inv.status === 'paid' ? 'badge-positive' : 'badge-warning'}">${inv.status === 'paid' ? (L === 'bn' ? 'পরিশোধিত' : 'Paid') : (L === 'bn' ? `বকেয়া ${bdt(inv.amount - inv.paid, S)}` : `Due ${bdt(inv.amount - inv.paid, S)}`)}</span></td>
                  <td><button class="btn btn-secondary btn-sm" onclick="FFApp.openReceipt('${inv.id}')">${L === 'bn' ? 'রসিদ দেখুন' : 'Receipt'}</button></td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
        <div class="mobile-record-list">
          ${app.data.salesInvoices.map(inv => `
            <div class="mobile-record-item" onclick="FFApp.openReceipt('${inv.id}')">
              <div class="mri-top">
                <div><div class="mri-title mono">${inv.id}</div><div class="mri-sub">${L === 'bn' ? inv.partyBn : inv.partyEn}</div></div>
                <strong class="mono">${bdt(inv.amount, S)}</strong>
              </div>
              <div class="mri-meta"><span>${L === 'bn' ? inv.itemBn : inv.itemEn}</span><span class="badge ${inv.status === 'paid' ? 'badge-positive' : 'badge-warning'}">${inv.status === 'paid' ? (L === 'bn' ? 'পরিশোধিত' : 'Paid') : (L === 'bn' ? 'বকেয়া' : 'Due')}</span></div>
            </div>`).join('')}
        </div>
      </div>`;
  }

  /* ---------- MODULE L: FINANCE (TRUE ACCOUNTING CLARITY) ---------- */
  function renderFinance(app) {
    const L = app.state.lang;
    const S = app.state;
    const f = app.data.finance;
    const bars = f.monthlyTrend.map(m => ({ label: L === 'bn' ? m.labelBn : m.labelEn, a: m.a, b: m.b }));

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'আর্থিক চিত্র ও সঠিক হিসাবরক্ষণ' : 'Financial Overview & Accounting Clarity'}</h1>
          <div class="page-subtitle">${L === 'bn' ? `${f.monthBn} — আয়, ব্যয়, নিট লাভ, নগদ স্থিতি, সম্পদ ও ঋণের দায় সম্পূর্ণ পৃথকভাবে প্রদর্শিত।` : `${f.monthEn} — Revenue, expenses, net profit, cash, assets & loans clearly separated.`}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('reportPreview')">${I('reports', 15)} ${L === 'bn' ? 'আর্থিক প্রতিবেদন' : 'Financial Report'}</button>
          <button class="btn btn-primary" onclick="FFApp.openModal('addExpense')">${I('plus', 16)} ${L === 'bn' ? 'আয় / ব্যয় যোগ করুন' : 'Add Income / Expense'}</button>
        </div>
      </div>

      <div class="grid-kpi">
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'মোট বিক্রয় আয় (Revenue)' : 'Operating Revenue'}</span><span class="kpi-icon">${I('finance', 16)}</span></div><div class="kpi-value">${bdt(f.revenue, S)}</div><div class="kpi-meta">${L === 'bn' ? 'শুধুমাত্র প্রকৃত ব্যবসা আয়' : 'Earned business income only'}</div></div>
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'মোট পরিচালন ব্যয়' : 'Operating Expenses'}</span><span class="kpi-icon accent">${I('inventory', 16)}</span></div><div class="kpi-value">${bdt(f.expenses, S)}</div><div class="kpi-meta">${L === 'bn' ? 'খাদ্য, ঔষধ, বেতন ও বিদ্যুৎ' : 'Feed, vet, salary & utilities'}</div></div>
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'নিট মুনাফা (Net Profit)' : 'Net Operating Profit'}</span><span class="kpi-icon">${I('check', 16)}</span></div><div class="kpi-value" style="color:var(--status-positive);">${bdt(f.netProfit, S)}</div><div class="kpi-meta">${L === 'bn' ? 'আয় বিয়োগ ব্যয় (ঋণ বাদে)' : 'Revenue minus expenses'}</div></div>
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'নগদ ও ব্যাংক স্থিতি' : 'Cash & Bank Balance'}</span><span class="kpi-icon info">${I('shield', 16)}</span></div><div class="kpi-value">${bdt(f.cashBalance + f.bankBalance, S)}</div><div class="kpi-meta">${L === 'bn' ? `হাতে নগদ ${bdt(f.cashBalance, S)}` : `Cash in hand ${bdt(f.cashBalance, S)}`}</div></div>
      </div>

      <!-- Crucial Financial Integrity Banner: Loans are NEVER Revenue -->
      <div class="callout warning">
        ${I('info', 18)}
        <div class="callout-body">
          <div class="callout-title">${L === 'bn' ? `সম্পদ ও দায়ের স্বচ্ছ পৃথকীকরণ • ব্যাংক/সমিতি ঋণ দায়: ${bdt(f.borrowedLoanLiability, S)}` : `Balance Sheet Separation • Borrowed Loan Liability: ${bdt(f.borrowedLoanLiability, S)}`}</div>
          ${L === 'bn'
            ? `প্রাণী সম্পদ মূল্যায়ন: ${bdt(f.livestockAssets, S)}। গৃহীত ঋণের অর্থ নগদ তহবিলে দেখানো হলেও তা কখনোই খামারের আয় বা মুনাফা হিসেবে যোগ করা হয় না।`
            : `Estimated livestock assets: ${bdt(f.livestockAssets, S)}. Borrowed funds increase cash balance and liabilities simultaneously — never misreported as operating revenue or profit.`}
        </div>
      </div>

      <div class="grid-2">
        <div class="panel">
          <div class="panel-header"><div class="panel-title">${L === 'bn' ? 'মাসিক লাভ-ক্ষতি প্রবণতা' : 'Monthly Profit & Loss Trend'}</div></div>
          ${window.FFCharts.barCompareChart(bars, { c1: 'var(--chart-1)', c2: 'var(--chart-2)', fmt: v => num(Math.round(v / 1000), S) + 'k' })}
        </div>
        <div class="panel">
          <div class="panel-header"><div class="panel-title">${L === 'bn' ? 'সাম্প্রতিক লেনদেন খাতা' : 'Recent Ledger Entries'}</div></div>
          <div style="display:flex; flex-direction:column; gap:8px;">
            ${f.transactions.map(tx => `
              <div style="display:flex; justify-content:space-between; align-items:center; gap:10px; padding:9px 10px; border:1px solid var(--border-subtle); border-radius:var(--r-md);">
                <div>
                  <div style="font-weight:600; font-size:13.5px;">${L === 'bn' ? tx.catBn : tx.catEn}</div>
                  <div style="font-size:12px; color:var(--text-secondary);">${txtNum(tx.date, S)} • ${L === 'bn' ? tx.descBn : tx.descEn}</div>
                </div>
                <strong class="mono" style="color:${tx.kind === 'income' ? 'var(--status-positive)' : tx.kind === 'loan_inflow' ? 'var(--status-warning)' : 'var(--status-error)'};">
                  ${tx.kind === 'expense' ? '−' : '+'} ${bdt(tx.amount, S)}
                </strong>
              </div>`).join('')}
          </div>
        </div>
      </div>`;
  }

  /* ---------- MODULE M: EMPLOYEES & PERMISSIONS ---------- */
  function renderEmployees(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'কর্মী, ভূমিকা ও অনুমতির স্তর' : 'Employees, Roles & Access Control'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'ভূমিকা অনুযায়ী নেভিগেশন সীমাবদ্ধ করুন—কর্মীরা কেবল প্রযোজ্য কাজ দেখবেন, আর্থিক নিয়ন্ত্রণ নয়।' : 'Permission-aware workspaces — workers focus on field duties without administrative financial access.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.toast('${L === 'bn' ? 'নতুন কর্মী যোগ করার ফর্ম প্রস্তুত' : 'Add Employee dialog ready'}')">${I('plus', 16)} ${L === 'bn' ? 'নতুন কর্মী যোগ করুন' : 'Add Employee'}</button>
        </div>
      </div>

      <div class="table-wrap" style="margin-bottom:18px;">
        <table class="data-table">
          <thead><tr><th>${L === 'bn' ? 'নাম ও ফোন' : 'Name & Phone'}</th><th>${L === 'bn' ? 'ভূমিকা' : 'Role'}</th><th>${L === 'bn' ? 'উপস্থিতি' : 'Attendance'}</th><th>${L === 'bn' ? 'মাসিক বেতন' : 'Salary'}</th><th>${L === 'bn' ? 'চলমান কাজ' : 'Tasks'}</th></tr></thead>
          <tbody>
            ${app.data.employees.map(e => `
              <tr>
                <td><strong>${L === 'bn' ? e.nameBn : e.nameEn}</strong><div class="mono" style="font-size:12px; color:var(--text-muted);">${txtNum(e.phone, S)}</div></td>
                <td><span class="badge badge-neutral">${t(e.roleKey, L)}</span></td>
                <td class="mono">${num(e.attendancePct, S)}%</td>
                <td class="mono">${e.salary ? bdt(e.salary, S) : (L === 'bn' ? 'পরামর্শ ফি' : 'Visit Fee')}</td>
                <td class="mono">${num(e.activeTasks, S)}</td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  }

  /* ---------- MODULE N: REPORTS ---------- */
  function renderReports(app) {
    const L = app.state.lang;
    const cats = [
      { id: 'animal', bn: 'গবাদিপশুর বিস্তারিত প্রতিবেদন', en: 'Livestock & Health Report', descBn: 'ওজন, টিকা, দুধ ও প্রজনন সারসংক্ষেপ', descEn: 'Weights, vaccines, milk & breeding summary' },
      { id: 'poultry', bn: 'পোল্ট্রি ব্যাচ ও FCR প্রতিবেদন', en: 'Poultry Batch & FCR Report', descBn: 'ব্যাচভিত্তিক মৃত্যুহার, ব্যয় ও নিট লাভ', descEn: 'Mortality, cost breakdown & net batch profit' },
      { id: 'pet', bn: 'পোষা প্রাণীর হেলথ কার্ড (PDF)', en: 'Pet Health Card Export (PDF)', descBn: 'টিকা, অ্যালার্জি ও ভিজিট সনদ', descEn: 'Vaccination, allergy & clinic visit card' },
      { id: 'vet', bn: 'ভেটেরিনারি কেস ও পরামর্শ প্রতিবেদন', en: 'Veterinary Clinical Case Report', descBn: 'SOAP নোট ও ল্যাব ফলাফলসহ প্রিন্টযোগ্য নথি', descEn: 'Printable consultation summary with SOAP notes' },
      { id: 'finance', bn: 'মাসিক লাভ-ক্ষতি ও নগদ প্রবাহ', en: 'Monthly P&L & Cash Flow Report', descBn: 'আয়, ব্যয় ও দায় পৃথকীকরণসহ আর্থিক বিবরণী', descEn: 'Clear revenue, expense & liability statements' },
      { id: 'inventory', bn: 'খাদ্য ও ঔষধ মজুত নিরীক্ষা', en: 'Inventory & Expiry Audit', descBn: 'কম মজুত ও মেয়াদোত্তীর্ণ তালিকা', descEn: 'Low-stock & upcoming expiry schedule' }
    ];
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'প্রতিবেদন, PDF প্রিভিউ ও CSV রপ্তানি' : 'Reports, PDF Previews & CSV/XLSX Export'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'নির্দিষ্ট তারিখ সীমা অনুযায়ী ফার্মফেলো ব্র্যান্ডেড প্রতিবেদন তৈরি ও সংরক্ষণ করুন।' : 'Generate custom date-range reports with Concept 06 branding in PDF or spreadsheet format.'}</div>
        </div>
      </div>
      <div class="grid-3">
        ${cats.map(c => `
          <div class="panel" style="display:flex; flex-direction:column; gap:10px; justify-content:space-between;">
            <div>
              <h3 style="font-size:15.5px;">${L === 'bn' ? c.bn : c.en}</h3>
              <p style="font-size:12.5px; color:var(--text-secondary); margin:4px 0 0;">${L === 'bn' ? c.descBn : c.descEn}</p>
            </div>
            <div style="display:flex; gap:8px;">
              <button class="btn btn-primary btn-sm" style="flex:1;" onclick="FFApp.openModal('reportPreview')">${L === 'bn' ? 'PDF প্রিভিউ' : 'PDF Preview'}</button>
              <button class="btn btn-secondary btn-sm" onclick="FFApp.exportCSV('${c.id}')">CSV</button>
            </div>
          </div>`).join('')}
      </div>`;
  }

  /* ---------- MODULE O: CROSS-PLATFORM BACKUP & RESTORE ---------- */
  function renderBackup(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'ব্যাকআপ, এনক্রিপশন ও ক্রস-প্ল্যাটফর্ম পুনরুদ্ধার' : 'Backup, Encryption & Cross-Platform Recovery'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'অ্যান্ড্রয়েড ↔ উইন্ডোজের মধ্যে নিরাপদ পাসওয়ার্ড-সুরক্ষিত .ffbak ফাইল আদান-প্রদান।' : 'Safe encrypted .ffbak transfer between Android and Windows — verified before restoring.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-olive" onclick="FFApp.openModal('createBackup')">${I('download', 16)} ${t('createBackup', L)}</button>
          <button class="btn btn-secondary" onclick="FFApp.openModal('restoreBackup')">${I('upload', 16)} ${t('restoreBackup', L)}</button>
        </div>
      </div>

      <!-- Cross-platform safety explanation -->
      <div class="grid-2">
        <div class="callout info" style="margin-bottom:0;">
          ${I('phone', 20)}
          <div class="callout-body">
            <div class="callout-title">${L === 'bn' ? 'অ্যান্ড্রয়েড ↔ উইন্ডোজ পূর্ণ সামঞ্জস্য' : 'Seamless Android ↔ Windows Portability'}</div>
            ${L === 'bn'
              ? 'অ্যান্ড্রয়েডে তৈরি ব্যাকআপ ফাইল (.ffbak) সরাসরি উইন্ডোজে পুনরুদ্ধার করা যায়, আবার উইন্ডোজের ফাইল অ্যান্ড্রয়েডেও কাজ করে। সিস্টেমের নিজস্ব ফাইল পিকার ব্যবহার করা হয়—কোনো অননুমোদিত স্টোরেজ দাবি করা হয় না।'
              : 'Backups created on Android restore cleanly on Windows, and vice versa. File selection always hands off to the native Windows Save/Open Dialog or Android Document Picker (SAF).'}
          </div>
        </div>
        <div class="callout warning" style="margin-bottom:0;">
          ${I('lock', 20)}
          <div class="callout-body">
            <div class="callout-title">${L === 'bn' ? 'এনক্রিপশন পাসওয়ার্ড ও সুরক্ষিত রোলব্যাক' : 'Encryption Password & Safe Failure Guarantee'}</div>
            ${L === 'bn'
              ? 'এনক্রিপ্টেড ব্যাকআপের পাসওয়ার্ড হারিয়ে গেলে ফাইল পুনরুদ্ধার সম্ভব নাও হতে পারে। তবে কোনো পুনরুদ্ধার ব্যর্থ হলে আপনার বর্তমান সংরক্ষিত তথ্যের কোনো ক্ষতি হবে না।'
              : 'Losing the password for an encrypted backup may make recovery impossible. If a restore ever fails or checksum verification breaks, your existing local database remains untouched.'}
          </div>
        </div>
      </div>

      <div class="panel" style="margin-top:16px;">
        <div class="panel-header">
          <div class="panel-title">${L === 'bn' ? 'সাম্প্রতিক ব্যাকআপ ইতিহাস ও যাচাইকরণ' : 'Backup History & Integrity Verification'}</div>
          <span class="badge badge-positive">${I('shield', 12)} AES-256 + SHA-256</span>
        </div>
        <div class="responsive-table">
          <div class="table-wrap">
            <table class="data-table">
              <thead><tr><th>${L === 'bn' ? 'ফাইলের নাম' : 'Backup File'}</th><th>${L === 'bn' ? 'উৎস প্ল্যাটফর্ম' : 'Created On'}</th><th>${L === 'bn' ? 'আকার ও রেকর্ড' : 'Size & Records'}</th><th>${L === 'bn' ? 'নিরাপত্তা' : 'Security'}</th><th>${L === 'bn' ? 'পদক্ষেপ' : 'Actions'}</th></tr></thead>
              <tbody>
                ${app.data.backups.map(bk => `
                  <tr>
                    <td><strong class="mono">${bk.file}</strong><div class="mono" style="font-size:11.5px; color:var(--text-muted);">${txtNum(bk.date, S)} • ${bk.checksum}</div></td>
                    <td>${bk.platform}</td>
                    <td class="mono">${bk.sizeMb} • ${num(bk.records, S)}</td>
                    <td><span class="badge badge-positive">${I('lock', 11)} ${L === 'bn' ? 'যাচাইকৃত' : 'Verified'}</span></td>
                    <td>
                      <button class="btn btn-secondary btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'SHA-256 চেকসাম সফলভাবে মিলেছে — ফাইলটি সম্পূর্ণ অক্ষত' : 'SHA-256 checksum valid — backup archive intact'}')">${L === 'bn' ? 'যাচাই করুন' : 'Verify'}</button>
                      <button class="btn btn-ghost btn-sm" onclick="FFApp.openModal('restoreBackup')">${L === 'bn' ? 'পুনরুদ্ধার' : 'Restore'}</button>
                    </td>
                  </tr>`).join('')}
              </tbody>
            </table>
          </div>
          <div class="mobile-record-list">
            ${app.data.backups.map(bk => `
              <div class="mobile-record-item">
                <div class="mri-top"><div class="mri-title mono" style="font-size:12.5px;">${bk.file}</div><span class="badge badge-positive">${L === 'bn' ? 'যাচাইকৃত' : 'Verified'}</span></div>
                <div class="mri-meta"><span>${bk.platform}</span><span>${bk.sizeMb}</span><span>${num(bk.records, S)} ${L === 'bn' ? 'রেকর্ড' : 'records'}</span></div>
              </div>`).join('')}
          </div>
        </div>
      </div>`;
  }

  /* ---------- MODULE P: SETTINGS & CONCEPT 06 ABOUT ---------- */
  function renderSettings(app) {
    const L = app.state.lang;
    const S = app.state;
    const logo = S.resolvedTheme === 'dark'
      ? '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-dark.svg'
      : '../../Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-light.svg';

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'সেটিংস ও অ্যাপ পছন্দসমূহ' : 'Settings & Application Preferences'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'ভাষা, থিম, সংখ্যা বিন্যাস, নিরাপত্তা ও ফার্মফেলো ব্র্যান্ড তথ্য।' : 'Language, theme, numeral display, security lock & approved Concept 06 brand details.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-secondary btn-sm" onclick="FFApp.navigate('design-system')">${I('palette', 15)} ${t('nav_design_system', L)}</button>
          <button class="btn btn-secondary btn-sm" onclick="FFApp.navigate('onboarding')">${L === 'bn' ? 'অনবোর্ডিং প্রিভিউ' : 'Preview Onboarding'}</button>
        </div>
      </div>

      <div class="grid-2">
        <div class="panel">
          <h3 style="font-size:15.5px; margin-bottom:10px;">${L === 'bn' ? 'ভাষা, থিম ও আঞ্চলিক বিন্যাস' : 'Language, Theme & Regional Format'}</h3>
          <div class="switch-row">
            <div><div style="font-weight:600;">${L === 'bn' ? 'অ্যাপের ভাষা (Bangla-First)' : 'Interface Language'}</div><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? 'সংরক্ষিত তথ্য অপরিবর্তিত থাকে' : 'Never alters stored records or values'}</div></div>
            <div class="segmented">
              <button class="${L === 'bn' ? 'active' : ''}" onclick="FFApp.setLang('bn')">বাংলা</button>
              <button class="${L === 'en' ? 'active' : ''}" onclick="FFApp.setLang('en')">English</button>
            </div>
          </div>
          <div class="switch-row">
            <div><div style="font-weight:600;">${L === 'bn' ? 'থিম মোড' : 'Appearance Theme'}</div><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? 'হালকা, গাঢ় অথবা সিস্টেম অনুযায়ী' : 'Light, Dark, or Follow System'}</div></div>
            <div class="segmented">
              <button class="${S.theme === 'light' ? 'active' : ''}" onclick="FFApp.setTheme('light')">${L === 'bn' ? 'হালকা' : 'Light'}</button>
              <button class="${S.theme === 'dark' ? 'active' : ''}" onclick="FFApp.setTheme('dark')">${L === 'bn' ? 'গাঢ়' : 'Dark'}</button>
              <button class="${S.theme === 'system' ? 'active' : ''}" onclick="FFApp.setTheme('system')">${L === 'bn' ? 'সিস্টেম' : 'System'}</button>
            </div>
          </div>
          <div class="switch-row">
            <div><div style="font-weight:600;">${L === 'bn' ? 'বাংলা সংখ্যা প্রদর্শন (০১২৩)' : 'Bangla Numerals Display (০১২৩)'}</div><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? 'সকল হিসাব সর্বদা মানক সংখ্যায় সংরক্ষিত' : 'Underlying math stays normalized'}</div></div>
            <button class="switch ${S.bnNumerals ? 'on' : ''}" onclick="FFApp.toggleBnNumerals()" aria-label="Toggle Bangla numerals"></button>
          </div>
          <div class="switch-row">
            <div><div style="font-weight:600;">${L === 'bn' ? 'অ্যাপ লক ও বায়োমেট্রিক নিরাপত্তা' : 'App Lock & Biometric Auth'}</div><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? 'পিন অথবা ফিঙ্গারপ্রিন্ট সুরক্ষা' : 'PIN or device fingerprint unlock'}</div></div>
            <button class="switch ${S.appLock ? 'on' : ''}" onclick="FFApp.toggleAppLock()" aria-label="Toggle app lock"></button>
          </div>
          <div class="switch-row">
            <div><div style="font-weight:600;">${L === 'bn' ? 'সক্রিয় ভূমিকা প্রিভিউ (Role-Based UI)' : 'Active Role Preview (Permission-Aware)'}</div><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? 'কর্মী, মালিক বা ভেটেরিনারি ইন্টারফেস পরীক্ষা করুন' : 'Preview Owner, Worker, Pet Owner or Vet views'}</div></div>
            <select class="select" style="width:auto; min-height:36px;" onchange="FFApp.setRole(this.value)">
              ${['owner', 'manager', 'worker', 'pet_owner', 'vet', 'readonly'].map(r => `<option value="${r}" ${S.role === r ? 'selected' : ''}>${t('role_' + r, L)}</option>`).join('')}
            </select>
          </div>
        </div>

        <div class="panel">
          <h3 style="font-size:15.5px; margin-bottom:12px;">${L === 'bn' ? 'ফার্মফেলো সম্পর্কে ও অনুমোদিত ব্র্যান্ড (Concept 06)' : 'About FarmFelo & Approved Concept 06 Identity'}</h3>
          <div style="padding:18px; background:var(--bg-canvas); border:1px solid var(--border-subtle); border-radius:var(--r-md); margin-bottom:14px;">
            <img src="${logo}" alt="ফার্মফেলো FarmFelo Concept 06" style="height:56px; width:auto; display:block; margin-bottom:10px;">
            <div style="font-size:13px; color:var(--text-secondary);">${t('tagline', L)}</div>
          </div>
          <div style="font-size:12.5px; display:flex; flex-direction:column; gap:6px; color:var(--text-secondary);">
            <div><strong>${L === 'bn' ? 'অনুমোদিত লোগো:' : 'Approved Mark:'}</strong> Concept 06 — Matra Seal (মাত্রা মুদ্রা)</div>
            <div><strong>${L === 'bn' ? 'রঙের সিস্টেম:' : 'Color Direction:'}</strong> Ink & Harvest (কালি ও ফসল) • <code>#1C252C</code> • <code>#3D6B52</code> • <code>#C85D3B</code></div>
            <div><strong>${L === 'bn' ? 'ফন্ট (SIL OFL 1.1):' : 'Typography (SIL OFL 1.1):'}</strong> Hind Siliguri + Noto Sans Bengali + Manrope + Inter + IBM Plex Mono</div>
            <div><strong>${L === 'bn' ? 'মুদ্রা ও একক:' : 'Currency & Units:'}</strong> BDT (৳) • কেজি/গ্রাম • লিটার/মিলি</div>
            <div><strong>${L === 'bn' ? 'প্রোটোটাইপ সংস্করণ:' : 'Stage Status:'}</strong> Stage 2 UI/UX Interactive Prototype (Not Production App)</div>
          </div>
        </div>
      </div>`;
  }

  /* ---------- DESIGN SYSTEM & THEME PREVIEW SCREEN (Section 7 & 8) ---------- */
  function renderDesignSystem(app) {
    const L = app.state.lang;
    const S = app.state;
    const isDark = S.resolvedTheme === 'dark';
    const swatches = [
      ['Primary Ink', isDark ? '#E6ECEF' : '#1C252C', 'var(--brand-ink)'],
      ['Botanical Olive', isDark ? '#6AB88D' : '#3D6B52', 'var(--brand-olive)'],
      ['Poramati Terracotta', isDark ? '#EA8260' : '#C85D3B', 'var(--brand-terracotta)'],
      ['Canvas Surface', isDark ? '#11161A' : '#FAF7F2', 'var(--bg-canvas)'],
      ['Positive', isDark ? '#63C28E' : '#266E49', 'var(--status-positive)'],
      ['Warning', isDark ? '#ECB152' : '#A26210', 'var(--status-warning)'],
      ['Error', isDark ? '#EE7C70' : '#B23D31', 'var(--status-error)'],
      ['Info', isDark ? '#6DB8CE' : '#245D70', 'var(--status-info)']
    ];

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'ডিজাইন সিস্টেম ও থিম প্রিভিউ (Concept 06)' : 'Design System & Live Theme Preview (Concept 06)'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'হালকা ও গাঢ় থিমে সকল মূল কম্পোনেন্ট, ফর্ম স্টেট, ব্যাজ, চার্ট এবং শূন্য/লোডিং/ত্রুটি অবস্থা যাচাই করুন।' : 'Inspect all major UI components, button/form states, badges, charts & empty/loading/error states in Light and Dark mode.'}</div>
        </div>
        <div class="page-actions">
          <div class="segmented">
            <button class="${S.resolvedTheme === 'light' ? 'active' : ''}" onclick="FFApp.setTheme('light')">${L === 'bn' ? 'হালকা থিম' : 'Light Theme'}</button>
            <button class="${S.resolvedTheme === 'dark' ? 'active' : ''}" onclick="FFApp.setTheme('dark')">${L === 'bn' ? 'গাঢ় থিম' : 'Dark Theme'}</button>
          </div>
        </div>
      </div>

      <div class="panel" style="margin-bottom:16px;">
        <div class="panel-header"><div class="panel-title">${L === 'bn' ? '১. অনুমোদিত রঙের টোকেন (Ink & Harvest)' : '1. Approved Color Tokens (Ink & Harvest)'}</div></div>
        <div class="grid-kpi" style="margin-bottom:0; gap:10px;">
          ${swatches.map(([nm, hx, css]) => `
            <div style="border:1px solid var(--border-subtle); border-radius:var(--r-md); padding:8px; background:var(--bg-canvas);">
              <div style="height:40px; border-radius:6px; background:${css}; border:1px solid var(--border-subtle); margin-bottom:6px;"></div>
              <div style="font-size:12px; font-weight:700;">${nm}</div>
              <div class="mono" style="font-size:11px; color:var(--text-muted);">${hx}</div>
            </div>`).join('')}
        </div>
      </div>

      <div class="grid-2">
        <div class="panel">
          <div class="panel-header"><div class="panel-title">${L === 'bn' ? '২. বাটন ও ব্যাজ স্টেট' : '2. Button & Status Badge States'}</div></div>
          <div style="display:flex; gap:8px; flex-wrap:wrap; margin-bottom:14px;">
            <button class="btn btn-primary" onclick="FFApp.toast('Primary action triggered')">${L === 'bn' ? 'প্রাথমিক' : 'Primary'}</button>
            <button class="btn btn-olive">${L === 'bn' ? 'সংরক্ষণ' : 'Olive Action'}</button>
            <button class="btn btn-accent">${L === 'bn' ? 'জরুরি' : 'Accent'}</button>
            <button class="btn btn-secondary">${L === 'bn' ? 'গৌণ' : 'Secondary'}</button>
            <button class="btn btn-ghost">${L === 'bn' ? 'টেক্সট' : 'Text'}</button>
            <button class="btn btn-primary" disabled>${L === 'bn' ? 'নিষ্ক্রিয়' : 'Disabled'}</button>
          </div>
          <div style="display:flex; gap:7px; flex-wrap:wrap;">
            <span class="badge badge-positive">${I('check', 12)} ${L === 'bn' ? 'সুস্থ / অনুমোদিত' : 'Healthy / Approved'}</span>
            <span class="badge badge-warning">${I('alert', 12)} ${L === 'bn' ? 'কম মজুত / পর্যবেক্ষণ' : 'Warning / Due'}</span>
            <span class="badge badge-error">${I('alert', 12)} ${L === 'bn' ? 'মেয়াদ আসন্ন / ত্রুটি' : 'Critical / Error'}</span>
            <span class="badge badge-info">${I('info', 12)} ${L === 'bn' ? 'তথ্য / অফলাইন' : 'Info / Offline'}</span>
            <span class="badge badge-vet">${I('vet', 12)} ${L === 'bn' ? 'চিকিৎসক-নথিভুক্ত' : 'Vet-Authored'}</span>
            <span class="badge badge-owner">${I('pet', 12)} ${L === 'bn' ? 'মালিক-প্রদত্ত' : 'Owner-Reported'}</span>
          </div>
        </div>

        <div class="panel">
          <div class="panel-header"><div class="panel-title">${L === 'bn' ? '৩. ফর্ম ইনপুট স্টেট (বৈধ / অবৈধ)' : '3. Form States (Default, Valid, Invalid)'}</div></div>
          <div class="grid-form">
            <div class="field"><label>${L === 'bn' ? 'বৈধ ইনপুট' : 'Valid Input'}</label><input class="input valid" value="${L === 'bn' ? 'COW-001 (লক্ষ্মী)' : 'COW-001 (Lakshmi)'}"><span class="field-hint">${L === 'bn' ? 'সঠিক ট্যাগ বিন্যাস' : 'Valid ear tag format'}</span></div>
            <div class="field"><label>${L === 'bn' ? 'ত্রুটিপূর্ণ ইনপুট' : 'Invalid Input'}</label><input class="input invalid" value="-45"><span class="field-error">${L === 'bn' ? 'ওজন অবশ্যই শূন্যের বেশি হতে হবে।' : 'Weight must be greater than zero.'}</span></div>
          </div>
        </div>
      </div>

      <div class="grid-3">
        <div class="state-box">
          <div class="state-icon">${I('inventory', 22)}</div>
          <h4 style="font-size:14.5px;">${L === 'bn' ? 'খালি অবস্থা (Empty State)' : 'Empty State'}</h4>
          <p style="font-size:12.5px; color:var(--text-secondary); margin:0;">${L === 'bn' ? 'এখনো কোনো খাদ্য মজুত যোগ করা হয়নি।' : 'No feed records added yet.'}</p>
          <button class="btn btn-primary btn-sm" onclick="FFApp.openModal('purchaseStock')">${I('plus', 14)} ${L === 'bn' ? 'প্রথম আইটেম যোগ করুন' : 'Add First Item'}</button>
        </div>
        <div class="panel" style="display:flex; flex-direction:column; gap:10px; justify-content:center;">
          <h4 style="font-size:14px;">${L === 'bn' ? 'লোডিং অবস্থা (Loading Skeleton)' : 'Loading Skeleton State'}</h4>
          <div class="skeleton" style="height:16px; width:65%;"></div>
          <div class="skeleton" style="height:12px; width:92%;"></div>
          <div class="skeleton" style="height:36px; width:100%;"></div>
        </div>
        <div class="callout error" style="margin-bottom:0; flex-direction:column; align-items:flex-start;">
          <div style="display:flex; gap:8px; align-items:center;">${I('alert', 18)} <strong>${L === 'bn' ? 'ত্রুটি অবস্থা (Safe Error State)' : 'Safe Error State'}</strong></div>
          <p style="margin:4px 0 8px; font-size:12.5px;">${L === 'bn' ? 'ব্যাকআপ ফাইলটি ক্ষতিগ্রস্ত বা পাসওয়ার্ড ভুল—বর্তমান ডেটা সম্পূর্ণ নিরাপদ আছে।' : 'Backup file corrupted or wrong password — your current local data remains untouched.'}</p>
          <button class="btn btn-secondary btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'পুনরায় চেষ্টা শুরু হয়েছে' : 'Retry triggered'}')">${L === 'bn' ? 'পুনরায় চেষ্টা করুন' : 'Try Again'}</button>
        </div>
      </div>`;
  }

  /* ---------- ANDROID "MORE" DESTINATION SCREEN ---------- */
  function renderMoreMenu(app) {
    const L = app.state.lang;
    const tiles = [
      ['poultry', 'poultry', 'nav_poultry'],
      ['pets', 'pet', 'nav_pets'],
      ['vet', 'vet', 'nav_vet'],
      ['inventory', 'inventory', 'nav_inventory'],
      ['sales', 'sales', 'nav_sales'],
      ['finance', 'finance', 'nav_finance'],
      ['farms', 'farm', 'nav_farms'],
      ['employees', 'employees', 'nav_employees'],
      ['reports', 'reports', 'nav_reports'],
      ['library', 'library', 'nav_library'],
      ['backup', 'backup', 'nav_backup'],
      ['settings', 'settings', 'nav_settings'],
      ['design-system', 'palette', 'nav_design_system'],
      ['onboarding', 'play', 'nav_onboarding']
    ];
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'আরও মডিউল ও ব্যবস্থা' : 'More Modules & Tools'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'খামার ব্যবসা, পোল্ট্রি, পোষা প্রাণী, ভেটেরিনারি ও ব্যাকআপ সহজে অ্যাক্সেস করুন।' : 'Organized quick access to poultry, pets, vet desk, business, library & backups.'}</div>
        </div>
      </div>
      <div class="more-grid">
        ${tiles.map(([route, icon, key]) => `
          <button class="more-tile" onclick="FFApp.navigate('${route}')">
            <span class="kpi-icon" style="width:38px;height:38px;">${I(icon, 19)}</span>
            <span>${t(key, L)}</span>
          </button>`).join('')}
      </div>`;
  }

  return { renderOperations, renderInventory, renderSales, renderFinance, renderEmployees, renderReports, renderBackup, renderSettings, renderDesignSystem, renderMoreMenu };
})();
