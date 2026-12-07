-- name: GetAuthSession :one
SELECT secret_hash, created_at
FROM auth_sessions
WHERE id = $1;

-- name: CreateSignInSession :one
INSERT INTO auth_sessions (user_id, secret_hash)
SELECT users.id, sqlc.arg(secret_hash)::bytea FROM users
WHERE users.id = sqlc.arg(user_id) AND users.password_hash = sqlc.arg(password_hash)::bytea
RETURNING auth_sessions.id, auth_sessions.created_at;
