package web

import (
	"io/fs"
	"net/http"

	"github.com/AugustinSorel/gym-graphs/internal/account"
	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/database"
)

func NewRouter(assetFiles fs.FS, queries *database.Queries, transactions database.TransactionBeginner, env config.Environment, sender account.EmailSender) http.Handler {
	h := &handler{queries: queries, transactions: transactions, env: env, sender: sender}
	mux := http.NewServeMux()
	mux.Handle("GET /assets/", http.StripPrefix("/assets/", http.FileServerFS(assetFiles)))
	mux.Handle("GET /sign-in", h.requireGuest(http.HandlerFunc(showSignIn)))
	mux.Handle("POST /sign-in", h.requireGuest(http.HandlerFunc(h.submitSignIn)))
	mux.Handle("GET /sign-up", h.requireGuest(http.HandlerFunc(showSignUp)))
	mux.Handle("POST /sign-up", h.requireGuest(http.HandlerFunc(h.submitSignUp)))
	mux.Handle("GET /sign-up/verify-email-address", h.requireGuest(
		h.requireSignUpState(account.SignUpEmailUnverified)(http.HandlerFunc(showVerifyEmailAddress)),
	))
	mux.Handle("POST /sign-up/verify-email-address", h.requireGuest(
		h.requireSignUpState(account.SignUpEmailUnverified)(http.HandlerFunc(h.submitVerifyEmailAddress)),
	))
	mux.Handle("POST /sign-up/verify-email-address/cancel", h.requireGuest(http.HandlerFunc(h.cancelSignUp)))
	mux.Handle("POST /sign-up/verify-email-address/resend", h.requireGuest(
		h.requireSignUpState(account.SignUpEmailUnverified)(http.HandlerFunc(h.resendSignUpCode)),
	))
	mux.Handle("GET /sign-up/set-password", h.requireGuest(
		h.requireSignUpState(account.SignUpEmailVerified)(http.HandlerFunc(h.showSetPassword)),
	))
	mux.Handle("POST /sign-up/set-password", h.requireGuest(
		h.requireSignUpState(account.SignUpEmailVerified)(http.HandlerFunc(h.submitSetPassword)),
	))
	return http.NewCrossOriginProtection().Handler(mux)
}
