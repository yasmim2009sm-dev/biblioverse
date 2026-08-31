create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  username text not null unique check (username ~ '^[a-z0-9_]{3,30}$'),
  avatar text,
  bio text,
  profession text,
  city text,
  favorite_genres text[] not null default '{}',
  books_read integer not null default 0 check (books_read >= 0),
  followers integer not null default 0 check (followers >= 0),
  following integer not null default 0 check (following >= 0),
  reading_streak integer not null default 0 check (reading_streak >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Usuários autenticados podem ler perfis"
  on public.profiles for select
  to authenticated
  using (true);

create policy "Usuários atualizam o próprio perfil"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (
    id,
    name,
    username,
    bio,
    profession,
    city,
    favorite_genres
  )
  values (
    new.id,
    coalesce(
      new.raw_user_meta_data ->> 'name',
      split_part(new.email, '@', 1)
    ),
    lower(
      coalesce(
        new.raw_user_meta_data ->> 'username',
        split_part(new.email, '@', 1)
      )
    ) ||
      case
        when new.raw_user_meta_data ->> 'username' is null
        then '_' || left(new.id::text, 6)
        else ''
      end,
    new.raw_user_meta_data ->> 'bio',
    new.raw_user_meta_data ->> 'profession',
    new.raw_user_meta_data ->> 'city',
    coalesce(
      array(
        select jsonb_array_elements_text(
          new.raw_user_meta_data -> 'favorite_genres'
        )
      ),
      '{}'
    )
  );

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
