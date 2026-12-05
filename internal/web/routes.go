package web

import (
	"io/fs"
	"net/http"

	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/database"
)

func NewRouter(assetFiles fs.FS, queries *database.Queries, env config.Environment) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("GET /assets/", http.StripPrefix("/assets/", http.FileServerFS(assetFiles)))
	mux.HandleFunc("GET /sign-up", showSignUp)
	mux.HandleFunc("POST /sign-up", func(w http.ResponseWriter, r *http.Request) {
		submitSignUp(w, r, queries, env)
	})
	return mux
}
