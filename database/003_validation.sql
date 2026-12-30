create or replace function public.validate_choices() returns trigger language plpgsql security invoker set search_path='' as $$
declare item jsonb; d date; p text; a text; daypark text; n int;
begin
if jsonb_typeof(new.choices)<>'array' or jsonb_array_length(new.choices)<>16 then raise exception 'Exactly 16 selections required'; end if;
for d in select generate_series('2027-05-22'::date,'2027-05-29'::date,'1 day')::date loop
for p in select unnest(array['day','evening']) loop
select count(*),min(x->>'activity_id') into n,a from jsonb_array_elements(new.choices) x where x->>'day'=d::text and x->>'period'=p;
if n<>1 or not exists(select 1 from public.activity_slots s where s.day=d and s.period=p and s.activity_id=a) then raise exception 'Invalid activity slot'; end if;
if p='day' then daypark:=a; elsif a='stay' and daypark not in ('universal','hollywood','epic','magic','epcot','animal','seaworld') then raise exception 'Park continuation requires a park'; end if;
end loop; end loop;
new.submitted_at:=now(); return new; end $$;
revoke all on function public.validate_choices() from public,anon,authenticated;
create trigger validate_submission before insert or update on public.submissions for each row execute function public.validate_choices();