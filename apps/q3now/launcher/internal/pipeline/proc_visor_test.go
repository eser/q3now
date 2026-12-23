// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
package pipeline

import (
	"bytes"
	"context"
	"crypto/sha256"
	"crypto/sha3"
	"fmt"
	"os"
	"path/filepath"
	"testing"
)

func TestVisorDelta(t *testing.T) {
	dict := []byte("synthetic MD3 surface and UV coordinates")
	first := bytes.Repeat(dict, 10)
	second := []byte("synthetic material")
	targets := []visorTarget{
		{name: "first", size: len(first), sha: fmt.Sprintf("%x", sha256.Sum256(first))},
		{name: "second", size: len(second), sha: fmt.Sprintf("%x", sha256.Sum256(second))},
	}
	plain := bytes.Join([][]byte{first, second}, nil)
	pad := sha3.SumSHAKE256(append([]byte("Wired/Visor/WVD2\x00"), dict...), len(plain))
	for i, b := range plain {
		pad[i] ^= b ^ dict[i%len(dict)]
	}
	patch := append([]byte("WVD2"), pad...)
	dir := t.TempDir()
	var previous []byte
	for range 2 {
		out, err := applyVisorDelta(bytes.NewReader(patch), dict, targets)
		if err != nil {
			t.Fatal(err)
		}
		if len(out) != 2 || out[0].OutputPath != "first" || out[1].OutputPath != "second" || !bytes.Equal(out[0].Data, first) || !bytes.Equal(out[1].Data, second) {
			t.Fatal("incorrect delta content or order")
		}
		sink := SW3ZSink{DestDir: dir, OutputName: "pax01.sw3z"}
		if err := sink.Run(context.Background(), out, make(chan Progress, 10)); err != nil {
			t.Fatal(err)
		}
		archive, err := os.ReadFile(filepath.Join(dir, sink.OutputName))
		if err != nil {
			t.Fatal(err)
		}
		if previous != nil && !bytes.Equal(previous, archive) {
			t.Fatal("non-deterministic SW3Z")
		}
		previous = archive
	}
	bad := append([]visorTarget(nil), targets...)
	bad[1].sha = "wrong"
	for _, tc := range []struct {
		name        string
		patch, dict []byte
		files       []visorTarget
	}{
		{"wrong dictionary", patch, []byte("wrong"), targets},
		{"truncated", patch[:len(patch)-1], dict, targets},
		{"trailing bytes", append(bytes.Clone(patch), 0), dict, targets},
		{"trailing output", patch, dict, targets[:1]},
		{"wrong output hash", patch, dict, bad},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got, err := applyVisorDelta(bytes.NewReader(tc.patch), tc.dict, tc.files); err == nil || got != nil {
				t.Fatalf("expected failure without partial results, got %v", err)
			}
		})
	}
}

func TestVisorSourceBoundary(t *testing.T) {
	dir := t.TempDir()
	pack := filepath.Join(dir, "id-quakepack")
	p := pax01Processors(pack)[1].(*visorProcessor)
	e := AssetEntry{SourcePak: filepath.Join(pack, "otherdemoq3", "pak0.pk3"), Origin: "id-quakepack", Path: "models/players/visor/lower.md3", UncompSize: int64(visorSources[0].size)}
	read := func() ([]byte, error) { return make([]byte, e.UncompSize), nil }
	if _, err := p.Process(e, read); err != nil || len(p.inputs) != 0 {
		t.Fatal("accepted another archive")
	}
	e.SourcePak = filepath.Join(pack, "demoq3", "pak0.pk3")
	if d, err := p.Process(e, read); err != nil || d.Action != Skip || len(p.inputs) != 1 {
		t.Fatal("expected observation without overriding the MD3 copy")
	}
	if out, err := p.Finalize(); err == nil || len(out) != 0 {
		t.Fatal("missing patch must abort import")
	}
	if err := os.WriteFile(filepath.Join(p.dir, visorDeltaName), []byte("fixture"), 0600); err != nil {
		t.Fatal(err)
	}
	if out, err := p.Finalize(); err == nil || out != nil {
		t.Fatal("accepted unverified MD3 input")
	}
}
