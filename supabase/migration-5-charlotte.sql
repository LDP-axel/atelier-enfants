-- Ajoute l'atelier de Charlotte (CM2) à la liste des ateliers autorisés.
create or replace function public.setup_family(p_name text default 'Famille', p_kids jsonb default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare fid uuid; kids jsonb;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select family_id into fid from family_members where user_id = auth.uid() limit 1;
  if fid is not null then return fid; end if;
  kids := coalesce(p_kids, '[{"slug":"jade","first_name":"Jade","grade":"CM2"},{"slug":"mael","first_name":"Mael","grade":"CE1"}]'::jsonb);
  if jsonb_typeof(kids) <> 'array' or jsonb_array_length(kids) = 0 then raise exception 'Choisissez au moins un enfant'; end if;
  if exists (select 1 from jsonb_to_recordset(kids) as x(slug text) where x.slug not in ('jade','mael','lanahee','lila','charlotte')) then
    raise exception 'Atelier inconnu';
  end if;
  insert into families(name) values (coalesce(nullif(trim(p_name),''),'Famille')) returning id into fid;
  insert into family_members(family_id, user_id, role) values (fid, auth.uid(), 'owner');
  insert into children(family_id, slug, first_name, grade)
    select fid, x.slug, x.first_name, x.grade from jsonb_to_recordset(kids) as x(slug text, first_name text, grade text);
  return fid;
end $$;
revoke all on function public.setup_family(text, jsonb) from public;
grant execute on function public.setup_family(text, jsonb) to authenticated;
