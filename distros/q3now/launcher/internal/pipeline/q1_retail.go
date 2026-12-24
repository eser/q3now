// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

package pipeline

import (
	"context"
	"encoding/binary"
	"fmt"
	"path/filepath"
	"strings"

	"github.com/eser/q3now/distros/q3now/launcher/internal/archive"
)

// Only these player-owned entries belong in the optional profile package.
// hknight/hit.wav and the Knight sword sounds already come from pak0.
type q1RetailEntry struct {
	src, dst string
	frames   uint32
}

var q1RetailFiles = []q1RetailEntry{
	{"progs/end2.mdl", "progs/end2.mdl", 1},
	{"progs/end3.mdl", "progs/end3.mdl", 1},
	{"progs/end4.mdl", "progs/end4.mdl", 1},
	{"progs/oldone.mdl", "characters/oldone/models/body.mdl", 67},
	{"progs/teleport.mdl", "progs/teleport.mdl", 1},
	{"sound/boss2/death.wav", "sound/boss2/death.opus", 0},
	{"sound/boss2/idle.wav", "sound/boss2/idle.opus", 0},
	{"sound/boss2/sight.wav", "sound/boss2/sight.opus", 0},
	{"sound/boss2/pop2.wav", "sound/boss2/pop2.opus", 0},
	{"progs/tarbaby.mdl", "characters/tarbaby/models/body.mdl", 61},
	{"sound/blob/death1.wav", "sound/blob/death1.opus", 0},
	{"sound/blob/hit1.wav", "sound/blob/hit1.opus", 0},
	{"sound/blob/land1.wav", "sound/blob/land1.opus", 0},
	{"sound/blob/sight1.wav", "sound/blob/sight1.opus", 0},
	{"progs/shalrath.mdl", "characters/shalrath/models/body.mdl", 35},
	{"progs/h_shal.mdl", "progs/h_shal.mdl", 1},
	{"progs/v_spike.mdl", "progs/v_spike.mdl", 1},
	{"sound/shalrath/attack.wav", "sound/shalrath/attack.opus", 0},
	{"sound/shalrath/attack2.wav", "sound/shalrath/attack2.opus", 0},
	{"sound/shalrath/death.wav", "sound/shalrath/death.opus", 0},
	{"sound/shalrath/idle.wav", "sound/shalrath/idle.opus", 0},
	{"sound/shalrath/pain.wav", "sound/shalrath/pain.opus", 0},
	{"sound/shalrath/sight.wav", "sound/shalrath/sight.opus", 0},
	{"progs/enforcer.mdl", "characters/enforcer/models/body.mdl", 102},
	{"progs/h_mega.mdl", "progs/h_mega.mdl", 1},
	{"progs/laser.mdl", "progs/laser.mdl", 1},
	{"sound/enforcer/death1.wav", "sound/enforcer/death1.opus", 0},
	{"sound/enforcer/enfire.wav", "sound/enforcer/enfire.opus", 0},
	{"sound/enforcer/enfstop.wav", "sound/enforcer/enfstop.opus", 0},
	{"sound/enforcer/idle1.wav", "sound/enforcer/idle1.opus", 0},
	{"sound/enforcer/pain1.wav", "sound/enforcer/pain1.opus", 0},
	{"sound/enforcer/pain2.wav", "sound/enforcer/pain2.opus", 0},
	{"sound/enforcer/sight1.wav", "sound/enforcer/sight1.opus", 0},
	{"sound/enforcer/sight2.wav", "sound/enforcer/sight2.opus", 0},
	{"sound/enforcer/sight3.wav", "sound/enforcer/sight3.opus", 0},
	{"sound/enforcer/sight4.wav", "sound/enforcer/sight4.opus", 0},
	{"progs/fish.mdl", "characters/fish/models/body.mdl", 66},
	{"sound/fish/bite.wav", "sound/fish/bite.opus", 0},
	{"sound/fish/death.wav", "sound/fish/death.opus", 0},
	{"sound/fish/idle.wav", "sound/fish/idle.opus", 0},
	{"progs/hknight.mdl", "characters/hknight/models/body.mdl", 166},
	{"progs/h_hellkn.mdl", "progs/h_hellkn.mdl", 1},
	{"progs/k_spike.mdl", "progs/k_spike.mdl", 1},
	{"sound/hknight/attack1.wav", "sound/hknight/attack1.opus", 0},
	{"sound/hknight/death1.wav", "sound/hknight/death1.opus", 0},
	{"sound/hknight/pain1.wav", "sound/hknight/pain1.opus", 0},
	{"sound/hknight/sight1.wav", "sound/hknight/sight1.opus", 0},
	{"sound/hknight/slash1.wav", "sound/hknight/slash1.opus", 0},
	{"sound/hknight/idle.wav", "sound/hknight/idle.opus", 0},
	{"sound/hknight/grunt.wav", "sound/hknight/grunt.opus", 0},
}

func q1CampaignFiles() []q1RetailEntry {
	files := append([]q1RetailEntry(nil), q1RetailFiles...)
	for episode, count := range []int{7, 7, 8} {
		for number := 1; number <= count; number++ {
			path := fmt.Sprintf("maps/e%dm%d.bsp", episode+2, number)
			files = append(files, q1RetailEntry{path, path, 0})
		}
	}
	return append(files, q1RetailEntry{"maps/end.bsp", "maps/end.bsp", 0})
}

func ImportQ1(ctx context.Context, pak, base string) error {
	if !strings.EqualFold(filepath.Ext(pak), ".pak") {
		return fmt.Errorf("expected Quake id1/pak1.pak")
	}
	r, err := archive.Open(pak)
	if err != nil {
		return err
	}
	defer r.Close()
	var output []OutputEntry
	for _, file := range q1CampaignFiles() {
		if err := ctx.Err(); err != nil {
			return err
		}
		idx := -1
		for i, e := range r.Entries() {
			if !strings.EqualFold(e.Path, file.src) {
				continue
			}
			if idx >= 0 || e.UncompressedSize > 8<<20 {
				return fmt.Errorf("duplicate or oversized %s", file.src)
			}
			idx = i
		}
		if idx < 0 {
			return fmt.Errorf("missing %s in %s", file.src, pak)
		}
		data, err := r.ReadFile(idx)
		if err != nil {
			return err
		}
		if strings.HasSuffix(file.src, ".bsp") {
			if len(data) < 4+15*8 || binary.LittleEndian.Uint32(data) != 29 {
				return fmt.Errorf("unexpected Quake map in %s", file.src)
			}
			for off := 4; off < 4+15*8; off += 8 {
				start := uint64(binary.LittleEndian.Uint32(data[off:]))
				size := uint64(binary.LittleEndian.Uint32(data[off+4:]))
				if start+size > uint64(len(data)) {
					return fmt.Errorf("invalid Quake map lump in %s", file.src)
				}
			}
		} else if file.frames != 0 {
			if len(data) < 84 || string(data[:4]) != "IDPO" || binary.LittleEndian.Uint32(data[4:]) != 6 || binary.LittleEndian.Uint32(data[68:]) != file.frames {
				return fmt.Errorf("unexpected Quake model or frame count in %s", file.src)
			}
		} else {
			data, err = convertWAVtoOpus(data)
			if err != nil {
				return fmt.Errorf("%s: %w", file.src, err)
			}
		}
		output = append(output, OutputEntry{OutputPath: file.dst, Data: data, UncompSize: int64(len(data))})
	}
	sink := SW3ZSink{DestDir: base, OutputName: "pax05.sw3z"}
	return sink.Run(ctx, output, make(chan Progress, len(output)+1))
}
