package cli

import (
	dman "github.com/mad01/d-man"
	"github.com/mad01/d-man/internal/agentdoc/agentcli"
)

func init() {
	rootCmd.AddCommand(agentcli.DocsCommand(dman.OperatingDoc, dman.Facts()))
}
