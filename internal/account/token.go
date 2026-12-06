package account

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
)

type SessionSecret [32]byte
type SessionSecretHash [32]byte
type SessionToken string

func NewSessionSecret() SessionSecret {
	var secret SessionSecret
	rand.Read(secret[:])
	return secret
}

func (s SessionSecret) Hash() SessionSecretHash {
	return SessionSecretHash(sha256.Sum256(s[:]))
}

func (s SessionSecret) Encode(sessionID int32) SessionToken {
	encodedSecret := base64.StdEncoding.EncodeToString(s[:])
	return SessionToken(fmt.Sprintf("%d.%s", sessionID, encodedSecret))
}
