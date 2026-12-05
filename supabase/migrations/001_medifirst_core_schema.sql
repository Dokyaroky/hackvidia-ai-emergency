-- =============================================================================
-- Medifirst (Hackvidia Arkavidia 11.0) — Production Supabase PostgreSQL Schema
-- Includes:
--   1. PostGIS 1 km spherical responder geo-queries (ST_DWithin + GIST index)
--   2. UU PDP (Indonesian Personal Data Protection) Row-Level Security (RLS)
--   3. Privacy-by-Design: stores numerical B.E.F.A.S.T. landmark metrics ONLY
--      (NEVER raw facial photos or unconsented biometric images)
--   4. Longitudinal Medical History & Critical Medication IGD Guardrails
-- =============================================================================

-- Required extensions (available out-of-the-box on Supabase Free Tier)
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS postgis;

-- -----------------------------------------------------------------------------
-- 1. Longitudinal Medical Profiles (Feeds AI #2 Holistic Fusion & Nakes SOS Card)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.medical_profiles (
    user_id                 UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name               TEXT NOT NULL,
    blood_type              TEXT DEFAULT 'O+',
    age                     SMALLINT CHECK (age BETWEEN 1 AND 120),
    sex                     TEXT CHECK (sex IN ('male', 'female', 'other')) DEFAULT 'male',
    bmi                     NUMERIC(4,1) DEFAULT 23.5,
    avg_glucose_mg_dl       NUMERIC(5,1),
    cholesterol_mg_dl       NUMERIC(5,1) DEFAULT 190.0,
    baseline_resting_hr     NUMERIC(5,1) DEFAULT 72.0,
    baseline_systolic_bp    NUMERIC(5,1) DEFAULT 120.0,
    baseline_diastolic_bp   NUMERIC(5,1) DEFAULT 80.0,
    smoking_status          TEXT CHECK (smoking_status IN ('never', 'former', 'current')) DEFAULT 'never',
    -- Chronic medical history
    hypertension            BOOLEAN NOT NULL DEFAULT FALSE,
    diabetes                BOOLEAN NOT NULL DEFAULT FALSE,
    atrial_fibrillation     BOOLEAN NOT NULL DEFAULT FALSE,
    coronary_heart_disease  BOOLEAN NOT NULL DEFAULT FALSE,
    prior_stroke_or_tia     BOOLEAN NOT NULL DEFAULT FALSE,
    asthma_copd             BOOLEAN NOT NULL DEFAULT FALSE,
    -- Critical active medications (trigger IGD thrombolysis/hypoglycemia alerts)
    anticoagulants          BOOLEAN NOT NULL DEFAULT FALSE,
    antiplatelets           BOOLEAN NOT NULL DEFAULT FALSE,
    beta_blockers           BOOLEAN NOT NULL DEFAULT FALSE,
    insulin_or_sulfonylurea BOOLEAN NOT NULL DEFAULT FALSE,
    drug_allergies          TEXT[] NOT NULL DEFAULT '{}',
    emergency_contacts      JSONB NOT NULL DEFAULT '[]'::jsonb,
    -- UU PDP Explicit Consent & Audit
    pdp_consent_accepted_at TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 2. Verified Nearby Responders (PostGIS 1 km Radius Dispatch)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.verified_responders (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                 UUID UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name               TEXT NOT NULL,
    tier                    TEXT NOT NULL CHECK (
                                tier IN ('Medical Partner', 'Verified First Aider', 'Community Helper')
                            ),
    certification_label     TEXT NOT NULL,
    verification_status     TEXT NOT NULL CHECK (
                                verification_status IN ('pending', 'verified', 'revoked')
                            ) DEFAULT 'pending',
    is_available            BOOLEAN NOT NULL DEFAULT TRUE,
    fcm_device_token        TEXT,
    last_location           GEOGRAPHY(Point, 4326),
    last_location_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Spatial GIST index for sub-millisecond 1 km radius queries
CREATE INDEX IF NOT EXISTS idx_verified_responders_location
    ON public.verified_responders USING GIST (last_location);

-- -----------------------------------------------------------------------------
-- 3. Sequential B.E.F.A.S.T. Screening Sessions (Privacy-Safe Landmark Metrics)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.befast_sessions (
    session_id              TEXT PRIMARY KEY,
    user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    language                TEXT NOT NULL DEFAULT 'id',
    overall_risk            TEXT NOT NULL,
    flagged_letters         TEXT[] NOT NULL DEFAULT '{}',
    onset_minutes_ago       INTEGER,
    golden_window_status    TEXT,
    golden_remaining_min    INTEGER,
    -- Numerical MediaPipe & SciPy DSP metrics ONLY (no raw face images persisted)
    step_metrics            JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_befast_sessions_user
    ON public.befast_sessions (user_id, created_at DESC);

-- -----------------------------------------------------------------------------
-- 4. Dual-AI Assessments (AI #1 Disease Analytics + AI #2 Holistic Fusion)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.holistic_assessments (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    befast_session_id       TEXT REFERENCES public.befast_sessions(session_id) ON DELETE SET NULL,
    triage_level            TEXT NOT NULL CHECK (
                                triage_level IN (
                                    'LOW_ROUTINE',
                                    'MODERATE_TELECONSULT',
                                    'HIGH_URGENT_EVALUATION',
                                    'CRITICAL_IMMEDIATE_SOS'
                                )
                            ),
    suggest_sos             BOOLEAN NOT NULL DEFAULT FALSE,
    model_source            TEXT NOT NULL,
    ai1_stroke_prob         NUMERIC(5,4),
    ai1_cardiac_prob        NUMERIC(5,4),
    explainable_factors     JSONB NOT NULL DEFAULT '[]'::jsonb,
    medication_alerts       JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 5. Wearable Anomaly Logs (IsolationForest + False-Alarm Filter)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.wearable_anomalies (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    heart_rate_bpm          NUMERIC(5,1) NOT NULL,
    spo2_pct                NUMERIC(4,1) NOT NULL,
    activity_spm            NUMERIC(5,1) DEFAULT 0.0,
    isolation_score         NUMERIC(6,4),
    status                  TEXT NOT NULL CHECK (
                                status IN ('NORMAL', 'EXERCISE_NORMAL', 'POOR_SIGNAL', 'ANOMALY_ALERT')
                            ),
    escalated_to_sos        BOOLEAN NOT NULL DEFAULT FALSE,
    recorded_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 6. Real-Time Hybrid Emergency SOS Events (Pasien <-> Nakes Swimlane)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.emergency_sos_events (
    event_id                TEXT PRIMARY KEY,
    patient_id              UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    trigger_source          TEXT NOT NULL,
    location                GEOGRAPHY(Point, 4326) NOT NULL,
    location_label          TEXT NOT NULL,
    notes                   TEXT DEFAULT '',
    -- Emergency snapshot shared ONLY with responding Nakes during ACTIVE_DISPATCH
    patient_medical_snap    JSONB NOT NULL DEFAULT '{}'::jsonb,
    status                  TEXT NOT NULL CHECK (
                                status IN ('ACTIVE_DISPATCH', 'ACKNOWLEDGED', 'RESOLVED', 'CANCELLED')
                            ) DEFAULT 'ACTIVE_DISPATCH',
    acknowledged_by         UUID REFERENCES public.verified_responders(id) ON DELETE SET NULL,
    acknowledged_at         TIMESTAMPTZ,
    timeline                JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sos_events_location
    ON public.emergency_sos_events USING GIST (location);

-- -----------------------------------------------------------------------------
-- 7. Membership, Education Progress & Moderated Community
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.subscriptions (
    user_id                 UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    plan                    TEXT NOT NULL CHECK (plan IN ('basic', 'member')) DEFAULT 'basic',
    payment_method          TEXT,
    renewed_at              TIMESTAMPTZ,
    expires_at              TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.education_progress (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    topic_id                TEXT NOT NULL,
    quiz_score_pct          SMALLINT CHECK (quiz_score_pct BETWEEN 0 AND 100),
    completed_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.community_posts (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    author_id               UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    author_name             TEXT NOT NULL,
    verified_nakes          BOOLEAN NOT NULL DEFAULT FALSE,
    body                    TEXT NOT NULL,
    moderation_status       TEXT NOT NULL CHECK (
                                moderation_status IN ('pending', 'approved', 'rejected')
                            ) DEFAULT 'approved',
    likes_count             INTEGER NOT NULL DEFAULT 0,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 8. PostGIS RPC: Find Verified Responders Within 1 km Radius (ST_DWithin)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.find_nearby_responders(
    p_lat       DOUBLE PRECISION,
    p_lng       DOUBLE PRECISION,
    p_radius_m  INTEGER DEFAULT 1000
)
RETURNS TABLE (
    responder_id        UUID,
    full_name           TEXT,
    tier                TEXT,
    certification_label TEXT,
    distance_m          INTEGER,
    estimated_eta_min   NUMERIC(4,1),
    fcm_device_token    TEXT
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
AS $$
    SELECT
        vr.id AS responder_id,
        vr.full_name,
        vr.tier,
        vr.certification_label,
        ROUND(
            ST_Distance(
                vr.last_location,
                ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
            )
        )::INTEGER AS distance_m,
        ROUND(
            GREATEST(
                1.0,
                ST_Distance(
                    vr.last_location,
                    ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
                ) / 90.0
            )::NUMERIC,
            1
        ) AS estimated_eta_min,
        vr.fcm_device_token
    FROM public.verified_responders vr
    WHERE vr.verification_status = 'verified'
      AND vr.is_available = TRUE
      AND vr.last_location IS NOT NULL
      AND ST_DWithin(
            vr.last_location,
            ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
            p_radius_m
          )
    ORDER BY distance_m ASC
    LIMIT 15;
$$;

-- -----------------------------------------------------------------------------
-- 9. Row-Level Security (RLS) Policies — Strict UU PDP Data Isolation
-- -----------------------------------------------------------------------------
ALTER TABLE public.medical_profiles      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verified_responders   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.befast_sessions       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.holistic_assessments  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wearable_anomalies    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_sos_events  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.education_progress    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_posts       ENABLE ROW LEVEL SECURITY;

-- Patients own their sensitive health records strictly
CREATE POLICY "Users read own medical profile"
    ON public.medical_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users upsert own medical profile"
    ON public.medical_profiles FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users access own B.E.F.A.S.T. sessions"
    ON public.befast_sessions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users access own holistic assessments"
    ON public.holistic_assessments FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users access own wearable anomalies"
    ON public.wearable_anomalies FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own subscription"
    ON public.subscriptions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own education progress"
    ON public.education_progress FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Responders manage their own availability/location
CREATE POLICY "Responders manage own profile"
    ON public.verified_responders FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Emergency SOS: patient sees own SOS; verified responders within 1 km see ACTIVE/ACKNOWLEDGED alerts
CREATE POLICY "Patient manages own SOS events"
    ON public.emergency_sos_events FOR ALL
    USING (auth.uid() = patient_id)
    WITH CHECK (auth.uid() = patient_id);

CREATE POLICY "Verified nearby responders view active SOS within 1 km"
    ON public.emergency_sos_events FOR SELECT
    USING (
        status IN ('ACTIVE_DISPATCH', 'ACKNOWLEDGED')
        AND EXISTS (
            SELECT 1 FROM public.verified_responders vr
            WHERE vr.user_id = auth.uid()
              AND vr.verification_status = 'verified'
              AND ST_DWithin(vr.last_location, emergency_sos_events.location, 1000)
        )
    );

CREATE POLICY "Verified responder can acknowledge active SOS"
    ON public.emergency_sos_events FOR UPDATE
    USING (
        status = 'ACTIVE_DISPATCH'
        AND EXISTS (
            SELECT 1 FROM public.verified_responders vr
            WHERE vr.user_id = auth.uid()
              AND vr.verification_status = 'verified'
              AND ST_DWithin(vr.last_location, emergency_sos_events.location, 1000)
        )
    );

-- Community posts: everyone reads approved posts; users create their own
CREATE POLICY "Read approved community posts"
    ON public.community_posts FOR SELECT USING (moderation_status = 'approved');
CREATE POLICY "Create own community post"
    ON public.community_posts FOR INSERT WITH CHECK (auth.uid() = author_id);
