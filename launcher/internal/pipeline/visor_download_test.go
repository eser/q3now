// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
package pipeline

import (
	"context"
	"crypto/sha256"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"sync/atomic"
	"testing"
)

func TestVisorDownload(t *testing.T) {
	const payload = "WVD2-fixture"
	digest := fmt.Sprintf("%x", sha256.Sum256([]byte(payload)))
	var requests atomic.Int32
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		requests.Add(1)
		switch r.URL.Path {
		case "/ok":
			fmt.Fprint(w, payload)
		case "/wrong":
			fmt.Fprint(w, "WVD2-invalid")
		case "/overflow":
			fmt.Fprint(w, payload+"!")
		default:
			http.NotFound(w, r)
		}
	}))
	defer server.Close()
	path := filepath.Join(t.TempDir(), "downloaded", "test.delta")
	get := func(route string) error {
		return fetchVisorDelta(context.Background(), path, server.URL+route, digest, int64(len(payload)), NopReporter{})
	}
	for range 2 {
		if err := get("/ok"); err != nil {
			t.Fatal(err)
		}
	}
	if requests.Load() != 1 {
		t.Fatal("valid cache was fetched again")
	}
	if err := os.WriteFile(path, []byte("corrupt"), 0600); err != nil {
		t.Fatal(err)
	}
	for _, route := range []string{"/wrong", "/overflow", "/missing"} {
		if get(route) == nil {
			t.Fatal("accepted", route)
		}
		if data, err := os.ReadFile(path); err != nil || string(data) != "corrupt" {
			t.Fatal("failed download replaced cache")
		}
	}
	if err := get("/ok"); err != nil {
		t.Fatal(err)
	}
	if data, err := os.ReadFile(path); err != nil || string(data) != payload {
		t.Fatal("cache was not repaired")
	}
	if files, err := os.ReadDir(filepath.Dir(path)); err != nil || len(files) != 1 {
		t.Fatal("unexpected partial files")
	}
}
