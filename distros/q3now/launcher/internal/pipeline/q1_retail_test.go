// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

package pipeline

import (
	"bytes"
	"context"
	"encoding/binary"
	sw3z "github.com/eser/q3now/tools/sw3z-archiver"
	"os"
	"path/filepath"
	"testing"
)

func TestImportQ1(t *testing.T) {
	dir := t.TempDir()
	pak := filepath.Join(dir, "PAK1.PAK")
	files := map[string][]byte{"maps/private.bsp": []byte("excluded")}
	for _, f := range q1CampaignFiles() {
		if filepath.Ext(f.src) == ".bsp" {
			data := make([]byte, 124)
			binary.LittleEndian.PutUint32(data, 29)
			files[f.src] = data
		} else if f.frames > 0 {
			data := make([]byte, 84)
			copy(data, "IDPO")
			binary.LittleEndian.PutUint32(data[4:], 6)
			binary.LittleEndian.PutUint32(data[68:], f.frames)
			files[f.src] = data
		} else {
			files[f.src] = buildWAV(11025, 1, 8, bytes.Repeat([]byte{128}, 11025))
		}
	}
	createExtractPak(t, dir, "PAK1.PAK", files)
	if err := ImportQ1(context.Background(), pak, dir); err != nil {
		t.Fatal(err)
	}
	out := filepath.Join(dir, "pax05.sw3z")
	before, err := os.ReadFile(out)
	if err != nil {
		t.Fatal(err)
	}
	hdr, err := sw3z.ReadHeader(bytes.NewReader(before))
	if err != nil || hdr.EntryCount != 73 || bytes.Contains(before, []byte("maps/private.bsp")) {
		t.Fatal("unexpected package", err)
	}
	for _, bad := range []string{
		"maps/e2m6.bsp", "maps/e3m6.bsp", "maps/e4m7.bsp",
		"maps/end.bsp", "progs/end2.mdl", "progs/end3.mdl",
		"progs/end4.mdl", "progs/oldone.mdl", "progs/teleport.mdl",
		"sound/boss2/pop2.wav", "progs/tarbaby.mdl", "sound/blob/hit1.wav",
		"progs/shalrath.mdl", "progs/v_spike.mdl", "sound/shalrath/attack2.wav",
		"progs/enforcer.mdl", "progs/laser.mdl", "sound/enforcer/enfire.wav",
		"sound/fish/bite.wav", "progs/fish.mdl", "sound/hknight/idle.wav",
		"progs/hknight.mdl", "progs/k_spike.mdl",
	} {
		old := files[bad]
		files[bad] = []byte("broken")
		if bad == "maps/end.bsp" {
			files[bad] = bytes.Clone(old)
			binary.LittleEndian.PutUint32(files[bad][4:], 0xffffffff)
		}
		if bad == "progs/k_spike.mdl" {
			delete(files, bad)
		}
		createExtractPak(t, dir, "PAK1.PAK", files)
		if err := ImportQ1(context.Background(), pak, dir); err == nil {
			t.Fatalf("accepted %s", bad)
		}
		after, err := os.ReadFile(out)
		if err != nil || !bytes.Equal(before, after) {
			t.Fatal("damaged previous import")
		}
		files[bad] = old
	}
}
