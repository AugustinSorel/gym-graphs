import gleam/list
import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/workout/sql
import pog

pub type Tag {
  Tag(id: Id(Tag), name: String)
}

pub fn for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(List(Tag), pog.QueryError) {
  sql.select_tags_by_auth_session(db, id.to_int(session_id))
  |> result.map(fn(returned) {
    list.map(returned.rows, fn(row) { Tag(id.from_int(row.id), row.name) })
  })
}

pub type GetTagError {
  TagNotFound
  GetTagDbError(pog.QueryError)
}

pub fn get_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  tag_id: Id(Tag),
) -> Result(Tag, GetTagError) {
  sql.select_tag_by_auth_session(db, id.to_int(session_id), id.to_int(tag_id))
  |> result.map_error(GetTagDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, TagNotFound))
  |> result.map(fn(row) { Tag(id.from_int(row.id), row.name) })
}

pub type RenameTagError {
  RenameTagNotFound
  RenameTagNameAlreadyExists
  RenameTagDbError(pog.QueryError)
}

pub fn rename(
  db: pog.Connection,
  session_id: Id(AuthSession),
  tag_id: Id(Tag),
  name: String,
) -> Result(Nil, RenameTagError) {
  sql.update_tag_name_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(tag_id),
    name,
  )
  |> result.map_error(fn(error) {
    case error {
      pog.ConstraintViolated(constraint: "tags_user_id_name_key", ..) ->
        RenameTagNameAlreadyExists
      _ -> RenameTagDbError(error)
    }
  })
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, RenameTagNotFound))
  |> result.replace(Nil)
}

pub type DeleteTagError {
  DeleteTagNotFound
  DeleteTagDbError(pog.QueryError)
}

pub fn delete(
  db: pog.Connection,
  session_id: Id(AuthSession),
  tag_id: Id(Tag),
) -> Result(Nil, DeleteTagError) {
  sql.delete_tag_by_auth_session(db, id.to_int(session_id), id.to_int(tag_id))
  |> result.map_error(DeleteTagDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, DeleteTagNotFound))
  |> result.replace(Nil)
}

pub type CreateTagError {
  CreateTagSessionNotFound
  TagNameAlreadyExists
  CreateTagDbError(pog.QueryError)
}

pub fn create(
  db: pog.Connection,
  session_id: Id(AuthSession),
  name: String,
) -> Result(Nil, CreateTagError) {
  use row <- result.try(
    sql.create_tag_by_auth_session(db, id.to_int(session_id), name)
    |> result.map_error(CreateTagDbError)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, CreateTagSessionNotFound)),
  )
  case row.created {
    True -> Ok(Nil)
    False -> Error(TagNameAlreadyExists)
  }
}
