package account

import (
	"crypto/subtle"
	"time"

	"github.com/jackc/pgx/v5/pgtype"
)

func sessionCredentialsValid(secret SessionSecret, secretHash []byte, createdAt pgtype.Timestamptz, lifetime time.Duration) bool {
	if !createdAt.Valid || createdAt.InfinityModifier != 0 || !time.Now().Before(createdAt.Time.Add(lifetime)) {
		return false
	}

	hash := secret.Hash()
	return subtle.ConstantTimeCompare(hash[:], secretHash) == 1
}
