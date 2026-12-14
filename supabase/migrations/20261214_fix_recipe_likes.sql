-- Run this once in Supabase SQL Editor.
-- It lets every authenticated user toggle their own recipe like
-- without granting permission to edit the whole recipe row.
create or replace function public.toggle_recipe_like(p_recipe_id uuid)
returns table (liked boolean, like_count integer)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_likes jsonb;
  v_is_liked boolean;
begin
  if v_user_id is null then
    raise exception 'You must be signed in to like a recipe';
  end if;

  select coalesce(liked_by, '[]'::jsonb)
    into v_likes
  from public.recipes
  where id = p_recipe_id
  for update;

  if v_likes is null then
    raise exception 'Recipe not found';
  end if;

  if v_likes ? v_user_id::text then
    v_likes := v_likes - v_user_id::text;
    v_is_liked := false;
  else
    v_likes := v_likes || jsonb_build_array(v_user_id::text);
    v_is_liked := true;
  end if;

  update public.recipes
  set liked_by = v_likes,
      like_count = jsonb_array_length(v_likes)
  where id = p_recipe_id;

  return query select v_is_liked, jsonb_array_length(v_likes);
end;
$$;

revoke all on function public.toggle_recipe_like(uuid) from public;
grant execute on function public.toggle_recipe_like(uuid) to authenticated;
