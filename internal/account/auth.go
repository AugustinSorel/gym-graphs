package account

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/database"
	"github.com/jackc/pgx/v5"
)

const authSessionLifetime = 30 * 24 * time.Hour

func IsSignedIn(ctx context.Context, queries *database.Queries, token SessionToken) (bool, error) {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return false, nil
	}

	session, err := queries.GetAuthSession(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return false, nil
	}

	if err != nil {
		return false, fmt.Errorf("get authentication session: %w", err)
	}

	return sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, authSessionLifetime), nil
}
