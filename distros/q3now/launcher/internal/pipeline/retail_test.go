// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

package pipeline

import (
	"context"
	"os"
	"path/filepath"
	"testing"
)

func TestChthonDemoModels(t *testing.T) {
	for dest, source := range map[string]string{
		"characters/boss/models/body.mdl": "progs/boss.mdl",
		"progs/lavaball.mdl":              "progs/lavaball.mdl",
		"progs/end1.mdl":                  "progs/end1.mdl",
	} {
		entry := Q3CopyPax01Entries[dest]
		if entry.Pack != "id1/pak0.pak" || entry.PackIndex != source {
			t.Errorf("%s must come from PAK0 %s", dest, source)
		}
	}
}

func TestRetailImportSources(t *testing.T) {
	if jobs, err := retailJobs(ImportOpts{}); err != nil || len(jobs) != 0 {
		t.Fatalf("demo requested retail jobs: %v, %v", jobs, err)
	}
	root := t.TempDir()
	opts := ImportOpts{Q3Path: root}
	for _, dir := range []string{"baseq3", "missionpack"} {
		path := filepath.Join(root, dir)
		if err := os.Mkdir(path, 0755); err != nil {
			t.Fatal(err)
		}
		createExtractPk3(t, path, "pak1.pk3", map[string][]byte{"patch": []byte("patch")})
	}
	if _, err := retailJobs(opts); err == nil {
		t.Fatal("patch-only directories accepted as retail")
	}
	for i, dir := range []string{"baseq3", "missionpack"} {
		createExtractPk3(t, filepath.Join(root, dir), "pak0.pk3", map[string][]byte{dir + ".dat": []byte("fixture")})
		jobs, err := retailJobs(opts)
		if err != nil || len(jobs) != i+1 {
			t.Fatalf("after adding %s: %d jobs, %v", dir, len(jobs), err)
		}
		job := jobs[i]
		if job.output != []string{"pax02.sw3z", "pax04.sw3z"}[i] {
			t.Fatalf("wrong package: %s", job.output)
		}
		scan := ExtractTransform{Sources: job.sources}
		entries, err := scan.Run(context.Background(), make(chan Progress, 8))
		if err != nil || len(entries) != 1 || entries[0].Path != dir+".dat" || entries[0].SourcePak != filepath.Join(root, dir, "pak0.pk3") {
			t.Fatalf("unexpected sources: %v, %v", entries, err)
		}
	}
	if err := os.WriteFile(filepath.Join(root, "baseq3", "pak0.pk3"), []byte("invalid"), 0644); err != nil {
		t.Fatal(err)
	}
	if _, err := retailJobs(opts); err == nil {
		t.Fatal("invalid retail PK3 accepted")
	}
}

func TestMissionpackCannotSupplyBaseMaterials(t *testing.T) {
	root := t.TempDir()
	dir := filepath.Join(root, "missionpack")
	if err := os.Mkdir(dir, 0755); err != nil {
		t.Fatal(err)
	}
	createExtractPk3(t, dir, "pak0.pk3", map[string][]byte{"ta.dat": []byte("fixture")})
	jobs, err := retailJobs(ImportOpts{Q3Path: root})
	if err != nil || len(jobs) != 1 || jobs[0].output != "pax04.sw3z" {
		t.Fatalf("missionpack import: %v, %v", jobs, err)
	}
	if _, err := retailJobs(ImportOpts{Q3Path: root, MaterialCookDir: t.TempDir()}); err == nil {
		t.Fatal("cooked base materials accepted without baseq3/pak0.pk3")
	}
}

func TestRetailEntrySeparation(t *testing.T) {
	for name, entry := range Q3CopyPax01Entries {
		if entry.Pack == "baseq3/pak0.pk3" || entry.Pack == "missionpack/pak0.pk3" {
			t.Errorf("retail import %s entered pax01", name)
		}
	}
	for pack, entries := range map[string]map[string]ProcessorEntry{
		"baseq3/pak0.pk3":      Q3CopyPax02Entries,
		"missionpack/pak0.pk3": Q3CopyPax04Entries,
	} {
		for name, entry := range entries {
			if entry.Pack != pack {
				t.Errorf("unexpected source for %s: %s, want %s", name, entry.Pack, pack)
			}
		}
	}
}
