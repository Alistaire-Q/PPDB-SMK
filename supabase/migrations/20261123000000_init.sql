-- ============================================================================
-- PPDB SMK — Skema Database Awal
-- ============================================================================
-- Catatan:
--   * Nilai enum mengikuti nama enum di Dart (camelCase) supaya konversi
--     `enum.name` di aplikasi bisa langsung dipakai.
--   * Jalankan migration ini melalui Supabase CLI (`supabase db push`) atau
--     SQL Editor.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- 1. ENUM
-- ---------------------------------------------------------------------------
do $$ begin
  create type public.user_role as enum (
    'calonSiswa', 'operator', 'admin', 'kepalaSekolah'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.status_pendaftaran as enum (
    'draft', 'submitted', 'verifikasi', 'revisi', 'terverifikasi',
    'seleksi', 'diterima', 'tidakDiterima', 'cadangan', 'daftarUlang',
    'resmiDiterima', 'gugur'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.jalur_seleksi as enum (
    'zonasi', 'prestasiAkademik', 'prestasiNonAkademik', 'afirmasi',
    'perpindahan'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.jenis_dokumen as enum (
    'foto', 'ijazah', 'rapor', 'aktaKelahiran', 'kartuKeluarga', 'ktp',
    'skhun', 'tka', 'piagam', 'suratKeterangan'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.status_verifikasi as enum (
    'menunggu', 'valid', 'tidakValid'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.status_diterima as enum (
    'diterima', 'tidakDiterima', 'cadangan'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.status_daftar_ulang as enum (
    'menunggu', 'dikonfirmasi', 'gugur'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.status_pengumuman as enum (
    'draft', 'menungguApproval', 'disetujui', 'dipublikasikan'
  );
exception when duplicate_object then null; end $$;

-- ---------------------------------------------------------------------------
-- 2. TABEL
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  email       text not null,
  nama_lengkap text,
  no_hp       text,
  role        public.user_role not null default 'calonSiswa',
  avatar_url  text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.jurusan (
  id          uuid primary key default gen_random_uuid(),
  kode        text not null unique,
  nama        text not null,
  deskripsi   text,
  kuota       integer not null default 0 check (kuota >= 0),
  terisi      integer not null default 0 check (terisi >= 0),
  aktif       boolean not null default true,
  urutan      integer not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.periode_ppdb (
  id             uuid primary key default gen_random_uuid(),
  tahun_ajaran   text not null,
  gelombang      integer not null default 1 check (gelombang > 0),
  tanggal_buka   timestamptz not null,
  tanggal_tutup  timestamptz not null,
  aktif          boolean not null default true,
  keterangan     text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (tahun_ajaran, gelombang),
  check (tanggal_tutup > tanggal_buka)
);

create table if not exists public.pendaftar (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique references auth.users(id) on delete cascade,
  no_pendaftaran    text unique,
  periode_id        uuid references public.periode_ppdb(id) on delete set null,
  gelombang         integer not null default 1,

  -- Data pribadi
  nama_lengkap      text not null,
  nisn              text not null,
  nik               text not null,
  tempat_lahir      text not null,
  tanggal_lahir     date not null,
  jenis_kelamin     text not null check (jenis_kelamin in ('Laki-laki', 'Perempuan')),
  agama             text not null,
  alamat            text not null,
  rt                text not null default '-',
  rw                text not null default '-',
  kelurahan         text not null default '-',
  kecamatan         text not null default '-',
  kabupaten         text not null default '-',
  provinsi          text not null default '-',
  kode_pos          text not null default '-',
  no_hp             text not null,
  email             text not null,

  -- Data orang tua / wali
  nama_ayah         text not null,
  pekerjaan_ayah    text not null,
  no_hp_ayah        text,
  nama_ibu          text not null,
  pekerjaan_ibu     text not null,
  no_hp_ibu         text,
  nama_wali         text,
  pekerjaan_wali    text,
  no_hp_wali        text,
  penghasilan_ortu  text not null,

  -- Asal sekolah
  asal_sekolah      text not null,
  npsn              text,
  alamat_sekolah    text,
  nilai_rata_rata   numeric(5,2) not null check (nilai_rata_rata between 0 and 100),

  -- Pilihan & jalur
  jurusan_1_id      uuid not null references public.jurusan(id),
  jurusan_2_id      uuid references public.jurusan(id),
  jalur_seleksi     public.jalur_seleksi not null default 'zonasi',
  jarak_km          numeric(6,2) check (jarak_km is null or jarak_km >= 0),
  prestasi_level    text,
  prestasi_poin     integer not null default 0,

  -- Status
  status            public.status_pendaftaran not null default 'draft',
  foto_url          text,
  catatan           text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  check (jurusan_2_id is null or jurusan_2_id <> jurusan_1_id)
);

create unique index if not exists pendaftar_nisn_unique
  on public.pendaftar (nisn) where nisn <> '';
create unique index if not exists pendaftar_nik_unique
  on public.pendaftar (nik) where nik <> '';
create index if not exists pendaftar_status_idx on public.pendaftar (status);
create index if not exists pendaftar_jurusan1_idx on public.pendaftar (jurusan_1_id);
create index if not exists pendaftar_jurusan2_idx on public.pendaftar (jurusan_2_id);
create index if not exists pendaftar_created_idx on public.pendaftar (created_at);

create table if not exists public.dokumen (
  id                 uuid primary key default gen_random_uuid(),
  pendaftar_id       uuid not null references public.pendaftar(id) on delete cascade,
  jenis_dokumen      public.jenis_dokumen not null,
  file_path          text not null,
  file_name          text,
  file_size          bigint,
  mime_type          text,
  status_verifikasi  public.status_verifikasi not null default 'menunggu',
  catatan            text,
  uploaded_at        timestamptz not null default now(),
  verified_at        timestamptz,
  verified_by        uuid references auth.users(id) on delete set null,
  unique (pendaftar_id, jenis_dokumen)
);

create index if not exists dokumen_pendaftar_idx on public.dokumen (pendaftar_id);

create table if not exists public.status_history (
  id           bigint generated always as identity primary key,
  pendaftar_id uuid not null references public.pendaftar(id) on delete cascade,
  status       public.status_pendaftaran not null,
  catatan      text,
  changed_by   uuid references auth.users(id) on delete set null,
  created_at   timestamptz not null default now()
);

create index if not exists status_history_pendaftar_idx
  on public.status_history (pendaftar_id, created_at);

create table if not exists public.hasil_seleksi (
  id                  uuid primary key default gen_random_uuid(),
  pendaftar_id        uuid not null unique references public.pendaftar(id) on delete cascade,
  skor_akhir          numeric(6,3) not null default 0,
  skor_zonasi         numeric(6,3) not null default 0,
  skor_prestasi       numeric(6,3) not null default 0,
  skor_afirmasi       numeric(6,3) not null default 0,
  peringkat           integer,
  status_diterima     public.status_diterima not null default 'cadangan',
  jurusan_diterima_id uuid references public.jurusan(id) on delete set null,
  keterangan          text,
  diumumkan_at        timestamptz,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create index if not exists hasil_seleksi_jurusan_idx
  on public.hasil_seleksi (jurusan_diterima_id, status_diterima);

create table if not exists public.daftar_ulang (
  id              uuid primary key default gen_random_uuid(),
  pendaftar_id    uuid not null unique references public.pendaftar(id) on delete cascade,
  konfirmasi      boolean not null default false,
  batas_waktu     timestamptz,
  dikonfirmasi_at timestamptz,
  status          public.status_daftar_ulang not null default 'menunggu',
  bukti_path      text,
  catatan         text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create table if not exists public.pengaturan (
  id          uuid primary key default gen_random_uuid(),
  key         text not null unique,
  value       text not null,
  deskripsi   text,
  updated_at  timestamptz not null default now()
);

create table if not exists public.pengumuman (
  id           uuid primary key default gen_random_uuid(),
  judul        text not null,
  konten       text not null,
  tipe         text not null default 'umum',
  periode_id   uuid references public.periode_ppdb(id) on delete set null,
  status       public.status_pengumuman not null default 'draft',
  published_at timestamptz,
  created_by   uuid references auth.users(id) on delete set null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create table if not exists public.notifikasi (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  title      text not null,
  body       text not null,
  data       jsonb not null default '{}'::jsonb,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notifikasi_user_idx
  on public.notifikasi (user_id, is_read, created_at desc);

-- ---------------------------------------------------------------------------
-- 3. VIEW
-- ---------------------------------------------------------------------------
create or replace view public.v_jurusan_statistik
with (security_invoker = true) as
select
  j.id,
  j.kode,
  j.nama,
  j.deskripsi,
  j.kuota,
  j.aktif,
  j.urutan,
  coalesce(hs.terisi, 0)::integer            as terisi,
  greatest(j.kuota - coalesce(hs.terisi, 0), 0)::integer as sisa_kuota,
  coalesce(p.peminat, 0)::integer            as peminat
from public.jurusan j
left join (
  select jurusan_diterima_id, count(*)::integer as terisi
  from public.hasil_seleksi
  where status_diterima = 'diterima'
  group by jurusan_diterima_id
) hs on hs.jurusan_diterima_id = j.id
left join (
  select jurusan_id, count(*)::integer as peminat
  from (
    select jurusan_1_id as jurusan_id from public.pendaftar
    union all
    select jurusan_2_id from public.pendaftar where jurusan_2_id is not null
  ) pilihan
  group by jurusan_id
) p on p.jurusan_id = j.id;

create or replace view public.v_dashboard_statistik
with (security_invoker = true) as
select
  (select count(*) from public.pendaftar)::integer as total_pendaftar,
  (select count(*) from public.pendaftar where status = 'submitted')::integer as menunggu_verifikasi,
  (select count(*) from public.pendaftar where status = 'verifikasi')::integer as sedang_verifikasi,
  (select count(*) from public.pendaftar where status = 'terverifikasi')::integer as terverifikasi,
  (select count(*) from public.pendaftar where status in ('diterima', 'daftarUlang', 'resmiDiterima'))::integer as diterima,
  (select count(*) from public.pendaftar where status = 'tidakDiterima')::integer as tidak_diterima,
  (select count(*) from public.pendaftar where status = 'cadangan')::integer as cadangan,
  (select count(*) from public.daftar_ulang where status = 'dikonfirmasi')::integer as daftar_ulang,
  (select count(*) from public.jurusan where aktif)::integer as total_jurusan,
  (select coalesce(sum(kuota), 0) from public.jurusan where aktif)::integer as total_kuota;

-- ---------------------------------------------------------------------------
-- 4. FUNGSI & TRIGGER
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated on public.profiles;
create trigger trg_profiles_updated before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists trg_jurusan_updated on public.jurusan;
create trigger trg_jurusan_updated before update on public.jurusan
  for each row execute function public.set_updated_at();

drop trigger if exists trg_periode_updated on public.periode_ppdb;
create trigger trg_periode_updated before update on public.periode_ppdb
  for each row execute function public.set_updated_at();

drop trigger if exists trg_pendaftar_updated on public.pendaftar;
create trigger trg_pendaftar_updated before update on public.pendaftar
  for each row execute function public.set_updated_at();

drop trigger if exists trg_hasil_updated on public.hasil_seleksi;
create trigger trg_hasil_updated before update on public.hasil_seleksi
  for each row execute function public.set_updated_at();

drop trigger if exists trg_daftar_ulang_updated on public.daftar_ulang;
create trigger trg_daftar_ulang_updated before update on public.daftar_ulang
  for each row execute function public.set_updated_at();

drop trigger if exists trg_pengumuman_updated on public.pengumuman;
create trigger trg_pengumuman_updated before update on public.pengumuman
  for each row execute function public.set_updated_at();

-- Helper role (SECURITY DEFINER agar tidak rekursif terhadap RLS profiles)
create or replace function public.current_user_role()
returns public.user_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_user_role() in ('operator', 'admin', 'kepalaSekolah'),
    false
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_user_role() in ('admin', 'kepalaSekolah'),
    false
  );
$$;

create or replace function public.owns_pendaftar(p_pendaftar_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.pendaftar
    where id = p_pendaftar_id and user_id = auth.uid()
  );
$$;

-- Profil otomatis saat user auth dibuat
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role public.user_role := 'calonSiswa';
  v_raw_role text := new.raw_user_meta_data ->> 'role';
begin
  if v_raw_role in ('calonSiswa', 'operator', 'admin', 'kepalaSekolah') then
    v_role := v_raw_role::public.user_role;
  end if;

  insert into public.profiles (id, email, nama_lengkap, no_hp, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'nama_lengkap', split_part(coalesce(new.email, ''), '@', 1)),
    new.raw_user_meta_data ->> 'no_hp',
    v_role
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Cegah user biasa menaikkan role sendiri
create or replace function public.guard_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null
     and new.role is distinct from old.role
     and not public.is_admin() then
    raise exception 'Tidak berhak mengubah role pengguna';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_profile_role on public.profiles;
create trigger trg_guard_profile_role before update on public.profiles
  for each row execute function public.guard_profile_role();

-- Nomor pendaftaran otomatis: PPDB-2027-00001
create sequence if not exists public.no_pendaftaran_seq start 1;

create or replace function public.generate_no_pendaftaran()
returns trigger
language plpgsql
as $$
begin
  if new.no_pendaftaran is null or new.no_pendaftaran = '' then
    new.no_pendaftaran := 'PPDB-' || to_char(now(), 'YYYY') || '-' ||
      lpad(nextval('public.no_pendaftaran_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists trg_generate_no_pendaftaran on public.pendaftar;
create trigger trg_generate_no_pendaftaran before insert on public.pendaftar
  for each row execute function public.generate_no_pendaftaran();

-- Riwayat status otomatis
create or replace function public.log_status_pendaftar()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.status_history (pendaftar_id, status, catatan, changed_by)
    values (new.id, new.status, new.catatan, auth.uid());
    return new;
  end if;

  if new.status is distinct from old.status then
    insert into public.status_history (pendaftar_id, status, catatan, changed_by)
    values (new.id, new.status, new.catatan, auth.uid());
  end if;
  return new;
end;
$$;

drop trigger if exists trg_log_status_pendaftar on public.pendaftar;
create trigger trg_log_status_pendaftar after insert or update of status on public.pendaftar
  for each row execute function public.log_status_pendaftar();

-- Sinkronisasi kolom jurusan.terisi
create or replace function public.sync_jurusan_terisi()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.jurusan j
  set terisi = coalesce((
    select count(*) from public.hasil_seleksi hs
    where hs.jurusan_diterima_id = j.id
      and hs.status_diterima = 'diterima'
  ), 0);
  return null;
end;
$$;

drop trigger if exists trg_sync_jurusan_hasil on public.hasil_seleksi;
create trigger trg_sync_jurusan_hasil
  after insert or update or delete on public.hasil_seleksi
  for each statement execute function public.sync_jurusan_terisi();

-- Publikasi hasil: update status pendaftar + notifikasi
create or replace function public.on_hasil_diumumkan()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status public.status_pendaftaran;
  v_user_id uuid;
  v_nama text;
begin
  if new.diumumkan_at is null then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.diumumkan_at is not null then
    return new;
  end if;

  v_status := case new.status_diterima
    when 'diterima' then 'diterima'::public.status_pendaftaran
    when 'cadangan' then 'cadangan'::public.status_pendaftaran
    else 'tidakDiterima'::public.status_pendaftaran
  end;

  update public.pendaftar
  set status = v_status,
      catatan = coalesce(new.keterangan, catatan)
  where id = new.pendaftar_id
  returning user_id, nama_lengkap into v_user_id, v_nama;

  insert into public.notifikasi (user_id, title, body, data)
  values (
    v_user_id,
    'Hasil Seleksi PPDB Telah Diumumkan',
    case new.status_diterima
      when 'diterima' then 'Selamat! Anda dinyatakan DITERIMA. Silakan lakukan daftar ulang.'
      when 'cadangan' then 'Anda masuk daftar CADANGAN. Pantau terus informasi berikutnya.'
      else 'Anda belum diterima pada seleksi kali ini. Tetap semangat!'
    end,
    jsonb_build_object(
      'pendaftar_id', new.pendaftar_id,
      'status', new.status_diterima,
      'skor', new.skor_akhir
    )
  );

  return new;
end;
$$;

drop trigger if exists trg_on_hasil_diumumkan on public.hasil_seleksi;
create trigger trg_on_hasil_diumumkan after insert or update of diumumkan_at on public.hasil_seleksi
  for each row execute function public.on_hasil_diumumkan();

-- Daftar ulang: set timestamp & status pendaftar
create or replace function public.on_daftar_ulang_confirmed()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status = 'dikonfirmasi' and new.dikonfirmasi_at is null then
    new.dikonfirmasi_at := now();
  end if;

  if new.status = 'dikonfirmasi' then
    update public.pendaftar
    set status = 'daftarUlang'
    where id = new.pendaftar_id and status = 'diterima';
  elsif new.status = 'gugur' then
    update public.pendaftar
    set status = 'gugur'
    where id = new.pendaftar_id and status in ('diterima', 'daftarUlang');
  end if;

  return new;
end;
$$;

drop trigger if exists trg_on_daftar_ulang_confirmed on public.daftar_ulang;
create trigger trg_on_daftar_ulang_confirmed
  before insert or update of status, konfirmasi on public.daftar_ulang
  for each row execute function public.on_daftar_ulang_confirmed();

-- Statistik pendaftar harian untuk grafik dashboard
create or replace function public.statistik_harian(p_days integer default 7)
returns table (tanggal date, jumlah bigint)
language sql
stable
security invoker
as $$
  select d::date as tanggal, count(p.id)::bigint as jumlah
  from generate_series(
    current_date - (greatest(p_days, 1) - 1),
    current_date,
    interval '1 day'
  ) d
  left join public.pendaftar p on p.created_at::date = d::date
  group by d
  order by d;
$$;

-- ---------------------------------------------------------------------------
-- 5. ROW LEVEL SECURITY
-- ---------------------------------------------------------------------------
alter table public.profiles        enable row level security;
alter table public.jurusan         enable row level security;
alter table public.periode_ppdb    enable row level security;
alter table public.pendaftar       enable row level security;
alter table public.dokumen         enable row level security;
alter table public.status_history  enable row level security;
alter table public.hasil_seleksi   enable row level security;
alter table public.daftar_ulang    enable row level security;
alter table public.pengaturan      enable row level security;
alter table public.pengumuman      enable row level security;
alter table public.notifikasi      enable row level security;

-- profiles
drop policy if exists "profiles_select" on public.profiles;
create policy "profiles_select" on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.is_staff());

drop policy if exists "profiles_insert_self" on public.profiles;
create policy "profiles_insert_self" on public.profiles
  for insert to authenticated
  with check (id = auth.uid());

drop policy if exists "profiles_update" on public.profiles;
create policy "profiles_update" on public.profiles
  for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- jurusan (baca publik, tulis admin)
drop policy if exists "jurusan_select_all" on public.jurusan;
create policy "jurusan_select_all" on public.jurusan
  for select using (true);

drop policy if exists "jurusan_insert_admin" on public.jurusan;
create policy "jurusan_insert_admin" on public.jurusan
  for insert to authenticated with check (public.is_admin());

drop policy if exists "jurusan_update_admin" on public.jurusan;
create policy "jurusan_update_admin" on public.jurusan
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "jurusan_delete_admin" on public.jurusan;
create policy "jurusan_delete_admin" on public.jurusan
  for delete to authenticated using (public.is_admin());

-- periode_ppdb
drop policy if exists "periode_select_all" on public.periode_ppdb;
create policy "periode_select_all" on public.periode_ppdb
  for select using (true);

drop policy if exists "periode_write_admin" on public.periode_ppdb;
create policy "periode_write_admin" on public.periode_ppdb
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- pendaftar
drop policy if exists "pendaftar_select" on public.pendaftar;
create policy "pendaftar_select" on public.pendaftar
  for select to authenticated
  using (user_id = auth.uid() or public.is_staff());

drop policy if exists "pendaftar_insert_self" on public.pendaftar;
create policy "pendaftar_insert_self" on public.pendaftar
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists "pendaftar_update_self_or_staff" on public.pendaftar;
create policy "pendaftar_update_self_or_staff" on public.pendaftar
  for update to authenticated
  using (
    (user_id = auth.uid() and status in ('draft', 'revisi'))
    or public.is_staff()
  )
  with check (
    (user_id = auth.uid() and status in ('draft', 'revisi', 'submitted'))
    or public.is_staff()
  );

drop policy if exists "pendaftar_delete_admin" on public.pendaftar;
create policy "pendaftar_delete_admin" on public.pendaftar
  for delete to authenticated using (public.is_admin());

-- dokumen
drop policy if exists "dokumen_select" on public.dokumen;
create policy "dokumen_select" on public.dokumen
  for select to authenticated
  using (public.owns_pendaftar(pendaftar_id) or public.is_staff());

drop policy if exists "dokumen_insert_owner" on public.dokumen;
create policy "dokumen_insert_owner" on public.dokumen
  for insert to authenticated
  with check (public.owns_pendaftar(pendaftar_id));

drop policy if exists "dokumen_update_owner_or_staff" on public.dokumen;
create policy "dokumen_update_owner_or_staff" on public.dokumen
  for update to authenticated
  using (
    (public.owns_pendaftar(pendaftar_id) and status_verifikasi = 'tidakValid')
    or public.is_staff()
  )
  with check (public.owns_pendaftar(pendaftar_id) or public.is_staff());

drop policy if exists "dokumen_delete_owner_or_admin" on public.dokumen;
create policy "dokumen_delete_owner_or_admin" on public.dokumen
  for delete to authenticated
  using (public.owns_pendaftar(pendaftar_id) or public.is_admin());

-- status_history (hanya baca; insert dilakukan trigger security definer)
drop policy if exists "status_history_select" on public.status_history;
create policy "status_history_select" on public.status_history
  for select to authenticated
  using (public.owns_pendaftar(pendaftar_id) or public.is_staff());

drop policy if exists "status_history_insert_staff" on public.status_history;
create policy "status_history_insert_staff" on public.status_history
  for insert to authenticated with check (public.is_staff());

-- hasil_seleksi
drop policy if exists "hasil_select" on public.hasil_seleksi;
create policy "hasil_select" on public.hasil_seleksi
  for select to authenticated
  using (
    (public.owns_pendaftar(pendaftar_id) and diumumkan_at is not null)
    or public.is_staff()
  );

drop policy if exists "hasil_write_admin" on public.hasil_seleksi;
create policy "hasil_write_admin" on public.hasil_seleksi
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- daftar_ulang
drop policy if exists "daftar_ulang_select" on public.daftar_ulang;
create policy "daftar_ulang_select" on public.daftar_ulang
  for select to authenticated
  using (public.owns_pendaftar(pendaftar_id) or public.is_staff());

drop policy if exists "daftar_ulang_insert_owner" on public.daftar_ulang;
create policy "daftar_ulang_insert_owner" on public.daftar_ulang
  for insert to authenticated
  with check (public.owns_pendaftar(pendaftar_id));

drop policy if exists "daftar_ulang_update" on public.daftar_ulang;
create policy "daftar_ulang_update" on public.daftar_ulang
  for update to authenticated
  using (public.owns_pendaftar(pendaftar_id) or public.is_staff())
  with check (public.owns_pendaftar(pendaftar_id) or public.is_staff());

-- pengaturan
drop policy if exists "pengaturan_select_staff" on public.pengaturan;
create policy "pengaturan_select_staff" on public.pengaturan
  for select to authenticated using (public.is_staff());

drop policy if exists "pengaturan_write_admin" on public.pengaturan;
create policy "pengaturan_write_admin" on public.pengaturan
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- pengumuman
drop policy if exists "pengumuman_select" on public.pengumuman;
create policy "pengumuman_select" on public.pengumuman
  for select to authenticated
  using (status = 'dipublikasikan' or public.is_staff());

drop policy if exists "pengumuman_write_admin" on public.pengumuman;
create policy "pengumuman_write_admin" on public.pengumuman
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- notifikasi
drop policy if exists "notifikasi_select_own" on public.notifikasi;
create policy "notifikasi_select_own" on public.notifikasi
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "notifikasi_update_own" on public.notifikasi;
create policy "notifikasi_update_own" on public.notifikasi
  for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "notifikasi_insert_staff" on public.notifikasi;
create policy "notifikasi_insert_staff" on public.notifikasi
  for insert to authenticated with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- 6. STORAGE
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('dokumen-pendaftar', 'dokumen-pendaftar', false, 5242880,
    array['image/jpeg', 'image/png', 'application/pdf']),
  ('foto-pendaftar', 'foto-pendaftar', true, 2097152,
    array['image/jpeg', 'image/png'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- dokumen-pendaftar: folder pertama = auth.uid()
drop policy if exists "storage_dokumen_select" on storage.objects;
create policy "storage_dokumen_select" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'dokumen-pendaftar'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff())
  );

drop policy if exists "storage_dokumen_insert" on storage.objects;
create policy "storage_dokumen_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'dokumen-pendaftar'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "storage_dokumen_update" on storage.objects;
create policy "storage_dokumen_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'dokumen-pendaftar'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff())
  );

drop policy if exists "storage_dokumen_delete" on storage.objects;
create policy "storage_dokumen_delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'dokumen-pendaftar'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );

drop policy if exists "storage_foto_select" on storage.objects;
create policy "storage_foto_select" on storage.objects
  for select using (bucket_id = 'foto-pendaftar');

drop policy if exists "storage_foto_insert" on storage.objects;
create policy "storage_foto_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'foto-pendaftar'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "storage_foto_update" on storage.objects;
create policy "storage_foto_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'foto-pendaftar'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---------------------------------------------------------------------------
-- 7. GRANT
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;

grant select on public.jurusan, public.periode_ppdb, public.pengumuman to anon;

grant select, insert, update, delete on all tables in schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to authenticated, service_role;

grant execute on function public.current_user_role() to authenticated;
grant execute on function public.is_staff() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.owns_pendaftar(uuid) to authenticated;
grant execute on function public.statistik_harian(integer) to authenticated;

-- ---------------------------------------------------------------------------
-- 8. SEED DATA
-- ---------------------------------------------------------------------------
insert into public.jurusan (kode, nama, deskripsi, kuota, urutan)
values
  ('TJKT', 'Teknik Jaringan Komputer dan Telekomunikasi',
   'Mempelajari instalasi jaringan komputer, administrasi server, keamanan jaringan, dan sistem telekomunikasi.',
   72, 1),
  ('PPLG', 'Pengembangan Perangkat Lunak dan Gim',
   'Mempelajari pemrograman, pengembangan aplikasi web, mobile, desktop, dan pembuatan game.',
   72, 2),
  ('DKV', 'Desain Komunikasi Visual',
   'Mempelajari desain grafis, fotografi, videografi, animasi, dan media digital.',
   72, 3),
  ('AKL', 'Akuntansi dan Keuangan Lembaga',
   'Mempelajari pencatatan transaksi keuangan, penyusunan laporan keuangan, perpajakan, dan audit.',
   72, 4),
  ('BDP', 'Bisnis Daring dan Pemasaran',
   'Mempelajari pemasaran online, e-commerce, pengelolaan bisnis digital, dan strategi pemasaran.',
   72, 5),
  ('TB', 'Tata Boga',
   'Mempelajari teknik pengolahan makanan, pastry & bakery, tata hidang, dan manajemen restoran.',
   36, 6),
  ('PH', 'Perhotelan',
   'Mempelajari manajemen perhotelan, front office, housekeeping, laundry, dan pelayanan tamu.',
   36, 7),
  ('MPLB', 'Manajemen Perkantoran dan Layanan Bisnis',
   'Mempelajari administrasi perkantoran, korespondensi, kearsipan, dan layanan bisnis.',
   72, 8)
on conflict (kode) do update set
  nama = excluded.nama,
  deskripsi = excluded.deskripsi,
  urutan = excluded.urutan;

insert into public.periode_ppdb
  (tahun_ajaran, gelombang, tanggal_buka, tanggal_tutup, aktif, keterangan)
values
  ('2027/2028', 1, '2027-01-01 08:00:00+07', '2027-02-28 23:59:59+07', true,
   'Gelombang 1 — pendaftaran awal'),
  ('2027/2028', 2, '2027-03-01 08:00:00+07', '2027-04-30 23:59:59+07', false,
   'Gelombang 2 — sisa kuota')
on conflict (tahun_ajaran, gelombang) do nothing;

insert into public.pengaturan (key, value, deskripsi)
values
  ('bobot_nilai_akademik', '40', 'Bobot maksimal nilai rata-rata rapor (0-100)'),
  ('bobot_zonasi', '30', 'Bobot maksimal jalur zonasi'),
  ('bobot_prestasi', '30', 'Bobot maksimal prestasi non-akademik'),
  ('bobot_afirmasi', '30', 'Bobot maksimal jalur afirmasi'),
  ('bobot_perpindahan', '30', 'Bobot maksimal perpindahan tugas orang tua'),
  ('kuota_cadangan_persen', '10', 'Persentase kuota daftar cadangan'),
  ('tahun_ajaran_aktif', '2027/2028', 'Tahun ajaran yang sedang aktif'),
  ('pengumuman_aktif', 'false', 'Apakah hasil seleksi sudah dipublikasikan'),
  ('hasil_seleksi_disetujui', 'false', 'Persetujuan Kepala Sekolah sebelum hasil diumumkan'),
  ('batas_daftar_ulang_hari', '7', 'Batas waktu daftar ulang setelah pengumuman (hari)')
on conflict (key) do nothing;
