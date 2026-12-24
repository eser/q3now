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
	for _, f := range q1RetailFiles {
		if f.frames > 0 {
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
	if err != nil || hdr.EntryCount != 47 || bytes.Contains(before, []byte("maps/private.bsp")) {
		t.Fatal("unexpected package", err)
	}
	for _, bad := range []string{"progs/oldone.mdl", "progs/teleport.mdl", "sound/boss2/pop2.wav", "progs/tarbaby.mdl", "sound/blob/hit1.wav", "progs/shalrath.mdl", "progs/v_spike.mdl", "sound/shalrath/attack2.wav", "progs/enforcer.mdl", "progs/laser.mdl", "sound/enforcer/enfire.wav", "sound/fish/bite.wav", "progs/fish.mdl", "sound/hknight/idle.wav", "progs/hknight.mdl", "progs/k_spike.mdl"} {
		old := files[bad]
		files[bad] = []byte("broken")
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
