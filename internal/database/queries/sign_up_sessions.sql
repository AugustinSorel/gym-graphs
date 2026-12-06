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

-- name: GetSignUpSessionForResend :one
SELECT secret_hash, created_at, email_address_verified_at, email_address_verification_code, email_address
FROM sign_up_sessions
WHERE id = $1;

-- name: GetSignUpSessionForVerification :one
SELECT secret_hash, created_at, email_address_verified_at, email_address_verification_code
FROM sign_up_sessions
WHERE id = $1;

-- name: GetSignUpSessionForSetPassword :one
SELECT secret_hash, created_at, email_address_verified_at, email_address
FROM sign_up_sessions
WHERE id = $1;

-- name: VerifySignUpSessionEmail :execrows
UPDATE sign_up_sessions
SET email_address_verified_at = clock_timestamp()
WHERE id = sqlc.arg(id)
  AND secret_hash = sqlc.arg(secret_hash)
  AND email_address_verification_code = sqlc.arg(email_address_verification_code)
  AND email_address_verified_at IS NULL
  AND isfinite(created_at)
  AND created_at > clock_timestamp() - (sqlc.arg(lifetime_seconds)::double precision * interval '1 second');

-- name: CancelSignUpSession :execrows
DELETE FROM sign_up_sessions
WHERE id = sqlc.arg(id)
  AND secret_hash = sqlc.arg(secret_hash)
  AND isfinite(created_at)
  AND created_at > clock_timestamp() - (sqlc.arg(lifetime_seconds)::double precision * interval '1 second');
