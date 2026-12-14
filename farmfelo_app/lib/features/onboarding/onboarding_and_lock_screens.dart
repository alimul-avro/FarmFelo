import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

/// Module A (1/2) — First-Run Bilingual Concept 06 Onboarding & Initial Farm/Role Setup.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _locale = 'bn';
  FarmRole _selectedRole = FarmRole.farmOwner;
  String _farmType = 'mixed';
  bool _loadSampleData = false;
  bool _busy = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bvcCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _farmNameCtrl = TextEditingController();
  final _districtCtrl = TextEditingController(text: 'ঢাকা');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bvcCtrl.dispose();
    _pinCtrl.dispose();
    _farmNameCtrl.dispose();
    _districtCtrl.dispose();
    super.dispose();
  }

  String tr(String bn, String en) => _locale == 'bn' ? bn : en;

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = tr('অনুগ্রহ করে আপনার নাম লিখুন।', 'Please enter your display name.'));
      return;
    }
    if (!_loadSampleData && _farmNameCtrl.text.trim().isEmpty) {
      setState(() => _error = tr(
            'একটি খামার/ক্লিনিকের নাম লিখুন অথবা নমুনা ডেটা নির্বাচন করুন।',
            'Enter a farm/clinic name or choose to load sample Bangladesh data.',
          ));
      return;
    }
    if (_pinCtrl.text.trim().isNotEmpty && _pinCtrl.text.trim().length < 4) {
      setState(() => _error = tr('পিন কমপক্ষে ৪ অঙ্কের হতে হবে।', 'PIN must be at least 4 characters.'));
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.completeOnboarding(
        displayNameBn: name,
        role: _selectedRole,
        locale: _locale,
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        bvcNo: _bvcCtrl.text.trim().isEmpty ? null : _bvcCtrl.text.trim(),
        pin: _pinCtrl.text.trim().isEmpty ? null : _pinCtrl.text.trim(),
        initialFarmNameBn: _farmNameCtrl.text.trim(),
        initialFarmType: _farmType,
        districtBn: _districtCtrl.text.trim(),
        loadSampleData: _loadSampleData,
      );
    } catch (e) {
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tk = context.ff;
    return Scaffold(
      backgroundColor: tk.bgCanvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Concept06Logo(height: 40),
                          SegmentedButton<String>(
                            segments: const <ButtonSegment<String>>[
                              ButtonSegment<String>(value: 'bn', label: Text('বাংলা')),
                              ButtonSegment<String>(value: 'en', label: Text('English')),
                            ],
                            selected: <String>{_locale},
                            onSelectionChanged: (s) {
                              setState(() => _locale = s.first);
                              widget.controller.setLocale(s.first);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('ফার্মফেলোতে স্বাগতম — সম্পূর্ণ অফলাইন খামার ও প্রাণিসেবা প্ল্যাটফর্ম',
                            'Welcome to FarmFelo — Complete Offline Farm & Animal Care Platform'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr('প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব। কোনো ক্লাউড বা ইন্টারনেট ছাড়াই আপনার সব তথ্য আপনার ডিভাইসে এনক্রিপ্ট করে সংরক্ষিত থাকবে।',
                            'Care for every animal. Clarity for every farm. All your records stay encrypted locally on your device with zero mandatory cloud dependency.'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: tr('আপনার নাম *', 'Your Name *'),
                          hintText: tr('যেমন: মো. আব্দুর রহমান / ডা. সাদিয়া ইসলাম', 'e.g., Md. Abdur Rahman / Dr. Sadia Islam'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<FarmRole>(
                        value: _selectedRole,
                        decoration: InputDecoration(
                          labelText: tr('আপনার ভূমিকা (Role)', 'Your Primary Role'),
                        ),
                        items: FarmRole.values
                            .map((r) => DropdownMenuItem<FarmRole>(
                                  value: r,
                                  child: Text(_locale == 'bn' ? r.labelBn : r.labelEn),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedRole = v);
                        },
                      ),
                      if (_selectedRole == FarmRole.veterinarian) ...<Widget>[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bvcCtrl,
                          decoration: InputDecoration(
                            labelText: tr('BVC নিবন্ধন নম্বর (ঐচ্ছিক)', 'BVC Registration No. (Optional)'),
                            hintText: 'BVC-XXXX',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _phoneCtrl,
                              decoration: InputDecoration(
                                labelText: tr('মোবাইল নম্বর (ঐচ্ছিক)', 'Phone (Optional)'),
                                hintText: '017XX-XXXXXX',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _pinCtrl,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: tr('অ্যাপ লক পিন (ঐচ্ছিক)', 'App Lock PIN (Optional)'),
                                hintText: tr('কমপক্ষে ৪ অঙ্ক', 'Min 4 digits'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Material(
                        color: tk.bgCanvas,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: tk.borderSubtle),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                tr('প্রথম খামার বা ক্লিনিক সেটআপ', 'Initial Farm or Clinic Setup'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _farmNameCtrl,
                                enabled: !_loadSampleData,
                                decoration: InputDecoration(
                                  labelText: tr('খামার / ক্লিনিকের নাম', 'Farm / Clinic Name'),
                                  hintText: tr('যেমন: পদ্মা ডেইরি ও পোল্ট্রি খামার', 'e.g., Padma Dairy & Poultry Farm'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      value: _farmType,
                                      decoration: InputDecoration(
                                        labelText: tr('খামারের ধরন', 'Farm Type'),
                                      ),
                                      items: <DropdownMenuItem<String>>[
                                        DropdownMenuItem(value: 'mixed', child: Text(tr('মিশ্র খামার', 'Mixed Farm'), overflow: TextOverflow.ellipsis)),
                                        DropdownMenuItem(value: 'dairy', child: Text(tr('ডেইরি খামার', 'Dairy Farm'), overflow: TextOverflow.ellipsis)),
                                        DropdownMenuItem(value: 'poultry', child: Text(tr('পোল্ট্রি খামার', 'Poultry Farm'), overflow: TextOverflow.ellipsis)),
                                        DropdownMenuItem(value: 'goat_sheep', child: Text(tr('ছাগল ও ভেড়া', 'Goat & Sheep'), overflow: TextOverflow.ellipsis)),
                                        DropdownMenuItem(value: 'pet_household', child: Text(tr('পোষা প্রাণী', 'Companion Pets'), overflow: TextOverflow.ellipsis)),
                                        DropdownMenuItem(value: 'vet_clinic', child: Text(tr('ভেটেরিনারি ক্লিনিক', 'Veterinary Clinic'), overflow: TextOverflow.ellipsis)),
                                      ],
                                      onChanged: _loadSampleData ? null : (v) => setState(() => _farmType = v ?? 'mixed'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _districtCtrl,
                                      enabled: !_loadSampleData,
                                      decoration: InputDecoration(
                                        labelText: tr('জেলা', 'District'),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              CheckboxListTile(
                                value: _loadSampleData,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity: ListTileControlAffinity.leading,
                                title: Text(
                                  tr('নমুনা বাংলাদেশি খামার ডেটা যোগ করুন (ঐচ্ছিক)',
                                      'Load Sample Bangladesh Farm Data (Optional)'),
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  tr('ডেইরি গাভী, ব্রয়লার/সোনালী ব্যাচ, পোষা বিড়াল, SOAP ভেট কেস ও হিসাবসহ শুরু করুন।',
                                      'Start with sample cattle, poultry batches, pets, a vet SOAP case & ledger.'),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                onChanged: (v) => setState(() => _loadSampleData = v ?? false),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: tk.statusErrorBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(_error!, style: TextStyle(color: tk.statusError, fontWeight: FontWeight.w600)),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _busy ? null : _submit,
                        icon: _busy
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.arrow_forward),
                        label: Text(tr('ফার্মফেলো শুরু করুন', 'Start FarmFelo')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Module A (2/2) — Local Argon2id PIN & Optional Biometric App Lock Screen.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _pinCtrl = TextEditingController();
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    final ok = await widget.controller.unlockWithPin(_pinCtrl.text.trim());
    if (!ok && mounted) {
      setState(() {
        _checking = false;
        _error = widget.controller.strings.tr('ভুল পিন। অনুগ্রহ করে আবার চেষ্টা করুন।', 'Incorrect PIN. Please try again.');
      });
    }
  }

  Future<void> _tryBiometric() async {
    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      if (!supported) return;
      final ok = await auth.authenticate(
        localizedReason: widget.controller.strings.tr(
          'ফার্মফেলো আনলক করতে বায়োমেট্রিক যাচাই করুন',
          'Verify biometrics to unlock FarmFelo',
        ),
      );
      if (ok) widget.controller.unlockFromBiometric();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    final user = widget.controller.currentUser;

    return Scaffold(
      backgroundColor: tk.bgCanvas,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            margin: const EdgeInsets.all(20),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Concept06Logo(height: 40),
                  const SizedBox(height: 16),
                  Text(
                    s.tr('অ্যাপ লক করা আছে', 'App Locked'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.displayNameBn ?? '',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tk.textSecondary),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    onSubmitted: (_) => _unlock(),
                    decoration: InputDecoration(
                      labelText: s.tr('আপনার পিন লিখুন', 'Enter your PIN'),
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(_error!, style: TextStyle(color: tk.statusError, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _checking ? null : _unlock,
                      child: Text(s.tr('আনলক করুন', 'Unlock')),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _tryBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(s.tr('বায়োমেট্রিক ব্যবহার করুন', 'Use Biometrics')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
