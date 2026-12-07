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

-- name: CompleteSignUp :one
WITH locked_session AS MATERIALIZED (
    SELECT sign_up_sessions.id
    FROM sign_up_sessions
    WHERE sign_up_sessions.id = sqlc.arg(id)
    FOR UPDATE
), consumed_session AS (
    DELETE FROM sign_up_sessions AS session
    USING locked_session
    WHERE session.id = locked_session.id
      AND session.secret_hash = sqlc.arg(secret_hash)
      AND session.email_address_verified_at IS NOT NULL
      AND isfinite(session.created_at)
      AND session.created_at > clock_timestamp() - (sqlc.arg(lifetime_seconds)::double precision * interval '1 second')
    RETURNING session.email_address
), created_user AS (
    INSERT INTO users (email_address, name, password_hash, password_salt)
    SELECT email_address, '', sqlc.arg(password_hash), sqlc.arg(password_salt)
    FROM consumed_session
    RETURNING id
)
INSERT INTO auth_sessions (user_id, secret_hash)
SELECT created_user.id, sqlc.arg(auth_secret_hash)
FROM created_user
RETURNING id, user_id, created_at;
