//// This module contains the code to run the sql queries defined in
//// `./src/gym_graphs/workout/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import pog

/// A row you get from running the `create_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_tag_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateTagByAuthSessionRow {
  CreateTagByAuthSessionRow(created: Bool)
}

/// Runs the `create_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_tag_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_tag_by_auth_session(
  db: pog.Connection,
  id: Int,
  arg_2: String,
) -> Result(pog.Returned(CreateTagByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use created <- decode.field(0, decode.bool)
    decode.success(CreateTagByAuthSessionRow(created:))
  }

  "with owner as (
    select user_id
    from auth_sessions
    where id = $1
),
inserted as (
    insert into tags (user_id, name)
    select user_id, $2
    from owner
    on conflict (user_id, name) do nothing
    returning id
)
select exists(select 1 from inserted) as created
from owner;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tag_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectTagByAuthSessionRow {
  SelectTagByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tag_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_tag_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectTagByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectTagByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1 and t.id = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectTagsByAuthSessionRow {
  SelectTagsByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_tags_by_auth_session(
  db: pog.Connection,
  s_id: Int,
) -> Result(pog.Returned(SelectTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectTagsByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
order by t.name, t.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
