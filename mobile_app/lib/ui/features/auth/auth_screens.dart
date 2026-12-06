import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 01 — Medifirst Splash Screen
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
      body: Container(
        decoration: const BoxDecoration(gradient: MedifirstColors.brandGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Spacer(),
                Container(
                  width: 100,
                  height: 100,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8)),
                    ],
                  ),
                  child: Image.asset(
                    'assets/medifirst_icon.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Medifirst',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Respons Darurat Medis 1 km · Smartwatch BLE\nB.E.F.A.S.T. · Dehidrasi · SEPSIS · Asisten Medico',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFF1F5F9), fontSize: 13, height: 1.45),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: MedifirstColors.brandCrimson,
                    ),
                    onPressed: () => context.go('/login'),
                    child: const Text('Mulai Sekarang →'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen 02 — Login / Register Entry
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandSoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Image.asset(
                      'assets/medifirst_icon.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Medifirst',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Flutter Mobile App · Dual-AI Live',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Masuk ke Akun Anda',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Apakah pengguna sudah sign in? Masuk atau daftar profil medis darurat untuk triase AI #2 yang personal.',
                style: TextStyle(fontSize: 13, color: MedifirstColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 18),
              MedifirstCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: _emailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email / Nomor Telepon',
                        prefixIcon: Icon(Icons.email_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata Sandi',
                        prefixIcon: Icon(Icons.lock_outline_rounded, size: 19),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: const Key('login_submit_btn'),
                        onPressed: _login,
                        child: const Text('Masuk'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _login,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
                        label: const Text('Lanjutkan dengan Google'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              MedifirstCard(
                backgroundColor: MedifirstColors.brandSoft,
                borderColor: MedifirstColors.brandSoftBorder,
                child: Row(
                  children: <Widget>[
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Pengguna baru?',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Isi Profil Medis Darurat (Antikoagulan, Alergi, Riwayat) + Izin GPS/Kamera.',
                            style: TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => context.push('/register'),
                      child: const Text('Daftar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const SafetyDisclaimerText(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Screen 03 — Register & Profil Medis Darurat (Directly feeds AI #2 Medical History Fusion!)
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
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final allergies = _allergyCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final updated = widget.state.profile.copyWith(
      fullName: _nameCtrl.text.trim().isEmpty ? 'Budi Santoso' : _nameCtrl.text.trim(),
      age: double.tryParse(_ageCtrl.text.trim()) ?? 68,
      heightCm: double.tryParse(_heightCtrl.text.trim()) ?? 168,
      weightKg: double.tryParse(_weightCtrl.text.trim()) ?? 70,
      bloodType: _bloodCtrl.text.trim().isEmpty ? 'O+' : _bloodCtrl.text.trim(),
      baselineSystolicBp: double.tryParse(_bpSysCtrl.text.trim()) ?? 146,
      baselineDiastolicBp: double.tryParse(_bpDiaCtrl.text.trim()) ?? 90,
      emergencyContact: _contactCtrl.text.trim(),
      hypertension: _hypertension,
      diabetes: _diabetes,
      priorStrokeOrTia: _priorStroke,
      atrialFibrillation: _atrialFib,
      coronaryHeartDisease: _chd,
      asthmaCopd: _asthma,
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
      appBar: AppBar(title: const Text('Profil Medis Darurat (AI #2)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MedifirstCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Identitas & Baseline Klinis',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Usia (Tahun)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _bloodCtrl,
                          decoration: const InputDecoration(labelText: 'Gol. Darah'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _heightCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Tinggi Badan (cm)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _weightCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Berat Badan (kg)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _bpSysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Sistolik (mmHg)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _bpDiaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Diastolik (mmHg)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            MedifirstCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Riwayat Penyakit & Obat Kritis (Masukan AI #2)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _hypertension,
                    onChanged: (v) => setState(() => _hypertension = v ?? false),
                    title: const Text('Hipertensi'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _diabetes,
                    onChanged: (v) => setState(() => _diabetes = v ?? false),
                    title: const Text('Diabetes Melitus'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _priorStroke,
                    onChanged: (v) => setState(() => _priorStroke = v ?? false),
                    title: const Text('Riwayat Stroke / TIA'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _atrialFib,
                    onChanged: (v) => setState(() => _atrialFib = v ?? false),
                    title: const Text('Fibrilasi Atrium'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _chd,
                    onChanged: (v) => setState(() => _chd = v ?? false),
                    title: const Text('Penyakit Jantung Koroner'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _asthma,
                    onChanged: (v) => setState(() => _asthma = v ?? false),
                    title: const Text('Asma / PPOK'),
                  ),
                  const Divider(),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: MedifirstColors.emergencyRed,
                    value: _anticoagulants,
                    onChanged: (v) => setState(() => _anticoagulants = v ?? false),
                    title: const Text(
                      'Antikoagulan (Warfarin / DOAC) — Peringatan IGD',
                      style: TextStyle(fontWeight: FontWeight.w700, color: MedifirstColors.emergencyDarkText),
                    ),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _insulin,
                    onChanged: (v) => setState(() => _insulin = v ?? false),
                    title: const Text('Insulin / Sulfonilurea (Waspada Hipoglikemia)'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _betaBlockers,
                    onChanged: (v) => setState(() => _betaBlockers = v ?? false),
                    title: const Text('Beta-Blocker (Penyesuaian HR)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _allergyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Alergi Obat (pisahkan koma)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _contactCtrl,
                    decoration: const InputDecoration(labelText: 'Kontak Darurat Keluarga'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Simpan Profil & Lanjut ke Beranda'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
