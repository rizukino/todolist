-- Gelombang 1: harga barang dan budget belanja.
alter table public.tasks add column if not exists budget bigint check (budget is null or budget >= 0);
alter table public.subtasks add column if not exists price bigint check (price is null or price >= 0);
