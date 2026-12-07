-- PRAVEEN PHARMA SHOP: private inventory tables and medicine catalogue sync.
-- Safe additive migration: does not alter existing brochure stock, orders, or medicine approval state.

create table if not exists public.personal_shop_items (
  id uuid primary key default gen_random_uuid(),
  source_medicine_id uuid unique references public.medicines(id) on delete set null,
  item_name text not null,
  item_type text not null default 'medicine' check (item_type in ('medicine','general')),
  composition text,
  pack_size text,
  category text,
  image_url text,
  company_id uuid references public.medicine_companies(id) on delete set null,
  common_price numeric(12,2),
  stock_quantity numeric(12,2) not null default 0 check (stock_quantity >= 0),
  low_stock_threshold numeric(12,2) not null default 5 check (low_stock_threshold >= 0),
  batch_number text,
  expiry_date date,
  is_active boolean not null default true,
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.personal_shop_stock_history (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.personal_shop_items(id) on delete cascade,
  action text not null check (action in ('stock_in','stock_out','adjustment')),
  previous_quantity numeric(12,2) not null,
  new_quantity numeric(12,2) not null,
  change_quantity numeric(12,2) not null,
  note text,
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);

create index if not exists personal_shop_items_category_idx on public.personal_shop_items(category);
create index if not exists personal_shop_items_expiry_idx on public.personal_shop_items(expiry_date) where expiry_date is not null;
create index if not exists personal_shop_history_item_created_idx on public.personal_shop_stock_history(item_id, created_at desc);

alter table public.personal_shop_items enable row level security;
alter table public.personal_shop_stock_history enable row level security;
revoke all on public.personal_shop_items from anon, public;
revoke all on public.personal_shop_stock_history from anon, public;
grant select, insert, update, delete on public.personal_shop_items to authenticated;
grant select, insert on public.personal_shop_stock_history to authenticated;

drop policy if exists personal_shop_owner_all on public.personal_shop_items;
create policy personal_shop_owner_all on public.personal_shop_items
  for all to authenticated
  using ((select auth.uid()) = '9be3d5ee-e09a-4738-9b27-f2fae15e93c7'::uuid)
  with check ((select auth.uid()) = '9be3d5ee-e09a-4738-9b27-f2fae15e93c7'::uuid);

drop policy if exists personal_shop_history_owner_select on public.personal_shop_stock_history;
create policy personal_shop_history_owner_select on public.personal_shop_stock_history
  for select to authenticated
  using ((select auth.uid()) = '9be3d5ee-e09a-4738-9b27-f2fae15e93c7'::uuid);

drop policy if exists personal_shop_history_owner_insert on public.personal_shop_stock_history;
create policy personal_shop_history_owner_insert on public.personal_shop_stock_history
  for insert to authenticated
  with check ((select auth.uid()) = '9be3d5ee-e09a-4738-9b27-f2fae15e93c7'::uuid);

create or replace function public.personal_shop_touch_updated_at()
returns trigger language plpgsql set search_path = public, pg_temp
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists personal_shop_items_touch_updated_at on public.personal_shop_items;
create trigger personal_shop_items_touch_updated_at
before update on public.personal_shop_items
for each row execute function public.personal_shop_touch_updated_at();

create or replace function public.personal_shop_log_stock_change()
returns trigger language plpgsql set search_path = public, pg_temp
as $$
declare
  old_qty numeric(12,2) := 0;
  new_qty numeric(12,2);
  action_name text;
begin
  new_qty := coalesce(new.stock_quantity, 0);
  if tg_op = 'UPDATE' then old_qty := coalesce(old.stock_quantity, 0); end if;
  if tg_op = 'INSERT' and new_qty <> 0 then action_name := 'stock_in';
  elsif tg_op = 'UPDATE' and new_qty > old_qty then action_name := 'stock_in';
  elsif tg_op = 'UPDATE' and new_qty < old_qty then action_name := 'stock_out';
  else return new;
  end if;
  insert into public.personal_shop_stock_history
    (item_id, action, previous_quantity, new_quantity, change_quantity, note, created_by)
  values (new.id, action_name, old_qty, new_qty, new_qty-old_qty,
    case when tg_op='INSERT' then 'Opening stock' else 'Stock updated in PRAVEEN PHARMA SHOP' end,
    auth.uid());
  return new;
end;
$$;

drop trigger if exists personal_shop_items_log_stock on public.personal_shop_items;
create trigger personal_shop_items_log_stock
after insert or update of stock_quantity on public.personal_shop_items
for each row execute function public.personal_shop_log_stock_change();

create or replace function public.sync_medicine_to_personal_shop()
returns trigger language plpgsql set search_path = public, pg_temp
as $$
begin
  insert into public.personal_shop_items
    (source_medicine_id, item_name, item_type, composition, pack_size, category,
     image_url, company_id, common_price, is_active)
  values (new.id, new.name, 'medicine', new.composition, new.pack_size, new.category,
     new.image_url, new.company_id, new.common_price, coalesce(new.is_active,true))
  on conflict (source_medicine_id) do update set
    item_name=excluded.item_name, item_type='medicine', composition=excluded.composition,
    pack_size=excluded.pack_size, category=excluded.category, image_url=excluded.image_url,
    company_id=excluded.company_id, common_price=excluded.common_price,
    is_active=excluded.is_active, updated_at=now();
  return new;
end;
$$;

drop trigger if exists medicines_sync_to_personal_shop on public.medicines;
create trigger medicines_sync_to_personal_shop
after insert or update of name, composition, pack_size, category, image_url, company_id, common_price, is_active
on public.medicines for each row execute function public.sync_medicine_to_personal_shop();

insert into public.personal_shop_items
  (source_medicine_id, item_name, item_type, composition, pack_size, category,
   image_url, company_id, common_price, is_active)
select id, name, 'medicine', composition, pack_size, category, image_url, company_id,
  common_price, coalesce(is_active,true)
from public.medicines
on conflict (source_medicine_id) do update set
  item_name=excluded.item_name, composition=excluded.composition, pack_size=excluded.pack_size,
  category=excluded.category, image_url=excluded.image_url, company_id=excluded.company_id,
  common_price=excluded.common_price, is_active=excluded.is_active, updated_at=now();
