// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
package pipeline

import (
	"context"
	"crypto/sha256"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"time"
)

func ensureVisorDelta(ctx context.Context, dir string, reporter Reporter) error {
	endpoint := os.Getenv("WIRED_VISOR_PATCH_URL")
	if endpoint == "" {
		endpoint = "https://objects.eser.live/quakedata/patches/" + visorDeltaName
	}
	return fetchVisorDelta(ctx, filepath.Join(dir, visorDeltaName), endpoint, visorDeltaSHA256, visorDeltaSize, reporter)
}

func fetchVisorDelta(ctx context.Context, path, endpoint, expected string, size int64, reporter Reporter) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	verify := func(src io.Reader, dst io.Writer) error {
		h := sha256.New()
		n, err := io.Copy(io.MultiWriter(h, dst), io.LimitReader(src, size+1))
		if err != nil {
			return err
		}
		if n != size || fmt.Sprintf("%x", h.Sum(nil)) != expected {
			return fmt.Errorf("invalid Visor patch length or SHA-256")
		}
		return nil
	}
	if f, err := os.Open(path); err == nil {
		err = verify(f, io.Discard)
		f.Close()
		if err == nil {
			return nil
		}
	} else if !os.IsNotExist(err) {
		return err
	}
	u, err := url.Parse(endpoint)
	if err != nil || !(u.Scheme == "https" || (u.Scheme == "http" && (u.Hostname() == "127.0.0.1" || u.Hostname() == "::1"))) {
		return fmt.Errorf("Visor patch requires HTTPS or local loopback")
	}
	reporter.Progress("download", 0, 1, "Downloading Visor patch...")
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, endpoint, nil)
	if err != nil {
		return err
	}
	client := http.Client{Timeout: 3 * time.Minute, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	res, err := client.Do(req)
	if err != nil {
		return fmt.Errorf("download Visor patch: %w", err)
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return fmt.Errorf("Visor patch %s: HTTP %d", filepath.Base(path), res.StatusCode)
	}
	if err = os.MkdirAll(filepath.Dir(path), 0755); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(path), ".visor-*.partial")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	defer tmp.Close()
	if err = verify(res.Body, tmp); err != nil {
		return err
	}
	if err = tmp.Sync(); err != nil {
		return err
	}
	if err = tmp.Close(); err != nil {
		return err
	}
	if err = ctx.Err(); err != nil {
		return err
	}
	return os.Rename(tmp.Name(), path)
}
