//// This module contains the code to run the sql queries defined in
//// `./src/gym_graphs/identity/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import gleam/time/timestamp.{type Timestamp}
import pog

/// A row you get from running the `complete_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/complete_account_deletion_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CompleteAccountDeletionSessionRow {
  CompleteAccountDeletionSessionRow(id: Int)
}

/// Remove leftover signup records only when authorized account deletion succeeds.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn complete_account_deletion_session(
  db: pog.Connection,
  d_id: Int,
  s_id: Int,
  d_secret_hash: BitArray,
  arg_4: Int,
  arg_5: Int,
) -> Result(pog.Returned(CompleteAccountDeletionSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CompleteAccountDeletionSessionRow(id:))
  }

  "-- Remove leftover signup records only when authorized account deletion succeeds.
with deleted_user as (
    delete from users u
    using auth_sessions s, account_deletion_sessions d
    where d.id = $1
      and d.auth_session_id = s.id
      and s.id = $2
      and s.user_id = u.id
      and d.secret_hash = $3
      and d.user_identity_verified_at is not null
      and d.created_at > statement_timestamp() - ($4::integer * interval '1 second')
      and s.last_active_at > statement_timestamp() - ($5::integer * interval '1 second')
    returning u.id, u.email_address
), deleted_sign_up_sessions as (
    delete from sign_up_sessions s
    using deleted_user u
    where s.email_address = u.email_address
)
select id from deleted_user;
"
  |> pog.query
  |> pog.parameter(pog.int(d_id))
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(d_secret_hash))
  |> pog.parameter(pog.int(arg_4))
  |> pog.parameter(pog.int(arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `complete_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/complete_password_update_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CompletePasswordUpdateSessionRow {
  CompletePasswordUpdateSessionRow(id: Int)
}

/// Lock the user first, as password reset does, to serialize password changes.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn complete_password_update_session(
  db: pog.Connection,
  p_id: Int,
  s_id: Int,
  p_secret_hash: BitArray,
  password_hash: String,
  arg_5: Int,
  arg_6: Int,
) -> Result(pog.Returned(CompletePasswordUpdateSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CompletePasswordUpdateSessionRow(id:))
  }

  "-- Lock the user first, as password reset does, to serialize password changes.
with locked_user as (
    select u.id
    from users u
    join auth_sessions s on s.user_id = u.id
    where s.id = $2
    for update of u
), consumed_session as (
    delete from password_update_sessions p
    using auth_sessions s, locked_user u
    where p.id = $1
      and p.auth_session_id = s.id
      and s.id = $2
      and s.user_id = u.id
      and p.secret_hash = $3
      and p.user_identity_verified_at is not null
      and p.created_at > statement_timestamp() - ($5::integer * interval '1 second')
      and s.last_active_at > statement_timestamp() - ($6::integer * interval '1 second')
    returning s.user_id
)
update users u
set password_hash = $4
from consumed_session c
where u.id = c.user_id
returning u.id;
"
  |> pog.query
  |> pog.parameter(pog.int(p_id))
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(p_secret_hash))
  |> pog.parameter(pog.text(password_hash))
  |> pog.parameter(pog.int(arg_5))
  |> pog.parameter(pog.int(arg_6))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `consume_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/consume_password_reset_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type ConsumePasswordResetSessionRow {
  ConsumePasswordResetSessionRow(user_id: Int)
}

/// Lock only the user first so concurrent resets cannot lock each other's sessions.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn consume_password_reset_session(
  db: pog.Connection,
  s_id: Int,
  s_ecret_hash: BitArray,
  arg_3: Int,
) -> Result(pog.Returned(ConsumePasswordResetSessionRow), pog.QueryError) {
  let decoder = {
    use user_id <- decode.field(0, decode.int)
    decode.success(ConsumePasswordResetSessionRow(user_id:))
  }

  "-- Lock only the user first so concurrent resets cannot lock each other's sessions.
with locked_user as (
    select u.id
    from users u
    join password_reset_sessions s on s.user_id = u.id
    where s.id = $1
    for update of u
)
delete from password_reset_sessions as s
using locked_user
where s.id = $1
  and s.user_id = locked_user.id
  and s.secret_hash = $2
  and s.user_identity_verified_at is not null
  and s.created_at > statement_timestamp() - ($3::integer * interval '1 second')
returning s.user_id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(s_ecret_hash))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/create_account_deletion_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateAccountDeletionSessionRow {
  CreateAccountDeletionSessionRow(id: Int)
}

/// Runs the `create_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/create_account_deletion_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_account_deletion_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: BitArray,
  arg_3: Int,
) -> Result(pog.Returned(CreateAccountDeletionSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreateAccountDeletionSessionRow(id:))
  }

  "insert into account_deletion_sessions (auth_session_id, secret_hash)
select s.id, $2
from auth_sessions s
where s.id = $1
  and s.last_active_at > statement_timestamp() - ($3::integer * interval '1 second')
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/create_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateAuthSessionRow {
  CreateAuthSessionRow(
    id: Int,
    user_id: Int,
    secret_hash: BitArray,
    last_active_at: Timestamp,
    created_at: Timestamp,
    updated_at: Timestamp,
  )
}

/// Runs the `create_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/create_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_auth_session(
  db: pog.Connection,
  arg_1: Int,
  arg_2: BitArray,
) -> Result(pog.Returned(CreateAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use user_id <- decode.field(1, decode.int)
    use secret_hash <- decode.field(2, decode.bit_array)
    use last_active_at <- decode.field(3, pog.timestamp_decoder())
    use created_at <- decode.field(4, pog.timestamp_decoder())
    use updated_at <- decode.field(5, pog.timestamp_decoder())
    decode.success(CreateAuthSessionRow(
      id:,
      user_id:,
      secret_hash:,
      last_active_at:,
      created_at:,
      updated_at:,
    ))
  }

  "insert into auth_sessions (user_id, secret_hash) values ($1, $2) returning *;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.bytea(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_auth_session_if_password_matches` query
/// defined in `./src/gym_graphs/identity/sql/create_auth_session_if_password_matches.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateAuthSessionIfPasswordMatchesRow {
  CreateAuthSessionIfPasswordMatchesRow(id: Int)
}

/// Keep the user locked through insertion so reset cannot miss this session.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_auth_session_if_password_matches(
  db: pog.Connection,
  id: Int,
  password_hash: String,
  arg_3: BitArray,
) -> Result(pog.Returned(CreateAuthSessionIfPasswordMatchesRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreateAuthSessionIfPasswordMatchesRow(id:))
  }

  "-- Keep the user locked through insertion so reset cannot miss this session.
with valid_user as (
    select id
    from users
    where id = $1
      and password_hash = $2
    for update
)
insert into auth_sessions (user_id, secret_hash)
select id, $3
from valid_user
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.text(password_hash))
  |> pog.parameter(pog.bytea(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/create_password_reset_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreatePasswordResetSessionRow {
  CreatePasswordResetSessionRow(id: Int)
}

/// Runs the `create_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/create_password_reset_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_password_reset_session(
  db: pog.Connection,
  email_address: String,
  arg_2: BitArray,
  arg_3: String,
) -> Result(pog.Returned(CreatePasswordResetSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreatePasswordResetSessionRow(id:))
  }

  "insert into password_reset_sessions (user_id, secret_hash, email_code_hash)
select id, $2, $3
from users
where email_address = $1
returning id;
"
  |> pog.query
  |> pog.parameter(pog.text(email_address))
  |> pog.parameter(pog.bytea(arg_2))
  |> pog.parameter(pog.text(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/create_password_update_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreatePasswordUpdateSessionRow {
  CreatePasswordUpdateSessionRow(id: Int)
}

/// Runs the `create_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/create_password_update_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_password_update_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: BitArray,
  arg_3: Int,
) -> Result(pog.Returned(CreatePasswordUpdateSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreatePasswordUpdateSessionRow(id:))
  }

  "insert into password_update_sessions (auth_session_id, secret_hash)
select s.id, $2
from auth_sessions s
where s.id = $1
  and s.last_active_at > statement_timestamp() - ($3::integer * interval '1 second')
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_seed_exercise_tags` query
/// defined in `./src/gym_graphs/identity/sql/create_seed_exercise_tags.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_seed_exercise_tags(
  db: pog.Connection,
  exercises_user_id: Int,
  arg_2: List(String),
  arg_3: List(String),
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "with source(exercise_name, tag_name) as (
    select *
    from unnest($2::text[], $3::text[])
)
insert into exercise_tags (exercise_id, tag_id)
select exercises.id, tags.id
from source
inner join exercises
    on exercises.user_id = $1
    and exercises.name = source.exercise_name
inner join tags
    on tags.user_id = $1
    and tags.name = source.tag_name;
"
  |> pog.query
  |> pog.parameter(pog.int(exercises_user_id))
  |> pog.parameter(pog.array(fn(value) { pog.text(value) }, arg_2))
  |> pog.parameter(pog.array(fn(value) { pog.text(value) }, arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_seed_exercises` query
/// defined in `./src/gym_graphs/identity/sql/create_seed_exercises.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_seed_exercises(
  db: pog.Connection,
  arg_1: Int,
  arg_2: List(String),
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "insert into exercises (user_id, name)
select $1, name
from unnest($2::text[]) as source(name);
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.array(fn(value) { pog.text(value) }, arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_seed_sets` query
/// defined in `./src/gym_graphs/identity/sql/create_seed_sets.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_seed_sets(
  db: pog.Connection,
  exercises_user_id: Int,
  arg_2: List(String),
  arg_3: List(Int),
  arg_4: List(Int),
  arg_5: List(Int),
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "with source(exercise_name, weight_in_mg, repetitions, days_ago) as (
    select *
    from unnest($2::text[], $3::integer[], $4::integer[], $5::integer[])
)
insert into sets (exercise_id, weight_in_g, repetitions, done_at)
select
    exercises.id,
    source.weight_in_mg / 1000,
    source.repetitions,
    localtimestamp - make_interval(days => source.days_ago)
from source
inner join exercises
    on exercises.user_id = $1
    and exercises.name = source.exercise_name;
"
  |> pog.query
  |> pog.parameter(pog.int(exercises_user_id))
  |> pog.parameter(pog.array(fn(value) { pog.text(value) }, arg_2))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_3))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_4))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_seed_tags` query
/// defined in `./src/gym_graphs/identity/sql/create_seed_tags.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_seed_tags(
  db: pog.Connection,
  arg_1: Int,
  arg_2: List(String),
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "insert into tags (user_id, name)
select $1, name
from unnest($2::text[]) as source(name);
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.array(fn(value) { pog.text(value) }, arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/create_sign_up_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateSignUpSessionRow {
  CreateSignUpSessionRow(
    id: Int,
    secret_hash: BitArray,
    email_address: String,
    email_address_verification_code: String,
    email_address_verified_at: Option(Timestamp),
    created_at: Timestamp,
    updated_at: Timestamp,
  )
}

/// Runs the `create_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/create_sign_up_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_sign_up_session(
  db: pog.Connection,
  arg_1: BitArray,
  email_address: String,
  arg_3: String,
) -> Result(pog.Returned(CreateSignUpSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use secret_hash <- decode.field(1, decode.bit_array)
    use email_address <- decode.field(2, decode.string)
    use email_address_verification_code <- decode.field(3, decode.string)
    use email_address_verified_at <- decode.field(
      4,
      decode.optional(pog.timestamp_decoder()),
    )
    use created_at <- decode.field(5, pog.timestamp_decoder())
    use updated_at <- decode.field(6, pog.timestamp_decoder())
    decode.success(CreateSignUpSessionRow(
      id:,
      secret_hash:,
      email_address:,
      email_address_verification_code:,
      email_address_verified_at:,
      created_at:,
      updated_at:,
    ))
  }

  "insert into sign_up_sessions (
    secret_hash,
    email_address,
    email_address_verification_code
)
select
    $1,
    $2,
    $3
where not exists (
    select 1
    from users
    where email_address = $2
)
returning *;
"
  |> pog.query
  |> pog.parameter(pog.bytea(arg_1))
  |> pog.parameter(pog.text(email_address))
  |> pog.parameter(pog.text(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_user` query
/// defined in `./src/gym_graphs/identity/sql/create_user.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateUserRow {
  CreateUserRow(id: Int, email_address: String)
}

/// Consume the valid session before creating the account; rollback restores it.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_user(
  db: pog.Connection,
  arg_1: String,
  arg_2: String,
  id: Int,
  secret_hash: BitArray,
  arg_5: Int,
) -> Result(pog.Returned(CreateUserRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use email_address <- decode.field(1, decode.string)
    decode.success(CreateUserRow(id:, email_address:))
  }

  "-- Consume the valid session before creating the account; rollback restores it.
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
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.bytea(secret_hash))
  |> pog.parameter(pog.int(arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/delete_account_deletion_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_account_deletion_session(
  db: pog.Connection,
  id: Int,
  auth_session_id: Int,
  arg_3: BitArray,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from account_deletion_sessions
where id = $1
  and auth_session_id = $2
  and secret_hash = $3;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.int(auth_session_id))
  |> pog.parameter(pog.bytea(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/delete_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from auth_sessions where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_auth_sessions_for_user` query
/// defined in `./src/gym_graphs/identity/sql/delete_auth_sessions_for_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_auth_sessions_for_user(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from auth_sessions where user_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/delete_password_reset_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_password_reset_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from password_reset_sessions where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_password_reset_sessions_for_user` query
/// defined in `./src/gym_graphs/identity/sql/delete_password_reset_sessions_for_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_password_reset_sessions_for_user(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from password_reset_sessions where user_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/delete_password_update_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_password_update_session(
  db: pog.Connection,
  id: Int,
  auth_session_id: Int,
  arg_3: BitArray,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from password_update_sessions
where id = $1
  and auth_session_id = $2
  and secret_hash = $3;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.int(auth_session_id))
  |> pog.parameter(pog.bytea(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_password_update_sessions_for_user` query
/// defined in `./src/gym_graphs/identity/sql/delete_password_update_sessions_for_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_password_update_sessions_for_user(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from password_update_sessions p
using auth_sessions s
where p.auth_session_id = s.id and s.user_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/delete_sign_up_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_sign_up_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from sign_up_sessions where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `refresh_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/refresh_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type RefreshAuthSessionRow {
  RefreshAuthSessionRow(id: Int)
}

/// Runs the `refresh_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/refresh_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn refresh_auth_session(
  db: pog.Connection,
  id: Int,
  secret_hash: BitArray,
  arg_3: Int,
) -> Result(pog.Returned(RefreshAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(RefreshAuthSessionRow(id:))
  }

  "update auth_sessions
set last_active_at = greatest(last_active_at, statement_timestamp())
where id = $1
  and secret_hash = $2
  and last_active_at > statement_timestamp() - ($3::integer * interval '1 second')
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.bytea(secret_hash))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/select_account_deletion_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectAccountDeletionSessionRow {
  SelectAccountDeletionSessionRow(
    id: Int,
    auth_session_id: Int,
    secret_hash: BitArray,
    user_identity_verified_at: Option(Timestamp),
    email_address: String,
  )
}

/// Runs the `select_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/select_account_deletion_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_account_deletion_session(
  db: pog.Connection,
  d_id: Int,
  d_auth_session_id: Int,
  arg_3: Int,
) -> Result(pog.Returned(SelectAccountDeletionSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use auth_session_id <- decode.field(1, decode.int)
    use secret_hash <- decode.field(2, decode.bit_array)
    use user_identity_verified_at <- decode.field(
      3,
      decode.optional(pog.timestamp_decoder()),
    )
    use email_address <- decode.field(4, decode.string)
    decode.success(SelectAccountDeletionSessionRow(
      id:,
      auth_session_id:,
      secret_hash:,
      user_identity_verified_at:,
      email_address:,
    ))
  }

  "select d.id, d.auth_session_id, d.secret_hash, d.user_identity_verified_at, u.email_address
from account_deletion_sessions d
join auth_sessions s on s.id = d.auth_session_id
join users u on u.id = s.user_id
where d.id = $1
  and d.auth_session_id = $2
  and d.created_at > statement_timestamp() - ($3::integer * interval '1 second');
"
  |> pog.query
  |> pog.parameter(pog.int(d_id))
  |> pog.parameter(pog.int(d_auth_session_id))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_account_profile_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_account_profile_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectAccountProfileByAuthSessionRow {
  SelectAccountProfileByAuthSessionRow(
    name: String,
    email_address: String,
    weight_unit: WeightUnit,
    one_rep_max_algorithm: OneRepMaxAlgorithm,
  )
}

/// Runs the `select_account_profile_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_account_profile_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_account_profile_by_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(SelectAccountProfileByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use name <- decode.field(0, decode.string)
    use email_address <- decode.field(1, decode.string)
    use weight_unit <- decode.field(2, weight_unit_decoder())
    use one_rep_max_algorithm <- decode.field(
      3,
      one_rep_max_algorithm_decoder(),
    )
    decode.success(SelectAccountProfileByAuthSessionRow(
      name:,
      email_address:,
      weight_unit:,
      one_rep_max_algorithm:,
    ))
  }

  "select u.name, u.email_address, u.weight_unit,
       u.one_rep_max_algorithm
from users u
join auth_sessions s on s.user_id = u.id
where s.id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectAuthSessionRow {
  SelectAuthSessionRow(
    id: Int,
    user_id: Int,
    secret_hash: BitArray,
    last_active_at: Timestamp,
    created_at: Timestamp,
    updated_at: Timestamp,
  )
}

/// Runs the `select_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(SelectAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use user_id <- decode.field(1, decode.int)
    use secret_hash <- decode.field(2, decode.bit_array)
    use last_active_at <- decode.field(3, pog.timestamp_decoder())
    use created_at <- decode.field(4, pog.timestamp_decoder())
    use updated_at <- decode.field(5, pog.timestamp_decoder())
    decode.success(SelectAuthSessionRow(
      id:,
      user_id:,
      secret_hash:,
      last_active_at:,
      created_at:,
      updated_at:,
    ))
  }

  "select * from auth_sessions s where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/select_password_reset_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectPasswordResetSessionRow {
  SelectPasswordResetSessionRow(
    id: Int,
    user_id: Int,
    secret_hash: BitArray,
    email_code_hash: String,
    user_identity_verified_at: Option(Timestamp),
    created_at: Timestamp,
    updated_at: Timestamp,
    email_address: String,
  )
}

/// Runs the `select_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/select_password_reset_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_password_reset_session(
  db: pog.Connection,
  password_reset_sessions_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectPasswordResetSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use user_id <- decode.field(1, decode.int)
    use secret_hash <- decode.field(2, decode.bit_array)
    use email_code_hash <- decode.field(3, decode.string)
    use user_identity_verified_at <- decode.field(
      4,
      decode.optional(pog.timestamp_decoder()),
    )
    use created_at <- decode.field(5, pog.timestamp_decoder())
    use updated_at <- decode.field(6, pog.timestamp_decoder())
    use email_address <- decode.field(7, decode.string)
    decode.success(SelectPasswordResetSessionRow(
      id:,
      user_id:,
      secret_hash:,
      email_code_hash:,
      user_identity_verified_at:,
      created_at:,
      updated_at:,
      email_address:,
    ))
  }

  "select password_reset_sessions.*, users.email_address
from password_reset_sessions
join users on users.id = password_reset_sessions.user_id
where password_reset_sessions.id = $1
  and password_reset_sessions.created_at > statement_timestamp() - ($2::integer * interval '1 second');
"
  |> pog.query
  |> pog.parameter(pog.int(password_reset_sessions_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/select_password_update_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectPasswordUpdateSessionRow {
  SelectPasswordUpdateSessionRow(
    id: Int,
    auth_session_id: Int,
    secret_hash: BitArray,
    user_identity_verified_at: Option(Timestamp),
    email_address: String,
  )
}

/// Runs the `select_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/select_password_update_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_password_update_session(
  db: pog.Connection,
  p_id: Int,
  p_auth_session_id: Int,
  arg_3: Int,
) -> Result(pog.Returned(SelectPasswordUpdateSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use auth_session_id <- decode.field(1, decode.int)
    use secret_hash <- decode.field(2, decode.bit_array)
    use user_identity_verified_at <- decode.field(
      3,
      decode.optional(pog.timestamp_decoder()),
    )
    use email_address <- decode.field(4, decode.string)
    decode.success(SelectPasswordUpdateSessionRow(
      id:,
      auth_session_id:,
      secret_hash:,
      user_identity_verified_at:,
      email_address:,
    ))
  }

  "select p.id, p.auth_session_id, p.secret_hash, p.user_identity_verified_at, u.email_address
from password_update_sessions p
join auth_sessions s on s.id = p.auth_session_id
join users u on u.id = s.user_id
where p.id = $1
  and p.auth_session_id = $2
  and p.created_at > statement_timestamp() - ($3::integer * interval '1 second');
"
  |> pog.query
  |> pog.parameter(pog.int(p_id))
  |> pog.parameter(pog.int(p_auth_session_id))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/select_sign_up_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectSignUpSessionRow {
  SelectSignUpSessionRow(
    id: Int,
    secret_hash: BitArray,
    email_address: String,
    email_address_verification_code: String,
    email_address_verified_at: Option(Timestamp),
    created_at: Timestamp,
    updated_at: Timestamp,
  )
}

/// Runs the `select_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/select_sign_up_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_sign_up_session(
  db: pog.Connection,
  id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectSignUpSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use secret_hash <- decode.field(1, decode.bit_array)
    use email_address <- decode.field(2, decode.string)
    use email_address_verification_code <- decode.field(3, decode.string)
    use email_address_verified_at <- decode.field(
      4,
      decode.optional(pog.timestamp_decoder()),
    )
    use created_at <- decode.field(5, pog.timestamp_decoder())
    use updated_at <- decode.field(6, pog.timestamp_decoder())
    decode.success(SelectSignUpSessionRow(
      id:,
      secret_hash:,
      email_address:,
      email_address_verification_code:,
      email_address_verified_at:,
      created_at:,
      updated_at:,
    ))
  }

  "select * from sign_up_sessions
where id = $1
  and created_at > statement_timestamp() - ($2::integer * interval '1 second');
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_user_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_user_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectUserByAuthSessionRow {
  SelectUserByAuthSessionRow(id: Int, name: String, password_hash: String)
}

/// Runs the `select_user_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/select_user_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_user_by_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(SelectUserByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    use password_hash <- decode.field(2, decode.string)
    decode.success(SelectUserByAuthSessionRow(id:, name:, password_hash:))
  }

  "select u.id, u.name, u.password_hash
from users u
join auth_sessions s on s.user_id = u.id
where s.id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_user_by_email` query
/// defined in `./src/gym_graphs/identity/sql/select_user_by_email.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectUserByEmailRow {
  SelectUserByEmailRow(
    id: Int,
    email_address: String,
    name: String,
    weight_unit: WeightUnit,
    one_rep_max_algorithm: OneRepMaxAlgorithm,
    password_hash: String,
    created_at: Timestamp,
    updated_at: Timestamp,
  )
}

/// Runs the `select_user_by_email` query
/// defined in `./src/gym_graphs/identity/sql/select_user_by_email.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_user_by_email(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(SelectUserByEmailRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use email_address <- decode.field(1, decode.string)
    use name <- decode.field(2, decode.string)
    use weight_unit <- decode.field(3, weight_unit_decoder())
    use one_rep_max_algorithm <- decode.field(
      4,
      one_rep_max_algorithm_decoder(),
    )
    use password_hash <- decode.field(5, decode.string)
    use created_at <- decode.field(6, pog.timestamp_decoder())
    use updated_at <- decode.field(7, pog.timestamp_decoder())
    decode.success(SelectUserByEmailRow(
      id:,
      email_address:,
      name:,
      weight_unit:,
      one_rep_max_algorithm:,
      password_hash:,
      created_at:,
      updated_at:,
    ))
  }

  "select * from users where email_address = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_account_name_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_name_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateAccountNameByAuthSessionRow {
  UpdateAccountNameByAuthSessionRow(id: Int)
}

/// Runs the `update_account_name_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_name_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_account_name_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  name: String,
) -> Result(pog.Returned(UpdateAccountNameByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateAccountNameByAuthSessionRow(id:))
  }

  "update users u
set name = $2
from auth_sessions s
where s.user_id = u.id and s.id = $1
returning u.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.text(name))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_account_one_rep_max_algorithm_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_one_rep_max_algorithm_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateAccountOneRepMaxAlgorithmByAuthSessionRow {
  UpdateAccountOneRepMaxAlgorithmByAuthSessionRow(id: Int)
}

/// Runs the `update_account_one_rep_max_algorithm_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_one_rep_max_algorithm_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_account_one_rep_max_algorithm_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  one_rep_max_algorithm: OneRepMaxAlgorithm,
) -> Result(
  pog.Returned(UpdateAccountOneRepMaxAlgorithmByAuthSessionRow),
  pog.QueryError,
) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateAccountOneRepMaxAlgorithmByAuthSessionRow(id:))
  }

  "update users u
set one_rep_max_algorithm = $2
from auth_sessions s
where s.user_id = u.id and s.id = $1
returning u.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(one_rep_max_algorithm_encoder(one_rep_max_algorithm))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_account_weight_unit_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_weight_unit_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateAccountWeightUnitByAuthSessionRow {
  UpdateAccountWeightUnitByAuthSessionRow(id: Int)
}

/// Runs the `update_account_weight_unit_by_auth_session` query
/// defined in `./src/gym_graphs/identity/sql/update_account_weight_unit_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_account_weight_unit_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  weight_unit: WeightUnit,
) -> Result(
  pog.Returned(UpdateAccountWeightUnitByAuthSessionRow),
  pog.QueryError,
) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateAccountWeightUnitByAuthSessionRow(id:))
  }

  "update users u
set weight_unit = $2
from auth_sessions s
where s.user_id = u.id and s.id = $1
returning u.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(weight_unit_encoder(weight_unit))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_user_password` query
/// defined in `./src/gym_graphs/identity/sql/update_user_password.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateUserPasswordRow {
  UpdateUserPasswordRow(id: Int)
}

/// Runs the `update_user_password` query
/// defined in `./src/gym_graphs/identity/sql/update_user_password.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_user_password(
  db: pog.Connection,
  id: Int,
  password_hash: String,
) -> Result(pog.Returned(UpdateUserPasswordRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateUserPasswordRow(id:))
  }

  "update users set password_hash = $2 where id = $1 returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.text(password_hash))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `verify_account_deletion_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_account_deletion_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type VerifyAccountDeletionSessionRow {
  VerifyAccountDeletionSessionRow(id: Int)
}

/// Keep the checked password current while marking the deletion session verified.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn verify_account_deletion_session(
  db: pog.Connection,
  p_id: Int,
  s_id: Int,
  p_secret_hash: BitArray,
  u_password_hash: String,
  arg_5: Int,
  arg_6: Int,
) -> Result(pog.Returned(VerifyAccountDeletionSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(VerifyAccountDeletionSessionRow(id:))
  }

  "-- Keep the checked password current while marking the deletion session verified.
with checked_user as (
    select u.id
    from users u
    join auth_sessions s on s.user_id = u.id
    where s.id = $2 and u.password_hash = $4
    for update of u
)
update account_deletion_sessions p
set user_identity_verified_at = statement_timestamp()
from auth_sessions s, checked_user u
where p.id = $1
  and p.auth_session_id = s.id
  and s.id = $2
  and s.user_id = u.id
  and p.secret_hash = $3
  and p.user_identity_verified_at is null
  and p.created_at > statement_timestamp() - ($5::integer * interval '1 second')
  and s.last_active_at > statement_timestamp() - ($6::integer * interval '1 second')
returning p.id;
"
  |> pog.query
  |> pog.parameter(pog.int(p_id))
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(p_secret_hash))
  |> pog.parameter(pog.text(u_password_hash))
  |> pog.parameter(pog.int(arg_5))
  |> pog.parameter(pog.int(arg_6))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `verify_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_password_reset_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type VerifyPasswordResetSessionRow {
  VerifyPasswordResetSessionRow(id: Int)
}

/// Runs the `verify_password_reset_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_password_reset_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn verify_password_reset_session(
  db: pog.Connection,
  id: Int,
  arg_2: Int,
) -> Result(pog.Returned(VerifyPasswordResetSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(VerifyPasswordResetSessionRow(id:))
  }

  "update password_reset_sessions
set user_identity_verified_at = now()
where id = $1
  and user_identity_verified_at is null
  and created_at > statement_timestamp() - ($2::integer * interval '1 second')
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `verify_password_update_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_password_update_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type VerifyPasswordUpdateSessionRow {
  VerifyPasswordUpdateSessionRow(id: Int)
}

/// Keep the checked password current while marking the update session verified.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn verify_password_update_session(
  db: pog.Connection,
  p_id: Int,
  s_id: Int,
  p_secret_hash: BitArray,
  u_password_hash: String,
  arg_5: Int,
  arg_6: Int,
) -> Result(pog.Returned(VerifyPasswordUpdateSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(VerifyPasswordUpdateSessionRow(id:))
  }

  "-- Keep the checked password current while marking the update session verified.
with checked_user as (
    select u.id
    from users u
    join auth_sessions s on s.user_id = u.id
    where s.id = $2 and u.password_hash = $4
    for update of u
)
update password_update_sessions p
set user_identity_verified_at = statement_timestamp()
from auth_sessions s, checked_user u
where p.id = $1
  and p.auth_session_id = s.id
  and s.id = $2
  and s.user_id = u.id
  and p.secret_hash = $3
  and p.user_identity_verified_at is null
  and p.created_at > statement_timestamp() - ($5::integer * interval '1 second')
  and s.last_active_at > statement_timestamp() - ($6::integer * interval '1 second')
returning p.id;
"
  |> pog.query
  |> pog.parameter(pog.int(p_id))
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.bytea(p_secret_hash))
  |> pog.parameter(pog.text(u_password_hash))
  |> pog.parameter(pog.int(arg_5))
  |> pog.parameter(pog.int(arg_6))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `verify_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_sign_up_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type VerifySignUpSessionRow {
  VerifySignUpSessionRow(id: Int)
}

/// Runs the `verify_sign_up_session` query
/// defined in `./src/gym_graphs/identity/sql/verify_sign_up_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn verify_sign_up_session(
  db: pog.Connection,
  id: Int,
  secret_hash: BitArray,
  email_address_verification_code: String,
  arg_4: Int,
) -> Result(pog.Returned(VerifySignUpSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(VerifySignUpSessionRow(id:))
  }

  "update sign_up_sessions
set email_address_verified_at = statement_timestamp()
where id = $1
  and secret_hash = $2
  and email_address_verification_code = $3
  and email_address_verified_at is null
  and created_at > statement_timestamp() - ($4::integer * interval '1 second')
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.bytea(secret_hash))
  |> pog.parameter(pog.text(email_address_verification_code))
  |> pog.parameter(pog.int(arg_4))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

// --- Enums -------------------------------------------------------------------

/// Corresponds to the Postgres `one_rep_max_algorithm` enum.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type OneRepMaxAlgorithm {
  Wathen
  Oconner
  Naclerio
  Mayhew
  Lombardi
  Landers
  Kemmler
  Epley
  Brzycki
  Brown
  Berger
  Baechle
  Adams
}

fn one_rep_max_algorithm_decoder() -> decode.Decoder(OneRepMaxAlgorithm) {
  use one_rep_max_algorithm <- decode.then(decode.string)
  case one_rep_max_algorithm {
    "wathen" -> decode.success(Wathen)
    "oconner" -> decode.success(Oconner)
    "naclerio" -> decode.success(Naclerio)
    "mayhew" -> decode.success(Mayhew)
    "lombardi" -> decode.success(Lombardi)
    "landers" -> decode.success(Landers)
    "kemmler" -> decode.success(Kemmler)
    "epley" -> decode.success(Epley)
    "brzycki" -> decode.success(Brzycki)
    "brown" -> decode.success(Brown)
    "berger" -> decode.success(Berger)
    "baechle" -> decode.success(Baechle)
    "adams" -> decode.success(Adams)
    _ -> decode.failure(Wathen, "OneRepMaxAlgorithm")
  }
}

fn one_rep_max_algorithm_encoder(one_rep_max_algorithm) -> pog.Value {
  case one_rep_max_algorithm {
    Wathen -> "wathen"
    Oconner -> "oconner"
    Naclerio -> "naclerio"
    Mayhew -> "mayhew"
    Lombardi -> "lombardi"
    Landers -> "landers"
    Kemmler -> "kemmler"
    Epley -> "epley"
    Brzycki -> "brzycki"
    Brown -> "brown"
    Berger -> "berger"
    Baechle -> "baechle"
    Adams -> "adams"
  }
  |> pog.text
}

/// Corresponds to the Postgres `weight_unit` enum.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type WeightUnit {
  Lbs
  Kg
}

fn weight_unit_decoder() -> decode.Decoder(WeightUnit) {
  use weight_unit <- decode.then(decode.string)
  case weight_unit {
    "lbs" -> decode.success(Lbs)
    "kg" -> decode.success(Kg)
    _ -> decode.failure(Lbs, "WeightUnit")
  }
}

fn weight_unit_encoder(weight_unit) -> pog.Value {
  case weight_unit {
    Lbs -> "lbs"
    Kg -> "kg"
  }
  |> pog.text
}
