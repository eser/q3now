package subcommands

import (
	"fmt"

	"github.com/eser/q3now/distros/q3now/launcher/internal/config"
	"github.com/eser/q3now/distros/q3now/launcher/internal/pipeline"
	"github.com/spf13/cobra"
)

var assetsImportCmd = &cobra.Command{
	Use:   "import",
	Short: "Import downloaded assets (and optionally a full Q3 install) into base/",
	Long: `Process the downloaded id-quakepack bundle through the q3copy pipeline,
producing pax01.sw3z in ~/wired${channelSuffix}/base/.

When --q3path points at a full Quake III Arena install root (a directory
containing baseq3/pak0.pk3), the pipeline builds pax02.sw3z locally.
An installed missionpack/pak0.pk3 adds pax04.sw3z.

Prerequisite: the bundle must be downloaded first (` + "`q3now assets download`" + `).
Asset conversion (TGA→PNG, WAV→Opus, SW3Z repack) runs synchronously and
takes several minutes depending on disk speed.

EULA: same gate as ` + "`q3now assets download`" + `.`,
	RunE: func(cmd *cobra.Command, args []string) error {
		paths, err := config.ResolvePaths()
		if err != nil {
			return fmt.Errorf("resolving paths: %w", err)
		}

		acceptEula, _ := cmd.Flags().GetBool("accept-eula")
		if err := requireEulaAccepted(paths, acceptEula); err != nil {
			return err
		}

		q3path, _ := cmd.Flags().GetString("q3path")
		materialCookDir, _ := cmd.Flags().GetString("material-cook-dir")

		reporter := NewStdoutReporter("import")
		return pipeline.RunImport(cmd.Context(), paths,
			pipeline.ImportOpts{Q3Path: q3path, MaterialCookDir: materialCookDir}, reporter)
	},
}

func init() {
	assetsImportCmd.Flags().String("q3path", "",
		"Path to a full Quake III Arena install root (containing baseq3/pak0.pk3). "+
			"Build local retail packs from installed pak0.pk3 files. Optional.")
	assetsImportCmd.Flags().String("material-cook-dir", "",
		"Engine-produced materials/cooked directory to snapshot into pax02. "+
			"Requires --q3path; receipts are validated by the Release runtime.")
	assetsImportCmd.Flags().Bool("accept-eula", false,
		"Record acceptance of the id Software demo EULA. Required on first run.")
	assetsCmd.AddCommand(assetsImportCmd)
}
