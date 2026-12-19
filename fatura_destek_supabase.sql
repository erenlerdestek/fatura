-- FATURA DESTEK PROGRAMI - SUPABASE VERITABANI KURULUMU
-- Supabase Dashboard > SQL Editor bölümünde bu dosyanın tamamını çalıştırın.
--
-- ÖNEMLİ YÖNETİCİ KURULUMU:
-- 1) Önce Authentication > Users bölümünden yönetici kullanıcısını oluşturun.
-- 2) Kullanıcının UUID (UID) değerini kopyalayın.
-- 3) Aşağıdaki YOUR_ADMIN_USER_UUID ifadesini gerçek UUID ile değiştirin.
--    Örnek: '123e4567-e89b-12d3-a456-426614174000'
-- 4) Sonra SQL'in tamamını çalıştırın.
--
-- Bu dosya index.html içindeki DB_FIELDS eşleştirmeleriyle uyumludur.

create table if not exists public.faturalar (
    id text primary key,
    kategori text not null default '',
    ilce text not null default '',
    abone_no text not null default '',
    abone_no_goster boolean not null default true,
    tutar numeric(12,2) not null default 0,
    odenen_tutar numeric(12,2) not null default 0,
    son_odeme_tarihi date,
    durum text not null default 'Bekliyor',
    kayit_tarihi timestamptz not null default now()
);

-- Mevcut veritabanlarına da güvenli biçimde eklenir; eski faturalar görünür kalır.
alter table public.faturalar
    add column if not exists abone_no_goster boolean not null default true;

create table if not exists public.bagislar (
    id text primary key,
    fatura_id text references public.faturalar(id) on delete set null,
    bagisci_adi text not null default '',
    telefon text not null default '',
    tutar numeric(12,2) not null default 0,
    dekont_notu text not null default '',
    dekont_verisi text not null default '',
    durum text not null default 'Onay Bekliyor',
    kayit_tarihi timestamptz not null default now()
);

create table if not exists public.ayarlar (
    id integer primary key,
    baslik text not null default 'Fatura Destek Programı',
    alt_baslik text not null default '',
    altbilgi_baslik text not null default '',
    iban text not null default '',
    hesap_sahibi text not null default '',
    altbilgi_aciklama text not null default '',
    logo_url text not null default '',
    tema_rengi text not null default 'emerald',
    tamamlandi_metin text not null default 'TAMAMLANDI',
    kampanya_sozleri jsonb not null default
      '["Paylaşmak, sadece bir faturayı değil; bir ailenin umudunu da aydınlatır.","Birlikte olduğumuzda hiçbir yük ağır değildir.","Küçük bir destek, bir aile için büyük bir umut olabilir."]'::jsonb
);

-- Daha önce tablo oluşturulmuşsa eksik sütunları tamamla.
alter table public.ayarlar
    add column if not exists kampanya_sozleri jsonb not null default
      '["Paylaşmak, sadece bir faturayı değil; bir ailenin umudunu da aydınlatır.","Birlikte olduğumuzda hiçbir yük ağır değildir.","Küçük bir destek, bir aile için büyük bir umut olabilir."]'::jsonb;

insert into public.ayarlar (id)
values (1)
on conflict (id) do nothing;

create table if not exists public.yoneticiler (
    kullanici_id uuid primary key references auth.users(id) on delete cascade,
    olusturma_tarihi timestamptz not null default now()
);

-- RLS (Satır Seviyesinde Güvenlik)
alter table public.faturalar enable row level security;
alter table public.bagislar enable row level security;
alter table public.ayarlar enable row level security;
alter table public.yoneticiler enable row level security;

-- Politika adlarını temizle; dosya tekrar çalıştırılabilir.
drop policy if exists faturalar_herkese_oku on public.faturalar;
drop policy if exists faturalar_yonetici_tum_islemler on public.faturalar;
drop policy if exists bagislar_onayli_oku on public.bagislar;
drop policy if exists bagislar_bildirim_ekle on public.bagislar;
drop policy if exists bagislar_yonetici_tum_islemler on public.bagislar;
drop policy if exists ayarlar_herkese_oku on public.ayarlar;
drop policy if exists ayarlar_yonetici_tum_islemler on public.ayarlar;
drop policy if exists yoneticiler_kendi_kaydini_oku on public.yoneticiler;

create policy yoneticiler_kendi_kaydini_oku
on public.yoneticiler
for select to authenticated
using (kullanici_id = auth.uid());

-- YALNIZCA YUKARIDA BELİRTİLEN YÖNETİCİ UUID'SİNİ DEĞİŞTİRİN.
insert into public.yoneticiler (kullanici_id)
values ('YOUR_ADMIN_USER_UUID')
on conflict (kullanici_id) do nothing;

create policy faturalar_herkese_oku
on public.faturalar
for select to anon, authenticated
using (true);

create policy faturalar_yonetici_tum_islemler
on public.faturalar
for all to authenticated
using (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
)
with check (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
);

create policy bagislar_onayli_oku
on public.bagislar
for select to anon, authenticated
using (
    durum = 'Onaylandı'
    or exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
);

create policy bagislar_bildirim_ekle
on public.bagislar
for insert to anon, authenticated
with check (durum = 'Onay Bekliyor');

create policy bagislar_yonetici_tum_islemler
on public.bagislar
for all to authenticated
using (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
)
with check (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
);

create policy ayarlar_herkese_oku
on public.ayarlar
for select to anon, authenticated
using (true);

create policy ayarlar_yonetici_tum_islemler
on public.ayarlar
for all to authenticated
using (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
)
with check (
    exists (
        select 1 from public.yoneticiler y
        where y.kullanici_id = auth.uid()
    )
);

-- En az yetki prensibine uygun tablo izinleri.
grant select on public.faturalar to anon, authenticated;
grant insert, update, delete on public.faturalar to authenticated;

revoke all on public.bagislar from anon;
grant select (id, fatura_id, bagisci_adi, tutar, dekont_notu, durum, kayit_tarihi)
    on public.bagislar to anon;
grant insert (id, fatura_id, bagisci_adi, telefon, tutar, dekont_notu, dekont_verisi, durum, kayit_tarihi)
    on public.bagislar to anon;
grant select, insert, update, delete on public.bagislar to authenticated;

grant select on public.ayarlar to anon, authenticated;
grant insert, update, delete on public.ayarlar to authenticated;
grant select on public.yoneticiler to authenticated;

-- Eski sürümde kullanılmış olabilecek güvensiz parola alanını kaldır.
alter table if exists public.settings drop column if exists admin_password;

-- Uygulamanın listeleme işlemlerini hızlandıran indeksler.
create index if not exists idx_faturalar_kayit_tarihi
    on public.faturalar (kayit_tarihi desc);
create index if not exists idx_bagislar_kayit_tarihi
    on public.bagislar (kayit_tarihi desc);
create index if not exists idx_bagislar_durum
    on public.bagislar (durum);
create index if not exists idx_bagislar_fatura_id
    on public.bagislar (fatura_id);
