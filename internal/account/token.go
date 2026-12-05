package account

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
)

type SessionSecret [32]byte

func NewSessionSecret() SessionSecret {
	var secret SessionSecret
	rand.Read(secret[:])
	return secret
}

func (s SessionSecret) Hash() [32]byte {
	return sha256.Sum256(s[:])
}

func (s SessionSecret) Encode(sessionID int32) string {
	encodedSecret := base64.StdEncoding.EncodeToString(s[:])
	return fmt.Sprintf("%d.%s", sessionID, encodedSecret)
}
