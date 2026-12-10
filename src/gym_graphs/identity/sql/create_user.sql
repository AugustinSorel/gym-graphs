-- Consume the valid session before creating the account; rollback restores it.
with consumed_session as (
    delete from sign_up_sessions
    where id = $3
      and secret_hash = $4
      and email_address_verified_at is not null
      and created_at > statement_timestamp() - ($5::integer * interval '1 second')
    returning email_address
)
insert into users (email_address, password_hash, name)
select
    email_address,
    $1,
    $2
from consumed_session
returning id, email_address;
