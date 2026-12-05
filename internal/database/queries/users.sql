-- name: EmailExists :one
SELECT EXISTS (
    SELECT 1 FROM users
    WHERE lower(email_address) = lower(sqlc.arg(email_address)::text)
);
