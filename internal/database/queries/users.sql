-- name: EmailExists :one
SELECT EXISTS (
    SELECT 1 FROM users
    WHERE lower(email_address) = lower(sqlc.arg(email_address)::text)
);

-- name: GetSignInCredentials :one
SELECT users.id, users.password_hash FROM users
WHERE lower(users.email_address) = lower(sqlc.arg(email_address)::text)
AND (
    SELECT count(*) FROM users AS matches
    WHERE lower(matches.email_address) = lower(sqlc.arg(email_address)::text)
) = 1;
