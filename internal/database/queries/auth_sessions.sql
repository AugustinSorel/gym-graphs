-- name: GetAuthSession :one
SELECT secret_hash, created_at
FROM auth_sessions
WHERE id = $1;
