alter table public.pendaftar
  add column if not exists status_tempat_tinggal text not null default 'Bersama orang tua';

alter table public.pendaftar
  drop constraint if exists pendaftar_status_tempat_tinggal_check;

alter table public.pendaftar
  add constraint pendaftar_status_tempat_tinggal_check
  check (status_tempat_tinggal in ('Bersama orang tua', 'Bersama wali', 'Kost', 'Asrama', 'Lainnya'));
