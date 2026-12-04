package assets

import "embed"

// Files contains the built browser assets embedded in the executable.
//
//go:embed public
var Files embed.FS
