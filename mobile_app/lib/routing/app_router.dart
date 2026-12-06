import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/core/app_state.dart';
import '../ui/core/widgets/medifirst_scaffold.dart';
import '../ui/features/auth/auth_screens.dart';
import '../ui/features/community/community_screens.dart';
import '../ui/features/education/befast_runner_screen.dart';
import '../ui/features/education/cancer_caution_quiz_screen.dart';
import '../ui/features/education/dehydration_screen.dart';
import '../ui/features/education/dual_ai_result_screen.dart';
import '../ui/features/education/edukasi_screens.dart';
import '../ui/features/education/melanoma_abcde_screen.dart';
import '../ui/features/education/sepsis_screen.dart';
import '../ui/features/emergency/emergency_screens.dart';
import '../ui/features/home/beranda_screen.dart';
import '../ui/features/home/smartwatch_screen.dart';
import '../ui/features/profile/profile_screens.dart';

/// Declarative GoRouter tree covering all 16 Medifirst screens + 4 persistent Bottom Nav tabs.
GoRouter createMedifirstRouter(
  MedifirstAppState state, {
  String initialLocation = '/',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (context, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, _) => LoginScreen(state: state),
      ),
      GoRoute(
        path: '/register',
        builder: (context, _) => RegisterProfileScreen(state: state),
      ),
      // 4 Persistent Bottom Navigation Tabs (Beranda · Edukasi · Komunitas · Profil)
      StatefulShellRoute.indexedStack(
        builder: (context, _, navigationShell) => MedifirstNavShell(
          navigationShell: navigationShell,
        ),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/beranda',
                builder: (context, _) => BerandaScreen(state: state),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/edukasi',
                builder: (context, _) => EdukasiHubScreen(state: state),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/komunitas',
                builder: (context, _) => KomunitasScreen(state: state),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profil',
                builder: (context, _) => ProfilScreen(state: state),
              ),
            ],
          ),
        ],
      ),
      // Detail & Emergency Full-Screen Flows (Screens 05, 06, 07, 08, 10, 11, 12, 14, 16)
      GoRoute(
        path: '/smartwatch',
        builder: (context, _) => SmartwatchScreen(state: state),
      ),
      GoRoute(
        path: '/sos-pasien',
        builder: (context, _) => SosPasienScreen(state: state),
      ),
      GoRoute(
        path: '/sos-nakes',
        builder: (context, _) => SosNakesScreen(state: state),
      ),
      GoRoute(
        path: '/sos-call',
        builder: (context, _) => EmergencyCallScreen(state: state),
      ),
      GoRoute(
        path: '/sos-chat',
        builder: (context, _) => EmergencyChatScreen(state: state),
      ),
      GoRoute(
        path: '/p3k',
        builder: (context, _) => AksiP3kScreen(state: state),
      ),
      GoRoute(
        path: '/topik',
        builder: (context, _) => TopicDetailScreen(state: state),
      ),
      GoRoute(
        path: '/befast',
        builder: (context, _) => BefastRunnerScreen(state: state),
      ),
      GoRoute(
        path: '/melanoma',
        builder: (context, _) => MelanomaAbcdeScreen(state: state),
      ),
      GoRoute(
        path: '/caution-quiz',
        builder: (context, _) => CancerCautionQuizScreen(state: state),
      ),
      GoRoute(
        path: '/dehidrasi',
        builder: (context, _) => DehydrationScreen(state: state),
      ),
      GoRoute(
        path: '/sepsis',
        builder: (context, _) => SepsisScreen(state: state),
      ),
      GoRoute(
        path: '/hasil-ai',
        builder: (context, _) => DualAiResultScreen(state: state),
      ),
      GoRoute(
        path: '/konsultasi',
        builder: (context, _) => KonsultasiDokterScreen(state: state),
      ),
      GoRoute(
        path: '/membership',
        builder: (context, _) => MembershipScreen(state: state),
      ),
    ],
    errorBuilder: (context, routerState) => Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => context.go('/beranda'),
          child: const Text('Kembali ke Beranda'),
        ),
      ),
    ),
  );
}
