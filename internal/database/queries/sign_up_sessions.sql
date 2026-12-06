-- name: CreateSignUpSession :one
INSERT INTO sign_up_sessions (
    secret_hash,
    email_address,
    email_address_verification_code
) VALUES ($1, $2, $3)
RETURNING id, created_at;

-- name: GetSignUpSession :one
SELECT secret_hash, created_at, email_address_verified_at
FROM sign_up_sessions
WHERE id = $1;
