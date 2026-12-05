// Domain entities for Edukasi, Komunitas, Konsultasi, Aktivitas & Membership.

enum MembershipPlan { basic, member }

class EmergencyTopic {
  const EmergencyTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.durationLabel,
    required this.memberExclusive,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final String durationLabel;
  final bool memberExclusive;
  final List<String> steps;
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
  });

  final int id;
  final String author;
  final bool verifiedNakes;
  final String body;
  final int likes;
  final bool likedByMe;

  CommunityPost toggleLike() => CommunityPost(
        id: id,
        author: author,
        verifiedNakes: verifiedNakes,
        body: body,
        likes: likedByMe ? likes - 1 : likes + 1,
        likedByMe: !likedByMe,
      );
}

class MedicalEventInfo {
  const MedicalEventInfo({
    required this.title,
    required this.dateAndPlace,
    required this.organizer,
    required this.socialHandle,
  });

  final String title;
  final String dateAndPlace;
  final String organizer;
  final String socialHandle;
}

const List<EmergencyTopic> kMedifirstTopics = <EmergencyTopic>[
  EmergencyTopic(
    id: 'cpr',
    title: 'CPR / Resusitasi',
    subtitle: 'Video + Kuis Member',
    durationLabel: '04:15',
    memberExclusive: true,
    steps: <String>[
      'Pastikan lingkungan aman, tepuk bahu & cek respons napas korban.',
      'Minta orang sekitar menekan SOS / menghubungi PSC 119 & ambil AED.',
      'Lakukan kompresi dada di tengah dada (100–120x/menit, kedalaman 5–6 cm).',
    ],
  ),
  EmergencyTopic(
    id: 'choking',
    title: 'Tersedak (Heimlich)',
    subtitle: 'Ringkasan + Video',
    durationLabel: '03:20',
    memberExclusive: true,
    steps: <String>[
      'Tanyakan apakah korban masih dapat batuk atau mengeluarkan suara.',
      'Berikan 5 tepukan punggung tegas di antara kedua tulang belikat.',
      'Lakukan 5 dorongan perut (abdominal thrusts) di atas pusar jika sumbatan belum keluar.',
    ],
  ),
  EmergencyTopic(
    id: 'fainting',
    title: 'Pingsan / Sinkop',
    subtitle: 'Ringkasan + Video',
    durationLabel: '02:50',
    memberExclusive: true,
    steps: <String>[
      'Baringkan korban telentang di area aman dan longgarkan pakaian ketat.',
      'Angkat kedua tungkai sekitar 30 cm untuk membantu aliran darah ke otak.',
      'Jika tidak sadar >1 menit atau napas terganggu, segera aktifkan SOS / PSC 119.',
    ],
  ),
  EmergencyTopic(
    id: 'stroke',
    title: 'Pertolongan Stroke',
    subtitle: 'Gratis untuk Semua',
    durationLabel: '03:45',
    memberExclusive: false,
    steps: <String>[
      'Lakukan skrining B.E.F.A.S.T. dan catat waktu awal gejala (Golden Window 4,5 jam).',
      'Jangan beri makan, minum, atau obat apa pun melalui mulut.',
      'Segera tekan SOS & sampaikan riwayat obat antikoagulan ke tim IGD.',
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
];

const List<MedicalEventInfo> kMedifirstEvents = <MedicalEventInfo>[
  MedicalEventInfo(
    title: 'Donor Darah & Cek Tensi Gratis',
    dateAndPlace: 'Sabtu, 12 Des · Lapangan Sabuga Bandung',
    organizer: 'PMI Kota Bandung',
    socialHandle: '@pmikotabandung',
  ),
  MedicalEventInfo(
    title: 'Pelatihan BHD & CPR Masyarakat Awam',
    dateAndPlace: 'Minggu, 20 Des · Auditorium FK UNPAD',
    organizer: 'Medifirst × PSC 119 Bandung',
    socialHandle: '@medifirst.id',
  ),
];
