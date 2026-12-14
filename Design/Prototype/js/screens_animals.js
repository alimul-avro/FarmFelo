/* ============================================================================
   FarmFelo (ফার্মফেলো) — Modules E (Poultry), F (Pets), G (Vet Desk), H (Knowledge Library)
   ============================================================================ */
window.FFScreensAnimals = (function () {
  const I = window.FFIcons.get;
  const { t, num, bdt, txtNum } = window.FFi18n;

  /* ---------- MODULE E: POULTRY MANAGEMENT ---------- */
  function renderPoultry(app) {
    const L = app.state.lang;
    const S = app.state;
    const f = S.poultryFilter || 'all';
    const batches = app.data.poultryBatches.filter(b => f === 'all' || b.type === f);

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'পোল্ট্রি ও ব্যাচ ব্যবস্থাপনা' : 'Poultry & Flock Batch Management'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'ব্রয়লার, লেয়ার, সোনালি, দেশি মুরগি ও হাঁসের ব্যাচভিত্তিক খাদ্য, মৃত্যুহার, FCR ও লাভ-ক্ষতি।' : 'Batch workflows tailored for Broiler, Layer, Sonali & Native flocks — FCR, egg rate & profitability.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('createBatch')">${I('plus', 16)} ${t('newBatch', L)}</button>
        </div>
      </div>

      <div class="table-toolbar">
        <div class="chip-row">
          ${[
            ['all', 'সব ব্যাচ', 'All Batches'],
            ['broiler', 'ব্রয়লার', 'Broiler'],
            ['layer', 'লেয়ার (ডিম)', 'Layer (Eggs)'],
            ['sonali', 'সোনালি', 'Sonali']
          ].map(([id, bn, en]) => `<button class="chip ${f === id ? 'active' : ''}" onclick="FFApp.setPoultryFilter('${id}')">${L === 'bn' ? bn : en}</button>`).join('')}
        </div>
      </div>

      <div class="grid-3">
        ${batches.map(b => {
          const totalCost = b.costBreakdown.chicks + b.costBreakdown.feed + b.costBreakdown.medicine + b.costBreakdown.litterUtility;
          const estProfit = b.estRevenue - totalCost;
          const mortPct = ((b.mortalityTotal / b.initialCount) * 100).toFixed(2);
          return `
            <div class="panel" style="cursor:pointer; display:flex; flex-direction:column; gap:10px;" onclick="FFApp.openBatchDetail('${b.id}')">
              <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:8px;">
                <div>
                  <span class="mono" style="font-size:12px; color:var(--brand-olive); font-weight:700;">${b.id}</span>
                  <h3 style="font-size:16.5px; margin-top:2px;">${L === 'bn' ? `${b.typeBn} — ${b.breedBn}` : `${b.typeEn} — ${b.breedEn}`}</h3>
                  <div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? b.shedBn : b.shedEn}</div>
                </div>
                <span class="badge ${b.type === 'layer' ? 'badge-info' : 'badge-positive'}">${L === 'bn' ? b.statusBn : b.statusEn}</span>
              </div>
              <div style="display:grid; grid-template-columns:1fr 1fr; gap:8px; padding:10px; background:var(--bg-canvas); border-radius:var(--r-md); font-size:12.5px;">
                <div><div style="color:var(--text-muted);">${L === 'bn' ? 'জীবিত পাখি' : 'Live Birds'}</div><strong class="mono">${num(b.currentCount, S)} / ${num(b.initialCount, S)}</strong></div>
                <div><div style="color:var(--text-muted);">${L === 'bn' ? 'মৃত্যুহার' : 'Mortality'}</div><strong class="mono">${txtNum(mortPct, S)}% (${num(b.mortalityTotal, S)})</strong></div>
                <div><div style="color:var(--text-muted);">${b.eggRatePct ? (L === 'bn' ? 'ডিম উৎপাদন হার' : 'Laying Rate') : (L === 'bn' ? 'গড় ওজন ও FCR' : 'Avg Wt & FCR')}</div>
                  <strong class="mono">${b.eggRatePct ? txtNum(b.eggRatePct, S) + '%' : `${num(b.avgWeightG, S)}g • FCR ${txtNum(b.fcr, S)}`}</strong>
                </div>
                <div><div style="color:var(--text-muted);">${L === 'bn' ? 'আনুমানিক উদ্বৃত্ত' : 'Est. Surplus'}</div><strong class="mono" style="color:var(--status-positive);">${bdt(estProfit, S)}</strong></div>
              </div>
              <div style="display:flex; justify-content:space-between; align-items:center; padding-top:4px;">
                <span style="font-size:12px; color:var(--text-muted);">${L === 'bn' ? `মোট খাদ্য: ${num(b.feedUsedKg, S)} কেজি` : `Feed used: ${num(b.feedUsedKg, S)} kg`}</span>
                <button class="btn btn-secondary btn-sm" onclick="event.stopPropagation(); FFApp.openBatchDetail('${b.id}')">${L === 'bn' ? 'ব্যাচ পরিচালনা' : 'Manage Batch'}</button>
              </div>
            </div>`;
        }).join('')}
      </div>`;
  }

  function renderBatchDetailPanel(app, batchId) {
    const L = app.state.lang;
    const S = app.state;
    const b = app.data.poultryBatches.find(x => x.id === batchId);
    if (!b) return '';
    const totalCost = b.costBreakdown.chicks + b.costBreakdown.feed + b.costBreakdown.medicine + b.costBreakdown.litterUtility;
    const profit = b.estRevenue - totalCost;
    const pts = b.growthSamples.map(g => ({ label: txtNum(g.day, S), v: g.g, ref: g.ref }));

    return `
      <div style="padding:16px 18px; border-bottom:1px solid var(--border-subtle); display:flex; justify-content:space-between; align-items:flex-start;">
        <div>
          <span class="mono" style="font-size:12px; color:var(--brand-olive); font-weight:700;">${b.id}</span>
          <h3 style="font-size:17.5px; margin-top:2px;">${L === 'bn' ? `${b.typeBn} (${b.breedBn})` : `${b.typeEn} (${b.breedEn})`}</h3>
          <div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? b.statusBn : b.statusEn} • ${L === 'bn' ? b.shedBn : b.shedEn}</div>
        </div>
        <button class="icon-btn" onclick="FFApp.closeDetailPanel()">${I('close', 16)}</button>
      </div>
      <div style="padding:14px 18px 24px; display:flex; flex-direction:column; gap:14px;">
        <div class="callout info" style="margin-bottom:0; font-size:12px;">
          ${I('info', 16)}
          <div class="callout-body">${L === 'bn' ? 'নমুনা ওজন ও FCR শুধুমাত্র প্রোটোটাইপ দৃষ্টান্ত—নিশ্চিত ফলাফল নির্দেশক নয়।' : 'Sample weight & FCR curve shown for UX review — illustrative metrics, not performance guarantees.'}</div>
        </div>
        <div>
          <h4 style="font-size:13px; margin-bottom:6px;">${b.eggRatePct ? (L === 'bn' ? 'সাপ্তাহিক ডিম উৎপাদন হার (%)' : 'Weekly Egg Laying Rate (%)') : (L === 'bn' ? 'ওজন বৃদ্ধি বনাম আদর্শ নমুনা (গ্রাম)' : 'Weight Sampling Curve (grams)')}</h4>
          ${window.FFCharts.lineTrendChart(pts, { color: 'var(--chart-1)', fmt: v => num(v, S) })}
        </div>
        <form onsubmit="FFApp.logPoultryDaily(event, '${b.id}')" class="panel" style="padding:12px; background:var(--bg-canvas);">
          <div style="font-weight:700; font-size:13px; margin-bottom:8px;">${L === 'bn' ? 'আজকের খাদ্য ও মৃত্যু লিপিবদ্ধ করুন' : 'Log Today Feed & Mortality'}</div>
          <div class="grid-2" style="gap:8px; margin-bottom:8px;">
            <input class="input mono" name="feedKg" type="number" placeholder="${L === 'bn' ? 'খাদ্য (কেজি)' : 'Feed (kg)'}" required>
            <input class="input mono" name="dead" type="number" min="0" value="0" placeholder="${L === 'bn' ? 'মৃত্যু সংখ্যা' : 'Mortality'}">
          </div>
          <button class="btn btn-olive btn-sm" style="width:100%;" type="submit">${L === 'bn' ? 'দৈনিক রেকর্ড সংরক্ষণ করুন' : 'Save Daily Flock Log'}</button>
        </form>
        <div>
          <h4 style="font-size:13px; margin-bottom:8px;">${L === 'bn' ? 'ব্যয় বিশ্লেষণ ও ব্যাচ মুনাফা' : 'Cost Breakdown & Batch Profitability'}</h4>
          <div style="font-size:12.5px; display:flex; flex-direction:column; gap:5px;">
            <div style="display:flex; justify-content:space-between;"><span>${L === 'bn' ? 'বাচ্চা ক্রয়' : 'Day-Old Chicks'}</span><span class="mono">${bdt(b.costBreakdown.chicks, S)}</span></div>
            <div style="display:flex; justify-content:space-between;"><span>${L === 'bn' ? 'মোট খাদ্য ব্যয়' : 'Total Feed Cost'}</span><span class="mono">${bdt(b.costBreakdown.feed, S)}</span></div>
            <div style="display:flex; justify-content:space-between;"><span>${L === 'bn' ? 'টিকা ও ঔষধ' : 'Vaccines & Medicine'}</span><span class="mono">${bdt(b.costBreakdown.medicine, S)}</span></div>
            <div style="display:flex; justify-content:space-between;"><span>${L === 'bn' ? 'লিটার ও বিদ্যুৎ' : 'Litter & Utilities'}</span><span class="mono">${bdt(b.costBreakdown.litterUtility, S)}</span></div>
            <div style="display:flex; justify-content:space-between; padding-top:6px; border-top:1px solid var(--border-subtle); font-weight:700;"><span>${L === 'bn' ? 'মোট ব্যয়' : 'Total Cost'}</span><span class="mono">${bdt(totalCost, S)}</span></div>
            <div style="display:flex; justify-content:space-between; font-weight:700; color:var(--status-positive);"><span>${L === 'bn' ? 'আনুমানিক নিট মুনাফা' : 'Projected Net Profit'}</span><span class="mono">${bdt(profit, S)}</span></div>
          </div>
        </div>
        <div style="display:flex; gap:8px; flex-wrap:wrap;">
          <button class="btn btn-secondary btn-sm" style="flex:1;" onclick="FFApp.openModal('reportPreview')">${L === 'bn' ? 'ব্যাচ প্রতিবেদন' : 'Batch Report'}</button>
          <button class="btn btn-accent btn-sm" style="flex:1;" onclick="FFApp.toast('${L === 'bn' ? 'ব্যাচ সমাপ্তি ও হিসাব মিলানো ধাপ খোলা হয়েছে' : 'Opened batch closing summary'}')">${L === 'bn' ? 'ব্যাচ সমাপ্ত করুন' : 'Close Batch'}</button>
        </div>
      </div>`;
  }

  /* ---------- MODULE F: PET MANAGEMENT ---------- */
  function renderPets(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'পোষা প্রাণী ও স্বাস্থ্য কার্ড' : 'Companion Pets & Health Cards'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'একই মালিকের একাধিক কুকুর ও বিড়ালের টিকা, অ্যালার্জি, সার্জারি ও চিকিৎসক ভিজিট।' : 'Multi-pet households (dogs & cats) — clear separation of Owner Notes vs Veterinarian Records.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-primary" onclick="FFApp.openModal('registerPet')">${I('plus', 16)} ${t('registerPet', L)}</button>
        </div>
      </div>

      <div class="grid-2-asym">
        <div>
          <h3 style="font-size:14.5px; margin-bottom:10px;">${L === 'bn' ? 'নিবন্ধিত পোষা প্রাণী' : 'Registered Companion Animals'}</h3>
          <div style="display:flex; flex-direction:column; gap:12px;">
            ${app.data.pets.map(pt => `
              <div class="panel" style="cursor:pointer;" onclick="FFApp.openPetDetail('${pt.id}')">
                <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:10px; flex-wrap:wrap;">
                  <div>
                    <span class="mono" style="font-size:11.5px; color:var(--status-info); font-weight:700;">${pt.id}</span>
                    <h3 style="font-size:17px; margin-top:2px;">${L === 'bn' ? `${pt.nameBn} — ${pt.speciesBn}` : `${pt.nameEn} — ${pt.speciesEn}`}</h3>
                    <div style="font-size:12.5px; color:var(--text-secondary);">${L === 'bn' ? `মালিক: ${pt.ownerBn} • বয়স: ${pt.ageBn} • ওজন: ${num(pt.weightKg, S)} কেজি` : `Owner: ${pt.ownerEn} • Age: ${pt.ageEn} • Weight: ${num(pt.weightKg, S)} kg`}</div>
                  </div>
                  <div style="display:flex; gap:6px; flex-wrap:wrap;">
                    ${pt.allergies.length ? `<span class="badge badge-warning">${I('alert', 12)} ${L === 'bn' ? 'অ্যালার্জি নথিভুক্ত' : 'Allergy Flag'}</span>` : ''}
                    <button class="btn btn-secondary btn-sm" onclick="event.stopPropagation(); FFApp.openPetDetail('${pt.id}')">${L === 'bn' ? 'স্বাস্থ্য কার্ড' : 'Health Card'}</button>
                  </div>
                </div>
              </div>`).join('')}
          </div>
        </div>

        <div class="panel">
          <div class="panel-header"><div class="panel-title">${L === 'bn' ? 'পোষা প্রাণীর মালিকগণ' : 'Pet Owners (Multi-Pet)'}</div></div>
          <div style="display:flex; flex-direction:column; gap:10px;">
            ${app.data.petOwners.map(o => `
              <div style="padding:11px 12px; border:1px solid var(--border-subtle); border-radius:var(--r-md); background:var(--bg-canvas);">
                <div style="display:flex; justify-content:space-between; font-weight:700;">
                  <span>${L === 'bn' ? o.nameBn : o.nameEn}</span>
                  <span class="badge badge-info">${num(o.petCount, S)} ${L === 'bn' ? 'টি প্রাণী' : 'pets'}</span>
                </div>
                <div style="font-size:12px; color:var(--text-secondary); margin-top:3px;">${L === 'bn' ? o.areaBn : o.areaEn} • <span class="mono">${txtNum(o.phone, S)}</span></div>
              </div>`).join('')}
          </div>
        </div>
      </div>`;
  }

  function renderPetDetailPanel(app, petId) {
    const L = app.state.lang;
    const S = app.state;
    const pt = app.data.pets.find(x => x.id === petId);
    if (!pt) return '';
    return `
      <div style="padding:16px 18px; border-bottom:1px solid var(--border-subtle); display:flex; justify-content:space-between; align-items:flex-start;">
        <div>
          <span class="mono" style="font-size:12px; color:var(--status-info); font-weight:700;">${pt.id} • ${L === 'bn' ? 'ডিজিটাল পেট হেলথ কার্ড' : 'Pet Health Card'}</span>
          <h3 style="font-size:18px; margin-top:2px;">${L === 'bn' ? pt.nameBn : pt.nameEn}</h3>
          <div style="font-size:12.5px; color:var(--text-secondary);">${L === 'bn' ? `${pt.speciesBn} • মালিক: ${pt.ownerBn}` : `${pt.speciesEn} • Owner: ${pt.ownerEn}`}</div>
        </div>
        <button class="icon-btn" onclick="FFApp.closeDetailPanel()">${I('close', 16)}</button>
      </div>
      <div style="padding:14px 18px 24px; display:flex; flex-direction:column; gap:14px;">
        <div style="display:flex; gap:6px; flex-wrap:wrap;">
          <span class="badge badge-vet">${I('vet', 12)} ${L === 'bn' ? 'চিকিৎসক-নথিভুক্ত' : 'Vet-Authored'}</span>
          <span class="badge badge-owner">${I('pet', 12)} ${L === 'bn' ? 'মালিক-প্রদত্ত' : 'Owner-Reported'}</span>
        </div>
        ${pt.allergies.length ? `
          <div class="callout warning" style="margin-bottom:0;">
            ${I('alert', 17)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'নথিভুক্ত অ্যালার্জি' : 'Recorded Allergies'}</div>
              ${pt.allergies.map(al => `${L === 'bn' ? al.itemBn : al.itemEn}`).join(', ')}
            </div>
          </div>` : ''}
        <div>
          <h4 style="font-size:13px; margin-bottom:8px;">${L === 'bn' ? 'টিকার ইতিহাস (চিকিৎসক-নথিভুক্ত)' : 'Vaccinations (Vet-Verified)'}</h4>
          ${pt.vaccines.map(v => `
            <div style="padding:10px 12px; border:1px solid var(--border-subtle); border-radius:var(--r-md); margin-bottom:8px;">
              <div style="display:flex; justify-content:space-between; gap:6px;">
                <strong style="font-size:13px;">${L === 'bn' ? v.nameBn : v.nameEn}</strong>
                <span class="badge badge-vet">${L === 'bn' ? 'ভেট' : 'Vet'}</span>
              </div>
              <div style="font-size:12px; color:var(--text-secondary); margin-top:3px;">${txtNum(v.date, S)} • ${L === 'bn' ? `পরবর্তী: ${txtNum(v.nextDue, S)}` : `Next: ${v.nextDue}`}</div>
            </div>`).join('')}
        </div>
        <div>
          <h4 style="font-size:13px; margin-bottom:8px;">${L === 'bn' ? 'স্বাস্থ্য টাইমলাইন (উৎস পৃথকীকরণসহ)' : 'Health Timeline (Source Attribution)'}</h4>
          <div class="timeline">
            ${pt.timeline.map(tl => `
              <div class="tl-item">
                <span class="tl-dot ${tl.source === 'owner' ? 'accent' : 'info'}"></span>
                <div class="tl-date">${txtNum(tl.date, S)} • <span class="badge ${tl.source === 'vet' ? 'badge-vet' : 'badge-owner'}" style="padding:0 6px; font-size:10px;">${tl.source === 'vet' ? (L === 'bn' ? 'চিকিৎসক' : 'Vet') : (L === 'bn' ? 'মালিক' : 'Owner')}</span></div>
                <div class="tl-title">${L === 'bn' ? tl.titleBn : tl.titleEn}</div>
              </div>`).join('')}
          </div>
        </div>
        <button class="btn btn-secondary btn-sm" onclick="FFApp.openModal('reportPreview')">${I('download', 15)} ${L === 'bn' ? 'পেট হেলথ কার্ড PDF দেখুন' : 'Preview Pet Health Card PDF'}</button>
      </div>`;
  }

  /* ---------- MODULE G: VETERINARY DESK ---------- */
  function renderVetDesk(app) {
    const L = app.state.lang;
    const S = app.state;
    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'ভেটেরিনারি ডেস্ক (ক্লিনিক্যাল কর্মক্ষেত্র)' : 'Veterinary Desk — Clinical Workspace'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'রোগীর ক্লিনিক্যাল কেস, SOAP নোট, ল্যাব ফলাফল, চিকিৎসক-প্রণীত ব্যবস্থাপনা ও ফলো-আপ।' : 'Clinical case records, SOAP notes, differentials, lab entries & veterinarian-authored care.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn btn-secondary btn-sm" onclick="FFApp.navigate('library')">${I('library', 15)} ${t('nav_library', L)}</button>
          <button class="btn btn-primary" onclick="FFApp.openModal('newVetCase')">${I('plus', 16)} ${t('newCase', L)}</button>
        </div>
      </div>

      <div class="callout info">
        ${I('shield', 18)}
        <div class="callout-body">
          <div class="callout-title">${L === 'bn' ? 'ক্লিনিক্যাল দায়িত্বশীলতা নীতি (AI রোগনির্ণয় নয়)' : 'Clinical Governance Notice (No Automated AI Diagnosis)'}</div>
          ${L === 'bn'
            ? 'ফার্মফেলোতে রোগনির্ণয় ও চিকিৎসাপত্র সর্বদা নিবন্ধিত ভেটেরিনারি চিকিৎসকের নিজস্ব সিদ্ধান্ত ও স্বাক্ষরে নথিভুক্ত হয়। মালিক-প্রদত্ত উপসর্গ, ক্লিনিক্যাল পর্যবেক্ষণ ও চিকিৎসকের সিদ্ধান্ত সর্বদা আলাদা লেবেলে প্রদর্শিত হয়।'
            : 'Diagnoses and prescriptions are strictly authored by registered veterinarians. Owner-reported complaints, clinical observations, and clinician decisions are always visually separated.'}
        </div>
      </div>

      <div class="grid-kpi">
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'সক্রিয় ক্লিনিক্যাল কেস' : 'Active Clinical Cases'}</span><span class="kpi-icon info">${I('vet', 16)}</span></div><div class="kpi-value">${num(app.data.vetCases.length, S)}</div><div class="kpi-meta">${L === 'bn' ? '১টি ফলো-আপ নির্ধারিত' : '1 follow-up due'}</div></div>
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'নিবন্ধিত রোগী (খামার + পেট)' : 'Patients (Farm + Pet)'}</span><span class="kpi-icon">${I('livestock', 16)}</span></div><div class="kpi-value">${num(app.data.livestock.length + app.data.pets.length, S)}</div><div class="kpi-meta">${L === 'bn' ? 'অনুমোদিত রেকর্ড অ্যাক্সেস' : 'Authorized records only'}</div></div>
        <div class="kpi-card"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'আসন্ন ফলো-আপ' : 'Scheduled Follow-Ups'}</span><span class="kpi-icon accent">${I('bell', 16)}</span></div><div class="kpi-value">${num(2, S)}</div><div class="kpi-meta">${L === 'bn' ? '২৭ ও ২৯ নভেম্বর' : '27 & 29 Nov'}</div></div>
        <div class="kpi-card" onclick="FFApp.navigate('library')"><div class="kpi-top"><span class="kpi-label">${L === 'bn' ? 'অফলাইন রেফারেন্স' : 'Offline References'}</span><span class="kpi-icon">${I('library', 16)}</span></div><div class="kpi-value">${num(app.data.knowledgeLibrary.length, S)}</div><div class="kpi-meta">${L === 'bn' ? 'ইন্টারনেট ছাড়াই অনুসন্ধানযোগ্য' : 'Searchable offline'}</div></div>
      </div>

      <div class="responsive-table">
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>${L === 'bn' ? 'কেস আইডি' : 'Case ID'}</th>
                <th>${L === 'bn' ? 'রোগী ও ক্লায়েন্ট' : 'Patient & Client'}</th>
                <th>${L === 'bn' ? 'তারিখ' : 'Date'}</th>
                <th>${L === 'bn' ? 'দায়িত্বপ্রাপ্ত চিকিৎসক' : 'Attending Veterinarian'}</th>
                <th>${L === 'bn' ? 'অবস্থা' : 'Status'}</th>
                <th>${L === 'bn' ? 'SOAP ও ব্যবস্থাপত্র' : 'SOAP & Record'}</th>
              </tr>
            </thead>
            <tbody>
              ${app.data.vetCases.map(vc => `
                <tr onclick="FFApp.openVetCaseDetail('${vc.id}')" style="cursor:pointer;">
                  <td><strong class="mono">${vc.id}</strong></td>
                  <td><strong>${L === 'bn' ? vc.patientNameBn : vc.patientNameEn}</strong><div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? vc.clientBn : vc.clientEn}</div></td>
                  <td class="mono">${txtNum(vc.date, S)}</td>
                  <td style="font-size:12.5px;">${L === 'bn' ? vc.vetBn : vc.vetEn}</td>
                  <td><span class="badge ${vc.status === 'open' ? 'badge-warning' : 'badge-positive'}">${L === 'bn' ? vc.statusBn : vc.statusEn}</span></td>
                  <td><button class="btn btn-secondary btn-sm" onclick="event.stopPropagation(); FFApp.openVetCaseDetail('${vc.id}')">${L === 'bn' ? 'SOAP নোট দেখুন' : 'Open SOAP'}</button></td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
        <div class="mobile-record-list">
          ${app.data.vetCases.map(vc => `
            <div class="mobile-record-item" onclick="FFApp.openVetCaseDetail('${vc.id}')">
              <div class="mri-top">
                <div><div class="mri-title mono">${vc.id}</div><div class="mri-sub">${L === 'bn' ? vc.patientNameBn : vc.patientNameEn}</div></div>
                <span class="badge ${vc.status === 'open' ? 'badge-warning' : 'badge-positive'}">${L === 'bn' ? vc.statusBn : vc.statusEn}</span>
              </div>
              <div class="mri-meta"><span>${L === 'bn' ? vc.vetBn : vc.vetEn}</span><span>${txtNum(vc.date, S)}</span></div>
            </div>`).join('')}
        </div>
      </div>`;
  }

  function renderVetCaseDetailPanel(app, caseId) {
    const L = app.state.lang;
    const S = app.state;
    const vc = app.data.vetCases.find(x => x.id === caseId);
    if (!vc) return '';
    return `
      <div style="padding:16px 18px; border-bottom:1px solid var(--border-subtle); display:flex; justify-content:space-between; align-items:flex-start;">
        <div>
          <span class="mono" style="font-size:12px; color:var(--brand-terracotta); font-weight:700;">${vc.id} • SOAP Clinical Record</span>
          <h3 style="font-size:17px; margin-top:2px;">${L === 'bn' ? vc.patientNameBn : vc.patientNameEn}</h3>
          <div style="font-size:12px; color:var(--text-secondary);">${L === 'bn' ? vc.vetBn : vc.vetEn}</div>
        </div>
        <button class="icon-btn" onclick="FFApp.closeDetailPanel()">${I('close', 16)}</button>
      </div>
      <div style="padding:14px 18px 24px; display:flex; flex-direction:column; gap:12px; font-size:13px;">
        <div style="padding:11px 13px; border:1px solid var(--status-warning-border); background:var(--status-warning-bg); border-radius:var(--r-md);">
          <span class="badge badge-owner" style="margin-bottom:5px;">S — ${L === 'bn' ? 'মালিক-প্রদত্ত উপসর্গ (Owner-Reported)' : 'Subjective (Owner-Reported)'}</span>
          <div style="color:var(--text-primary);">${L === 'bn' ? vc.ownerComplaintBn : vc.ownerComplaintEn}</div>
        </div>
        <div style="padding:11px 13px; border:1px solid var(--border-subtle); background:var(--bg-canvas); border-radius:var(--r-md);">
          <span class="badge badge-info" style="margin-bottom:5px;">O — ${L === 'bn' ? 'ক্লিনিক্যাল পর্যবেক্ষণ ও ল্যাব' : 'Objective Clinical Findings & Lab'}</span>
          <div>${L === 'bn' ? vc.clinicalFindingsBn : vc.clinicalFindingsEn}</div>
          <div style="margin-top:6px; padding-top:6px; border-top:1px dashed var(--border-subtle); font-size:12px;"><strong>${L === 'bn' ? 'ল্যাব:' : 'Lab:'}</strong> ${L === 'bn' ? vc.labResultBn : vc.labResultEn}</div>
        </div>
        <div style="padding:11px 13px; border:1px solid var(--border-subtle); background:var(--bg-canvas); border-radius:var(--r-md);">
          <span class="badge badge-vet" style="margin-bottom:5px;">A — ${L === 'bn' ? 'সম্ভাব্য ও নিশ্চিত রোগনির্ণয় (চিকিৎসক)' : 'Assessment & Diagnosis (Vet-Authored)'}</span>
          <div style="font-size:12px; color:var(--text-secondary); margin-bottom:5px;"><strong>${L === 'bn' ? 'সম্ভাব্য তালিকা:' : 'Differentials:'}</strong> ${(L === 'bn' ? vc.differentialsBn : vc.differentialsEn).join(' • ')}</div>
          <div><strong>${L === 'bn' ? 'নিশ্চিত সিদ্ধান্ত:' : 'Confirmed:'}</strong> ${L === 'bn' ? vc.confirmedDiagnosisBn : vc.confirmedDiagnosisEn}</div>
        </div>
        <div style="padding:11px 13px; border:1px solid var(--status-positive-border); background:var(--status-positive-bg); border-radius:var(--r-md);">
          <span class="badge badge-positive" style="margin-bottom:5px;">P — ${L === 'bn' ? 'চিকিৎসক-প্রণীত পরিকল্পনা ও ফলো-আপ' : 'Plan (Veterinarian-Authored) & Follow-Up'}</span>
          <div style="color:var(--text-primary);">${L === 'bn' ? vc.treatmentPlanBn : vc.treatmentPlanEn}</div>
          <div style="margin-top:6px; font-weight:700; font-size:12px;">${L === 'bn' ? `পরবর্তী ফলো-আপ: ${txtNum(vc.followUpDate, S)}` : `Follow-up scheduled: ${vc.followUpDate}`}</div>
        </div>
        <button class="btn btn-primary btn-sm" onclick="FFApp.openModal('reportPreview')">${I('download', 15)} ${L === 'bn' ? 'পরামর্শ প্রতিবেদন / প্রিন্ট প্রিভিউ' : 'Consultation Report Preview'}</button>
      </div>`;
  }

  /* ---------- MODULE H: VETERINARY KNOWLEDGE LIBRARY ---------- */
  function renderLibrary(app) {
    const L = app.state.lang;
    const S = app.state;
    const sp = S.libSpecies || 'all';
    const q = (S.libSearch || '').toLowerCase();
    const refs = app.data.knowledgeLibrary.filter(r => {
      if (sp !== 'all' && r.species !== sp) return false;
      if (!q) return true;
      return (r.titleBn + r.titleEn + r.topicBn + r.topicEn + r.summaryBn + r.summaryEn + r.speciesBn).toLowerCase().includes(q);
    });

    const revBadge = (r) => {
      if (r.reviewStatus === 'approved') return `<span class="badge badge-positive">${I('shield', 12)} ${L === 'bn' ? r.reviewStatusBn : r.reviewStatusEn}</span>`;
      if (r.reviewStatus === 'unreviewed') return `<span class="badge badge-warning">${I('alert', 12)} ${L === 'bn' ? r.reviewStatusBn : r.reviewStatusEn}</span>`;
      return `<span class="badge badge-error">${I('info', 12)} ${L === 'bn' ? r.reviewStatusBn : r.reviewStatusEn}</span>`;
    };

    return `
      <div class="page-header">
        <div>
          <h1 class="page-title">${L === 'bn' ? 'ভেটেরিনারি তথ্যভান্ডার (অফলাইন লাইব্রেরি)' : 'Veterinary Knowledge Library (Offline-First)'}</h1>
          <div class="page-subtitle">${L === 'bn' ? 'ইন্টারনেট ছাড়াই বাংলা ও ইংরেজিতে উৎস-উল্লেখিত ও পর্যালোচিত রেফারেন্স অনুসন্ধান করুন।' : 'Search attributed, versioned clinical references offline in Bangla or English.'}</div>
        </div>
        <div class="page-actions">
          <button class="btn ${S.offlineMode ? 'btn-accent' : 'btn-secondary'} btn-sm" onclick="FFApp.toggleOfflineMode()">
            ${I(S.offlineMode ? 'wifiOff' : 'wifi', 15)} ${S.offlineMode ? (L === 'bn' ? 'অফলাইন চালু আছে' : 'Airplane Mode ON') : (L === 'bn' ? 'অফলাইন পরীক্ষা করুন' : 'Test Airplane Mode')}
          </button>
          <button class="btn btn-secondary btn-sm" onclick="FFApp.toast('${L === 'bn' ? 'স্থানীয় রেফারেন্স প্যাক আমদানির ডায়ালগ খোলা হয়েছে' : 'Opened local reference pack import dialog'}')">${I('upload', 15)} ${L === 'bn' ? 'নথি আমদানি' : 'Import Reference'}</button>
        </div>
      </div>

      <div class="table-toolbar">
        <input class="input" style="max-width:360px; min-height:38px;" placeholder="${L === 'bn' ? 'বাংলা বা ইংরেজিতে খুঁজুন (যেমন: খুরারোগ, FMD, Rabies)...' : 'Search in Bangla or English (e.g., FMD, Ranikhet, Rabies)...'}" value="${S.libSearch || ''}" oninput="FFApp.setLibSearch(this.value)">
        <div class="chip-row">
          ${[['all', 'সব প্রজাতি', 'All Species'], ['cattle', 'গরু ও মহিষ', 'Cattle'], ['poultry', 'পোল্ট্রি', 'Poultry'], ['pet', 'পোষা প্রাণী', 'Pets'], ['goat', 'ছাগল ও ভেড়া', 'Goats']].map(([id, bn, en]) =>
            `<button class="chip ${sp === id ? 'active' : ''}" onclick="FFApp.setLibSpecies('${id}')">${L === 'bn' ? bn : en}</button>`
          ).join('')}
        </div>
      </div>

      <div style="display:flex; flex-direction:column; gap:12px;">
        ${refs.map(r => `
          <div class="panel" style="cursor:pointer; border-left:4px solid ${r.reviewStatus === 'approved' ? 'var(--status-positive)' : r.reviewStatus === 'unreviewed' ? 'var(--status-warning)' : 'var(--status-error)'};" onclick="FFApp.openRefDetail('${r.id}')">
            <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:10px; flex-wrap:wrap; margin-bottom:6px;">
              <div>
                <h3 style="font-size:16px;">${L === 'bn' ? r.titleBn : r.titleEn}</h3>
                <div style="font-size:12px; color:var(--text-secondary); margin-top:2px;">${r.sourceOrg} • <span class="mono">${r.version}</span> • ${L === 'bn' ? r.speciesBn : r.speciesEn}</div>
              </div>
              <div style="display:flex; gap:6px; flex-wrap:wrap; align-items:center;">
                ${revBadge(r)}
                <span class="badge badge-neutral">${I('check', 11)} ${L === 'bn' ? 'অফলাইনে সংরক্ষিত' : 'Stored Offline'}</span>
              </div>
            </div>
            <p style="margin:6px 0 10px; font-size:13.5px; color:var(--text-primary);">${L === 'bn' ? r.summaryBn : r.summaryEn}</p>
            <div style="display:flex; justify-content:space-between; align-items:center; font-size:12px; color:var(--text-muted); flex-wrap:wrap; gap:8px;">
              <span>${L === 'bn' ? `প্রকাশ: ${txtNum(r.pubDate, S)} • ডাউনলোড: ${txtNum(r.downloadedDate, S)} • ${r.pageRefs}` : `Published: ${r.pubDate} • Downloaded: ${r.downloadedDate} • ${r.pageRefs}`}</span>
              <span style="color:var(--text-link); font-weight:600;">${L === 'bn' ? 'সম্পূর্ণ উৎস ও তথ্য দেখুন →' : 'View full attribution & content →'}</span>
            </div>
          </div>`).join('')}
      </div>`;
  }

  function renderRefDetailPanel(app, refId) {
    const L = app.state.lang;
    const S = app.state;
    const r = app.data.knowledgeLibrary.find(x => x.id === refId);
    if (!r) return '';
    return `
      <div style="padding:16px 18px; border-bottom:1px solid var(--border-subtle); display:flex; justify-content:space-between; align-items:flex-start; gap:8px;">
        <div>
          <span class="mono" style="font-size:11.5px; color:var(--brand-olive); font-weight:700;">${r.id} • ${r.version}</span>
          <h3 style="font-size:16.5px; margin-top:2px;">${L === 'bn' ? r.titleBn : r.titleEn}</h3>
        </div>
        <button class="icon-btn" onclick="FFApp.closeDetailPanel()">${I('close', 16)}</button>
      </div>
      <div style="padding:14px 18px 24px; display:flex; flex-direction:column; gap:12px; font-size:13px;">
        ${r.reviewStatus === 'unreviewed' ? `
          <div class="callout warning" style="margin-bottom:0;">
            ${I('alert', 18)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'অপর্যালোচিত স্থানীয় নথি — ব্যবস্থাপত্র নয়' : 'Unreviewed Import — NOT a Clinical Directive'}</div>
              ${L === 'bn' ? 'এই নথিটি এখনো পর্যালোচনা সারিতে আছে। এটি কোনো অনুমোদিত চিকিৎসা নির্দেশনা হিসেবে গণ্য করবেন না।' : 'This document awaits editorial review and must never be visually or clinically treated as an approved prescription.'}
            </div>
          </div>` : r.reviewStatus === 'superseded' ? `
          <div class="callout error" style="margin-bottom:0;">
            ${I('info', 18)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'পুরোনো সংস্করণ (সংশোধিত)' : 'Superseded Edition'}</div>
              ${L === 'bn' ? 'নতুন সংস্করণ ডাউনলোডের জন্য ইন্টারনেট সংযোগ প্রয়োজন।' : 'A newer revision exists; internet connection is required to update.'}
            </div>
          </div>` : `
          <div class="callout positive" style="margin-bottom:0;">
            ${I('shield', 18)}
            <div class="callout-body">
              <div class="callout-title">${L === 'bn' ? 'পর্যালোচিত ও অফলাইনে ব্যবহারের জন্য অনুমোদিত' : 'Reviewed & Approved Offline Reference'}</div>
              ${L === 'bn' ? r.updateStatusBn : r.updateStatusEn}
            </div>
          </div>`}

        <div class="panel" style="padding:12px; background:var(--bg-canvas); font-size:12.5px;">
          <div style="font-weight:700; margin-bottom:8px;">${L === 'bn' ? 'সূত্র ও মেটাডেটা (সম্পূর্ণ স্বচ্ছতা)' : 'Mandatory Attribution & Metadata'}</div>
          <div style="display:grid; gap:5px;">
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'প্রজাতি:' : 'Species:'}</span> ${L === 'bn' ? r.speciesBn : r.speciesEn}</div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'বিষয়:' : 'Clinical Topic:'}</span> ${L === 'bn' ? r.topicBn : r.topicEn}</div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'উৎস সংস্থা:' : 'Source Organization:'}</span> <strong>${r.sourceOrg}</strong></div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'প্রকাশ ও সংস্করণ:' : 'Published / Version:'}</span> <span class="mono">${txtNum(r.pubDate, S)} • ${r.version}</span></div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'ডাউনলোডের তারিখ:' : 'Downloaded Date:'}</span> <span class="mono">${txtNum(r.downloadedDate, S)}</span></div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'প্রযোজ্য অঞ্চল:' : 'Jurisdiction:'}</span> ${r.jurisdiction}</div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'পৃষ্ঠা সূত্র:' : 'Page References:'}</span> ${r.pageRefs}</div>
            <div><span style="color:var(--text-muted);">${L === 'bn' ? 'স্বীকৃতি:' : 'Attribution:'}</span> ${r.attribution}</div>
          </div>
        </div>
        <div>
          <h4 style="font-size:13.5px; margin-bottom:6px;">${L === 'bn' ? 'স্থানীয়ভাবে সংরক্ষিত সারসংক্ষেপ' : 'Local Offline Content Summary'}</h4>
          <p style="margin:0; line-height:1.65;">${L === 'bn' ? r.summaryBn : r.summaryEn}</p>
        </div>
        ${r.requiresInternetForUpdate ? `<button class="btn btn-secondary btn-sm" ${S.offlineMode ? 'disabled' : ''} onclick="FFApp.toast('${L === 'bn' ? 'হালনাগাদ যাচাই শুরু হয়েছে' : 'Checking online update pack'}')">${I('wifi', 15)} ${S.offlineMode ? (L === 'bn' ? 'হালনাগাদের জন্য ইন্টারনেট প্রয়োজন' : 'Requires Internet Connection') : (L === 'bn' ? 'নতুন সংস্করণ ডাউনলোড করুন' : 'Download 2026 Revision')}</button>` : ''}
      </div>`;
  }

  return { renderPoultry, renderBatchDetailPanel, renderPets, renderPetDetailPanel, renderVetDesk, renderVetCaseDetailPanel, renderLibrary, renderRefDetailPanel };
})();
