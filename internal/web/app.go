package web

import (
	"github.com/AugustinSorel/gym-graphs/internal/account"
	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/database"
)

type handler struct {
	queries      *database.Queries
	transactions database.TransactionBeginner
	env          config.Environment
	sender       account.EmailSender
}
