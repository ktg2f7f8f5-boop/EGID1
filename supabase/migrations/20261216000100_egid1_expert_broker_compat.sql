-- EGID1 expert-broker compatibility layer. Additive only; existing industrial tables are untouched.
create table public.experts (id uuid primary key default gen_random_uuid(),name text not null,name_en text,field text,role text,role_en text,years integer not null default 0 check(years>=0),price numeric(12,2) not null default 0 check(price>=0),bio text,bio_en text,cv text,certs text,certs_en text,photo text,days integer[] not null default '{}',times text[] not null default '{}',shift text not null default 'both' check(shift in ('morning','evening','both')),verified boolean not null default false,active boolean not null default false,category_id uuid,created_at timestamptz not null default now());
create table public.categories (id uuid primary key default gen_random_uuid(),name_ar text not null,name_en text not null,pos bigint not null default 0,active boolean not null default true);
alter table public.experts add constraint experts_category_id_fkey foreign key(category_id) references public.categories(id) on delete set null;
create table public.applications (id uuid primary key default gen_random_uuid(),name text not null,field text,sub text,category_id uuid references public.categories(id) on delete set null,price text,years integer,phone text,email text,avail text,shift text,payout text,bio text,cv text,status text not null default 'pending' check(status in ('pending','approved','rejected')),created_at timestamptz not null default now());
create table public.bookings (id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,expert_id uuid references public.experts(id) on delete set null,expert_name text,day date not null,tm text not null,shift text,price numeric(12,2) not null default 0,method text,client_name text,client_phone text,client_email text,tx_ref text,ref text unique,comm numeric(12,2) not null default 0,net numeric(12,2) not null default 0,meet_link text,status text not null default 'pending' check(status in ('pending','confirmed','paid','cancelled','rejected')),created_at timestamptz not null default now());
create unique index bookings_one_active_slot on public.bookings(expert_id,day,tm) where status not in ('cancelled','rejected');
create table public.settings (k text primary key,v text not null default '');
create table public.inquiries (id uuid primary key default gen_random_uuid(),name text,contact text,message text,created_at timestamptz not null default now());
create table public.blocks (id uuid primary key default gen_random_uuid(),title text,body text,image text,pos bigint not null default 0,active boolean not null default true);
create table public.b2b_requests (id uuid primary key default gen_random_uuid(),company text,person text,phone text,email text,sector text,budget text,details text,status text not null default 'new' check(status in ('new','reviewing','completed','rejected')),created_at timestamptz not null default now());
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$ select lower(coalesce(auth.jwt()->>'email',''))='aly.ghazal@icloud.com' $$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon,authenticated;
create sequence public.booking_seq start 1001;
create or replace function public.set_booking_fields() returns trigger language plpgsql security definer set search_path='' as $$
declare expert_price numeric; fee_rate numeric; expert_label text;
begin
 if auth.uid() is null then raise exception 'authenticated booking owner required'; end if;
 select e.price,e.name into expert_price,expert_label from public.experts e where e.id=new.expert_id and e.active=true;
 if expert_price is null then raise exception 'expert not available'; end if;
 select nullif(s.v,'')::numeric into fee_rate from public.settings s where s.k='fee';
 fee_rate:=least(greatest(coalesce(fee_rate,0.15),0),1);
 new.user_id:=auth.uid(); new.price:=expert_price; new.comm:=round(expert_price*fee_rate,2); new.net:=expert_price-new.comm;
 new.expert_name:=expert_label; new.status:='pending'; new.meet_link:=null;
 new.ref:='EGID-'||to_char(now(),'YYYY')||'-'||nextval('public.booking_seq'); return new;
end $$;
revoke all on function public.set_booking_fields() from public;
create trigger trg_booking_fields before insert on public.bookings for each row execute function public.set_booking_fields();
create or replace function public.taken(p uuid) returns table(day date,tm text) language sql stable security definer set search_path='' as $$ select b.day,b.tm from public.bookings b where b.expert_id=p and b.status not in ('cancelled','rejected') and b.day>=current_date $$;
revoke all on function public.taken(uuid) from public;
grant execute on function public.taken(uuid) to authenticated;
alter table public.experts enable row level security;
alter table public.categories enable row level security;
alter table public.applications enable row level security;
alter table public.bookings enable row level security;
alter table public.settings enable row level security;
alter table public.inquiries enable row level security;
alter table public.blocks enable row level security;
alter table public.b2b_requests enable row level security;
create policy experts_public_active_read on public.experts for select to anon,authenticated using(active or public.is_admin());
create policy experts_admin_write on public.experts for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy categories_public_read on public.categories for select to anon,authenticated using(active or public.is_admin());
create policy categories_admin_write on public.categories for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy applications_public_submit on public.applications for insert to anon,authenticated with check(status='pending');
create policy applications_admin_read on public.applications for select to authenticated using(public.is_admin());
create policy applications_admin_update on public.applications for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy bookings_owner_read on public.bookings for select to authenticated using(user_id=auth.uid() or public.is_admin());
create policy bookings_owner_insert on public.bookings for insert to authenticated with check(user_id=auth.uid() and status='pending');
create policy bookings_admin_update on public.bookings for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy bookings_admin_delete on public.bookings for delete to authenticated using(public.is_admin());
create policy settings_public_read on public.settings for select to anon,authenticated using(true);
create policy settings_admin_write on public.settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy inquiries_public_submit on public.inquiries for insert to anon,authenticated with check(true);
create policy inquiries_admin_read on public.inquiries for select to authenticated using(public.is_admin());
create policy inquiries_admin_delete on public.inquiries for delete to authenticated using(public.is_admin());
create policy blocks_public_active_read on public.blocks for select to anon,authenticated using(active or public.is_admin());
create policy blocks_admin_write on public.blocks for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy b2b_public_submit on public.b2b_requests for insert to anon,authenticated with check(true);
create policy b2b_admin_read on public.b2b_requests for select to authenticated using(public.is_admin());
create policy b2b_admin_update on public.b2b_requests for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy b2b_admin_delete on public.b2b_requests for delete to authenticated using(public.is_admin());
grant select on public.experts,public.categories,public.settings,public.blocks to anon,authenticated;
grant insert on public.applications,public.inquiries,public.b2b_requests to anon,authenticated;
grant select,insert on public.bookings to authenticated;
grant select,insert,update,delete on public.experts,public.categories,public.applications,public.bookings,public.settings,public.inquiries,public.blocks,public.b2b_requests to authenticated;
grant usage,select on sequence public.booking_seq to authenticated;
insert into public.categories(name_ar,name_en,pos) values
('الاستشارات الصناعية وخطوط الإنتاج','Industrial & Production Lines',1),('التراخيص الصناعية والسجل التجاري','Industrial Licensing & Permits',2),
('الاستيراد والتصدير وسلاسل الإمداد','Import, Export & Supply Chain',3),('دراسات الجدوى وتقييم المشروعات','Feasibility Studies & Valuation',4),
('التسويق الصناعي وتطوير المبيعات','Industrial Marketing & Sales',5),('المالية والمحاسبة والتكاليف الصناعية','Finance, Accounting & Costing',6),
('الاستشارات القانونية وعقود الشركات','Corporate Legal & Contracts',7),('البرمجة والأتمتة الصناعية','Software & Industrial Automation',8),
('الموارد البشرية وهيكلة المصانع','HR & Organizational Structuring',9),('العقارات الصناعية والمخازن','Industrial Real Estate & Warehouses',10);
insert into public.settings(k,v) values ('platform','EGID | وسيط الخبراء الصناعي والتجاري'),('tagline','وساطة استشارية بين الخبراء والمصانع والشركات'),('whatsapp','201069714555'),('phone','01069714555'),('email','aly.ghazal@icloud.com'),('fee','0.15'),('about','منصة وساطة تربط العملاء بخبراء موثّقين، وتتولى المنصة الحجز والدفع والتنسيق.'),('about_ar','منصة وساطة تربط العملاء بخبراء موثّقين، وتتولى المنصة الحجز والدفع والتنسيق.'),('terms_ar','تتم مراجعة طلبات الخبراء قبل نشرها. تُدار الحجوزات والمدفوعات من خلال المنصة.'),('i18n_ar','{}'),('i18n_en','{}') on conflict(k) do nothing;
