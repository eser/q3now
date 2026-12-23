// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
package pipeline

import (
	"bytes"
	"crypto/sha256"
	"crypto/sha3"
	"fmt"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"strings"
)

type visorTarget struct {
	name string
	size int
	sha  string
}

type visorFile struct {
	name string
	size int
	sha  string
	// Preset base range, used only for verified inputs.
}

type visorProcessor struct {
	pak, dir string
	inputs   map[string][]byte
}

func pax01Processors(packDir string) []Processor {
	return []Processor{
		&Q3CopyProcessor{Entries: Q3CopyPax01Entries},
		&visorProcessor{
			pak:    filepath.Join(packDir, "demoq3", "pak0.pk3"),
			dir:    filepath.Dir(packDir),
			inputs: make(map[string][]byte),
		},
	}
}

// Observe the exact demo archive without changing the existing MD3 copy decisions.
func (p *visorProcessor) Process(e AssetEntry, read func() ([]byte, error)) (EntryDecision, error) {
	skip := EntryDecision{Action: Skip}
	if e.Origin != "id-quakepack" || e.SourcePak != p.pak {
		return skip, nil
	}
	for _, source := range visorSources {
		if !strings.EqualFold(e.Path, "models/players/visor/"+source.name) {
			continue
		}
		if _, ok := p.inputs[source.name]; ok {
			return skip, fmt.Errorf("duplicate Visor source %s", source.name)
		}
		if e.UncompSize != int64(source.size) {
			return skip, nil
		}
		data, err := read()
		if err != nil {
			return skip, err
		}
		p.inputs[source.name] = data
		break
	}
	return skip, nil
}

func (p *visorProcessor) Finalize() ([]OutputEntry, error) {
	// Once a delta is installed, never replace a working pax01 with a
	// different variant on a bad source, truncated stream or stale recipe.
	var base []byte
	for _, source := range visorSources {
		data := p.inputs[source.name]
		if len(data) != source.size || fmt.Sprintf("%x", sha256.Sum256(data)) != source.sha {
			return nil, fmt.Errorf("%s requires the supported demo version of %s", visorDeltaName, source.name)
		}
		base = append(base, data...)
	}
	var out []OutputEntry
	for _, patch := range characterPatches {
		f, err := os.Open(filepath.Join(p.dir, patch.name))
		if err != nil {
			return nil, err
		}
		digest := sha256.New()
		entries, err := applyVisorDelta(io.TeeReader(f, digest), base, patch.targets)
		f.Close()
		if err != nil {
			return nil, fmt.Errorf("%s: %w", patch.name, err)
		}
		if fmt.Sprintf("%x", digest.Sum(nil)) != patch.digest {
			return nil, fmt.Errorf("%s: patch changed during import", patch.name)
		}
		slog.Info("Character patch verified", "patch", patch.name, "entries", len(entries))
		out = append(out, entries...)
	}
	return out, nil
}

func applyVisorDelta(r io.Reader, base []byte, targets []visorTarget) ([]OutputEntry, error) {
	const magic = "WVD2"
	size := len(magic)
	for _, t := range targets {
		if t.size <= 0 || t.size > (64<<20)-size {
			return nil, fmt.Errorf("invalid Visor target size")
		}
		size += t.size
	}
	data, err := io.ReadAll(io.LimitReader(r, int64(size)+1))
	if err != nil {
		return nil, err
	}
	if len(base) == 0 || len(data) != size || !bytes.HasPrefix(data, []byte(magic)) {
		return nil, fmt.Errorf("invalid WVD2 delta")
	}
	data = data[len(magic):]
	// The repeated source alone would expose literal spans at zero-filled offsets.
	stream := sha3.NewSHAKE256()
	stream.Write([]byte("Wired/Visor/WVD2\x00"))
	stream.Write(base)
	var output []OutputEntry
	offset := 0
	for _, t := range targets {
		buf := make([]byte, t.size)
		if _, err := io.ReadFull(stream, buf); err != nil {
			return nil, err
		}
		for i := range buf {
			buf[i] ^= data[offset] ^ base[offset%len(base)]
			offset++
		}
		if fmt.Sprintf("%x", sha256.Sum256(buf)) != t.sha {
			return nil, fmt.Errorf("SHA-256 mismatch for %s", t.name)
		}
		output = append(output, OutputEntry{OutputPath: t.name, Data: buf, UncompSize: int64(len(buf)), SourceIndex: -1})
	}
	return output, nil
}
