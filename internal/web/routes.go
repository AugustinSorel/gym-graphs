package web

import (
	"io/fs"
	"net/http"
)

func NewRouter(assetFiles fs.FS) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("GET /assets/", http.StripPrefix("/assets/", http.FileServerFS(assetFiles)))
	mux.HandleFunc("GET /sign-up", showSignUp)
	mux.HandleFunc("POST /sign-up", submitSignUp)
	return mux
}
