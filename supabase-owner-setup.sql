-- Run once after creating your Aurora account and confirming its email.
-- Replace the email below with the exact email used in admin-live.html.
insert into private.staff_roles (user_id, role)
select id, 'owner'
from auth.users
where lower(email) = lower('YOUR_ACCOUNT_EMAIL')
on conflict (user_id) do update set role = excluded.role;

-- For an employee account, use this separate statement after that person signs up:
-- insert into private.staff_roles (user_id, role)
-- select id, 'staff' from auth.users
-- where lower(email) = lower('EMPLOYEE_EMAIL')
-- on conflict (user_id) do update set role = excluded.role;
