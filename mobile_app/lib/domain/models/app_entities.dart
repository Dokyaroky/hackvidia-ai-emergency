// Domain entities for Edukasi, Komunitas, Konsultasi, Riwayat, Medico Chat & Membership.

enum MembershipPlan { basic, member }

class TopicQuizQuestion {
  const TopicQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class EmergencyTopic {
  const EmergencyTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.durationLabel,
    required this.memberExclusive,
    required this.bodyPart,
    required this.urgency,
    required this.description,
    required this.steps,
    required this.quizQuestions,
  });

  final String id;
  final String title;
  final String subtitle;
  final String durationLabel;
  final bool memberExclusive;
  final String bodyPart; // Dada | Kepala | Leher | Kulit | Sendi | Tubuh
  final String urgency; // Darurat | Ringan
  final String description;
  final List<String> steps;
  final List<TopicQuizQuestion> quizQuestions;
}

class DoctorInfo {
  const DoctorInfo({
    required this.name,
    required this.specialtyKey,
    required this.specialtyLabel,
    required this.experienceLabel,
    required this.feeLabel,
  });

  final String name;
  final String specialtyKey;
  final String specialtyLabel;
  final String experienceLabel;
  final String feeLabel;
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.author,
    required this.verifiedNakes,
    required this.body,
    required this.likes,
    required this.likedByMe,
    this.commentsCount = 3,
    this.timeAgo = 'Baru saja',
  });

  final int id;
  final String author;
  final bool verifiedNakes;
  final String body;
  final int likes;
  final bool likedByMe;
  final int commentsCount;
  final String timeAgo;

  CommunityPost toggleLike() => CommunityPost(
        id: id,
        author: author,
        verifiedNakes: verifiedNakes,
        body: body,
        likes: likedByMe ? likes - 1 : likes + 1,
        likedByMe: !likedByMe,
        commentsCount: commentsCount,
        timeAgo: timeAgo,
      );
}

class MedicalEventInfo {
  const MedicalEventInfo({
    required this.id,
    required this.title,
    required this.dateAndPlace,
    required this.organizer,
    required this.socialHandle,
    this.category = 'Kesehatan',
  });

  final String id;
  final String title;
  final String dateAndPlace;
  final String organizer;
  final String socialHandle;
  final String category;
}

class MedicoChatMessage {
  const MedicoChatMessage({
    required this.id,
    required this.sender,
    required this.isUser,
    required this.text,
    required this.timeLabel,
    this.emergencyMode = false,
    this.suggestSos = false,
    this.sources = const <String>[],
    this.recommendedRoute,
    this.recommendedLabel,
  });

  final int id;
  final String sender;
  final bool isUser;
  final String text;
  final String timeLabel;
  final bool emergencyMode;
  final bool suggestSos;
  final List<String> sources;
  final String? recommendedRoute;
  final String? recommendedLabel;
}

class SosHistoryEntry {
  const SosHistoryEntry({
    required this.eventId,
    required this.direction, // 'sent' | 'received'
    required this.timestamp,
    required this.location,
    required this.summary,
    required this.statusLabel,
  });

  final String eventId;
  final String direction;
  final String timestamp;
  final String location;
  final String summary;
  final String statusLabel;
}

class EduHistoryEntry {
  const EduHistoryEntry({
    required this.topicTitle,
    required this.timestamp,
    required this.statusLabel,
    required this.accuracyPct,
  });

  final String topicTitle;
  final String timestamp;
  final String statusLabel;
  final int accuracyPct;
}

class TestHistoryEntry {
  const TestHistoryEntry({
    required this.testName,
    required this.timestamp,
    required this.verdict,
    required this.isHighRisk,
  });

  final String testName;
  final String timestamp;
  final String verdict;
  final bool isHighRisk;
}

const List<EmergencyTopic> kMedifirstTopics = <EmergencyTopic>[
  EmergencyTopic(
    id: 'cpr',
    title: 'CPR / Resusitasi',
    subtitle: 'Video + Kuis Plus',
    durationLabel: '04:15',
    memberExclusive: true,
    bodyPart: 'Dada',
    urgency: 'Darurat',
    description:
        'CPR (Cardiopulmonary Resuscitation) atau RJP adalah tindakan penyelamatan nyawa saat jantung atau napas korban berhenti mendadak.',
    steps: <String>[
      'Pastikan lingkungan aman, tepuk bahu & cek respons napas korban.',
      'Minta orang sekitar menekan SOS / menghubungi PSC 119 & ambil AED.',
      'Lakukan kompresi dada di tengah dada (100–120x/menit, kedalaman 5–6 cm).',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Saat melakukan CPR pada orang dewasa yang tidak sadar dan tidak bernapas, berapa kecepatan kompresi dada yang tepat (AHA)?',
        options: <String>[
          '60–80 kali per menit',
          '80–100 kali per menit',
          '100–120 kali per menit',
        ],
        correctIndex: 2,
        explanation: 'Pedoman AHA merekomendasikan kompresi dada 100–120x/menit dengan kedalaman 5–6 cm.',
      ),
      TopicQuizQuestion(
        question: 'Apa langkah pertama sebelum menyentuh korban tidak sadar?',
        options: <String>[
          'Pastikan keamanan area sekitar dan cek respons korban',
          'Langsung memberi air minum',
          'Menunggu 10 menit terlebih dahulu',
        ],
        correctIndex: 0,
        explanation: 'Selalu terapkan prinsip 3A (Aman Diri, Aman Lingkungan, Aman Korban) lalu cek respons & napas.',
      ),
    ],
  ),
  EmergencyTopic(
    id: 'choking',
    title: 'Tersedak (Heimlich)',
    subtitle: 'Ringkasan + Video',
    durationLabel: '03:20',
    memberExclusive: true,
    bodyPart: 'Leher',
    urgency: 'Darurat',
    description:
        'Penanganan cepat sumbatan jalan napas akibat makanan atau benda asing menggunakan teknik tepukan punggung dan dorongan perut (Heimlich).',
    steps: <String>[
      'Tanyakan apakah korban masih dapat batuk atau mengeluarkan suara.',
      'Berikan 5 tepukan punggung tegas di antara kedua tulang belikat.',
      'Lakukan 5 dorongan perut (abdominal thrusts) di atas pusar jika sumbatan belum keluar.',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Di mana posisi kepalan tangan saat melakukan manuver Heimlich pada orang dewasa?',
        options: <String>[
          'Sedikit di atas pusar dan di bawah tulang dada',
          'Di bagian leher atas',
          'Di punggung bawah',
        ],
        correctIndex: 0,
        explanation: 'Dorongan diarahkan ke dalam dan ke atas tepat di atas pusar untuk mengeluarkan sumbatan.',
      ),
    ],
  ),
  EmergencyTopic(
    id: 'fainting',
    title: 'Pingsan / Sinkop',
    subtitle: 'Ringkasan + Video',
    durationLabel: '02:50',
    memberExclusive: true,
    bodyPart: 'Kepala',
    urgency: 'Darurat',
    description:
        'Kehilangan kesadaran sementara akibat penurunan aliran darah ke otak. Penanganan awal yang benar mencegah cedera sekunder.',
    steps: <String>[
      'Baringkan korban telentang di area aman dan longgarkan pakaian ketat.',
      'Angkat kedua tungkai sekitar 30 cm untuk membantu aliran darah ke otak.',
      'Jika tidak sadar >1 menit atau napas terganggu, segera aktifkan SOS / PSC 119.',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Apa posisi tubuh yang dianjurkan untuk korban pingsan yang bernapas normal tanpa cedera?',
        options: <String>[
          'Langsung didudukkan tegak',
          'Dibaringkan telentang dengan kedua kaki sedikit ditinggikan (~30 cm)',
          'Diberi kopi panas secepatnya',
        ],
        correctIndex: 1,
        explanation: 'Meninggikan tungkai membantu aliran balik darah menuju jantung dan otak.',
      ),
    ],
  ),
  EmergencyTopic(
    id: 'cuts',
    title: 'Luka Sayat',
    subtitle: 'Gratis untuk Semua',
    durationLabel: '02:30',
    memberExclusive: false,
    bodyPart: 'Kulit',
    urgency: 'Ringan',
    description:
        'Pertolongan pertama untuk menghentikan perdarahan ringan hingga sedang serta mencegah infeksi luka terbuka.',
    steps: <String>[
      'Tekan langsung area luka menggunakan kasa steril atau kain bersih selama 5–10 menit.',
      'Tinggikan bagian tubuh yang luka di atas posisi jantung jika memungkinkan.',
      'Bilas luka ringan dengan air mengalir bersih, oles antiseptik, lalu tutup kasa steril.',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Bagaimana cara paling efektif menghentikan perdarahan pada luka sayat?',
        options: <String>[
          'Menekan langsung luka dengan kasa/kain bersih secara konsisten',
          'Mengoleskan pasta gigi atau bubuk kopi',
          'Membiarkan darah mengalir agar bersih',
        ],
        correctIndex: 0,
        explanation: 'Tekanan langsung dengan kain/kasa bersih membantu pembekuan darah tanpa memicu infeksi.',
      ),
    ],
  ),
  EmergencyTopic(
    id: 'sprain',
    title: 'Terkilir (R.I.C.E.)',
    subtitle: 'Gratis untuk Semua',
    durationLabel: '02:45',
    memberExclusive: false,
    bodyPart: 'Sendi',
    urgency: 'Ringan',
    description:
        'Penanganan awal cedera ligamen atau keseleo pergelangan kaki/tangan dengan metode R.I.C.E. untuk meredakan nyeri dan bengkak.',
    steps: <String>[
      'Rest: Istirahatkan sendi dan hindari menumpu beban berat.',
      'Ice: Kompres dingin berbalut kain selama 15–20 menit tiap 2–3 jam.',
      'Compression & Elevation: Balut elastis ringan dan posisikan lebih tinggi dari jantung.',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Apa kepanjangan metode R.I.C.E. untuk pertolongan pertama terkilir?',
        options: <String>[
          'Rest, Ice, Compression, Elevation',
          'Run, Ignore, Compress, Exercise',
          'Rub, Ice, Cut, Elevate',
        ],
        correctIndex: 0,
        explanation: 'Metode R.I.C.E. (Rest, Ice, Compression, Elevation) efektif menekan bengkak 24–48 jam pertama.',
      ),
    ],
  ),
  EmergencyTopic(
    id: 'stroke',
    title: 'Pertolongan Stroke',
    subtitle: 'Gratis untuk Semua',
    durationLabel: '03:45',
    memberExclusive: false,
    bodyPart: 'Kepala',
    urgency: 'Darurat',
    description:
        'Penanganan cepat pada Golden Window 4,5 jam sangat menentukan peluang pemulihan pasien dugaan stroke akut.',
    steps: <String>[
      'Lakukan skrining B.E.F.A.S.T. dan catat waktu awal gejala (Golden Window 4,5 jam).',
      'Jangan beri makan, minum, atau obat apa pun melalui mulut.',
      'Segera tekan SOS & sampaikan riwayat obat antikoagulan ke tim IGD.',
    ],
    quizQuestions: <TopicQuizQuestion>[
      TopicQuizQuestion(
        question: 'Berapa lama batas maksimal Golden Window terapi trombolisis IV pada stroke iskemik akut?',
        options: <String>[
          '4,5 jam sejak onset gejala',
          '24 jam sejak onset gejala',
          '3 hari sejak gejala muncul',
        ],
        correctIndex: 0,
        explanation: 'Terapi trombolisis IV paling optimal diberikan dalam batas maksimal 4,5 jam (270 menit).',
      ),
    ],
  ),
];

const List<DoctorInfo> kMedifirstDoctors = <DoctorInfo>[
  DoctorInfo(
    name: 'dr. Rina Wijaya, Sp.N',
    specialtyKey: 'saraf',
    specialtyLabel: 'Saraf (Stroke)',
    experienceLabel: '11 thn · ★ 4.9',
    feeLabel: 'Rp 45.000',
  ),
  DoctorInfo(
    name: 'dr. Hendra Kusuma, Sp.JP',
    specialtyKey: 'jantung',
    specialtyLabel: 'Jantung',
    experienceLabel: '9 thn · ★ 4.8',
    feeLabel: 'Rp 50.000',
  ),
  DoctorInfo(
    name: 'dr. Nadia Putri',
    specialtyKey: 'umum',
    specialtyLabel: 'Dokter Umum',
    experienceLabel: '5 thn · ★ 4.9',
    feeLabel: 'Rp 25.000',
  ),
  DoctorInfo(
    name: 'dr. Clara Santoso, Sp.DVE',
    specialtyKey: 'kulit',
    specialtyLabel: 'Kulit (Melanoma)',
    experienceLabel: '8 thn · ★ 4.9',
    feeLabel: 'Rp 55.000',
  ),
];

const List<MedicalEventInfo> kMedifirstEvents = <MedicalEventInfo>[
  MedicalEventInfo(
    id: 'ev_donor',
    title: 'Donor Darah & Cek Tensi Gratis',
    dateAndPlace: '9–12 Desember 2026 · Gedung FK & Lapangan Sabuga',
    organizer: 'PMI × Medifirst',
    socialHandle: '@pmi_id',
    category: 'Donor Darah',
  ),
  MedicalEventInfo(
    id: 'ev_p3k',
    title: 'Pelatihan & Sertifikasi P3K (K3)',
    dateAndPlace: '20 Desember 2026 · Hotel Aston / Hybrid Online',
    organizer: 'Medifirst Academy',
    socialHandle: '@medifirst.id',
    category: 'Sertifikasi K3',
  ),
  MedicalEventInfo(
    id: 'ev_cpr',
    title: 'Pelatihan BHD & CPR Masyarakat Awam',
    dateAndPlace: '3 Januari 2027 · Auditorium FK & PSC 119',
    organizer: 'Medifirst × PSC 119',
    socialHandle: '@psc119_id',
    category: 'Pelatihan CPR',
  ),
  MedicalEventInfo(
    id: 'ev_skin',
    title: 'All About Skin Health & Deteksi Dini Melanoma',
    dateAndPlace: '30 Januari 2027 · Kasablanka Hall / Live Webinar',
    organizer: 'Perdoski × Medifirst',
    socialHandle: '@medifirst.id',
    category: 'Seminar Medis',
  ),
];
