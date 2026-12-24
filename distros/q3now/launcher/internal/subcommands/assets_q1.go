// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

package subcommands

import (
	"github.com/eser/q3now/distros/q3now/launcher/internal/config"
	"github.com/eser/q3now/distros/q3now/launcher/internal/pipeline"
	"github.com/spf13/cobra"
)

func init() {
	assetsCmd.AddCommand(&cobra.Command{
		Use:   "import-q1 <id1/PAK1.PAK>",
		Short: "Import Hell Knight, Rotfish, Enforcer, Shalrath, Tarbaby and Old One assets from your Quake installation into the local pax05.sw3z",
		Args:  cobra.ExactArgs(1),
		RunE: func(cmd *cobra.Command, args []string) error {
			paths, err := config.ResolvePaths()
			if err != nil {
				return err
			}
			return pipeline.ImportQ1(cmd.Context(), args[0], paths.BaseQ3Dir())
		},
	})
}
