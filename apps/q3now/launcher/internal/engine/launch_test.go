// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

package engine

import (
	"slices"
	"testing"
)

func TestGameArgs(t *testing.T) {
	for _, options := range [][]string{
		nil,
		{"+set", "cl_renderer", "metal", "+map", "arena7"},
		{"+set", "name", "Player One", "+connect", "localhost:27960"},
	} {
		want := append([]string{"+set", "cl_startApp", "q3now"}, options...)
		if got := GameArgs(options); !slices.Equal(got, want) {
			t.Errorf("GameArgs(%q) = %q, want %q", options, got, want)
		}
	}
}
