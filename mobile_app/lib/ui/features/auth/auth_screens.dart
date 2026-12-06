import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';

/// Screen 01 — Medifirst Splash Screen matching Figma `Onboarding/SplashPage` (`112:2415`):
/// Full-screen diagonal Crimson -> Plum -> Medical Teal gradient, large centered Medifirst mascot,
/// bold white `Medifirst` wordmark, and `Cepat Tanggap Untuk Kesehatan Anda`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) context.go('/login');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: () => context.go('/login'),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: MedifirstColors.figmaBackdropGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 196,
                    height: 196,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      shape: BoxShape.circle,
                      boxShadow: const <BoxShadow>[
                        BoxShadow(color: Color(0x38000000), blurRadius: 28, offset: Offset(0, 12)),
                      ],
                    ),
                    child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Medifirst',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Cepat Tanggap Untuk\nKesehatan Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      height: 1.38,
                    ),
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

/// Screen 02 — Login Screen strictly matching Figma `Onboarding/Login` (`103:2176`):
/// Full-screen Crimson->Plum->Teal gradient backdrop with centered floating white rounded card,
/// flat light-gray inputs (`Email`, `Kata sandi`), compact Teal `Login` button, `atau`,
/// flat light-gray `Login dengan Google`, and `Belum memiliki akun? Register`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _emailCtrl;
  final TextEditingController _passCtrl = TextEditingController(text: '••••••••');

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.state.profile.email);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _login() {
    widget.state.addActivity('Login ke Medifirst (${_emailCtrl.text.trim()})');
    context.go('/beranda');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: MedifirstColors.figmaBackdropGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.fromLTRB(26, 30, 26, 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Color(0x30000000), blurRadius: 24, offset: Offset(0, 10)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 30),
                    _figmaFlatInput(controller: _emailCtrl, hint: 'Email'),
                    const SizedBox(height: 22),
                    _figmaFlatInput(controller: _passCtrl, hint: 'Kata sandi', obscure: true),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: 136,
                      height: 42,
                      child: ElevatedButton(
                        key: const Key('login_submit_btn'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MedifirstColors.brandPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        onPressed: _login,
                        child: const Text('Login'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'atau',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MedifirstColors.neutralInput,
                          foregroundColor: MedifirstColors.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                        ),
                        onPressed: _login,
                        child: const Text('Login dengan Google'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        const Text(
                          'Belum memiliki akun? ',
                          style: TextStyle(fontSize: 12, color: MedifirstColors.textPrimary),
                        ),
                        GestureDetector(
                          onTap: () => context.push('/register'),
                          child: const Text(
                            'Register',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: MedifirstColors.brandCrimson,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen 03 — Register & Profil Medis Darurat strictly matching Figma `Onboarding/RegisterMedical` (`114:2624`):
/// Same floating white card over Crimson->Plum->Teal gradient with flat gray inputs for
/// Tinggi badan, Berat badan, Golongan darah, Riwayat alergi, Penyakit bawaan, Kontak darurat,
/// plus an expandable AI #2 critical medications panel (Antikoagulan, Insulin, Beta-Blocker).
class RegisterProfileScreen extends StatefulWidget {
  const RegisterProfileScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<RegisterProfileScreen> createState() => _RegisterProfileScreenState();
}

class _RegisterProfileScreenState extends State<RegisterProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _bloodCtrl;
  late TextEditingController _bpSysCtrl;
  late TextEditingController _bpDiaCtrl;
  late TextEditingController _allergyCtrl;
  late TextEditingController _conditionCtrl;
  late TextEditingController _contactCtrl;

  late bool _hypertension;
  late bool _diabetes;
  late bool _priorStroke;
  late bool _atrialFib;
  late bool _chd;
  late bool _asthma;
  late bool _anticoagulants;
  late bool _insulin;
  late bool _betaBlockers;
  bool _showAdvancedClinical = false;

  @override
  void initState() {
    super.initState();
    final p = widget.state.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _ageCtrl = TextEditingController(text: p.age.round().toString());
    _heightCtrl = TextEditingController(text: p.heightCm.round().toString());
    _weightCtrl = TextEditingController(text: p.weightKg.round().toString());
    _bloodCtrl = TextEditingController(text: p.bloodType);
    _bpSysCtrl = TextEditingController(text: p.baselineSystolicBp.round().toString());
    _bpDiaCtrl = TextEditingController(text: p.baselineDiastolicBp.round().toString());
    _allergyCtrl = TextEditingController(text: p.drugAllergies.join(', '));
    _conditionCtrl = TextEditingController(text: p.activeConditions.join(', '));
    _contactCtrl = TextEditingController(text: p.emergencyContact);
    _hypertension = p.hypertension;
    _diabetes = p.diabetes;
    _priorStroke = p.priorStrokeOrTia;
    _atrialFib = p.atrialFibrillation;
    _chd = p.coronaryHeartDisease;
    _asthma = p.asthmaCopd;
    _anticoagulants = p.anticoagulants;
    _insulin = p.insulinOrSulfonylurea;
    _betaBlockers = p.betaBlockers;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _bloodCtrl.dispose();
    _bpSysCtrl.dispose();
    _bpDiaCtrl.dispose();
    _allergyCtrl.dispose();
    _conditionCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final allergies = _allergyCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final condLower = _conditionCtrl.text.toLowerCase();
    final updated = widget.state.profile.copyWith(
      fullName: _nameCtrl.text.trim().isEmpty ? 'Budi Santoso' : _nameCtrl.text.trim(),
      age: double.tryParse(_ageCtrl.text.trim()) ?? 68,
      heightCm: double.tryParse(_heightCtrl.text.trim()) ?? 168,
      weightKg: double.tryParse(_weightCtrl.text.trim()) ?? 70,
      bloodType: _bloodCtrl.text.trim().isEmpty ? 'O+' : _bloodCtrl.text.trim(),
      baselineSystolicBp: double.tryParse(_bpSysCtrl.text.trim()) ?? 146,
      baselineDiastolicBp: double.tryParse(_bpDiaCtrl.text.trim()) ?? 90,
      emergencyContact: _contactCtrl.text.trim(),
      hypertension: _hypertension || condLower.contains('hipertensi'),
      diabetes: _diabetes || condLower.contains('diabetes'),
      priorStrokeOrTia: _priorStroke || condLower.contains('stroke'),
      atrialFibrillation: _atrialFib || condLower.contains('fibrilasi'),
      coronaryHeartDisease: _chd || condLower.contains('jantung'),
      asthmaCopd: _asthma || condLower.contains('asma'),
      anticoagulants: _anticoagulants,
      insulinOrSulfonylurea: _insulin,
      betaBlockers: _betaBlockers,
      drugAllergies: allergies,
    );
    await widget.state.updateProfile(updated);
    if (mounted) context.go('/beranda');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: MedifirstColors.figmaBackdropGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 370),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Color(0x30000000), blurRadius: 24, offset: Offset(0, 10)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text(
                      'Register',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _figmaFlatInput(controller: _nameCtrl, hint: 'Nama lengkap / Username'),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _figmaFlatInput(
                            controller: _heightCtrl,
                            hint: 'Tinggi badan (cm)',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _figmaFlatInput(
                            controller: _weightCtrl,
                            hint: 'Berat badan (kg)',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _figmaFlatInput(controller: _bloodCtrl, hint: 'Golongan darah (cth: O+)'),
                    const SizedBox(height: 14),
                    _figmaFlatInput(controller: _allergyCtrl, hint: 'Riwayat alergi'),
                    const SizedBox(height: 14),
                    _figmaFlatInput(controller: _conditionCtrl, hint: 'Penyakit bawaan'),
                    const SizedBox(height: 14),
                    _figmaFlatInput(controller: _contactCtrl, hint: 'Kontak darurat'),
                    const SizedBox(height: 10),

                    // Collapsible AI #2 Critical Medication & Baseline Guardrails
                    InkWell(
                      onTap: () => setState(() => _showAdvancedClinical = !_showAdvancedClinical),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              _showAdvancedClinical
                                  ? 'Sembunyikan Obat Kritis AI #2'
                                  : '+ Tambah Obat Kritis & Tensi (AI #2)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: MedifirstColors.brandPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showAdvancedClinical) ...<Widget>[
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _figmaFlatInput(
                              controller: _ageCtrl,
                              hint: 'Usia (thn)',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _figmaFlatInput(
                              controller: _bpSysCtrl,
                              hint: 'Sistolik',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _figmaFlatInput(
                              controller: _bpDiaCtrl,
                              hint: 'Diastolik',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: MedifirstColors.brandCrimson,
                        value: _anticoagulants,
                        onChanged: (v) => setState(() => _anticoagulants = v ?? false),
                        title: const Text('Antikoagulan (Warfarin/DOAC)', style: TextStyle(fontSize: 12.5)),
                      ),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: MedifirstColors.brandPrimary,
                        value: _insulin,
                        onChanged: (v) => setState(() => _insulin = v ?? false),
                        title: const Text('Insulin / Sulfonilurea', style: TextStyle(fontSize: 12.5)),
                      ),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: MedifirstColors.brandPrimary,
                        value: _betaBlockers,
                        onChanged: (v) => setState(() => _betaBlockers = v ?? false),
                        title: const Text('Beta-Blocker (Penurun Nadi)', style: TextStyle(fontSize: 12.5)),
                      ),
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      width: 140,
                      height: 42,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MedifirstColors.brandPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        onPressed: _save,
                        child: const Text('Register'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        const Text(
                          'Sudah memiliki akun? ',
                          style: TextStyle(fontSize: 12, color: MedifirstColors.textPrimary),
                        ),
                        GestureDetector(
                          onTap: () => context.go('/login'),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: MedifirstColors.brandCrimson,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _figmaFlatInput({
  required TextEditingController controller,
  required String hint,
  bool obscure = false,
  TextInputType? keyboardType,
}) {
  return TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboardType,
    style: const TextStyle(fontSize: 14, color: MedifirstColors.textPrimary),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13.5, color: MedifirstColors.textMuted),
      filled: true,
      fillColor: MedifirstColors.neutralInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: const BorderSide(color: MedifirstColors.brandPrimary, width: 1.5),
      ),
    ),
  );
}
