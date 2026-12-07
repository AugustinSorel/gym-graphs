-- name: SeedCreateTags :many
INSERT INTO tags (user_id, name)
SELECT sqlc.arg(user_id), unnest(sqlc.arg(names)::text[])
RETURNING id, name;

-- name: SeedCreateExercise :one
INSERT INTO exercises (user_id, name)
VALUES (sqlc.arg(user_id), sqlc.arg(name))
RETURNING id;

-- name: SeedCreateExerciseTags :exec
INSERT INTO exercise_tags (exercise_id, tag_id)
SELECT sqlc.arg(exercise_id), unnest(sqlc.arg(tag_ids)::integer[]);

-- name: SeedCreateSets :exec
INSERT INTO sets (exercise_id, repetitions, weight_in_g, done_at)
SELECT sqlc.arg(exercise_id),
       unnest(sqlc.arg(repetitions)::integer[]),
       unnest(sqlc.arg(weights_in_g)::integer[]),
       unnest(sqlc.arg(done_at)::timestamptz[]);
