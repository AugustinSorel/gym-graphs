-- name: CreateSignUpSession :one
INSERT INTO sign_up_sessions (
    secret_hash,
    email_address,
    email_address_verification_code
) VALUES ($1, $2, $3)
RETURNING id, created_at;
