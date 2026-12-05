-- =============================================================================
-- Medifirst Pilot Campus Demo Seed (Bandung — ITB / Sabuga Area)
-- Run AFTER 001_medifirst_core_schema.sql in Supabase SQL Editor to test
-- the real PostGIS 1 km spherical responder search:
--
--   SELECT * FROM public.find_nearby_responders(-6.8915, 107.6107, 1000);
-- =============================================================================

INSERT INTO public.verified_responders (
    id, user_id, full_name, tier, certification_label, verification_status, is_available, last_location
)
VALUES
    (
        '11111111-1111-1111-1111-111111111101',
        NULL,
        'dr. Nadia Putri (Klinik Pratama Kampus)',
        'Medical Partner',
        'STR Aktif · Dokter Umum IGD',
        'verified',
        TRUE,
        ST_SetSRID(ST_MakePoint(107.6119, -6.8906), 4326)::geography
    ),
    (
        '11111111-1111-1111-1111-111111111102',
        NULL,
        'Bima Pratama (KSR PMI Unit Kampus)',
        'Verified First Aider',
        'Sertifikat BHD & Pertolongan Pertama PMI',
        'verified',
        TRUE,
        ST_SetSRID(ST_MakePoint(107.6083, -6.8932), 4326)::geography
    ),
    (
        '11111111-1111-1111-1111-111111111103',
        NULL,
        'Pos Keamanan Gerbang Utama',
        'Community Helper',
        'Petugas K3 / Security Terdaftar',
        'verified',
        TRUE,
        ST_SetSRID(ST_MakePoint(107.6148, -6.8938), 4326)::geography
    )
ON CONFLICT (id) DO NOTHING;

-- Quick verification query (should return all 3 responders sorted by distance_m):
-- SELECT responder_id, full_name, tier, distance_m, estimated_eta_min
-- FROM public.find_nearby_responders(-6.8915, 107.6107, 1000);
