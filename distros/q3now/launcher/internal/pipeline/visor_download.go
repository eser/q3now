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

type characterPatch struct {
	name, digest, override string
	size                   int64
	targets                []visorTarget
}

// Both streams use the original demo bytes. No target feeds another patch.
var characterPatches = []characterPatch{
	{visorDeltaName, visorDeltaSHA256, "WIRED_VISOR_PATCH_URL", visorDeltaSize, visorTargets},
	{bastionDeltaName, bastionDeltaSHA256, "WIRED_BASTION_PATCH_URL", bastionDeltaSize, bastionTargets},
}

func ensureCharacterPatches(ctx context.Context, dir, execDir string, reporter Reporter) error {
	// macOS signs data under Resources. Other platforms keep it by the binary.
	if filepath.Base(execDir) == "MacOS" && filepath.Base(filepath.Dir(execDir)) == "Contents" {
		execDir = filepath.Join(filepath.Dir(execDir), "Resources")
	}
	for _, patch := range characterPatches {
		endpoint := os.Getenv(patch.override)
		var bundled string
		if endpoint == "" {
			endpoint = "https://objects.eser.live/quakedata/patches/" + patch.name
			if execDir != "" {
				bundled = filepath.Join(execDir, "patches", patch.name)
			}
		}
		if err := fetchCharacterPatch(ctx, filepath.Join(dir, patch.name), endpoint, bundled, patch.digest, patch.size, reporter); err != nil {
			return fmt.Errorf("%s: %w", patch.name, err)
		}
	}
	return nil
}

func fetchCharacterPatch(ctx context.Context, path, endpoint, bundled, expected string, size int64, reporter Reporter) error {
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
			return fmt.Errorf("invalid character patch length or SHA-256")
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
	var src io.ReadCloser
	if bundled != "" {
		f, err := os.Open(bundled)
		if err == nil {
			src = f
		} else if !os.IsNotExist(err) {
			return err
		}
	}
	if src == nil {
		body, err := downloadCharacterPatch(ctx, path, endpoint, reporter)
		if err != nil {
			return err
		}
		src = body
	}
	defer src.Close()
	if err := os.MkdirAll(filepath.Dir(path), 0755); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(path), ".character-*.partial")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	defer tmp.Close()
	if err = verify(src, tmp); err != nil {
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

func downloadCharacterPatch(ctx context.Context, path, endpoint string, reporter Reporter) (io.ReadCloser, error) {
	u, err := url.Parse(endpoint)
	if err != nil || !(u.Scheme == "https" || (u.Scheme == "http" && (u.Hostname() == "127.0.0.1" || u.Hostname() == "::1"))) {
		return nil, fmt.Errorf("character patch requires HTTPS or local loopback")
	}
	reporter.Progress("download", 0, 1, "Downloading "+filepath.Base(path))
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, endpoint, nil)
	if err != nil {
		return nil, err
	}
	client := http.Client{Timeout: 3 * time.Minute, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	res, err := client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("download character patch: %w", err)
	}

	if res.StatusCode != http.StatusOK {
		res.Body.Close()
		return nil, fmt.Errorf("character patch %s: HTTP %d", filepath.Base(path), res.StatusCode)
	}
	return res.Body, nil
}
