-- Cambio de marca a 3btico (2026-12-06). Aplicar antes de desplegar el código.
-- Definiciones copiadas de su última migración; solo cambian marca y correo técnico.
-- Sin cambios de firmas, permisos, estados, cuentas, fotos, suscripciones ni factores MFA.
-- El candado histórico 3bstays.promo_slot se conserva para coordinar transacciones que ya estaban en curso.

-- Fuente: 20261111182621_marca_3bstays.sql
CREATE OR REPLACE FUNCTION public.listings_protect()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if public.is_admin() or current_setting('app.allow_status', true) = 'on' then return new; end if;
  if new.owner_id is distinct from old.owner_id or new.public_id is distinct from old.public_id
     or new.reviewed_at is distinct from old.reviewed_at or new.reviewed_by is distinct from old.reviewed_by
     or new.review_note is distinct from old.review_note or new.whatsapp_phone is distinct from old.whatsapp_phone
     or new.first_published_at is distinct from old.first_published_at then
    raise exception 'No puede cambiar ese dato.';
  end if;
  if new.admin_hold is distinct from old.admin_hold or new.admin_hold_reason is distinct from old.admin_hold_reason
     or new.admin_hold_at is distinct from old.admin_hold_at or new.deleted_at is distinct from old.deleted_at
     or new.deleted_reason is distinct from old.deleted_reason then
    raise exception 'No puede cambiar ese dato.';
  end if;
  if old.admin_hold = 'blocked' then raise exception 'Esta casa está bloqueada por 3btico. Escríbanos por WhatsApp.'; end if;
  if new.status is distinct from old.status then
    if new.status = 'draft' and old.status in ('changes','rejected') then return new; end if;
    raise exception 'Solo 3btico puede cambiar el estado de un anuncio.';
  end if;
  if old.status not in ('draft','changes') then
    if public.listing_status_published(old.status, old.first_published_at) then
      raise exception 'Esta casa está publicada: cambie sus datos desde Mis casas.';
    end if;
    raise exception 'Este anuncio no se puede editar en su estado actual. Ábralo para editar y volverá a revisión.';
  end if;
  return new;
end $function$;

-- Fuente: 20261116120000_revision_sin_rechazo.sql
CREATE OR REPLACE FUNCTION public.review_listing(p_listing uuid, p_decision text, p_note text)
 RETURNS listing_status
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  l public.listings;
  s public.subscriptions;
  note text := left(btrim(coalesce(p_note, '')), 2000);
  next_status public.listing_status;
  n_photos int;
  today date := public.costa_rica_today();
  slot int;
  months int;
  has_method boolean;
  promo boolean;
begin
  if not public.is_admin() then
    if coalesce((select is_admin from public.profiles where id = auth.uid()), false) then
      raise exception 'Confirme el segundo código para revisar anuncios.';
    end if;
    raise exception 'Solo 3btico puede revisar anuncios.';
  end if;
  select * into l from public.listings where id = p_listing;
  if not found then raise exception 'No encontramos ese anuncio.'; end if;
  if l.status <> 'review' then raise exception 'Este anuncio ya tiene una decisión.'; end if;
  if p_decision = 'reject' then raise exception 'Ya no se rechazan anuncios: pida cambios o elimine la casa desde Casas.'; end if;
  if p_decision not in ('approve','changes') then raise exception 'Decisión no válida.'; end if;
  if p_decision <> 'approve' and note = '' then raise exception 'Escriba un motivo de hasta 2000 caracteres para pedir cambios.'; end if;
  if p_decision = 'approve' then
    select count(*) into n_photos from public.listing_photos where listing_id = p_listing;
    if n_photos < 1 then raise exception 'Para aprobarla hace falta al menos una foto.'; end if;

    select * into s from public.subscriptions where listing_id = p_listing;
    if not found then
      perform pg_advisory_xact_lock(hashtext('3bstays.promo_slot'));
      select coalesce(max(promo_slot), 0) + 1 into slot from public.subscriptions;
      months := case when slot <= 50 then 12 when slot <= 100 then 6 when slot <= 200 then 3 end;
      insert into public.subscriptions (listing_id, plan, promo_slot, promo_months, promo_ends_on)
      values (p_listing, (case when months is null then 'paid' else 'promo' end)::public.plan,
              case when months is null then null else slot end, months,
              case when months is null then null else (today + make_interval(months => months))::date end)
      returning * into s;
    end if;
    has_method := public.owner_has_payment_method(l.owner_id);
    promo := s.plan = 'promo' and s.promo_ends_on is not null and today <= s.promo_ends_on;
    next_status := case when promo or has_method then 'active'::public.listing_status else 'payment_due'::public.listing_status end;
    if not promo and has_method and (s.plan = 'promo' or s.paid_since is null) then
      update public.subscriptions set plan = 'paid', paid_since = today where listing_id = p_listing;
    end if;
  else
    next_status := 'changes'::public.listing_status;
  end if;
  perform set_config('app.allow_status', 'on', true);
  update public.listings set status = next_status, review_note = nullif(note, ''), reviewed_at = now(), reviewed_by = auth.uid(),
    first_published_at = case when p_decision = 'approve' then coalesce(first_published_at, now()) else first_published_at end
  where id = p_listing;
  insert into public.admin_actions (admin_id, action, target_listing_id, reason) values (auth.uid(), 'listing.' || p_decision, p_listing, nullif(note, ''));
  if p_decision = 'approve' then update public.profiles set is_owner = true where id = l.owner_id; end if;
  return next_status;
end $function$;

-- Fuente: 20261111184714_marca_3bstays_internos.sql
CREATE OR REPLACE FUNCTION public.seed_admin(p_phone text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update profiles set is_admin = true where phone = p_phone;
  update auth.users u set email = regexp_replace(p_phone, '\D', '', 'g') || '@admin.3btico.invalid'
  from profiles p
  where p.id = u.id and p.phone = p_phone and coalesce(u.email, '') = '';
end $function$;

-- Fuente: 20261111190830_marca_3bstays_candado_y_reloj.sql
CREATE OR REPLACE FUNCTION public.test_set_offer_days_left(p_public_id text, p_days_left integer)
 RETURNS date
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  ends date;
begin
  if coalesce((select decrypted_secret from vault.decrypted_secrets where name = '3btico_test_clock' limit 1), '') <> 'on' then
    raise exception 'El reloj de pruebas no está habilitado.';
  end if;
  update public.subscriptions s set promo_ends_on = public.costa_rica_today() + p_days_left
    from public.listings l where l.id = s.listing_id and l.public_id = p_public_id and s.plan = 'promo'
  returning s.promo_ends_on into ends;
  if ends is null then raise exception 'No encontramos ese anuncio.'; end if;
  return ends;
end $function$;

-- Fuente: 20261111182621_marca_3bstays.sql
CREATE OR REPLACE FUNCTION public.own_published_listing(p_listing uuid)
 RETURNS listings
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  l public.listings;
begin
  select * into l from public.listings where id = p_listing and owner_id = auth.uid() for update;
  if not found or l.deleted_at is not null then raise exception 'No encontramos ese anuncio.'; end if;
  if l.admin_hold = 'blocked' then raise exception 'Esta casa está bloqueada por 3btico. Escríbanos por WhatsApp.'; end if;
  if not public.listing_status_published(l.status, l.first_published_at) then
    raise exception 'Solo puede cambiar así una casa publicada.';
  end if;
  return l;
end $function$;

-- Fuente: 20261111182621_marca_3bstays.sql
CREATE OR REPLACE FUNCTION public.edit_admin_guard()
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_admin() then
    if coalesce((select is_admin from public.profiles where id = auth.uid()), false) then
      raise exception 'Confirme el segundo código para revisar anuncios.';
    end if;
    raise exception 'Solo 3btico puede revisar anuncios.';
  end if;
end $function$;

-- Fuente: 20261111182621_marca_3bstays.sql
CREATE OR REPLACE FUNCTION public.assert_listing_open(p_listing uuid)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  l public.listings;
begin
  select * into l from public.listings where id = p_listing;
  -- Casa ajena o que no existe: la función que llama da su propio mensaje.
  if not found or l.owner_id is distinct from auth.uid() then return; end if;
  if l.deleted_at is not null then raise exception 'No encontramos ese anuncio.'; end if;
  if l.admin_hold = 'blocked' then raise exception 'Esta casa está bloqueada por 3btico. Escríbanos por WhatsApp.'; end if;
end $function$;

-- Fuente: 20261111182621_marca_3bstays.sql
CREATE OR REPLACE FUNCTION public.admin_house_for_action(p_listing uuid)
 RETURNS listings
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  l public.listings;
begin
  if not public.is_admin() then
    if coalesce((select is_admin from public.profiles where id = auth.uid()), false) then
      raise exception 'Confirme el segundo código para revisar anuncios.';
    end if;
    raise exception 'Solo 3btico puede revisar anuncios.';
  end if;
  select * into l from public.listings where id = p_listing and deleted_at is null for update;
  if not found then raise exception 'No encontramos ese anuncio.'; end if;
  return l;
end $function$;

-- Fuente: 20261116180000_eliminar_casa_anfitrion.sql
create or replace function public.delete_own_listing(p_listing uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  l public.listings;
begin
  -- Ajena, inexistente, ya eliminada o rechazada: lo mismo para no revelar nada. El for update ordena dos peticiones a la
  -- vez: la segunda espera y ya la encuentra eliminada.
  select * into l from public.listings
   where id = p_listing and owner_id = auth.uid() and deleted_at is null and status <> 'rejected' for update;
  if not found then raise exception 'No encontramos ese anuncio.'; end if;
  if l.admin_hold = 'blocked' then raise exception 'Esta casa está bloqueada por 3btico. Escríbanos por WhatsApp.'; end if;
  if l.status = 'review' then
    raise exception 'Esta casa está en revisión. Espere nuestra respuesta o escríbanos por WhatsApp si quiere retirarla.';
  end if;
  if l.status = 'draft' and l.reviewed_at is null then
    raise exception 'Este borrador no se elimina: descártelo con «Descartar borrador».';
  end if;
  perform set_config('app.allow_status', 'on', true);
  update public.listings set deleted_at = now(), deleted_reason = 'Eliminada por el anfitrión.', deleted_by = auth.uid()
   where id = p_listing;
  delete from public.subscription_reminders where listing_id = p_listing and status = 'queued';
  perform public.purge_listing_page(l.public_id);
end $$;

-- Fuente: 20261117170000_habitaciones_flag.sql
create or replace function public.listings_rooms_flag() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.kind = 'habitacion' and not (public.feature_flags()).rooms
     and (tg_op = 'INSERT' or old.kind is distinct from new.kind or (new.status = 'review' and old.status is distinct from 'review')) then
    raise exception 'Por ahora 3btico publica solo alojamientos completos.' using errcode = 'P0001';
  end if;
  return new;
end $$;

-- Fuente: 20261117170000_habitaciones_flag.sql
create or replace function public.listing_edits_rooms_flag() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.kind = 'habitacion' and not (public.feature_flags()).rooms then
    raise exception 'Por ahora 3btico publica solo alojamientos completos.' using errcode = 'P0001';
  end if;
  return new;
end $$;

-- Correos técnicos ya existentes: conservar id, teléfono y factores MFA.
update auth.users set email = replace(email, '@admin.3bstays.invalid', '@admin.3btico.invalid')
where email like '%@admin.3bstays.invalid';

-- cron.job no admite UPDATE del usuario postgres de Supabase. Usar la API de la extensión:
-- reemplazar los trabajos en esta transacción, conservando horario, comando, base, usuario y estado activo.
-- El jobid cambia; el historial anterior se conserva con el id antiguo en cron.job_run_details.
do $migration$
declare
  job record;
begin
  if exists (
    select 1 from cron.job old_job join cron.job new_job
      on new_job.jobname = replace(old_job.jobname, '3bstays-', '3btico-')
    where old_job.jobname in ('3bstays-reabrir-casas', '3bstays-suscripciones')
  ) then
    raise exception 'Hay trabajos diarios de ambas marcas: revise cron.job antes de continuar.';
  end if;
  for job in
    select jobid, jobname, schedule, command, database, username, active from cron.job
    where jobname in ('3bstays-reabrir-casas', '3bstays-suscripciones')
  loop
    if job.username <> current_user then
      raise exception 'El trabajo % pertenece a otro usuario: revise su configuración antes de continuar.', job.jobname;
    end if;
    -- username NULL usa el usuario actual sin pedir permisos de superusuario para suplantar otro rol.
    perform cron.schedule_in_database(replace(job.jobname, '3bstays-', '3btico-'),
      job.schedule, job.command, job.database, null, job.active);
    if not cron.unschedule(job.jobid) then
      raise exception 'No se pudo retirar el trabajo anterior %.', job.jobname;
    end if;
  end loop;

  if exists (select 1 from vault.secrets where name = '3bstays_test_clock')
     and exists (select 1 from vault.secrets where name = '3btico_test_clock') then
    raise exception 'Hay dos secretos de reloj: revise Vault antes de continuar.';
  end if;
end $migration$;

select vault.update_secret(id, new_name => '3btico_test_clock')
from vault.secrets where name = '3bstays_test_clock';
-- worker_purge_url se cambia después de comprobar el dominio nuevo, nunca durante esta migración.
