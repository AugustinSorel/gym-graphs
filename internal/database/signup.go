package database

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
)

type TransactionBeginner interface {
	Begin(context.Context) (pgx.Tx, error)
}

func CompleteSignUpTransaction(ctx context.Context, db TransactionBeginner, params CompleteSignUpParams) (CompleteSignUpRow, error) {
	tx, err := db.Begin(ctx)
	if err != nil {
		return CompleteSignUpRow{}, fmt.Errorf("begin transaction: %w", err)
	}
	defer func() {
		cleanupCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_ = tx.Rollback(cleanupCtx)
	}()
	queries := New(tx)
	session, err := queries.CompleteSignUp(ctx, params)
	if err != nil {
		return CompleteSignUpRow{}, err
	}
	if err := seedUser(ctx, queries, session.UserID); err != nil {
		return CompleteSignUpRow{}, fmt.Errorf("seed sign-up account: %w", err)
	}
	// Do not commit a statement that finished after the request was cancelled.
	if err := ctx.Err(); err != nil {
		return CompleteSignUpRow{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return CompleteSignUpRow{}, fmt.Errorf("commit transaction: %w", err)
	}
	return session, nil
}
