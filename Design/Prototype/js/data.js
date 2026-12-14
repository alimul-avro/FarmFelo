/* ============================================================================
   FarmFelo (ফার্মফেলো) — Illustrative Bangladeshi Dataset (UX Prototype Only)
   Clearly illustrative data — NOT medical advice or production farm records.
   ============================================================================ */
window.FFData = {
  farms: [
    {
      id: 'FARM-01',
      nameBn: 'রহমান ডেইরি ও মিশ্র খামার',
      nameEn: 'Rahman Dairy & Mixed Farm',
      typeBn: 'ডেইরি, ছাগল ও পোল্ট্রি',
      typeEn: 'Dairy, Goat & Poultry',
      locationBn: 'আশুলিয়া, সাভার, ঢাকা',
      locationEn: 'Ashulia, Savar, Dhaka',
      areaBn: '২.৪ একর',
      areaEn: '2.4 acres',
      managerBn: 'আরিফুল ইসলাম',
      managerEn: 'Ariful Islam',
      sheds: [
        { id: 'SH-A', nameBn: 'শেড–ক (দুগ্ধবতী গাভী)', nameEn: 'Shed A (Milking Cows)', capacity: 24, occupied: 18, pens: ['পেন ক-১', 'পেন ক-২', 'কোয়ারেন্টাইন কক্ষ'] },
        { id: 'SH-B', nameBn: 'শেড–খ (ছাগল ও ভেড়া)', nameEn: 'Shed B (Goats & Sheep)', capacity: 40, occupied: 29, pens: ['পেন খ-১', 'পেন খ-২'] },
        { id: 'SH-C', nameBn: 'পোল্ট্রি ঘর–০১ (ব্রয়লার)', nameEn: 'Poultry House 01 (Broiler)', capacity: 1500, occupied: 1184, pens: ['জোন ১', 'জোন ২'] }
      ]
    },
    {
      id: 'FARM-02',
      nameBn: 'সবুজ খামার (গাজীপুর)',
      nameEn: 'Shobuj Mixed Farm (Gazipur)',
      typeBn: 'লেয়ার ও সোনালি পোল্ট্রি',
      typeEn: 'Layer & Sonali Poultry',
      locationBn: 'শ্রীপুর, গাজীপুর',
      locationEn: 'Sreepur, Gazipur',
      areaBn: '১.৫ একর',
      areaEn: '1.5 acres',
      managerBn: 'কামরুল হাসান',
      managerEn: 'Kamrul Hasan',
      sheds: [
        { id: 'SH-G1', nameBn: 'লেয়ার শেড–১', nameEn: 'Layer Shed 1', capacity: 1000, occupied: 792, pens: ['ব্যাটারি লাইন ১', 'ব্যাটারি লাইন ২'] },
        { id: 'SH-G2', nameBn: 'সোনালি শেড–২', nameEn: 'Sonali Shed 2', capacity: 800, occupied: 590, pens: ['ফ্লোর পেন ক'] }
      ]
    }
  ],

  livestock: [
    {
      id: 'COW-001',
      nameBn: 'লক্ষ্মী',
      nameEn: 'Lakshmi',
      species: 'cattle',
      speciesBn: 'গরু (দুগ্ধবতী গাভী)',
      speciesEn: 'Cattle (Dairy Cow)',
      breedBn: 'হলস্টেইন–দেশি ক্রস',
      breedEn: 'Holstein–Deshi Cross',
      sexBn: 'স্ত্রী',
      sexEn: 'Female',
      ageBn: '৪ বছর ৩ মাস',
      ageEn: '4y 3m',
      weightKg: 438,
      milkDailyL: 16.5,
      shedBn: 'শেড–ক • পেন ক-১',
      shedEn: 'Shed A • Pen A-1',
      status: 'healthy',
      statusBn: 'সুস্থ',
      statusEn: 'Healthy',
      nextVaccineBn: 'খুরারোগ বুস্টার — ২৯ নভেম্বর ২০২৬',
      nextVaccineEn: 'FMD Booster — 29 Nov 2026',
      earTag: 'BD-SVR-001',
      weights: [
        { date: '2026-07-15', kg: 412 },
        { date: '2026-08-20', kg: 420 },
        { date: '2026-09-22', kg: 428 },
        { date: '2026-10-25', kg: 434 },
        { date: '2026-11-18', kg: 438 }
      ],
      vaccines: [
        { date: '2026-05-18', nameBn: 'খুরারোগ (FMD) টিকা', nameEn: 'FMD Vaccine', byBn: 'ডা. মাহবুব আলম', byEn: 'Dr. Mahbub Alam' },
        { date: '2026-08-05', nameBn: 'অ্যানথ্রাক্স (তড়কা) টিকা', nameEn: 'Anthrax Vaccine', byBn: 'ডা. মাহবুব আলম', byEn: 'Dr. Mahbub Alam' }
      ],
      breeding: [
        { date: '2026-02-10', eventBn: 'কৃত্রিম প্রজনন (AI — ফ্রিজিয়ান)', eventEn: 'Artificial Insemination (Friesian)', statusBn: 'সফল', statusEn: 'Confirmed' },
        { date: '2026-11-01', eventBn: 'বাছুর প্রসব (বকনা বাছুর)', eventEn: 'Calving (Heifer calf)', statusBn: 'স্বাভাবিক', statusEn: 'Normal' }
      ],
      history: [
        { date: '2026-11-21', titleBn: 'দৈনিক দুধ সংগ্রহ: ১৬.৫ লিটার', titleEn: 'Daily milk recorded: 16.5 L', type: 'prod' },
        { date: '2026-11-18', titleBn: 'ওজন পরিমাপ: ৪৩৮ কেজি (+৪ কেজি)', titleEn: 'Weight logged: 438 kg (+4 kg)', type: 'weight' },
        { date: '2026-11-14', titleBn: 'ভেটেরিনারি পরীক্ষা সম্পন্ন (কেস VC-2026-018)', titleEn: 'Vet check completed (Case VC-2026-018)', type: 'vet' }
      ]
    },
    {
      id: 'COW-004',
      nameBn: 'বাদশা',
      nameEn: 'Badsha',
      species: 'cattle',
      speciesBn: 'গরু (মোটাতাজাকরণ ষাঁড়)',
      speciesEn: 'Cattle (Fattening Bull)',
      breedBn: 'শাহীওয়াল ক্রস',
      breedEn: 'Sahiwal Cross',
      sexBn: 'পুরুষ',
      sexEn: 'Male',
      ageBn: '২ বছর ৬ মাস',
      ageEn: '2y 6m',
      weightKg: 385,
      milkDailyL: 0,
      shedBn: 'শেড–ক • পেন ক-২',
      shedEn: 'Shed A • Pen A-2',
      status: 'observation',
      statusBn: 'পর্যবেক্ষণে',
      statusEn: 'Under Observation',
      nextVaccineBn: 'গলাফুলা (HS) — ৫ ডিসেম্বর ২০২৬',
      nextVaccineEn: 'HS Vaccine — 05 Dec 2026',
      earTag: 'BD-SVR-004',
      weights: [
        { date: '2026-08-10', kg: 342 },
        { date: '2026-09-12', kg: 358 },
        { date: '2026-10-15', kg: 374 },
        { date: '2026-11-18', kg: 385 }
      ],
      vaccines: [
        { date: '2026-06-12', nameBn: 'এলএসডি (LSD) টিকা', nameEn: 'LSD Vaccine', byBn: 'ডা. মাহবুব আলম', byEn: 'Dr. Mahbub Alam' }
      ],
      breeding: [],
      history: [
        { date: '2026-11-20', titleBn: 'হালকা ক্ষুধামন্দা — ভেট পর্যবেক্ষণে তালিকাভুক্ত', titleEn: 'Mild reduced appetite — flagged for vet observation', type: 'vet' }
      ]
    },
    {
      id: 'GOAT-003',
      nameBn: 'কালু',
      nameEn: 'Kalu',
      species: 'goat',
      speciesBn: 'ছাগল (ব্ল্যাক বেঙ্গল)',
      speciesEn: 'Goat (Black Bengal)',
      breedBn: 'দেশি ব্ল্যাক বেঙ্গল',
      breedEn: 'Deshi Black Bengal',
      sexBn: 'পুরুষ',
      sexEn: 'Male',
      ageBn: '১ বছর ২ মাস',
      ageEn: '1y 2m',
      weightKg: 24.5,
      milkDailyL: 0,
      shedBn: 'শেড–খ • পেন খ-১',
      shedEn: 'Shed B • Pen B-1',
      status: 'healthy',
      statusBn: 'সুস্থ',
      statusEn: 'Healthy',
      nextVaccineBn: 'পিপিআর (PPR) — ১৮ ডিসেম্বর ২০২৬',
      nextVaccineEn: 'PPR Booster — 18 Dec 2026',
      earTag: 'BD-GT-003',
      weights: [
        { date: '2026-09-01', kg: 20.2 },
        { date: '2026-10-05', kg: 22.4 },
        { date: '2026-11-15', kg: 24.5 }
      ],
      vaccines: [
        { date: '2026-03-18', nameBn: 'পিপিআর (PPR) টিকা', nameEn: 'PPR Vaccine', byBn: 'ডা. ফারজানা হক', byEn: 'Dr. Farzana Haque' }
      ],
      breeding: [],
      history: [
        { date: '2026-11-15', titleBn: 'কৃমিনাশক ও ওজন লিপিবদ্ধ: ২৪.৫ কেজি', titleEn: 'Deworming & weight recorded: 24.5 kg', type: 'weight' }
      ]
    },
    {
      id: 'BUF-002',
      nameBn: 'রানী',
      nameEn: 'Rani',
      species: 'buffalo',
      speciesBn: 'মহিষ (দুগ্ধবতী)',
      speciesEn: 'Buffalo (Dairy)',
      breedBn: 'মুররাহ ক্রস',
      breedEn: 'Murrah Cross',
      sexBn: 'স্ত্রী',
      sexEn: 'Female',
      ageBn: '৫ বছর',
      ageEn: '5y 0m',
      weightKg: 510,
      milkDailyL: 11.2,
      shedBn: 'শেড–ক • পেন ক-১',
      shedEn: 'Shed A • Pen A-1',
      status: 'quarantine',
      statusBn: 'কোয়ারেন্টাইন',
      statusEn: 'Quarantine',
      nextVaccineBn: 'পুনরায় যাচাই — ২৬ নভেম্বর',
      nextVaccineEn: 'Recheck — 26 Nov',
      earTag: 'BD-BF-002',
      weights: [{ date: '2026-10-20', kg: 506 }, { date: '2026-11-18', kg: 510 }],
      vaccines: [],
      breeding: [],
      history: [
        { date: '2026-11-19', titleBn: 'নতুন আগমন — ১৪ দিনের কোয়ারেন্টাইনে রাখা হয়েছে', titleEn: 'New arrival — 14-day biosecurity quarantine', type: 'vet' }
      ]
    },
    {
      id: 'SHP-001',
      nameBn: 'মেঘলা',
      nameEn: 'Meghla',
      species: 'sheep',
      speciesBn: 'ভেড়া (দেশি)',
      speciesEn: 'Sheep (Native)',
      breedBn: 'বাংলাদেশি দেশি ভেড়া',
      breedEn: 'Native Bangladeshi Sheep',
      sexBn: 'স্ত্রী',
      sexEn: 'Female',
      ageBn: '১ বছর ৮ মাস',
      ageEn: '1y 8m',
      weightKg: 28,
      milkDailyL: 0,
      shedBn: 'শেড–খ • পেন খ-২',
      shedEn: 'Shed B • Pen B-2',
      status: 'healthy',
      statusBn: 'সুস্থ',
      statusEn: 'Healthy',
      nextVaccineBn: 'পিপিআর — ১০ জানুয়ারি ২০২৭',
      nextVaccineEn: 'PPR — 10 Jan 2027',
      earTag: 'BD-SH-001',
      weights: [{ date: '2026-10-10', kg: 26.5 }, { date: '2026-11-16', kg: 28.0 }],
      vaccines: [],
      breeding: [],
      history: [{ date: '2026-11-16', titleBn: 'নিয়মিত স্বাস্থ্য ও ওজন পরীক্ষা স্বাভাবিক', titleEn: 'Routine weight & health normal', type: 'weight' }]
    }
  ],

  poultryBatches: [
    {
      id: 'BR-2026-01',
      type: 'broiler',
      typeBn: 'ব্রয়লার',
      typeEn: 'Broiler',
      breedBn: 'কব–৫০০ (Cobb 500)',
      breedEn: 'Cobb 500',
      shedBn: 'পোল্ট্রি ঘর–০১',
      shedEn: 'Poultry House 01',
      startDate: '2026-10-25',
      ageDays: 28,
      initialCount: 1200,
      currentCount: 1184,
      mortalityTotal: 16,
      avgWeightG: 1580,
      feedUsedKg: 3142,
      fcr: 1.68,
      eggRatePct: null,
      costBreakdown: { chicks: 69600, feed: 213656, medicine: 16800, litterUtility: 14500 },
      estRevenue: 368400,
      status: 'active',
      statusBn: 'চলমান (দিন ২৮)',
      statusEn: 'Active (Day 28)',
      growthSamples: [
        { day: '৭', g: 185, ref: 180 },
        { day: '১৪', g: 465, ref: 460 },
        { day: '২১', g: 940, ref: 930 },
        { day: '২৮', g: 1580, ref: 1540 }
      ]
    },
    {
      id: 'LY-2026-02',
      type: 'layer',
      typeBn: 'লেয়ার',
      typeEn: 'Layer',
      breedBn: 'হাই-লাইন ব্রাউন',
      breedEn: 'Hy-Line Brown',
      shedBn: 'লেয়ার শেড–১',
      shedEn: 'Layer Shed 1',
      startDate: '2026-03-28',
      ageDays: 239,
      initialCount: 800,
      currentCount: 792,
      mortalityTotal: 8,
      avgWeightG: 1910,
      feedUsedKg: 14680,
      fcr: null,
      eggRatePct: 86.4,
      todayEggs: 684,
      costBreakdown: { chicks: 108000, feed: 880800, medicine: 44000, litterUtility: 62000 },
      estRevenue: 1286000,
      status: 'active',
      statusBn: 'ডিম উৎপাদন (সপ্তাহ ৩৪)',
      statusEn: 'Laying (Week 34)',
      growthSamples: [
        { day: 'স.২২', g: 72, ref: 70 },
        { day: 'স.২৬', g: 88, ref: 86 },
        { day: 'স.৩০', g: 89, ref: 88 },
        { day: 'স.৩৪', g: 86, ref: 85 }
      ]
    },
    {
      id: 'SN-2026-03',
      type: 'sonali',
      typeBn: 'সোনালি',
      typeEn: 'Sonali',
      breedBn: 'সোনালি ক্লাসিক',
      breedEn: 'Sonali Classic',
      shedBn: 'সোনালি শেড–২',
      shedEn: 'Sonali Shed 2',
      startDate: '2026-10-11',
      ageDays: 42,
      initialCount: 600,
      currentCount: 590,
      mortalityTotal: 10,
      avgWeightG: 860,
      feedUsedKg: 1120,
      fcr: 2.21,
      eggRatePct: null,
      costBreakdown: { chicks: 21000, feed: 76160, medicine: 8200, litterUtility: 7400 },
      estRevenue: 142200,
      status: 'active',
      statusBn: 'চলমান (দিন ৪২)',
      statusEn: 'Active (Day 42)',
      growthSamples: [
        { day: '১৪', g: 195, ref: 190 },
        { day: '২৮', g: 490, ref: 480 },
        { day: '৪২', g: 860, ref: 840 }
      ]
    }
  ],

  petOwners: [
    { id: 'OWN-01', nameBn: 'তানভীর আহমেদ', nameEn: 'Tanvir Ahmed', phone: '01711-004821', areaBn: 'ধানমন্ডি, ঢাকা', areaEn: 'Dhanmondi, Dhaka', petCount: 2 },
    { id: 'OWN-02', nameBn: 'নুসরাত জাহান', nameEn: 'Nusrat Jahan', phone: '01819-332190', areaBn: 'উত্তরা সেক্টর ৭, ঢাকা', areaEn: 'Uttara Sector 7, Dhaka', petCount: 1 }
  ],

  pets: [
    {
      id: 'PET-101',
      nameBn: 'মাইলো',
      nameEn: 'Milo',
      speciesBn: 'বিড়াল (দেশি শর্টহেয়ার)',
      speciesEn: 'Domestic Cat (Shorthair)',
      ownerId: 'OWN-01',
      ownerBn: 'তানভীর আহমেদ',
      ownerEn: 'Tanvir Ahmed',
      ageBn: '২ বছর ৪ মাস',
      ageEn: '2y 4m',
      sexBn: 'পুরুষ (নিউটার্ড)',
      sexEn: 'Male (Neutered)',
      weightKg: 4.1,
      allergies: [
        { itemBn: 'মুরগির প্রোটিন (হালকা চুলকানি)', itemEn: 'Chicken protein (mild itching)', source: 'owner' }
      ],
      vaccines: [
        { date: '2026-01-12', nameBn: 'র‍্যাবিস (জলাতঙ্ক) টিকা', nameEn: 'Rabies Vaccine', nextDue: '2027-01-12', source: 'vet', vetBn: 'ডা. ফারজানা হক' },
        { date: '2026-04-08', nameBn: 'ট্রাইক্যাট (FVRCP) বুস্টার', nameEn: 'FVRCP Booster', nextDue: '2027-04-08', source: 'vet', vetBn: 'ডা. ফারজানা হক' }
      ],
      surgeries: [
        { date: '2025-03-19', noteBn: 'নিউটারিং সার্জারি — স্বাভাবিক সুস্থতা', noteEn: 'Neutering surgery — uncomplicated recovery', source: 'vet' }
      ],
      timeline: [
        { date: '2026-11-19', titleBn: 'মালিক নথি: হালকা কান চুলকানি লক্ষ্য করা হয়েছে', titleEn: 'Owner note: Mild ear scratching noticed', source: 'owner' },
        { date: '2026-11-20', titleBn: 'ক্লিনিক্যাল পরিদর্শন (কেস VC-2026-019) — কানের পরীক্ষা সম্পন্ন', titleEn: 'Clinical visit (Case VC-2026-019) — Otoscopic exam completed', source: 'vet' }
      ]
    },
    {
      id: 'PET-102',
      nameBn: 'ব্রুনো',
      nameEn: 'Bruno',
      speciesBn: 'কুকুর (ল্যাব্রাডর রিট্রিভার)',
      speciesEn: 'Dog (Labrador Retriever)',
      ownerId: 'OWN-01',
      ownerBn: 'তানভীর আহমেদ',
      ownerEn: 'Tanvir Ahmed',
      ageBn: '৩ বছর ১ মাস',
      ageEn: '3y 1m',
      sexBn: 'পুরুষ',
      sexEn: 'Male',
      weightKg: 28.4,
      allergies: [],
      vaccines: [
        { date: '2026-02-20', nameBn: 'ডিএইচপিপিআই (DHPPi) বার্ষিক', nameEn: 'DHPPi Annual', nextDue: '2027-02-20', source: 'vet', vetBn: 'ডা. ফারজানা হক' },
        { date: '2026-02-20', nameBn: 'র‍্যাবিস টিকা', nameEn: 'Rabies Vaccine', nextDue: '2026-12-02', source: 'vet', vetBn: 'ডা. ফারজানা হক' }
      ],
      surgeries: [],
      timeline: [
        { date: '2026-11-10', titleBn: 'মালিক নথি: ওজন পরিমাপ ২৮.৪ কেজি ও নিয়মিত হাঁটা', titleEn: 'Owner note: Weight 28.4 kg & regular walks', source: 'owner' }
      ]
    },
    {
      id: 'PET-103',
      nameBn: 'টুকি',
      nameEn: 'Tuki',
      speciesBn: 'বিড়াল (পার্সিয়ান)',
      speciesEn: 'Cat (Persian)',
      ownerId: 'OWN-02',
      ownerBn: 'নুসরাত জাহান',
      ownerEn: 'Nusrat Jahan',
      ageBn: '১ বছর ৫ মাস',
      ageEn: '1y 5m',
      sexBn: 'স্ত্রী',
      sexEn: 'Female',
      weightKg: 3.3,
      allergies: [{ itemBn: 'ধুলোবালি সংবেদনশীলতা', itemEn: 'Dust sensitivity', source: 'owner' }],
      vaccines: [
        { date: '2026-06-05', nameBn: 'র‍্যাবিস প্রাথমিক টিকা', nameEn: 'Rabies Primary', nextDue: '2027-06-05', source: 'vet', vetBn: 'ডা. মাহবুব আলম' }
      ],
      surgeries: [],
      timeline: [
        { date: '2026-11-12', titleBn: 'বার্ষিক স্বাস্থ্য পরীক্ষা — স্বাভাবিক', titleEn: 'Annual wellness exam — normal', source: 'vet' }
      ]
    }
  ],

  vetCases: [
    {
      id: 'VC-2026-019',
      patientId: 'PET-101',
      patientNameBn: 'মাইলো (দেশি বিড়াল)',
      patientNameEn: 'Milo (Domestic Cat)',
      clientBn: 'তানভীর আহমেদ',
      clientEn: 'Tanvir Ahmed',
      speciesBn: 'বিড়াল',
      speciesEn: 'Cat',
      date: '2026-11-20',
      vetBn: 'ডা. ফারজানা হক (বিভিএম, রেজি. বি-৪৮১২)',
      vetEn: 'Dr. Farzana Haque (DVM, Reg. B-4812)',
      status: 'open',
      statusBn: 'ফলো-আপ নির্ধারিত',
      statusEn: 'Follow-up Scheduled',
      ownerComplaintBn: 'গত ২ দিন ধরে বাম কান বেশি চুলকাচ্ছে এবং মাথা ঝাঁকাচ্ছে। খাওয়া-দাওয়া স্বাভাবিক।',
      ownerComplaintEn: 'Scratching left ear frequently and shaking head for 2 days. Appetite normal.',
      clinicalFindingsBn: 'তাপমাত্রা ১০১.৪°ফা, হৃদস্পন্দন স্বাভাবিক। অটোস্কোপ পরীক্ষায় বাম কানের নালীতে হালকা লালচে ভাব ও ময়লা দৃশ্যমান।',
      clinicalFindingsEn: 'Temp 101.4°F, HR normal. Otoscopic inspection shows mild erythema and cerumen debris in left ear canal.',
      differentialsBn: ['ওটাইটিস এক্সটার্না (Otitis externa)', 'ইয়ার মাইট সংক্রমণ (Otodectes cynotis)', 'খাদ্যজনিত অ্যালার্জি প্রতিক্রিয়া'],
      differentialsEn: ['Otitis externa', 'Ear mite infestation (Otodectes cynotis)', 'Food sensitivity reaction'],
      confirmedDiagnosisBn: 'হালকা ওটাইটিস এক্সটার্না (নমুনা ক্লিনিক্যাল রেকর্ড)',
      confirmedDiagnosisEn: 'Mild Otitis Externa (Illustrative Clinical Record)',
      labResultBn: 'ইয়ার সোয়াব মাইক্রোস্কোপি: মাইট অনুপস্থিত; ব্যাকটেরিয়া স্বাভাবিক সীমায়।',
      labResultEn: 'Ear swab microscopy: No mites seen; normal flora within baseline.',
      treatmentPlanBn: 'চিকিৎসক-অনুমোদিত কান পরিষ্কার ও ক্লিনিক প্রোটোকল অনুযায়ী স্থানীয় পরিচর্যা (নমুনা — প্রকৃত ডোজ সর্বদা নিবন্ধিত ভেটেরিনারি চিকিৎসকের ব্যবস্থাপত্রে নির্ধারিত)।',
      treatmentPlanEn: 'Veterinarian-authored ear hygiene and clinic-prescribed topical care (Illustrative placeholder — actual prescriptions are strictly authored per patient by a licensed veterinarian).',
      followUpDate: '2026-11-27'
    },
    {
      id: 'VC-2026-018',
      patientId: 'COW-001',
      patientNameBn: 'লক্ষ্মী (COW-001 • গাভী)',
      patientNameEn: 'Lakshmi (COW-001 • Dairy Cow)',
      clientBn: 'রহমান ডেইরি ও মিশ্র খামার',
      clientEn: 'Rahman Dairy & Mixed Farm',
      speciesBn: 'গরু',
      speciesEn: 'Cattle',
      date: '2026-11-14',
      vetBn: 'ডা. মাহবুব আলম (বিভিএম, রেজি. বি-৩১০৯)',
      vetEn: 'Dr. Mahbub Alam (DVM, Reg. B-3109)',
      status: 'closed',
      statusBn: 'সম্পন্ন',
      statusEn: 'Completed',
      ownerComplaintBn: 'প্রসবের পর ২ সপ্তাহ পার হয়েছে; নিয়মিত প্রসবোত্তর স্বাস্থ্য ও ওলান যাচাই।',
      ownerComplaintEn: '2 weeks post-calving; routine postpartum wellness and udder screening.',
      clinicalFindingsBn: 'তাপমাত্রা ১০১.৫°ফা, রুমেন গতিশীলতা স্বাভাবিক (৩/২ মি.), ক্যালিফোর্নিয়া ম্যাস্টাইটিস টেস্ট (CMT) নেগেটিভ।',
      clinicalFindingsEn: 'Temp 101.5°F, normal rumen motility (3/2 min), California Mastitis Test (CMT) negative across quarters.',
      differentialsBn: ['স্বাভাবিক প্রসবোত্তর অবস্থা'],
      differentialsEn: ['Normal postpartum recovery'],
      confirmedDiagnosisBn: 'সুস্থ দুগ্ধবতী অবস্থা — ২৯ নভেম্বর FMD বুস্টার উপযোগী',
      confirmedDiagnosisEn: 'Healthy lactation status — cleared for FMD booster on 29 Nov',
      labResultBn: 'CMT স্ক্রিনিং: ৪ কোয়ার্টার নেগেটিভ।',
      labResultEn: 'CMT screening: Negative across all 4 quarters.',
      treatmentPlanBn: 'সুষম খনিজ ও পর্যাপ্ত বিশুদ্ধ পানি অব্যাহত রাখার পরামর্শ (নমুনা ক্লিনিক্যাল নোট)।',
      treatmentPlanEn: 'Continue balanced mineral ration and clean drinking water monitoring (Illustrative clinical note).',
      followUpDate: '2026-11-29'
    }
  ],

  knowledgeLibrary: [
    {
      id: 'REF-001',
      titleBn: 'খুরারোগ (FMD) — জৈব-নিরাপত্তা ও প্রতিরোধ নির্দেশিকা',
      titleEn: 'Foot-and-Mouth Disease (FMD) — Biosecurity & Prevention Guide',
      species: 'cattle',
      speciesBn: 'গরু, মহিষ, ছাগল ও ভেড়া',
      speciesEn: 'Cattle, Buffalo, Goats & Sheep',
      topicBn: 'সংক্রামক রোগ প্রতিরোধ',
      topicEn: 'Infectious Disease Prevention',
      sourceOrg: 'Department of Livestock Services (DLS), Bangladesh — Public Extension Reference',
      pubDate: '2025-09-15',
      version: 'v2.4',
      downloadedDate: '2026-11-05',
      reviewStatus: 'approved',
      reviewStatusBn: 'পর্যালোচিত ও অনুমোদিত',
      reviewStatusEn: 'Reviewed & Approved',
      jurisdiction: 'Bangladesh (National)',
      attribution: 'Public veterinary extension framework adapted for offline quick reference.',
      pageRefs: 'pp. 12–28 (Biosecurity, Quarantine & Reporting)',
      updateStatusBn: 'সর্বশেষ সংস্করণ সংরক্ষিত',
      updateStatusEn: 'Up to date offline',
      offlineAvailable: true,
      favorite: true,
      summaryBn: 'খামারে নতুন প্রাণী আনলে ন্যূনতম ১৪ দিন আলাদা কোয়ারেন্টাইনে রাখা, প্রবেশপথে জীবাণুনাশক ফুটবাথ ব্যবহার এবং সন্দেহজনক উপসর্গ দেখলে দ্রুত উপজেলা প্রাণিসম্পদ দপ্তর বা নিবন্ধিত ভেটেরিনারি চিকিৎসকের সাথে যোগাযোগের নির্দেশিকা।',
      summaryEn: 'Structured field checklist covering 14-day quarantine for new arrivals, disinfectant footbaths at shed entry, movement logs, and early notification to Upazila Livestock Office or registered veterinarians.'
    },
    {
      id: 'REF-002',
      titleBn: 'রানীক্ষেত (Newcastle Disease) — পোল্ট্রি খামারের সুরক্ষা ও পর্যবেক্ষণ',
      titleEn: 'Newcastle Disease (Ranikhet) — Poultry Flock Biosecurity & Monitoring',
      species: 'poultry',
      speciesBn: 'ব্রয়লার, লেয়ার ও সোনালি পোল্ট্রি',
      speciesEn: 'Broiler, Layer & Sonali Poultry',
      topicBn: 'পোল্ট্রি জৈব-নিরাপত্তা',
      topicEn: 'Poultry Biosecurity',
      sourceOrg: 'Bangladesh Livestock Research Institute (BLRI) — Extension Bulletin',
      pubDate: '2025-11-10',
      version: 'v1.8',
      downloadedDate: '2026-11-05',
      reviewStatus: 'approved',
      reviewStatusBn: 'পর্যালোচিত ও অনুমোদিত',
      reviewStatusEn: 'Reviewed & Approved',
      jurisdiction: 'Bangladesh',
      attribution: 'BLRI Public Technical Reference Pack (Offline Bundle #BD-2026).',
      pageRefs: 'pp. 4–19 (Cold-chain & Shed Hygiene)',
      updateStatusBn: 'সর্বশেষ সংস্করণ সংরক্ষিত',
      updateStatusEn: 'Up to date offline',
      offlineAvailable: true,
      favorite: true,
      summaryBn: 'ব্যাচভিত্তিক টিকাদান সময়সূচির কোল্ড-চেইন রক্ষা, পরিদর্শক নিয়ন্ত্রণ, লিটারের আর্দ্রতা ব্যবস্থাপনা এবং অস্বাভাবিক মৃত্যুহার দেখলে দ্রুত ক্লিনিক্যাল পরামর্শ নেওয়ার কাঠামোগত চেকলিস্ট।',
      summaryEn: 'Practical poultry biosecurity guide addressing vaccine cold-chain handling, visitor control, litter moisture checks, and early mortality escalation procedures.'
    },
    {
      id: 'REF-003',
      titleBn: 'পোষা প্রাণীর জলাতঙ্ক (Rabies) প্রতিরোধ ও টিকা নথিভুক্তি',
      titleEn: 'Companion Animal Rabies Prevention & Vaccination Recordkeeping',
      species: 'pet',
      speciesBn: 'কুকুর ও বিড়াল',
      speciesEn: 'Dogs & Cats',
      topicBn: 'পোষা প্রাণীর টিকা ও জনস্বাস্থ্য',
      topicEn: 'Pet Immunization & Public Health',
      sourceOrg: 'WOAH / Bangladesh One Health Veterinary Brief',
      pubDate: '2026-01-20',
      version: 'v3.0',
      downloadedDate: '2026-11-08',
      reviewStatus: 'approved',
      reviewStatusBn: 'পর্যালোচিত ও অনুমোদিত',
      reviewStatusEn: 'Reviewed & Approved',
      jurisdiction: 'Bangladesh & South Asia',
      attribution: 'One Health Public Awareness Manual (Open Educational License).',
      pageRefs: 'pp. 1–14 (Record Cards & Booster Intervals)',
      updateStatusBn: 'সর্বশেষ সংস্করণ সংরক্ষিত',
      updateStatusEn: 'Up to date offline',
      offlineAvailable: true,
      favorite: false,
      summaryBn: 'কুকুর ও বিড়ালের নিয়মিত টিকা কার্ড সংরক্ষণ, বুস্টার রিমাইন্ডার এবং কামড় বা আঁচড়ের ঘটনায় মালিক ও চিকিৎসকের করণীয় নথিভুক্তির আন্তর্জাতিক মানদণ্ড।',
      summaryEn: 'Reference standards for maintaining dog and cat vaccination certificates, annual booster tracking, and clinic observation logs.'
    },
    {
      id: 'REF-004',
      titleBn: 'ছাগলের পিপিআর (PPR) — আমদানিকৃত খসড়া নোট',
      titleEn: 'Caprine PPR Field Notes — User-Imported Draft',
      species: 'goat',
      speciesBn: 'ছাগল ও ভেড়া',
      speciesEn: 'Goats & Sheep',
      topicBn: 'ছাগলের স্বাস্থ্য ব্যবস্থাপনা',
      topicEn: 'Small Ruminant Health',
      sourceOrg: 'Local Clinic Upload (Pending Editorial Verification)',
      pubDate: '2026-10-12',
      version: 'Draft 0.9',
      downloadedDate: '2026-11-18',
      reviewStatus: 'unreviewed',
      reviewStatusBn: 'অপর্যালোচিত আমদানি',
      reviewStatusEn: 'Imported — Unreviewed',
      jurisdiction: 'Unverified Local Upload',
      attribution: 'Imported locally by clinic admin — awaiting veterinarian review.',
      pageRefs: 'Local PDF (6 pages)',
      updateStatusBn: 'পর্যালোচনা অপেক্ষমাণ',
      updateStatusEn: 'In Review Queue',
      offlineAvailable: true,
      favorite: false,
      summaryBn: 'সতর্কতা: এই নথিটি এখনো পর্যালোচিত ও অনুমোদিত নয়। এটি কোনো ক্লিনিক্যাল নির্দেশিকা বা ব্যবস্থাপত্র হিসেবে ব্যবহার করা যাবে না।',
      summaryEn: 'Caution: Locally imported unreviewed document. Not clinically approved and must not be treated as a prescription or medical directive.'
    },
    {
      id: 'REF-005',
      titleBn: 'গবাদিপশুর সুষম খাদ্য নির্দেশিকা (২০২২ সংস্করণ)',
      titleEn: 'Ruminant Balanced Ration Guide (2022 Edition)',
      species: 'cattle',
      speciesBn: 'গরু ও মহিষ',
      speciesEn: 'Cattle & Buffalo',
      topicBn: 'পুষ্টি ও খাদ্য ব্যবস্থাপনা',
      topicEn: 'Nutrition & Feeding',
      sourceOrg: 'Agricultural Information Service Archive',
      pubDate: '2022-04-01',
      version: 'v1.0 (Superseded)',
      downloadedDate: '2025-01-14',
      reviewStatus: 'superseded',
      reviewStatusBn: 'পুরোনো সংস্করণ (সংশোধিত)',
      reviewStatusEn: 'Superseded Material',
      jurisdiction: 'Bangladesh',
      attribution: 'Archived reference — newer 2026 edition available online.',
      pageRefs: 'pp. 1–42',
      updateStatusBn: 'নতুন সংস্করণ পাওয়া গেছে (অনলাইন প্রয়োজন)',
      updateStatusEn: 'Newer version available (Requires Internet)',
      offlineAvailable: true,
      requiresInternetForUpdate: true,
      favorite: false,
      summaryBn: 'এই সংস্করণটি ২০২৬ সালের নতুন পুষ্টি নির্দেশিকা দ্বারা প্রতিস্থাপিত হয়েছে। ইন্টারনেট সংযোগ পেলে হালনাগাদ করুন।',
      summaryEn: 'Archived edition superseded by the 2026 revision. Connect to the internet to fetch the updated pack.'
    }
  ],

  tasks: [
    { id: 'TSK-1', titleBn: 'সকালের দুধ দোহন ও লিটার লিপিবদ্ধ (শেড–ক)', titleEn: 'Morning milking & liter log (Shed A)', assigneeBn: 'রফিক মিয়া', assigneeEn: 'Rafiq Mia', time: '06:30', category: 'milk', done: true },
    { id: 'TSK-2', titleBn: 'ব্রয়লার ব্যাচ BR-2026-01 সকালের খাবার ও পানি যাচাই', titleEn: 'Broiler batch BR-2026-01 morning feed & water check', assigneeBn: 'সোহেল রানা', assigneeEn: 'Sohel Rana', time: '07:15', category: 'feed', done: true },
    { id: 'TSK-3', titleBn: 'লেয়ার শেড–১ ডিম সংগ্রহ ও সংখ্যা গণনা', titleEn: 'Layer Shed 1 egg collection & tally', assigneeBn: 'কামরুল হাসান', assigneeEn: 'Kamrul Hasan', time: '10:30', category: 'eggs', done: false },
    { id: 'TSK-4', titleBn: 'COW-004 (বাদশা) তাপমাত্রা ও খাবার গ্রহণ পর্যবেক্ষণ', titleEn: 'Observe COW-004 (Badsha) appetite & temperature', assigneeBn: 'আরিফুল ইসলাম', assigneeEn: 'Ariful Islam', time: '14:00', category: 'health', done: false },
    { id: 'TSK-5', titleBn: 'শেড–ক ও পোল্ট্রি প্রবেশপথে জীবাণুনাশক ফুটবাথ পরিবর্তন', titleEn: 'Refresh disinfectant footbaths at Shed A & Poultry entry', assigneeBn: 'রফিক মিয়া', assigneeEn: 'Rafiq Mia', time: '16:30', category: 'cleaning', done: false }
  ],

  inventory: [
    { id: 'INV-01', cat: 'feed', nameBn: 'ব্রয়লার গ্রোয়ার পেলেট ফিড', nameEn: 'Broiler Grower Pellet Feed', qty: 420, unitBn: 'কেজি', unitEn: 'kg', minQty: 500, expiry: '2027-02-15', supplierBn: 'কোয়ালিটি ফিডস ডিলার, সাভার', status: 'low' },
    { id: 'INV-02', cat: 'feed', nameBn: 'ডেইরি ক্যাটল মিল্ক বুস্টার ফিড', nameEn: 'Dairy Cattle Concentrate Feed', qty: 860, unitBn: 'কেজি', unitEn: 'kg', minQty: 300, expiry: '2027-03-10', supplierBn: 'নারিশ ডিস্ট্রিবিউশন', status: 'ok' },
    { id: 'INV-03', cat: 'medicine', nameBn: 'খুরারোগ (FMD) টিকা ভায়াল (৫০ ডোজ)', nameEn: 'FMD Vaccine Vial (50-dose)', qty: 3, unitBn: 'ভায়াল', unitEn: 'vials', minQty: 2, expiry: '2026-12-08', supplierBn: 'সাভার ভেট ফার্মা', status: 'expiring' },
    { id: 'INV-04', cat: 'medicine', nameBn: 'ইলেকট্রোলাইট ও ভিটামিন স্যাশে', nameEn: 'Electrolyte & Vitamin Sachet', qty: 24, unitBn: 'প্যাকেট', unitEn: 'packs', minQty: 10, expiry: '2027-08-20', supplierBn: 'রেনাটা অ্যাগ্রো ডিলার', status: 'ok' },
    { id: 'INV-05', cat: 'supply', nameBn: 'জীবাণুনাশক লিকুইড (পোল্ট্রি ও শেড)', nameEn: 'Farm Shed Disinfectant Liquid', qty: 8, unitBn: 'লিটার', unitEn: 'L', minQty: 5, expiry: '2027-05-01', supplierBn: 'সাভার ভেট ফার্মা', status: 'ok' }
  ],

  salesInvoices: [
    { id: 'SL-2026-114', type: 'sale', date: '2026-11-21', partyBn: 'মডার্ন ডেইরি কালেকশন, সাভার', partyEn: 'Modern Dairy Collection, Savar', itemBn: 'তরল দুধ — ২১০ লিটার (৳ ৭৮/লি.)', itemEn: 'Raw Milk — 210 L (৳ 78/L)', amount: 16380, paid: 16380, status: 'paid' },
    { id: 'SL-2026-113', type: 'sale', date: '2026-11-20', partyBn: 'মীনা বাজার পোল্ট্রি সাপ্লাই', partyEn: 'Meena Poultry Supply', itemBn: 'লেয়ার ডিম — ৬৫০টি (৳ ১২.৫০/টি)', itemEn: 'Layer Eggs — 650 pcs (৳ 12.50/pc)', amount: 8125, paid: 5000, status: 'due' },
    { id: 'PR-2026-089', type: 'purchase', date: '2026-11-19', partyBn: 'কোয়ালিটি ফিডস ডিলার, সাভার', partyEn: 'Quality Feeds Dealer, Savar', itemBn: 'ব্রয়লার গ্রোয়ার ফিড — ১০ বস্তা (৫০০ কেজি)', itemEn: 'Broiler Grower Feed — 10 bags (500 kg)', amount: 34000, paid: 34000, status: 'paid' }
  ],

  finance: {
    monthBn: 'নভেম্বর ২০২৬',
    monthEn: 'November 2026',
    revenue: 342500,
    expenses: 228900,
    netProfit: 113600,
    cashBalance: 184200,
    bankBalance: 245000,
    livestockAssets: 1940000,
    borrowedLoanLiability: 300000, // Explicitly separated from revenue & profit!
    monthlyTrend: [
      { labelBn: 'জুন', labelEn: 'Jun', a: 280000, b: 195000 },
      { labelBn: 'জুলা', labelEn: 'Jul', a: 298000, b: 204000 },
      { labelBn: 'আগ', labelEn: 'Aug', a: 315000, b: 218000 },
      { labelBn: 'সেপ্টে', labelEn: 'Sep', a: 310000, b: 209000 },
      { labelBn: 'অক্টো', labelEn: 'Oct', a: 329000, b: 221000 },
      { labelBn: 'নভে', labelEn: 'Nov', a: 342500, b: 228900 }
    ],
    transactions: [
      { id: 'TX-41', date: '2026-11-21', kind: 'income', catBn: 'দুধ বিক্রয়', catEn: 'Milk Sales', descBn: 'মডার্ন ডেইরি কালেকশন (২১০ লি.)', descEn: 'Modern Dairy Collection (210 L)', amount: 16380 },
      { id: 'TX-40', date: '2026-11-20', kind: 'income', catBn: 'ডিম বিক্রয়', catEn: 'Egg Sales', descBn: 'মীনা পোল্ট্রি আংশিক নগদ', descEn: 'Meena Poultry partial cash', amount: 5000 },
      { id: 'TX-39', date: '2026-11-19', kind: 'expense', catBn: 'পশু ও পোল্ট্রি খাদ্য', catEn: 'Feed Cost', descBn: 'ব্রয়লার গ্রোয়ার ১০ বস্তা', descEn: 'Broiler Grower 10 bags', amount: 34000 },
      { id: 'TX-38', date: '2026-11-16', kind: 'expense', catBn: 'টিকা ও চিকিৎসা', catEn: 'Veterinary & Vaccines', descBn: 'সাভার ভেট ফার্মা ও ভিজিট', descEn: 'Savar Vet Pharma & visit', amount: 6400 },
      { id: 'TX-37', date: '2026-11-05', kind: 'loan_inflow', catBn: 'কৃষি ঋণ (দায় — আয় নয়)', catEn: 'Agri Loan (Liability — Not Income)', descBn: 'ব্যাংক ঋণ কিস্তি গ্রহণ (আলাদা দায় হিসাবে)', descEn: 'Bank working-capital loan (tracked as liability)', amount: 100000 }
    ]
  },

  employees: [
    { id: 'EMP-01', nameBn: 'আরিফুল ইসলাম', nameEn: 'Ariful Islam', roleKey: 'role_manager', phone: '01715-882104', salary: 18500, attendancePct: 96, activeTasks: 3 },
    { id: 'EMP-02', nameBn: 'রফিক মিয়া', nameEn: 'Rafiq Mia', roleKey: 'role_worker', phone: '01822-419082', salary: 12000, attendancePct: 92, activeTasks: 4 },
    { id: 'EMP-03', nameBn: 'সোহেল রানা', nameEn: 'Sohel Rana', roleKey: 'role_worker', phone: '01914-773201', salary: 12500, attendancePct: 95, activeTasks: 2 },
    { id: 'EMP-04', nameBn: 'ডা. মাহবুব আলম', nameEn: 'Dr. Mahbub Alam', roleKey: 'role_vet', phone: '01711-905412', salary: 0, attendancePct: 100, activeTasks: 2 }
  ],

  backups: [
    { id: 'BK-20261121', file: 'FarmFelo_2026-11-21_2030.ffbak', date: '2026-11-21 20:30', platform: 'Windows Desktop', encrypted: true, sizeMb: '4.8 MB', records: 1428, checksum: 'sha256:9a4f...c81e', verified: true },
    { id: 'BK-20261115', file: 'FarmFelo_2026-11-15_1910.ffbak', date: '2026-11-15 19:10', platform: 'Android Phone', encrypted: true, sizeMb: '4.4 MB', records: 1362, checksum: 'sha256:7d12...4b09', verified: true }
  ],

  guidedFlows: [
    { id: 1, titleBn: 'প্রবাহ ১: খামারি নতুন গরু নিবন্ধন ও ব্যবস্থাপনা', titleEn: 'Flow 1: Farmer creates & manages a cow', steps: [
      { route: 'onboarding', noteBn: 'বাংলা নির্বাচন ও খামার সেটআপ দেখুন', noteEn: 'Language selection & farm setup' },
      { route: 'livestock', noteBn: 'গবাদিপশু তালিকা ও নতুন গরু নিবন্ধন (+ যোগ করুন)', noteEn: 'Livestock directory & Add Animal modal' },
      { route: 'livestock', action: 'openCow001', noteBn: 'COW-001 (লক্ষ্মী) প্রোফাইল: ওজন, টিকা, QR ও ইতিহাস', noteEn: 'COW-001 profile: Weight, Vaccines, QR & History' }
    ]},
    { id: 2, titleBn: 'প্রবাহ ২: পোল্ট্রি ব্রয়লার ব্যাচ ও লাভ-ক্ষতি', titleEn: 'Flow 2: Poultry broiler batch & profitability', steps: [
      { route: 'poultry', noteBn: 'ব্রয়লার, লেয়ার ও সোনালি ব্যাচ সংক্ষিপ্ত চিত্র', noteEn: 'Broiler, Layer & Sonali batch overview' },
      { route: 'poultry', action: 'openBatch1', noteBn: 'BR-2026-01 বিস্তারিত: FCR ১.৬৮, ওজন চার্ট ও মুনাফা', noteEn: 'BR-2026-01 details: FCR 1.68, Growth & Profit' }
    ]},
    { id: 3, titleBn: 'প্রবাহ ৩: পোষা প্রাণীর মালিক (মাইলো ও ব্রুনো)', titleEn: 'Flow 3: Pet owner (Milo & Bruno)', steps: [
      { route: 'pets', noteBn: 'পোষা প্রাণীর তালিকা ও মালিক (তানভীর আহমেদ)', noteEn: 'Pet directory & owner Tanvir Ahmed' },
      { route: 'pets', action: 'openMilo', noteBn: 'মাইলো হেলথ কার্ড: মালিক বনাম চিকিৎসক নথি ও অ্যালার্জি', noteEn: 'Milo health card: Owner vs Vet records & allergies' }
    ]},
    { id: 4, titleBn: 'প্রবাহ ৪: ভেটেরিনারি ক্লিনিক্যাল কেস ও SOAP নোট', titleEn: 'Flow 4: Veterinary clinical workflow & SOAP', steps: [
      { route: 'vet', noteBn: 'ভেটেরিনারি ডেস্ক ও রোগী তালিকা', noteEn: 'Veterinary Desk & active patient cases' },
      { route: 'vet', action: 'openCase19', noteBn: 'VC-2026-019 SOAP নোট, ডিফারেন্সিয়াল ও ব্যবস্থাপত্র', noteEn: 'VC-2026-019 SOAP notes, differentials & Rx preview' }
    ]},
    { id: 5, titleBn: 'প্রবাহ ৫: অফলাইন ভেটেরিনারি তথ্যভান্ডার অনুসন্ধান', titleEn: 'Flow 5: Offline veterinary knowledge search', steps: [
      { route: 'library', action: 'toggleOfflineOn', noteBn: 'অফলাইন মোড চালু করে বাংলা/ইংরেজিতে খুঁজুন', noteEn: 'Search in BN/EN with Airplane Mode active' },
      { route: 'library', action: 'openRef1', noteBn: 'সূত্র, সংস্করণ ও পর্যালোচনা ব্যাজ যাচাই করুন', noteEn: 'Inspect source attribution, version & review badge' }
    ]},
    { id: 6, titleBn: 'প্রবাহ ৬: ক্রস-প্ল্যাটফর্ম এনক্রিপ্টেড ব্যাকআপ ও পুনরুদ্ধার', titleEn: 'Flow 6: Cross-platform encrypted backup & restore', steps: [
      { route: 'backup', noteBn: 'অ্যান্ড্রয়েড ↔ উইন্ডোজ ব্যাকআপ ও ইতিহাস দেখুন', noteEn: 'Android ↔ Windows backup hub & history' },
      { route: 'backup', action: 'openRestore', noteBn: 'পাসওয়ার্ড যাচাই, পুনরুদ্ধার প্রিভিউ ও নিরাপত্তা সতর্কতা', noteEn: 'Verify checksum, restore preview & safety confirmation' }
    ]},
    { id: 7, titleBn: 'প্রবাহ ৭: দৈনিক খামার কর্মীর দ্রুত কাজ (Android)', titleEn: 'Flow 7: Daily worker operations (Android)', steps: [
      { route: 'operations', noteBn: 'এক হাতে খাদ্য, দুধ, ডিম ও কাজ সম্পন্ন করুন', noteEn: 'One-handed feed, milk, egg & task logging' }
    ]},
    { id: 8, titleBn: 'প্রবাহ ৮: সঠিক হিসাবরক্ষণ ও আর্থিক বিশ্লেষণ', titleEn: 'Flow 8: Financial overview & accounting clarity', steps: [
      { route: 'finance', noteBn: 'আয়, ব্যয়, নিট লাভ, নগদ ও ঋণ (আলাদা দায়) দেখুন', noteEn: 'Revenue, Expense, Profit, Cash & Loan separated clearly' }
    ]}
  ]
};
