// ============================================================================
// Supabase Edge Function — Seleksi & Perangkingan PPDB SMK
// ============================================================================
// Deploy:
//   supabase functions deploy seleksi
//
// Body request:
//   { "action": "hitung" | "approve" | "publish" | "reset" }
//
// Alur:
//   admin  : hitung -> (Kepala Sekolah approve) -> publish
//   kepsek : approve
// ============================================================================

import {
  createClient,
  SupabaseClient,
} from "https://esm.sh/@supabase/supabase-js@2.45.4";
import {
  allocateSelection,
  approvalMatchesPeriod,
  canRunSelectionAction,
  type ScoredApplicant,
  type SelectionResult,
} from "./selection_logic.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Role = "calonSiswa" | "operator" | "admin" | "kepalaSekolah";

interface PendaftarRow {
  id: string;
  user_id: string;
  nama_lengkap: string;
  nilai_rata_rata: number;
  jurusan_1_id: string;
  jurusan_2_id: string | null;
  jalur_seleksi: string;
  jarak_km: number | null;
  prestasi_level: string | null;
  prestasi_poin: number | null;
  status: string;
  created_at: string;
}

interface JurusanRow {
  id: string;
  kode: string;
  nama: string;
  kuota: number;
  aktif: boolean;
}

interface PeriodeRow {
  id: string;
  tahun_ajaran: string;
  gelombang: number;
}

interface SelectionResultRow extends SelectionResult {
  id: string;
  diumumkan_at: string | null;
}

const BATCH_SIZE = 500;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function numberSetting(
  settings: Record<string, string>,
  key: string,
  fallback: number,
): number {
  const parsed = Number(settings[key]);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function batches<T>(values: T[], size = BATCH_SIZE): T[][] {
  const result: T[][] = [];
  for (let index = 0; index < values.length; index += size) {
    result.push(values.slice(index, index + size));
  }
  return result;
}

async function getSettings(
  supabase: SupabaseClient,
): Promise<Record<string, string>> {
  const { data, error } = await supabase.from("pengaturan").select("key,value");
  if (error) throw error;
  return Object.fromEntries((data ?? []).map((row) => [row.key, row.value]));
}

async function setSetting(
  supabase: SupabaseClient,
  key: string,
  value: string,
): Promise<void> {
  const { error } = await supabase
    .from("pengaturan")
    .upsert({ key, value }, { onConflict: "key" });
  if (error) throw error;
}

async function getActivePeriod(
  supabase: SupabaseClient,
): Promise<PeriodeRow | null> {
  const { data, error } = await supabase
    .from("periode_ppdb")
    .select("id,tahun_ajaran,gelombang")
    .eq("aktif", true)
    .order("gelombang", { ascending: true })
    .limit(1)
    .maybeSingle();
  if (error) throw error;
  return data as PeriodeRow | null;
}

async function getPeriodApplicants(
  supabase: SupabaseClient,
  periodId: string,
): Promise<{ id: string; status: string }[]> {
  const applicants: { id: string; status: string }[] = [];
  for (let offset = 0;; offset += BATCH_SIZE) {
    const { data, error } = await supabase
      .from("pendaftar")
      .select("id,status")
      .eq("periode_id", periodId)
      .order("id")
      .range(offset, offset + BATCH_SIZE - 1);
    if (error) throw error;
    const page = data ?? [];
    applicants.push(...page);
    if (page.length < BATCH_SIZE) break;
  }
  return applicants;
}

async function getEligibleApplicants(
  supabase: SupabaseClient,
  periodId: string,
): Promise<PendaftarRow[]> {
  const applicants: PendaftarRow[] = [];
  for (let offset = 0;; offset += BATCH_SIZE) {
    const { data, error } = await supabase
      .from("pendaftar")
      .select(
        "id,user_id,nama_lengkap,nilai_rata_rata,jurusan_1_id,jurusan_2_id,jalur_seleksi,jarak_km,prestasi_level,prestasi_poin,status,created_at",
      )
      .eq("periode_id", periodId)
      .in("status", ["terverifikasi", "seleksi"])
      .order("id")
      .range(offset, offset + BATCH_SIZE - 1);
    if (error) throw error;
    const page = (data ?? []) as PendaftarRow[];
    applicants.push(...page);
    if (page.length < BATCH_SIZE) break;
  }
  return applicants;
}

async function getSelectionResults(
  supabase: SupabaseClient,
  applicantIds: string[],
): Promise<SelectionResultRow[]> {
  const results: SelectionResultRow[] = [];
  for (const idBatch of batches(applicantIds)) {
    const { data, error } = await supabase
      .from("hasil_seleksi")
      .select(
        "id,pendaftar_id,skor_akhir,skor_zonasi,skor_prestasi,skor_afirmasi,peringkat,status_diterima,jurusan_diterima_id,keterangan,diumumkan_at",
      )
      .in("pendaftar_id", idBatch);
    if (error) throw error;
    results.push(...((data ?? []) as SelectionResultRow[]));
  }
  return results;
}

function prestasiFactor(level: string | null, poin: number | null): number {
  const byLevel: Record<string, number> = {
    sekolah: 0.2,
    kecamatan: 0.35,
    kabupaten: 0.55,
    kota: 0.55,
    provinsi: 0.75,
    nasional: 0.9,
    internasional: 1,
  };
  const levelFactor = byLevel[(level ?? "").toLowerCase()] ?? 0;
  const poinFactor = Math.min(Math.max((poin ?? 0) / 100, 0), 1);
  return Math.max(levelFactor, poinFactor);
}

function hitungSkor(
  pendaftar: PendaftarRow,
  settings: Record<string, string>,
  hasValidSurat: boolean,
): ScoredApplicant {
  const bobotNilai = numberSetting(settings, "bobot_nilai_akademik", 40);
  const bobotZonasi = numberSetting(settings, "bobot_zonasi", 30);
  const bobotPrestasi = numberSetting(settings, "bobot_prestasi", 30);
  const bobotAfirmasi = numberSetting(settings, "bobot_afirmasi", 30);
  const bobotPerpindahan = numberSetting(settings, "bobot_perpindahan", 30);

  const nilai = Math.min(
    Math.max(Number(pendaftar.nilai_rata_rata) || 0, 0),
    100,
  );
  const nilaiSkor = (nilai / 100) * bobotNilai;

  // Zonasi: maksimal 10 km, makin dekat makin tinggi.
  const jarak = Math.max(Number(pendaftar.jarak_km) || 0, 0);
  const zonasiSkor = pendaftar.jalur_seleksi === "zonasi"
    ? Math.max(0, 1 - Math.min(jarak, 10) / 10) * bobotZonasi
    : 0;

  let bonus = 0;
  let skorPrestasi = 0;
  let skorAfirmasi = 0;

  switch (pendaftar.jalur_seleksi) {
    case "zonasi":
      bonus = zonasiSkor;
      break;
    case "prestasiAkademik":
      skorPrestasi = (nilai / 100) * bobotPrestasi;
      bonus = skorPrestasi;
      break;
    case "prestasiNonAkademik":
      skorPrestasi = prestasiFactor(
        pendaftar.prestasi_level,
        pendaftar.prestasi_poin,
      ) * bobotPrestasi;
      bonus = skorPrestasi;
      break;
    case "afirmasi":
      skorAfirmasi = hasValidSurat ? bobotAfirmasi : 0;
      bonus = skorAfirmasi;
      break;
    case "perpindahan":
      bonus = hasValidSurat ? bobotPerpindahan : 0;
      break;
  }

  const skor = Math.min(100, Math.round((nilaiSkor + bonus) * 1000) / 1000);
  const keterangan = [
    `Nilai akademik: ${nilaiSkor.toFixed(2)}`,
    `Bonus jalur ${pendaftar.jalur_seleksi}: ${bonus.toFixed(2)}`,
    hasValidSurat
      ? "Surat pendukung valid"
      : "Surat pendukung tidak ada/tidak valid",
    pendaftar.jarak_km != null ? `Jarak: ${pendaftar.jarak_km} km` : "",
  ].filter(Boolean).join(" • ");

  return {
    pendaftar,
    skor,
    skorZonasi: zonasiSkor,
    skorPrestasi,
    skorAfirmasi,
    keterangan,
  };
}

async function handleHitung(supabase: SupabaseClient): Promise<Response> {
  const periode = await getActivePeriod(supabase);
  if (!periode) {
    return json({
      error:
        "Tidak ada periode PPDB aktif. Aktifkan satu periode terlebih dahulu.",
    }, 400);
  }

  const periodApplicants = await getPeriodApplicants(supabase, periode.id);
  const periodApplicantIds = periodApplicants.map((applicant) => applicant.id);
  if (periodApplicantIds.length > 0) {
    const periodResults = await getSelectionResults(
      supabase,
      periodApplicantIds,
    );
    if (periodResults.some((result) => result.diumumkan_at)) {
      return json({
        error:
          "Hasil seleksi periode aktif sudah dipublikasikan. Reset terlebih dahulu.",
      }, 409);
    }
  }

  const settings = await getSettings(supabase);
  const reservePercent = numberSetting(settings, "kuota_cadangan_persen", 10);
  if (reservePercent < 0 || reservePercent > 100) {
    return json({
      error:
        "Pengaturan kuota cadangan harus berada di antara 0 dan 100 persen.",
    }, 400);
  }

  const pendaftar = await getEligibleApplicants(supabase, periode.id);
  if (pendaftar.length === 0) {
    return json({
      error: "Belum ada pendaftar terverifikasi untuk periode aktif.",
    }, 400);
  }

  const { data: jurusanData, error: jurusanError } = await supabase
    .from("jurusan")
    .select("id,kode,nama,kuota,aktif")
    .eq("aktif", true)
    .order("urutan");
  if (jurusanError) throw jurusanError;

  const jurusan = (jurusanData ?? []) as JurusanRow[];

  const ids = pendaftar.map((p) => p.id);
  const validSurat = new Set<string>();
  for (const idBatch of batches(ids)) {
    const { data: suratData, error: suratError } = await supabase
      .from("dokumen")
      .select("pendaftar_id")
      .in("pendaftar_id", idBatch)
      .eq("status_verifikasi", "valid")
      .eq("jenis_dokumen", "suratKeterangan");
    if (suratError) throw suratError;
    for (const row of suratData ?? []) {
      validSurat.add(row.pendaftar_id as string);
    }
  }

  const items: ScoredApplicant[] = pendaftar
    .map((p) => hitungSkor(p, settings, validSurat.has(p.id)))
    .sort((a, b) =>
      b.skor - a.skor ||
      a.pendaftar.nama_lengkap.localeCompare(b.pendaftar.nama_lengkap)
    );

  const allocation = allocateSelection(items, jurusan, reservePercent);
  const hasil: SelectionResult[] = allocation.results;

  for (const resultBatch of batches(hasil)) {
    const { error: upsertError } = await supabase
      .from("hasil_seleksi")
      .upsert(resultBatch, { onConflict: "pendaftar_id" });
    if (upsertError) throw upsertError;
  }

  for (const idBatch of batches(ids)) {
    const { error: statusError } = await supabase
      .from("pendaftar")
      .update({ status: "seleksi" })
      .in("id", idBatch);
    if (statusError) throw statusError;
  }

  await setSetting(supabase, "hasil_seleksi_disetujui", "false");
  await setSetting(supabase, "hasil_seleksi_disetujui_periode_id", "");
  await setSetting(supabase, "pengumuman_aktif", "false");
  await setSetting(supabase, "hasil_seleksi_diumumkan_periode_id", "");

  const diterima = hasil.filter((h) => h.status_diterima === "diterima").length;
  const cadangan = hasil.filter((h) => h.status_diterima === "cadangan").length;

  return json({
    success: true,
    message:
      "Perangkingan berhasil dihitung. Menunggu persetujuan Kepala Sekolah.",
    periode,
    total: hasil.length,
    diterima,
    cadangan,
    tidakDiterima: hasil.filter((h) => h.status_diterima === "tidakDiterima")
      .length,
    sisa_kuota: Object.fromEntries(
      jurusan.map((j) => [j.kode, allocation.remainingSeats[j.id] ?? 0]),
    ),
  });
}

async function handleApprove(supabase: SupabaseClient): Promise<Response> {
  const periode = await getActivePeriod(supabase);
  if (!periode) {
    return json({ error: "Tidak ada periode PPDB aktif." }, 400);
  }

  const applicants = await getPeriodApplicants(supabase, periode.id);
  const selectionIds = applicants
    .filter((applicant) => applicant.status === "seleksi")
    .map((applicant) => applicant.id);
  if (selectionIds.length === 0) {
    return json({
      error: "Belum ada hasil seleksi periode aktif untuk disetujui.",
    }, 400);
  }

  const selectionResults = await getSelectionResults(supabase, selectionIds);
  if (selectionResults.length === 0) {
    return json({ error: "Belum ada hasil seleksi untuk disetujui." }, 400);
  }

  await setSetting(supabase, "hasil_seleksi_disetujui", "true");
  await setSetting(
    supabase,
    "hasil_seleksi_disetujui_periode_id",
    periode.id,
  );

  return json({
    success: true,
    message: "Hasil seleksi disetujui. Admin dapat mempublikasikan pengumuman.",
  });
}

async function handlePublish(supabase: SupabaseClient): Promise<Response> {
  const settings = await getSettings(supabase);
  const periode = await getActivePeriod(supabase);
  if (!periode) {
    return json({ error: "Tidak ada periode PPDB aktif." }, 400);
  }
  if (
    !approvalMatchesPeriod(
      settings["hasil_seleksi_disetujui"],
      settings["hasil_seleksi_disetujui_periode_id"],
      periode.id,
    )
  ) {
    return json({
      error: "Hasil seleksi periode aktif belum disetujui oleh Kepala Sekolah.",
    }, 403);
  }

  const applicants = await getPeriodApplicants(supabase, periode.id);
  const applicantIds = applicants.map((applicant) => applicant.id);
  if (applicantIds.length === 0) {
    return json({ error: "Tidak ada pendaftar di periode aktif." }, 400);
  }

  const periodResults = await getSelectionResults(supabase, applicantIds);
  if (periodResults.length === 0) {
    return json({ error: "Belum ada hasil seleksi periode aktif." }, 400);
  }
  if (periodResults.some((row) => row.diumumkan_at)) {
    return json({ error: "Hasil seleksi sudah dipublikasikan." }, 409);
  }

  const selectionIds = new Set(
    applicants
      .filter((applicant) => applicant.status === "seleksi")
      .map((applicant) => applicant.id),
  );
  const hasil = periodResults.filter((row) =>
    selectionIds.has(row.pendaftar_id)
  );
  if (hasil.length === 0) {
    return json({ error: "Belum ada hasil hitung untuk periode aktif." }, 400);
  }

  const now = new Date();
  for (const resultBatch of batches(hasil)) {
    const { error: publishError } = await supabase
      .from("hasil_seleksi")
      .update({ diumumkan_at: now.toISOString() })
      .in("id", resultBatch.map((row) => row.id));
    if (publishError) throw publishError;
  }

  // Buat daftar ulang untuk peserta diterima/cadangan.
  const days = numberSetting(settings, "batas_daftar_ulang_hari", 7);
  const deadline = new Date(now.getTime() + days * 24 * 60 * 60 * 1000);
  const daftarUlang = hasil
    .filter((row) =>
      row.status_diterima === "diterima" || row.status_diterima === "cadangan"
    )
    .map((row) => ({
      pendaftar_id: row.pendaftar_id,
      konfirmasi: false,
      batas_waktu: deadline.toISOString(),
      status: "menunggu",
    }));

  for (const daftarUlangBatch of batches(daftarUlang)) {
    const { error: duError } = await supabase
      .from("daftar_ulang")
      .upsert(daftarUlangBatch, { onConflict: "pendaftar_id" });
    if (duError) throw duError;
  }

  const { error: announcementError } = await supabase.from("pengumuman").insert(
    {
      judul: `Pengumuman Hasil Seleksi PPDB ${periode.tahun_ajaran}`.trim(),
      konten:
        `Hasil seleksi PPDB gelombang ${periode.gelombang} telah diumumkan. ` +
        "Silakan cek status pendaftaran Anda. Peserta yang diterima wajib melakukan daftar ulang " +
        `paling lambat ${days} hari sejak pengumuman.`,
      tipe: "hasilSeleksi",
      periode_id: periode.id,
      status: "dipublikasikan",
      published_at: now.toISOString(),
    },
  );
  if (announcementError) throw announcementError;

  await setSetting(supabase, "pengumuman_aktif", "true");
  await setSetting(
    supabase,
    "hasil_seleksi_diumumkan_periode_id",
    periode.id,
  );

  return json({
    success: true,
    message: "Hasil seleksi berhasil dipublikasikan.",
    total: hasil.length,
    batas_daftar_ulang: deadline.toISOString(),
  });
}

async function handleReset(supabase: SupabaseClient): Promise<Response> {
  const periode = await getActivePeriod(supabase);
  if (!periode) {
    return json({ error: "Tidak ada periode PPDB aktif." }, 400);
  }

  const applicants = await getPeriodApplicants(supabase, periode.id);
  const applicantIds = applicants.map((applicant) => applicant.id);
  if (applicantIds.length > 0) {
    const periodResults = await getSelectionResults(supabase, applicantIds);
    const resultIds = periodResults.map((result) => result.id);
    const resultApplicantIds = periodResults.map((result) =>
      result.pendaftar_id
    );
    if (resultIds.length > 0) {
      for (const resultIdBatch of batches(resultIds)) {
        const { error: hasilError } = await supabase
          .from("hasil_seleksi")
          .delete()
          .in("id", resultIdBatch);
        if (hasilError) throw hasilError;
      }

      for (const applicantBatch of batches(resultApplicantIds)) {
        const { error: duError } = await supabase
          .from("daftar_ulang")
          .delete()
          .in("pendaftar_id", applicantBatch);
        if (duError) throw duError;

        const { error: pendaftarError } = await supabase
          .from("pendaftar")
          .update({ status: "terverifikasi" })
          .in("id", applicantBatch);
        if (pendaftarError) throw pendaftarError;
      }
    }
  }

  const { error: announcementError } = await supabase
    .from("pengumuman")
    .delete()
    .eq("periode_id", periode.id)
    .eq("tipe", "hasilSeleksi");
  if (announcementError) throw announcementError;

  await setSetting(supabase, "hasil_seleksi_disetujui", "false");
  await setSetting(supabase, "hasil_seleksi_disetujui_periode_id", "");
  await setSetting(supabase, "pengumuman_aktif", "false");
  await setSetting(supabase, "hasil_seleksi_diumumkan_periode_id", "");

  return json({ success: true, message: "Hasil seleksi direset." });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!supabaseUrl || !serviceRoleKey || !anonKey) {
      throw new Error(
        "Konfigurasi Edge Function belum lengkap (SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY).",
      );
    }

    const authHeader = req.headers.get("Authorization") ?? "";
    const token = authHeader.replace("Bearer ", "").trim();
    if (!token) return json({ error: "Unauthorized" }, 401);

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
      auth: { persistSession: false },
    });
    const { data: userData, error: userError } = await userClient.auth
      .getUser();
    if (userError || !userData.user) {
      return json({ error: "Sesi tidak valid." }, 401);
    }

    const userId = userData.user.id;
    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false },
    });

    const { data: profile, error: profileError } = await admin
      .from("profiles")
      .select("role")
      .eq("id", userId)
      .maybeSingle();
    if (profileError) throw profileError;

    const role = profile?.role as Role | undefined;
    const body = await req.json().catch(() => ({}));
    const action = body?.action as string | undefined;
    if (
      !action || !["hitung", "approve", "publish", "reset"].includes(action)
    ) {
      return json({ error: "Action tidak dikenal." }, 400);
    }
    if (!role || !canRunSelectionAction(role, action)) {
      const error = action === "approve"
        ? "Hanya Kepala Sekolah yang dapat menyetujui hasil seleksi."
        : "Hanya admin yang dapat menjalankan proses seleksi ini.";
      return json({ error }, 403);
    }

    switch (action) {
      case "hitung":
        return await handleHitung(admin);
      case "approve":
        return await handleApprove(admin);
      case "publish":
        return await handlePublish(admin);
      case "reset":
        return await handleReset(admin);
      default:
        return json({ error: "Action tidak dikenal." }, 400);
    }
  } catch (error) {
    console.error(error);
    return json({
      error: error instanceof Error
        ? error.message
        : "Terjadi kesalahan server.",
    }, 500);
  }
});
